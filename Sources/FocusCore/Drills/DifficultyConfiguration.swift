import Foundation

/// One difficulty level of a trial-based drill. Each field group maps to progression variables,
/// so a level change can be checked to alter exactly one variable (see `ProgressionRules`).
/// All times in milliseconds.
public struct DifficultyConfiguration: Codable, Sendable, Hashable {
    public var level: Int
    public var structure: TrialStructure
    public var timing: TrialTiming
    public var stimulusSet: StimulusSet
    public var distractors: DistractorConfiguration?

    /// Rough expected length of the scored part: trials × (mean foreperiod + assumed response time when the
    /// response ends the trial, otherwise the full response window). For UI dosage texts only.
    public func estimatedMainDurationSeconds(assumedResponseMs: Double = 250) -> Double {
        let meanForeperiod = (timing.minForeperiodMs + timing.maxForeperiodMs) / 2
        let afterOnset = timing.responseEndsTrial ? assumedResponseMs : timing.responseWindowMs
        return Double(structure.scoredTrials) * (meanForeperiod + afterOnset) / 1000
    }

    public init(level: Int, structure: TrialStructure, timing: TrialTiming, stimulusSet: StimulusSet, distractors: DistractorConfiguration? = nil) {
        self.level = level
        self.structure = structure
        self.timing = timing
        self.stimulusSet = stimulusSet
        self.distractors = distractors
    }
}

public struct TrialStructure: Codable, Sendable, Hashable {
    /// Familiarization trials before block 1 (block index 0). Stored, never scored.
    public var practiceTrials: Int
    public var blockCount: Int
    public var trialsPerBlock: Int

    public init(practiceTrials: Int, blockCount: Int, trialsPerBlock: Int) {
        self.practiceTrials = practiceTrials
        self.blockCount = blockCount
        self.trialsPerBlock = trialsPerBlock
    }

    /// Scored trials only.
    public var scoredTrials: Int { blockCount * trialsPerBlock }
    public var totalTrials: Int { practiceTrials + scoredTrials }
}

public struct TrialTiming: Codable, Sendable, Hashable {
    /// Delay from trial start to planned stimulus onset, drawn per trial within these bounds.
    public var minForeperiodMs: Double
    public var maxForeperiodMs: Double
    /// Stimulus visibility; nil = visible until response or end of response window.
    public var stimulusDurationMs: Double?
    /// Responses later than this after onset do not count as the trial's response.
    public var responseWindowMs: Double
    /// Responses faster than this after onset count as premature.
    public var anticipationThresholdMs: Double
    /// Whether the first valid response ends the trial (simple reaction) or pacing is fixed.
    public var responseEndsTrial: Bool

    public init(minForeperiodMs: Double, maxForeperiodMs: Double, stimulusDurationMs: Double?, responseWindowMs: Double, anticipationThresholdMs: Double, responseEndsTrial: Bool) {
        self.minForeperiodMs = minForeperiodMs
        self.maxForeperiodMs = maxForeperiodMs
        self.stimulusDurationMs = stimulusDurationMs
        self.responseWindowMs = responseWindowMs
        self.anticipationThresholdMs = anticipationThresholdMs
        self.responseEndsTrial = responseEndsTrial
    }
}

public struct StimulusSet: Codable, Sendable, Hashable {
    public var targetStimulus: StimulusKind
    /// nil for tasks where every stimulus is a target.
    public var nonTargetStimulus: StimulusKind?
    /// Share of targets per block, 0...1.
    public var targetProbability: Double
    /// Shape size in points (provisional prototype value). nil = the canvas default.
    public var sizePoints: Double?

    public init(targetStimulus: StimulusKind, nonTargetStimulus: StimulusKind?, targetProbability: Double, sizePoints: Double? = nil) {
        self.targetStimulus = targetStimulus
        self.nonTargetStimulus = nonTargetStimulus
        self.targetProbability = targetProbability
        self.sizePoints = sizePoints
    }
}

public enum StimulusKind: String, Codable, Sendable, CaseIterable {
    case dot
    case circle
    case triangle
    case square
    case digit
    case tone
    case fixationTarget
}

public struct DistractorConfiguration: Codable, Sendable, Hashable {
    public var modality: SensoryModality
    public var type: String
    /// Share of trials with a distractor, 0...1.
    public var probability: Double

    public init(modality: SensoryModality, type: String, probability: Double) {
        self.modality = modality
        self.type = type
        self.probability = probability
    }
}
