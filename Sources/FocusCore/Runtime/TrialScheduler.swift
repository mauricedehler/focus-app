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
    /// Task condition (nil for drills without conditions).
    public var condition: TrialCondition? = nil
    /// Symbol shown for symbol stimuli (e.g. "7"); nil for shapes.
    public var symbol: String? = nil
    /// Planned visual distractor of this trial, if any.
    public var distractor: PlannedDistractor? = nil

    public var stimulusId: String { "\(index)-\(stimulus.rawValue)" + (symbol.map { "-\($0)" } ?? "") }
}

/// A distractor planned relative to the trial's planned stimulus onset.
public struct PlannedDistractor: Codable, Sendable, Hashable {
    public var modality: SensoryModality
    public var type: String
    public var onsetOffsetMs: Double
    public var durationMs: Double
    public var position: String?

    public init(modality: SensoryModality, type: String, onsetOffsetMs: Double, durationMs: Double, position: String?) {
        self.modality = modality
        self.type = type
        self.onsetOffsetMs = onsetOffsetMs
        self.durationMs = durationMs
        self.position = position
    }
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
        annotate(&trials, config: config, seed: seed)
        return trials
    }

    /// Conditions, symbols and distractors use their own RNG streams, so drills without them get exactly the
    /// same sequence as before for a given seed.
    private static func annotate(_ trials: inout [ScheduledTrial], config: DifficultyConfiguration, seed: UInt64) {
        let usesConditions = config.blockConditions != nil
        let hasSymbols = config.stimulusSet.targetSymbols != nil || config.stimulusSet.nonTargetSymbols != nil
        guard usesConditions || hasSymbols || config.distractors != nil else { return }

        var symbolRNG = SeededGenerator(seed: seed ^ 0x7379_6D62_6F6C)
        for i in trials.indices {
            let t = trials[i]
            if usesConditions {
                trials[i].condition = t.isPractice ? .practice : condition(ofBlock: t.block, config)
            }
            let pool = t.targetClass == .target ? config.stimulusSet.targetSymbols : config.stimulusSet.nonTargetSymbols
            if let pool, !pool.isEmpty { trials[i].symbol = pool[Int.random(in: 0..<pool.count, using: &symbolRNG)] }
        }

        guard let d = config.distractors, d.probability > 0 else { return }
        var distractorRNG = SeededGenerator(seed: seed ^ 0x6469_7374_7261)
        let blocks = Set(trials.filter { !$0.isPractice && condition(ofBlock: $0.block, config) == .distractor }.map(\.block))
        for block in blocks.sorted() {
            var indices = trials.indices.filter { trials[$0].block == block }
            indices.shuffle(using: &distractorRNG)
            let count = Int((Double(indices.count) * d.probability).rounded())
            for i in indices.prefix(count).sorted() {
                let position = d.positions.flatMap { $0.isEmpty ? nil : $0[Int.random(in: 0..<$0.count, using: &distractorRNG)] }
                trials[i].distractor = PlannedDistractor(
                    modality: d.modality, type: d.type, onsetOffsetMs: d.onsetOffsetMs ?? 0,
                    durationMs: d.durationMs ?? 0, position: position)
            }
        }
    }

    /// Condition of a scored block; `.clean` when the configuration does not list one.
    public static func condition(ofBlock block: Int, _ config: DifficultyConfiguration) -> TrialCondition {
        guard block >= 1, let conditions = config.blockConditions, block - 1 < conditions.count else { return .clean }
        return conditions[block - 1]
    }
}
