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

/// Structured distractor info for a single trial.
public struct DistractorMetadata: Codable, Sendable, Hashable {
    public var modality: SensoryModality
    public var type: String
    /// ms since session start (same clock as stimulus onsets).
    public var plannedOnsetMs: Double?
    public var actualOnsetMs: Double?
    public var durationMs: Double?

    public init(modality: SensoryModality, type: String, plannedOnsetMs: Double? = nil, actualOnsetMs: Double? = nil, durationMs: Double? = nil) {
        self.modality = modality
        self.type = type
        self.plannedOnsetMs = plannedOnsetMs
        self.actualOnsetMs = actualOnsetMs
        self.durationMs = durationMs
    }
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
/// Every time value is **milliseconds since session start** on the session's monotonic clock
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
    public let targetClass: TargetClass
    public let distractor: DistractorMetadata?

    // Timing
    public let trialStartMs: Double
    public let plannedStimulusOnsetMs: Double
    /// When the stimulus frame was actually presented; nil if it never was.
    public let actualStimulusOnsetMs: Double?
    public let actualStimulusOffsetMs: Double?

    // Responses
    /// Every raw response timestamp in this trial, including premature and extra ones.
    public let rawResponseTimestampsMs: [Double]
    /// The response that was scored (first one inside the valid window).
    public let responseTimestampMs: Double?
    /// responseTimestampMs - actualStimulusOnsetMs.
    public let reactionTimeMs: Double?
    public let prematureResponseCount: Int
    public let extraResponseCount: Int

    // Scoring (derived from `outcome`, stored explicitly for exports)
    public let outcome: TrialOutcome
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
        trialStartMs: Double, plannedStimulusOnsetMs: Double, actualStimulusOnsetMs: Double?, actualStimulusOffsetMs: Double? = nil,
        rawResponseTimestampsMs: [Double], responseTimestampMs: Double?,
        prematureResponseCount: Int = 0, extraResponseCount: Int = 0,
        outcome: TrialOutcome, thoughtProbe: ThoughtProbeAnswer? = nil, selfCaughtLapse: Bool? = nil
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
        self.actualStimulusOnsetMs = actualStimulusOnsetMs
        self.actualStimulusOffsetMs = actualStimulusOffsetMs
        self.rawResponseTimestampsMs = rawResponseTimestampsMs
        self.responseTimestampMs = responseTimestampMs
        if let response = responseTimestampMs, let onset = actualStimulusOnsetMs {
            self.reactionTimeMs = response - onset
        } else {
            self.reactionTimeMs = nil
        }
        self.prematureResponseCount = prematureResponseCount
        self.extraResponseCount = extraResponseCount
        self.outcome = outcome
        self.correct = outcome == .hit || outcome == .correctRejection
        self.omission = outcome == .omission
        self.commission = outcome == .commission
        self.thoughtProbe = thoughtProbe
        self.selfCaughtLapse = selfCaughtLapse
    }

    public var isValid: Bool { outcome != .invalid }
    public var distractorPresent: Bool { distractor != nil }
    /// actual - planned onset; nil when the stimulus was never shown.
    public var onsetErrorMs: Double? { actualStimulusOnsetMs.map { $0 - plannedStimulusOnsetMs } }
    /// Position of the trial on the session timeline (actual onset if known).
    public var timeSinceSessionStartMs: Double { actualStimulusOnsetMs ?? plannedStimulusOnsetMs }
}
