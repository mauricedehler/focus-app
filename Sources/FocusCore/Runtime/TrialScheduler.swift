import Foundation

/// SplitMix64 — tiny and fully reproducible across platforms for a given seed.
/// (Swift's default generator is not seedable, so sessions could not be replayed.)
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// One planned trial, before any timing is known.
public struct ScheduledTrial: Codable, Sendable, Hashable {
    public let index: Int
    /// 0 = practice, 1... = scored blocks.
    public let block: Int
    public let isPractice: Bool
    public let stimulus: StimulusKind
    public let targetClass: TargetClass
    /// Jittered delay from trial start to planned stimulus onset (prevents rhythmic anticipation).
    public let foreperiodMs: Double

    public var stimulusId: String { "\(index)-\(stimulus.rawValue)" }
}

/// Builds the complete, reproducible trial sequence for one difficulty level.
public enum TrialScheduler {
    /// Practice trials (block 0) come first, then `blockCount` scored blocks.
    /// Every block contains exactly `round(n × targetProbability)` targets in shuffled order;
    /// foreperiods are drawn uniformly (whole ms) from the configured range.
    public static func schedule(_ config: DifficultyConfiguration, seed: UInt64) -> [ScheduledTrial] {
        var rng = SeededGenerator(seed: seed)
        var trials: [ScheduledTrial] = []
        trials.reserveCapacity(config.structure.totalTrials)

        func appendBlock(_ block: Int, count: Int, practice: Bool) {
            guard count > 0 else { return }
            let targets = Int((Double(count) * config.stimulusSet.targetProbability).rounded())
            var classes = Array(repeating: TargetClass.target, count: targets)
                + Array(repeating: TargetClass.nonTarget, count: count - targets)
            classes.shuffle(using: &rng)

            for targetClass in classes {
                let timing = config.timing
                let foreperiod = timing.minForeperiodMs < timing.maxForeperiodMs
                    ? Double.random(in: timing.minForeperiodMs...timing.maxForeperiodMs, using: &rng).rounded()
                    : timing.minForeperiodMs
                let stimulus = targetClass == .target
                    ? config.stimulusSet.targetStimulus
                    : (config.stimulusSet.nonTargetStimulus ?? config.stimulusSet.targetStimulus)
                trials.append(ScheduledTrial(
                    index: trials.count, block: block, isPractice: practice,
                    stimulus: stimulus, targetClass: targetClass, foreperiodMs: foreperiod
                ))
            }
        }

        appendBlock(0, count: config.structure.practiceTrials, practice: true)
        for block in stride(from: 1, through: config.structure.blockCount, by: 1) {
            appendBlock(block, count: config.structure.trialsPerBlock, practice: false)
        }
        return trials
    }
}
