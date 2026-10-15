import Foundation

public enum TrialStateMachineError: Error, Equatable {
    case notTrialBased(String)
    case unknownDifficultyLevel(Int)
    case invalidDrill([DrillValidationIssue])
}

/// What happened to a response reported by the input layer.
public enum ResponseDisposition: Equatable, Sendable {
    /// Before the stimulus was presented, or faster than the anticipation threshold.
    case premature
    /// First valid response of the trial.
    case accepted(reactionTimeMs: Double)
    /// Further response after the accepted one.
    case extra
    /// After the response window had closed (trial not yet closed by the runner).
    case late
    /// Timestamp lies before the active trial started (input delivered after the previous trial was
    /// closed). Kept as raw data, counted separately, never scored or counted as premature.
    case beforeTrialStart
    /// No trial active (between trials, paused, finished).
    case ignored
}

/// The next timed action the presentation layer has to perform for the active trial.
public enum TrialEvent: Equatable, Sendable {
    /// Make the stimulus visible as close as possible to this session time (ms).
    case presentStimulus(plannedOnsetMs: Double)
    /// Remove the stimulus at this session time (fixed stimulus duration).
    case hideStimulus(atMs: Double)
    /// Close the trial at this session time (window end, or response for response-ends-trial tasks).
    case closeTrial(atMs: Double)
}

/// Reusable, clock-free trial state machine for trial-based drills (simple reaction, go/no-go).
///
/// It never reads a clock. The presentation layer reports *when things actually happened*
/// as session milliseconds (`SessionClock`) and asks `nextEvent` what to do next:
///
///     startNextTrial(at:) → presentStimulus → stimulusPresented(_:)
///       → [hideStimulus → stimulusHidden(_:)] → recordResponse(atMs:)*
///       → closeTrial → closeActiveTrial(atMs:) → startNextTrial(at:) …
///
/// "onset" below always means the ESTIMATED onset (`PresentationTiming.estimatedDisplayMs`);
/// responses are MEASURED input timestamps.
///
/// Scoring rules (per trial):
/// - response timestamp before the trial started (late-delivered input of the previous trial) → kept raw, counted separately
/// - response before presentation or < anticipation threshold after it → premature (counted, not scored)
/// - first response in [onset + anticipation, onset + responseWindow] → scored response, RT = response − onset
/// - target without scored response at window end → omission (timeout)
/// - non-target with scored response → commission; without → correct rejection
/// - paused while active, or stimulus never presented → invalid (kept, excluded from metrics)
public struct TrialStateMachine: Sendable {
    public struct ActiveTrial: Sendable, Equatable {
        public let scheduled: ScheduledTrial
        public let trialStartMs: Double
        public let plannedOnsetMs: Double
        public fileprivate(set) var onset: PresentationTiming?
        public fileprivate(set) var offset: PresentationTiming?
        public fileprivate(set) var responses: [Double] = []
        public fileprivate(set) var scoredResponseMs: Double?
        public fileprivate(set) var prematureCount = 0
        public fileprivate(set) var extraCount = 0
        public fileprivate(set) var beforeStartCount = 0
        public fileprivate(set) var invalidated = false
        public fileprivate(set) var invalidReason: TrialInvalidReason?
        public fileprivate(set) var distractorOnset: PresentationTiming?
        public fileprivate(set) var distractorOffset: PresentationTiming?

        /// ESTIMATED onset used for all scoring decisions.
        public var estimatedOnsetMs: Double? { onset?.estimatedDisplayMs }
        public var isStimulusVisible: Bool { onset != nil && offset == nil }
    }

    public let drill: DrillDefinition
    public let difficulty: DifficultyConfiguration
    public let sessionId: UUID
    public let userId: UUID
    public let seed: UInt64
    public let schedule: [ScheduledTrial]

    public private(set) var completed: [TrialRecord] = []
    public private(set) var activeTrial: ActiveTrial?
    public private(set) var isPaused = false
    /// Blocks before which no trial starts until `releaseHold()` (e.g. `[1]` = pause after practice).
    /// Holds only apply when at least one earlier trial exists. Timing logic is unaffected.
    public var holdBeforeBlocks: Set<Int> = []
    /// Trial indices before which no trial starts until `releaseHold()` (e.g. thought probes). Timing unaffected.
    public var holdBeforeTrialIndices: Set<Int> = []
    public private(set) var isHeldAtBlockBoundary = false
    private var releasedBlocks: Set<Int> = []
    private var releasedTrialIndices: Set<Int> = []
    private var nextIndex = 0

    public init(drill: DrillDefinition, difficultyLevel: Int, sessionId: UUID, userId: UUID, seed: UInt64) throws {
        guard drill.paradigm.isTrialBased else { throw TrialStateMachineError.notTrialBased(drill.id) }
        let issues = drill.validationIssues()
        guard issues.isEmpty else { throw TrialStateMachineError.invalidDrill(issues) }
        guard let difficulty = drill.difficulty(level: difficultyLevel) else {
            throw TrialStateMachineError.unknownDifficultyLevel(difficultyLevel)
        }
        self.drill = drill
        self.difficulty = difficulty
        self.sessionId = sessionId
        self.userId = userId
        self.seed = seed
        self.schedule = TrialScheduler.schedule(difficulty, seed: seed)
    }

    public var isFinished: Bool { nextIndex >= schedule.count && activeTrial == nil }
    public var progress: Double { schedule.isEmpty ? 1 : Double(completed.count) / Double(schedule.count) }
    private var timing: TrialTiming { difficulty.timing }

    /// End of the active trial's response window (nil before presentation).
    public var responseWindowEndMs: Double? {
        activeTrial?.estimatedOnsetMs.map { $0 + timing.responseWindowMs }
    }

    public var nextEvent: TrialEvent? {
        guard let trial = activeTrial else { return nil }
        guard let onset = trial.estimatedOnsetMs else { return .presentStimulus(plannedOnsetMs: trial.plannedOnsetMs) }
        if timing.responseEndsTrial, let response = trial.scoredResponseMs {
            return .closeTrial(atMs: response)
        }
        if let duration = timing.stimulusDurationMs, trial.offset == nil {
            return .hideStimulus(atMs: onset + duration)
        }
        return .closeTrial(atMs: onset + timing.responseWindowMs)
    }

    // MARK: Trial flow

    /// Starts the next scheduled trial; planned onset = start + foreperiod.
    @discardableResult
    public mutating func startNextTrial(at nowMs: Double) -> ActiveTrial? {
        guard activeTrial == nil, !isPaused, !isHeldAtBlockBoundary, nextIndex < schedule.count else { return nil }
        let scheduled = schedule[nextIndex]
        if nextIndex > 0, holdBeforeBlocks.contains(scheduled.block), !releasedBlocks.contains(scheduled.block) {
            isHeldAtBlockBoundary = true
            return nil
        }
        if nextIndex > 0, holdBeforeTrialIndices.contains(nextIndex), !releasedTrialIndices.contains(nextIndex) {
            isHeldAtBlockBoundary = true
            return nil
        }
        nextIndex += 1
        let trial = ActiveTrial(scheduled: scheduled, trialStartMs: nowMs, plannedOnsetMs: nowMs + scheduled.foreperiodMs)
        activeTrial = trial
        return trial
    }

    /// Reports the presentation of the stimulus (measured callback, predicted frame time, estimate).
    public mutating func stimulusPresented(_ presentation: PresentationTiming) {
        guard activeTrial != nil, activeTrial?.onset == nil else { return }
        activeTrial?.onset = presentation
    }

    /// Reports the frame that removed the stimulus.
    public mutating func stimulusHidden(_ presentation: PresentationTiming) {
        guard activeTrial?.onset != nil, activeTrial?.offset == nil else { return }
        activeTrial?.offset = presentation
    }

    /// Classifies a response. Pass the input event's own timestamp, not "now".
    public mutating func recordResponse(atMs timestampMs: Double) -> ResponseDisposition {
        guard var trial = activeTrial, !isPaused else { return .ignored }
        trial.responses.append(timestampMs)
        defer { activeTrial = trial }

        if timestampMs < trial.trialStartMs {
            trial.beforeStartCount += 1
            return .beforeTrialStart
        }

        guard let onset = trial.estimatedOnsetMs, timestampMs - onset >= timing.anticipationThresholdMs else {
            trial.prematureCount += 1
            return .premature
        }
        if timestampMs - onset > timing.responseWindowMs {
            trial.extraCount += 1
            return .late
        }
        if trial.scoredResponseMs != nil {
            trial.extraCount += 1
            return .extra
        }
        trial.scoredResponseMs = timestampMs
        return .accepted(reactionTimeMs: timestampMs - onset)
    }

    /// Closes the active trial and scores it. Missing response at window end = omission / correct rejection.
    /// `ms` is the logical close time; it is never written into any display timestamp.
    @discardableResult
    public mutating func closeActiveTrial(atMs ms: Double) -> TrialRecord? {
        guard let trial = activeTrial else { return nil }
        activeTrial = nil

        let responded = trial.scoredResponseMs != nil
        let outcome: TrialOutcome
        if trial.invalidated || trial.onset == nil {
            outcome = .invalid
        } else if trial.scheduled.targetClass == .target {
            outcome = responded ? .hit : .omission
        } else {
            outcome = responded ? .commission : .correctRejection
        }

        let record = TrialRecord(
            sessionId: sessionId, userId: userId, drillId: drill.id, drillVersion: drill.version,
            trialIndex: trial.scheduled.index, block: trial.scheduled.block, difficultyLevel: difficulty.level,
            isPractice: trial.scheduled.isPractice,
            stimulusId: trial.scheduled.stimulusId, stimulusType: trial.scheduled.stimulus,
            targetClass: trial.scheduled.targetClass,
            trialStartMs: trial.trialStartMs, plannedStimulusOnsetMs: trial.plannedOnsetMs,
            onsetPresentation: trial.onset, offsetPresentation: trial.offset,
            rawResponseTimestampsMs: trial.responses, responseTimestampMs: outcome == .invalid ? nil : trial.scoredResponseMs,
            prematureResponseCount: trial.prematureCount, extraResponseCount: trial.extraCount,
            responsesBeforeTrialStartCount: trial.beforeStartCount,
            outcome: outcome,
            invalidReason: outcome == .invalid ? (trial.invalidReason ?? .stimulusNotPresented) : nil
        )
        var annotated = record
        annotated.condition = trial.scheduled.condition
        annotated.stimulusSymbol = trial.scheduled.symbol
        if let planned = trial.scheduled.distractor {
            annotated.distractor = DistractorMetadata(
                modality: planned.modality, type: planned.type, plannedOnsetMs: trial.plannedOnsetMs + planned.onsetOffsetMs,
                durationMs: planned.durationMs, position: planned.position, plannedOffsetFromStimulusMs: planned.onsetOffsetMs)
            annotated.distractor?.presentation = trial.distractorOnset
            annotated.distractor?.offsetPresentation = trial.distractorOffset
        }
        completed.append(annotated)
        return annotated
    }

    /// Adds the measured presentation of the active trial's distractor (visual distractors are drawn by the UI).
    public mutating func distractorPresented(_ presentation: PresentationTiming) {
        guard activeTrial != nil, activeTrial?.distractorOnset == nil else { return }
        activeTrial?.distractorOnset = presentation
    }

    public mutating func distractorHidden(_ presentation: PresentationTiming) {
        guard activeTrial?.distractorOnset != nil, activeTrial?.distractorOffset == nil else { return }
        activeTrial?.distractorOffset = presentation
    }

    // MARK: Interruptions

    /// App backgrounded, system alert, user pause: the active trial becomes invalid and is closed;
    /// no new trial starts until `resume`. Session-level bookkeeping lives in `SessionLifecycle`.
    @discardableResult
    public mutating func pause(atMs ms: Double, reason: TrialInvalidReason = .interrupted) -> TrialRecord? {
        guard !isPaused else { return nil }
        isPaused = true
        guard activeTrial != nil else { return nil }
        activeTrial?.invalidated = true
        activeTrial?.invalidReason = reason
        return closeActiveTrial(atMs: ms)
    }

    public mutating func resume() {
        isPaused = false
    }

    /// Block the machine is waiting before (nil if not held).
    public var heldBeforeBlock: Int? {
        isHeldAtBlockBoundary && nextIndex < schedule.count ? schedule[nextIndex].block : nil
    }

    /// Trial index the machine is waiting before (nil if not held).
    public var heldBeforeTrialIndex: Int? {
        isHeldAtBlockBoundary && nextIndex < schedule.count ? nextIndex : nil
    }

    /// Allows the next block (or held trial) to start.
    public mutating func releaseHold() {
        guard let block = heldBeforeBlock else { return }
        releasedBlocks.insert(block)
        releasedTrialIndices.insert(nextIndex)
        isHeldAtBlockBoundary = false
    }

    /// Scored (non-practice) trials completed so far, and in total.
    public var scoredProgress: (completed: Int, total: Int) {
        (completed.filter { !$0.isPractice }.count, schedule.filter { !$0.isPractice }.count)
    }
}
