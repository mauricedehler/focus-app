import Foundation

// BREATH-003 Breath & Focus – session core (B3.2). Pure, clock-free logic: the UI controller (B3.3) only supplies
// session-ms timestamps from the one monotonic `SessionClock` (`CACurrentMediaTime`), persists the record and plays the
// end signals the run returns. Active time, end and everything stored derive from one `PausableTimeline` – no timer, no
// second clock, so the display rate can never shift the end.
//
// State machine (`BreathFocusRun.State`):
//
//     idle ─start─▶ preparing ─(preparation over)─▶ running ─(training time reached)─▶ completed
//                     │  ▲                            │  ▲
//                     ▼  │ resume (user only)         ▼  │ resume (user only)
//                   paused ◀───── pause / app left foreground
//     preparing / running / paused ─cancel─▶ cancelled
//
// Background (E5): leaving the foreground pauses (`appBackgrounded`); background time is never active training time and
// the run never resumes on its own. After a process end the existing `SessionRecoveryPolicy` ends the saved session as
// aborted (`appTerminated`) with the active time of the last autosave – there is no resume after a restart.

// MARK: End signal

/// What the session asks the UI to play once at the regular end. Stored as requested, not as perceived: whether a gong is
/// heard (silent switch, volume) or a haptic is felt (device, system haptics setting) is outside the app's control.
public enum BreathFocusEndSignal: String, Codable, Sendable, CaseIterable {
    case completionGong
    case completionHaptic
}

// MARK: Engine

public enum BreathFocusEngineEvent: Equatable, Sendable {
    /// Preparation: whole seconds left (10 … 1), once per second.
    case preparationCountdown(Int)
    case trainingStarted
    /// A further full minute of training time has passed (autosave point; no cue for the user).
    case minuteCompleted(Int)
    case finished
    /// Exactly once per completed session, for each enabled signal.
    case endSignal(BreathFocusEndSignal)
}

public struct BreathFocusFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case idle, preparing, running, paused, completed, cancelled }
    public var stage: Stage
    /// Preparation (also while paused in it): whole seconds left. nil otherwise.
    public var preparationSecondsLeft: Int?
    /// Training (also while paused in it): whole seconds left, rounded up. 0 when completed.
    public var remainingSeconds: Int?
    /// Active training time (excludes preparation and pauses), clamped to the planned time.
    public var trainingMs: Double
}

/// Clock-free time frame: preparation, training time, end. Everything derives from one active time (`PausableTimeline`);
/// a pause stops it, so the training time is never shortened. No phases, no cycles, no cue during the training (E3).
public struct BreathFocusEngine: Sendable {
    public let configuration: BreathFocusConfiguration
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isCancelled = false
    public private(set) var trainingStarted = false
    public private(set) var endSignals: [BreathFocusEndSignal] = []
    private var lastCountdown: Int?
    private var completedMinutes = 0

    public init(configuration: BreathFocusConfiguration) { self.configuration = configuration }

    public var hasStarted: Bool { timeline.startedAtMs != nil }
    public var isPaused: Bool { timeline.isPaused }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if hasStarted && !isFinished && !isCancelled { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { if !isFinished && !isCancelled { timeline.resume(atMs: ms) } }
    public mutating func cancel(atMs ms: Double) {
        guard hasStarted, !isFinished, !isCancelled else { return }
        timeline.pause(atMs: ms)
        isCancelled = true
    }

    /// Active training time at `ms`: never negative, never longer than planned, frozen while paused.
    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(configuration.trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - configuration.preparationMs))
    }

    /// Advances to `ms`. Idempotent at the end: `.finished` and each end signal are emitted at most once, however often
    /// and however late `tick` is called afterwards.
    public mutating func tick(atMs ms: Double) -> [BreathFocusEngineEvent] {
        guard hasStarted, !isFinished, !isCancelled, !timeline.isPaused else { return [] }
        let active = timeline.activeMs(atMs: ms)
        if active < configuration.preparationMs {
            let n = Int(((configuration.preparationMs - active) / 1000).rounded(.up))
            guard n != lastCountdown else { return [] }
            lastCountdown = n
            return [.preparationCountdown(n)]
        }
        var events: [BreathFocusEngineEvent] = []
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        let training = trainingActiveMs(atMs: ms)
        let minutes = Int(training / 60_000)
        if minutes > completedMinutes, training < configuration.trainingDurationMs {
            completedMinutes = minutes
            events.append(.minuteCompleted(minutes))
        }
        if active - configuration.preparationMs >= configuration.trainingDurationMs {
            isFinished = true
            events.append(.finished)
            for signal in enabledSignals where !endSignals.contains(signal) {
                endSignals.append(signal)
                events.append(.endSignal(signal))
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> BreathFocusFrame {
        let t = trainingActiveMs(atMs: ms)
        if isCancelled { return BreathFocusFrame(stage: .cancelled, trainingMs: t) }
        if isFinished { return BreathFocusFrame(stage: .completed, remainingSeconds: 0, trainingMs: t) }
        guard hasStarted else { return BreathFocusFrame(stage: .idle, trainingMs: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < configuration.preparationMs {
            return BreathFocusFrame(stage: paused ? .paused : .preparing,
                                    preparationSecondsLeft: Int(((configuration.preparationMs - active) / 1000).rounded(.up)),
                                    trainingMs: 0)
        }
        return BreathFocusFrame(stage: paused ? .paused : .running,
                                remainingSeconds: Int(((configuration.trainingDurationMs - t) / 1000).rounded(.up)), trainingMs: t)
    }

    private var enabledSignals: [BreathFocusEndSignal] {
        (configuration.completionSound ? [.completionGong] : []) + (configuration.completionHaptic ? [.completionHaptic] : [])
    }
}

// MARK: Reflection (E4)

/// Optional subjective reflection after a session: two separate questions, both optional. Stored as answered – never
/// combined, never turned into a value, a trend in percent or a statement about attention performance.
public struct BreathFocusReflection: Codable, Sendable, Hashable {
    /// „Wie leicht fiel es dir, deine Aufmerksamkeit zurückzuführen?“
    public enum ReturnEase: String, Codable, Sendable, CaseIterable { case easy, medium, hard }
    /// „Wie hast du dich während der Übung gefühlt?“
    public enum Feeling: String, Codable, Sendable, CaseIterable { case pleasant, neutral, unpleasant }

    public var returnEase: ReturnEase?
    public var feeling: Feeling?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(returnEase: ReturnEase?, feeling: Feeling?, recordedAt: Date) {
        self.returnEase = returnEase
        self.feeling = feeling
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    /// Nothing answered: not stored.
    public var isEmpty: Bool { returnEase == nil && feeling == nil }
    /// „Unangenehm“ shows the safety notice (stop, open the eyes, breathe normally; seek advice if it recurs).
    public var showsSafetyNotice: Bool { feeling == .unpleasant }
}

// MARK: Record

/// Everything a Breath & Focus session stores (in `SessionRecord.breathFocus`): configuration, time frame, pauses,
/// requested end signals and the optional reflection. No phases, no cycles, no focus value, no score.
public struct BreathFocusRecord: Codable, Sendable, Hashable {
    public var exercise: BreathFocusExercise
    public var configuration: BreathFocusConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    /// Active training time: without preparation and pauses, never longer than planned.
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Requested once at the regular end (gong and / or haptic as configured); empty for a cancelled session.
    public var endSignals: [BreathFocusEndSignal]
    /// Set by the UI when the audio session was interrupted or unavailable (the gong may not have played).
    public var audioUnavailable: Bool
    public var reflection: BreathFocusReflection?

    public init(configuration: BreathFocusConfiguration) {
        exercise = configuration.exercise
        self.configuration = configuration
        protocolVersion = configuration.protocolVersion
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        endSignals = []
        audioUnavailable = false
    }

    public var pauseDurationMs: Double { pauses.compactMap(\.durationMs).reduce(0, +) }
    public var backgroundPauseCount: Int { pauses.filter { $0.reason == .appBackgrounded }.count }

    /// Comparable only with the same exercise, drill version, protocol version and duration.
    public var comparabilityKey: String {
        "\(exercise.drillId)|v\(exercise.drillVersion)|p\(protocolVersion)|\(configuration.durationMinutes)min"
    }
}

// MARK: Run

/// One session as pure logic: engine + `SessionRecord` (lifecycle, `breathFocus`). Every transition checks the state, so
/// repeated taps, late frames or a second end are harmless.
public struct BreathFocusRun: Sendable {
    public enum State: Equatable, Sendable {
        case idle
        case preparing
        case running
        case paused(InterruptionReason)
        case completed
        case cancelled
    }

    public private(set) var engine: BreathFocusEngine
    public private(set) var session: SessionRecord
    public private(set) var state: State = .idle

    public init(configuration: BreathFocusConfiguration, userId: UUID, appVersion: String, device: DeviceContext,
                createdAt: Date, environment: RuntimeEnvironment? = nil) {
        engine = BreathFocusEngine(configuration: configuration)
        var s = SessionRecord(userId: userId, kind: .training,
                              drill: DrillReference(drillId: configuration.exercise.drillId,
                                                    drillVersion: configuration.exercise.drillVersion,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: createdAt, appVersion: appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = environment
        s.breathFocus = BreathFocusRecord(configuration: configuration)
        session = s
    }

    public var configuration: BreathFocusConfiguration { engine.configuration }
    public var record: BreathFocusRecord? { session.breathFocus }
    public var isPaused: Bool { if case .paused = state { true } else { false } }
    public var isActive: Bool { state == .preparing || state == .running }
    public var isEnded: Bool { state == .completed || state == .cancelled }
    /// Display auto-lock: prevented only while the session is active (preparing or running) – never while paused or
    /// after the end. The UI restores the previous system value whenever this turns false.
    public var keepsScreenAwake: Bool { isActive }

    public func frame(atMs ms: Double) -> BreathFocusFrame { engine.frame(atMs: ms) }

    // MARK: Flow

    /// Starts the preparation at session time 0 (the origin of the session clock). A second call does nothing.
    public mutating func start(at date: Date) throws {
        guard state == .idle else { return }
        try session.lifecycle.run(at: date, sessionTimeMs: 0)
        engine.start(atMs: 0)
        state = .preparing
    }

    /// Advances to `ms` (session time of the display frame). Records the training start, keeps the active time current
    /// once per minute (returned as `.minuteCompleted` – the UI autosaves then) and the regular end. Returns the engine
    /// events; the end signals come exactly once.
    public mutating func advance(toMs ms: Double, at date: Date) -> [BreathFocusEngineEvent] {
        guard isActive else { return [] }
        let events = engine.tick(atMs: ms)
        for event in events {
            switch event {
            case .trainingStarted:
                update { $0.trainingStartedAtSessionMs = ms }
                state = .running
            case .minuteCompleted:
                captureTotals(atMs: ms, endsTraining: false)
            case .finished:
                captureTotals(atMs: ms)
                try? session.lifecycle.complete(at: date, sessionTimeMs: ms)
                state = .completed
            case .preparationCountdown, .endSignal:
                break
            }
        }
        return events
    }

    /// Pause by the user or an interruption. Active time is frozen exactly here.
    public mutating func pause(atMs ms: Double, reason: InterruptionReason, at date: Date) {
        guard isActive else { return }
        engine.pause(atMs: ms)
        let pause = ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: ms), startedAtSessionMs: ms, durationMs: nil)
        update { $0.pauses.append(pause) }
        captureTotals(atMs: ms, endsTraining: false)
        try? session.lifecycle.interrupt(at: date, sessionTimeMs: ms, reason: reason)
        state = .paused(reason)
    }

    /// E5: the app left the foreground (lock, app switch). Pauses a preparing or running session; background time is
    /// never active training time. Never resumes on its own – only `resume` (a deliberate user action) continues.
    public mutating func appLeftForeground(atMs ms: Double, at date: Date) {
        pause(atMs: ms, reason: .appBackgrounded, at: date)
    }

    /// Continues exactly where it stopped (preparation or training).
    public mutating func resume(atMs ms: Double, at date: Date) {
        guard isPaused else { return }
        engine.resume(atMs: ms)
        closeOpenPause(atMs: ms)
        try? session.lifecycle.run(at: date, sessionTimeMs: ms)
        state = engine.trainingStarted ? .running : .preparing
    }

    /// Ends early: stored as aborted (`userCancelled`) with the active time actually trained – never completed, no end
    /// signal.
    public mutating func cancel(atMs ms: Double, at date: Date) {
        guard isActive || isPaused else { return }
        engine.cancel(atMs: ms)
        closeOpenPause(atMs: ms)
        captureTotals(atMs: ms)
        try? session.lifecycle.abort(at: date, sessionTimeMs: ms, reason: .userCancelled)
        state = .cancelled
    }

    /// Optional reflection after the end (completed or cancelled). An empty reflection removes a previous one.
    public mutating func setReflection(_ reflection: BreathFocusReflection) {
        guard isEnded else { return }
        update { $0.reflection = reflection.isEmpty ? nil : reflection }
    }

    /// Set by the UI when the audio session reports an interruption (the gong may not have played).
    public mutating func markAudioUnavailable() { update { $0.audioUnavailable = true } }

    public mutating func captureEnvironmentEnd() { session.environment?.captureEnd() }

    // MARK: Private

    private mutating func update(_ change: (inout BreathFocusRecord) -> Void) {
        guard var r = session.breathFocus else { return }
        change(&r)
        session.breathFocus = r
    }

    private mutating func captureTotals(atMs ms: Double, endsTraining: Bool = true) {
        let active = engine.trainingActiveMs(atMs: ms)
        let signals = engine.endSignals
        update { r in
            r.activeTrainingMs = active
            r.endSignals = signals
            if endsTraining, r.trainingStartedAtSessionMs != nil { r.trainingEndedAtSessionMs = ms }
        }
    }

    private mutating func closeOpenPause(atMs ms: Double) {
        update { r in
            guard let last = r.pauses.indices.last, r.pauses[last].durationMs == nil else { return }
            r.pauses[last].durationMs = ms - r.pauses[last].startedAtSessionMs
        }
    }
}

// MARK: History (per exercise)

public enum BreathFocusHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let exercise: BreathFocusExercise
        public let completed: Bool
        /// Ended after an app restart (recovery) rather than by the user.
        public let recovered: Bool
        public let durationMinutes: Int
        public let activeSeconds: Double
        public let reflection: BreathFocusReflection?
        public let comparabilityKey: String
    }

    /// Ended sessions of one exercise, newest first. Sessions of other drills are never included.
    public static func entries(_ sessions: [SessionRecord], exercise: BreathFocusExercise) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == exercise.drillId, let r = s.breathFocus, r.exercise == exercise, s.phase.isTerminal else { return nil }
            return Entry(id: s.id, date: s.createdAt, exercise: exercise, completed: s.phase == .completed,
                         recovered: s.recovery != nil, durationMinutes: r.configuration.durationMinutes,
                         activeSeconds: r.activeTrainingMs / 1000, reflection: r.reflection, comparabilityKey: r.comparabilityKey)
        }
        .sorted { $0.date > $1.date }
    }
}
