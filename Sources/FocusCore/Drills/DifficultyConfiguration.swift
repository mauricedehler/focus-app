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
    /// Condition of each scored block (index 0 = block 1). nil = every scored block is `.clean`.
    public var blockConditions: [TrialCondition]?
    /// Thought probes between trials (assessment only). nil = none.
    public var thoughtProbes: ThoughtProbeSchedule?

    /// Rough expected length of the scored part: trials × (mean foreperiod + assumed response time when the
    /// response ends the trial, otherwise the full response window). For UI dosage texts only.
    public func estimatedMainDurationSeconds(assumedResponseMs: Double = 250) -> Double {
        let meanForeperiod = (timing.minForeperiodMs + timing.maxForeperiodMs) / 2
        let afterOnset = timing.responseEndsTrial ? assumedResponseMs : timing.responseWindowMs
        return Double(structure.scoredTrials) * (meanForeperiod + afterOnset) / 1000
    }

    public init(level: Int, structure: TrialStructure, timing: TrialTiming, stimulusSet: StimulusSet,
                distractors: DistractorConfiguration? = nil, blockConditions: [TrialCondition]? = nil,
                thoughtProbes: ThoughtProbeSchedule? = nil) {
        self.level = level
        self.structure = structure
        self.timing = timing
        self.stimulusSet = stimulusSet
        self.distractors = distractors
        self.blockConditions = blockConditions
        self.thoughtProbes = thoughtProbes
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
    /// Symbol stimuli (e.g. digits): drawn uniformly per trial from these sets. nil = shapes only.
    public var targetSymbols: [String]?
    public var nonTargetSymbols: [String]?

    public init(targetStimulus: StimulusKind, nonTargetStimulus: StimulusKind?, targetProbability: Double, sizePoints: Double? = nil,
                targetSymbols: [String]? = nil, nonTargetSymbols: [String]? = nil) {
        self.targetStimulus = targetStimulus
        self.nonTargetStimulus = nonTargetStimulus
        self.targetProbability = targetProbability
        self.sizePoints = sizePoints
        self.targetSymbols = targetSymbols
        self.nonTargetSymbols = nonTargetSymbols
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
    /// Share of trials with a distractor, 0...1 (exact count per distractor block).
    public var probability: Double
    /// Planned distractor onset relative to the planned stimulus onset (negative = before). Optional.
    public var onsetOffsetMs: Double?
    public var durationMs: Double?
    /// Possible positions (drawn uniformly per distractor), e.g. "top", "right", "bottom", "left".
    public var positions: [String]?
    /// Distance of the distractor centre from the screen centre, points.
    public var distanceFromCenterPoints: Double?
    public var sizePoints: Double?

    public init(modality: SensoryModality, type: String, probability: Double, onsetOffsetMs: Double? = nil,
                durationMs: Double? = nil, positions: [String]? = nil, distanceFromCenterPoints: Double? = nil,
                sizePoints: Double? = nil) {
        self.modality = modality
        self.type = type
        self.probability = probability
        self.onsetOffsetMs = onsetOffsetMs
        self.durationMs = durationMs
        self.positions = positions
        self.distanceFromCenterPoints = distanceFromCenterPoints
        self.sizePoints = sizePoints
    }
}

/// Task condition of a trial.
public enum TrialCondition: String, Codable, Sendable, CaseIterable {
    case practice
    case clean
    case distractor
}

/// Where thought probes interrupt the trial flow: one probe in each listed scored block, at a seeded position
/// within `[minTrialInBlock, maxTrialInBlock]` (0-based within the block). A probe is not a trial.
public struct ThoughtProbeSchedule: Codable, Sendable, Hashable {
    public var blocks: [Int]
    public var minTrialInBlock: Int
    public var maxTrialInBlock: Int

    public init(blocks: [Int], minTrialInBlock: Int, maxTrialInBlock: Int) {
        self.blocks = blocks
        self.minTrialInBlock = minTrialInBlock
        self.maxTrialInBlock = maxTrialInBlock
    }

    /// Trial indices *before which* a probe is shown. Deterministic for a seed; independent of the trial RNG.
    public func trialIndices(in schedule: [ScheduledTrial], seed: UInt64) -> [Int] {
        var rng = SeededGenerator(seed: seed ^ 0x7072_6F62_6573) // separate stream: probes never change trials
        return blocks.compactMap { block -> Int? in
            let inBlock = schedule.filter { $0.block == block && !$0.isPractice }.map(\.index)
            guard !inBlock.isEmpty else { return nil }
            let low = min(max(0, minTrialInBlock), inBlock.count - 1)
            let high = min(max(low, maxTrialInBlock), inBlock.count - 1)
            return inBlock[Int.random(in: low...high, using: &rng)]
        }
        .sorted()
    }
}
