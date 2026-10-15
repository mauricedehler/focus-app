import Foundation

public enum TargetClass: String, Codable, Sendable {
    case target
    case nonTarget
}

/// Scoring of one trial under the task rule. Threshold-dependent labels (e.g. "lapse")
/// are NOT stored here; they are derived in `MetricCalculator` from the raw times.
public enum TrialOutcome: String, Codable, Sendable, CaseIterable {
    case hit
    case omission
    case commission
    case correctRejection
    /// Disturbed trial (e.g. app backgrounded, stimulus never shown). Kept, but excluded from metrics.
    case invalid
}

/// Why a trial is `.invalid`. Invalid trials stay in the raw data and are excluded from metrics.
public enum TrialInvalidReason: String, Codable, Sendable, CaseIterable {
    /// App backgrounded / system interruption while the trial was active.
    case interrupted
    /// The user cancelled the session while the trial was active.
    case sessionCancelled
    /// Trial closed without the stimulus ever being presented.
    case stimulusNotPresented
}

/// Structured distractor info for a single trial.
public struct DistractorMetadata: Codable, Sendable, Hashable {
    public var modality: SensoryModality
    public var type: String
    /// PLANNED onset, ms since session start (same clock as stimulus onsets).
    public var plannedOnsetMs: Double?
    /// Measured callback / system-predicted / estimated timing of a visual distractor (nil if not visual or not shown).
    public var presentation: PresentationTiming?
    public var durationMs: Double?
    /// Screen position of a visual distractor (e.g. "top"); nil if not applicable.
    public var position: String?
    /// PLANNED distractor onset minus PLANNED stimulus onset (negative = before the stimulus).
    public var plannedOffsetFromStimulusMs: Double?
    /// Measured timing of the frame that removed the distractor (nil if not shown or still visible at close).
    public var offsetPresentation: PresentationTiming?

    public init(modality: SensoryModality, type: String, plannedOnsetMs: Double? = nil, presentation: PresentationTiming? = nil,
                durationMs: Double? = nil, position: String? = nil, plannedOffsetFromStimulusMs: Double? = nil) {
        self.modality = modality
        self.type = type
        self.plannedOnsetMs = plannedOnsetMs
        self.presentation = presentation
        self.durationMs = durationMs
        self.position = position
        self.plannedOffsetFromStimulusMs = plannedOffsetFromStimulusMs
    }

    /// ESTIMATED distractor onset.
    public var estimatedOnsetMs: Double? { presentation?.estimatedDisplayMs }
}

public enum ThoughtProbeAnswer: String, Codable, Sendable, CaseIterable {
    case onTask
    case taskRelatedThoughts
    case mindWandering
    case externalDistraction
    case mindBlank
}

/// One stimulus presentation — the raw unit of all analysis.
///
/// Planned, measured, system-predicted and estimated times are kept in separate fields; the
/// field name always says which one it is. Every time value is **milliseconds since session start** on the session's monotonic clock
/// (`SessionRecord.timingClock`). Device model, input method and readiness are stored once per
/// session and joined on export (normalized, not repeated per trial).
public struct TrialRecord: Codable, Sendable, Hashable {
    // Identity
    public let sessionId: UUID
    public let userId: UUID
    public let drillId: String
    public let drillVersion: Int
    public let trialIndex: Int
    public let block: Int
    public let difficultyLevel: Int
    /// Familiarization trial: stored like any other, excluded from all metrics.
    public let isPractice: Bool

    // Stimulus
    /// Unique within the session, e.g. "\(trialIndex)-circle".
    public let stimulusId: String
    public let stimulusType: StimulusKind
    /// Symbol shown for symbol stimuli (e.g. "3"); nil for shapes. Optional; added after v3.
    public var stimulusSymbol: String?
    public let targetClass: TargetClass
    /// Planned distractor plus the measured presentation (filled in by the runtime when it was shown).
    public var distractor: DistractorMetadata?
    /// Task condition (practice / clean / distractor); nil for drills without conditions. Optional; added after v3.
    public var condition: TrialCondition?

    // Timing — PLANNED
    public let trialStartMs: Double
    /// Jittered interval from trial start to planned onset (the configurable inter-stimulus interval part).
    public let plannedForeperiodMs: Double
    public let plannedStimulusOnsetMs: Double

    // Timing — MEASURED callback + SYSTEM-PREDICTED frame time + ESTIMATE (see PresentationTiming)
    /// Show: nil if the stimulus was never presented.
    public let onsetPresentation: PresentationTiming?
    /// Hide: nil if no hide was reported (e.g. trial invalidated while visible).
    public let offsetPresentation: PresentationTiming?
    /// ESTIMATED display time of the stimulus frame (= onsetPresentation.estimatedDisplayMs).
    /// Not a measured pixel onset.
    public let estimatedStimulusOnsetMs: Double?
    /// ESTIMATED display time of the frame that removed the stimulus.
    public let estimatedStimulusOffsetMs: Double?

    // Responses — MEASURED (UITouch.timestamp, hardware event time)
    /// Every raw response timestamp in this trial, including premature and extra ones.
    public let rawResponseTimestampsMs: [Double]
    /// The response that was scored (first one inside the valid window).
    public let responseTimestampMs: Double?
    /// responseTimestampMs − estimatedStimulusOnsetMs: measured response minus *estimated* onset.
    public let reactionTimeMs: Double?
    public let prematureResponseCount: Int
    public let extraResponseCount: Int
    /// Responses whose timestamp lies before `trialStartMs` (input delivered after the previous trial closed).
    public let responsesBeforeTrialStartCount: Int

    // Scoring (derived from `outcome`, stored explicitly for exports)
    public let outcome: TrialOutcome
    /// Set exactly when `outcome == .invalid`.
    public let invalidReason: TrialInvalidReason?
    public let correct: Bool
    public let omission: Bool
    public let commission: Bool

    // Optional self-report
    public var thoughtProbe: ThoughtProbeAnswer?
    public var selfCaughtLapse: Bool?

    public init(
        sessionId: UUID, userId: UUID, drillId: String, drillVersion: Int,
        trialIndex: Int, block: Int, difficultyLevel: Int, isPractice: Bool = false,
        stimulusId: String, stimulusType: StimulusKind, targetClass: TargetClass, distractor: DistractorMetadata? = nil,
        trialStartMs: Double, plannedStimulusOnsetMs: Double,
        onsetPresentation: PresentationTiming?, offsetPresentation: PresentationTiming? = nil,
        rawResponseTimestampsMs: [Double], responseTimestampMs: Double?,
        prematureResponseCount: Int = 0, extraResponseCount: Int = 0, responsesBeforeTrialStartCount: Int = 0,
        outcome: TrialOutcome, invalidReason: TrialInvalidReason? = nil,
        thoughtProbe: ThoughtProbeAnswer? = nil, selfCaughtLapse: Bool? = nil
    ) {
        self.sessionId = sessionId
        self.userId = userId
        self.drillId = drillId
        self.drillVersion = drillVersion
        self.trialIndex = trialIndex
        self.block = block
        self.difficultyLevel = difficultyLevel
        self.isPractice = isPractice
        self.stimulusId = stimulusId
        self.stimulusType = stimulusType
        self.targetClass = targetClass
        self.distractor = distractor
        self.trialStartMs = trialStartMs
        self.plannedStimulusOnsetMs = plannedStimulusOnsetMs
        self.plannedForeperiodMs = plannedStimulusOnsetMs - trialStartMs
        self.onsetPresentation = onsetPresentation
        self.offsetPresentation = offsetPresentation
        self.estimatedStimulusOnsetMs = onsetPresentation?.estimatedDisplayMs
        self.estimatedStimulusOffsetMs = offsetPresentation?.estimatedDisplayMs
        self.rawResponseTimestampsMs = rawResponseTimestampsMs
        self.responseTimestampMs = responseTimestampMs
        if let response = responseTimestampMs, let onset = onsetPresentation?.estimatedDisplayMs {
            self.reactionTimeMs = response - onset
        } else {
            self.reactionTimeMs = nil
        }
        self.prematureResponseCount = prematureResponseCount
        self.extraResponseCount = extraResponseCount
        self.responsesBeforeTrialStartCount = responsesBeforeTrialStartCount
        self.outcome = outcome
        self.invalidReason = outcome == .invalid ? (invalidReason ?? .stimulusNotPresented) : nil
        self.correct = outcome == .hit || outcome == .correctRejection
        self.omission = outcome == .omission
        self.commission = outcome == .commission
        self.thoughtProbe = thoughtProbe
        self.selfCaughtLapse = selfCaughtLapse
    }

    public var isValid: Bool { outcome != .invalid }
    public var distractorPresent: Bool { distractor != nil }
    /// ESTIMATED − PLANNED onset; nil when the stimulus was never shown.
    public var estimatedOnsetErrorMs: Double? { estimatedStimulusOnsetMs.map { $0 - plannedStimulusOnsetMs } }
    /// Whether the presenting callback started after its own targetTimestamp (nil if never shown).
    public var onsetCallbackAfterTarget: Bool? { onsetPresentation?.callbackAfterTarget }
    /// Position of the trial on the session timeline (estimated onset if known, else planned).
    public var timeSinceSessionStartMs: Double { estimatedStimulusOnsetMs ?? plannedStimulusOnsetMs }
}
