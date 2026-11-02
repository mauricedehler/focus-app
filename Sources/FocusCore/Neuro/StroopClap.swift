import Foundation

// Neurodrill 04 — Stroop-Klatschen. A Stroop-based congruency decision task with colour words (ROT, BLAU, GRÜN, GELB)
// printed in one of four ink colours. Two modes with separate data and history:
// - Display mode ("Stroop Decision"): portrait, one word at a time; the user taps MATCH (word = ink) or KONFLIKT
//   (word ≠ ink). 45 s active time, 200 ms inter-trial interval, self-paced (the next word follows the answer).
// - Real-world mode ("Stroop Go/No-Go"): the device stands in front of the user; 28 words at fixed 1 400 ms intervals,
//   one controlled clap on conflict, hands still on match. The app records only what it presented — no microphone, no
//   clap detection, no movement analysis, no error rate.
//
// Scientific limit: this is NOT the classic Stroop colour-naming test. Display reaction times are the time between the
// estimated frame display and the touch (not a measured pixel onset and not a neural processing speed). No isolated
// activation of brain areas, no general improvement of concentration, no transfer to smartphone self-control and no
// validated inhibition index are claimed.

public enum StroopClap {
    public static let drillId = "neuro-stroop-clap"
    public static let version = 1
    public static let name = "Stroop-Klatschen"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .focusedAttention,
        // Stroop module (Classic / Reaction / Movement): inhibitory control first, selective attention second. Drill
        // metadata only – sessions store drill id and version, never the skill, so no stored session changes.
        primarySkill: .inhibitoryControl,
        secondarySkills: [.selectiveAttention],
        phase: .resist,
        paradigm: .stroopCongruency,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Inhibitory control in Stroop conflicts (respond to the ink colour, suppress the word meaning) "
                + "with selective attention, task-rule maintenance and – in the movement variant – cognitive-motor "
                + "coordination: colour naming (Classic, Movement), congruency decision and go/no-go clap (Reaction).",
            rationale: "Stroop-type interference is a well-replicated laboratory effect that engages several control processes "
                + "(prefrontal, cingulate and fronto-parietal control networks, basal ganglia, motor and cerebellar "
                + "contributions). The Reaction display variant is a congruency decision, not the classic colour-naming test "
                + "(that is Stroop Classic). Training value and any transfer are not validated. No brain-area activation, no general "
                + "concentration effect, no inhibition index and no dual-task score are claimed.",
            references: ["Stroop (1935), Journal of Experimental Psychology 18(6)",
                         "MacLeod (1991), Psychological Bulletin 109(2)"]
        ),
        safety: SafetyMetadata(loadedModalities: [.visual, .proprioceptive], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 45,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Stimuli

/// The four colours. Each is both a word and an ink colour.
public enum StroopColor: String, Codable, Sendable, CaseIterable {
    case red, blue, green, yellow

    /// The word shown on screen (German UI copy, upper case).
    public var word: String {
        switch self {
        case .red: "ROT"
        case .blue: "BLAU"
        case .green: "GRÜN"
        case .yellow: "GELB"
        }
    }
}

/// Ink colours of the task (part of the versioned configuration). Saturated, clearly separated hues with sufficient
/// luminance on #000000 – no pastels. Never replaced by adaptive system colours.
public struct StroopPalette: Codable, Sendable, Hashable {
    public var id: String
    public var redHex: String
    public var blueHex: String
    public var greenHex: String
    public var yellowHex: String

    public init(id: String = "stroop-palette-v1", redHex: String = "#FF3B30", blueHex: String = "#3D8BFF",
                greenHex: String = "#30D158", yellowHex: String = "#FFD60A") {
        self.id = id
        self.redHex = redHex
        self.blueHex = blueHex
        self.greenHex = greenHex
        self.yellowHex = yellowHex
    }

    public func hex(_ c: StroopColor) -> String {
        switch c {
        case .red: redHex
        case .blue: blueHex
        case .green: greenHex
        case .yellow: yellowHex
        }
    }

    /// sRGB components 0…1 of a palette colour.
    public func rgb(_ c: StroopColor) -> (r: Double, g: Double, b: Double) {
        let s = hex(c).trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt32(s, radix: 16) ?? 0
        return (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }

    /// WCAG relative luminance (0…1).
    public func relativeLuminance(_ c: StroopColor) -> Double {
        func lin(_ x: Double) -> Double { x <= 0.039_28 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
        let (r, g, b) = rgb(c)
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    /// WCAG contrast ratio against pure black.
    public func contrastOnBlack(_ c: StroopColor) -> Double { (relativeLuminance(c) + 0.05) / 0.05 }
}

public enum StroopCondition: String, Codable, Sendable, CaseIterable {
    /// Word meaning = ink colour.
    case congruent
    /// Word meaning ≠ ink colour.
    case incongruent
}

/// What the rule asks for. Display: MATCH / KONFLIKT. Real world: clap once / keep the hands still.
public enum StroopExpected: String, Codable, Sendable {
    case match, conflict, clap, withhold
}

/// Display-mode answer buttons.
public enum StroopResponse: String, Codable, Sendable, CaseIterable {
    case match, conflict
}

public enum StroopMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

public struct StroopStimulus: Codable, Sendable, Hashable {
    public var word: StroopColor
    public var ink: StroopColor

    public init(word: StroopColor, ink: StroopColor) {
        self.word = word
        self.ink = ink
    }

    public var condition: StroopCondition { word == ink ? .congruent : .incongruent }

    public func expected(for mode: StroopMode) -> StroopExpected {
        switch (mode, condition) {
        case (.display, .congruent): .match
        case (.display, .incongruent): .conflict
        case (.realWorld, .congruent): .withhold
        case (.realWorld, .incongruent): .clap
        }
    }

    /// The 4 congruent and the 12 incongruent word–ink pairs.
    public static let congruentPairs = StroopColor.allCases.map { StroopStimulus(word: $0, ink: $0) }
    public static let incongruentPairs = StroopColor.allCases.flatMap { w in
        StroopColor.allCases.filter { $0 != w }.map { StroopStimulus(word: w, ink: $0) }
    }
}

/// One planned trial of a stimulus sequence.
public struct StroopTrialPlan: Codable, Sendable, Hashable, Identifiable {
    /// Index in the sequence (0-based); also the trial id.
    public var id: Int
    /// Display mode: 10-trial block (0-based). nil in the real-world mode and in practice.
    public var block: Int?
    public var word: StroopColor
    public var ink: StroopColor
    public var condition: StroopCondition
    public var expected: StroopExpected

    public init(id: Int, block: Int?, stimulus: StroopStimulus, mode: StroopMode) {
        self.id = id
        self.block = block
        word = stimulus.word
        ink = stimulus.ink
        condition = stimulus.condition
        expected = stimulus.expected(for: mode)
    }

    public var stimulus: StroopStimulus { StroopStimulus(word: word, ink: ink) }
}

// MARK: Configuration

/// Sequence rules (part of the configuration, so a changed rule makes sessions incomparable).
public struct StroopSequenceRules: Codable, Sendable, Hashable {
    /// Maximum number of consecutive trials with the same condition (display) / of consecutive conflicts (real world).
    public var maxConditionRun: Int
    /// Real world only: maximum consecutive match (no-go) trials.
    public var maxMatchRun: Int?
    /// No immediate repetition of the word / of the ink colour (each new word visibly differs from the previous one).
    public var avoidWordRepetition: Bool
    public var avoidInkRepetition: Bool

    public init(maxConditionRun: Int, maxMatchRun: Int? = nil, avoidWordRepetition: Bool = true, avoidInkRepetition: Bool = true) {
        self.maxConditionRun = maxConditionRun
        self.maxMatchRun = maxMatchRun
        self.avoidWordRepetition = avoidWordRepetition
        self.avoidInkRepetition = avoidInkRepetition
    }
}

/// Display mode ("Stroop Decision"). Times in ms or s as named; sizes in points; colours as hex.
public struct StroopDisplayConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var interTrialIntervalMs: Double
    public var blockSize: Int
    public var matchTrialsPerBlock: Int
    public var conflictTrialsPerBlock: Int
    public var rules: StroopSequenceRules
    public var palette: StroopPalette
    public var wordFontBasePoints: Double
    public var matchButtonHex: String
    public var conflictButtonHex: String
    public var minimumButtonHeightPoints: Double
    /// RTs below this are kept but excluded from RT metrics (same value as the app's other RT tasks).
    public var anticipationThresholdMs: Double
    public var practiceMatchTrials: Int
    public var practiceConflictTrials: Int
    /// Rule identifier (MATCH when word = ink, KONFLIKT otherwise).
    public var responseRule: String
    /// Version of the timing/presentation logic of this mode.
    public var timingVersion: Int
    public var orientation: SaccadeOrientation

    public init(trainingDurationSeconds: Double = 45, preparationSeconds: Int = 3, relaxationSeconds: Int = 15,
                interTrialIntervalMs: Double = 200, blockSize: Int = 10, matchTrialsPerBlock: Int = 4,
                conflictTrialsPerBlock: Int = 6, rules: StroopSequenceRules = StroopSequenceRules(maxConditionRun: 3),
                palette: StroopPalette = StroopPalette(), wordFontBasePoints: Double = 48, matchButtonHex: String = "#77DD77",
                conflictButtonHex: String = "#FF6961", minimumButtonHeightPoints: Double = 64, anticipationThresholdMs: Double = 100,
                practiceMatchTrials: Int = 3, practiceConflictTrials: Int = 3, responseRule: String = "match-if-word-equals-ink",
                timingVersion: Int = 1, orientation: SaccadeOrientation = .portrait) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.interTrialIntervalMs = interTrialIntervalMs
        self.blockSize = blockSize
        self.matchTrialsPerBlock = matchTrialsPerBlock
        self.conflictTrialsPerBlock = conflictTrialsPerBlock
        self.rules = rules
        self.palette = palette
        self.wordFontBasePoints = wordFontBasePoints
        self.matchButtonHex = matchButtonHex
        self.conflictButtonHex = conflictButtonHex
        self.minimumButtonHeightPoints = minimumButtonHeightPoints
        self.anticipationThresholdMs = anticipationThresholdMs
        self.practiceMatchTrials = practiceMatchTrials
        self.practiceConflictTrials = practiceConflictTrials
        self.responseRule = responseRule
        self.timingVersion = timingVersion
        self.orientation = orientation
    }

    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }

    /// Enough blocks that even 0 ms answers (only the ITI) cannot exhaust the sequence.
    public var plannedBlockCount: Int { Int((trainingDurationMs / interTrialIntervalMs / Double(blockSize)).rounded(.up)) + 1 }
}

/// Real-world mode ("Stroop Go/No-Go"): fixed pacing on the monotonic session clock. No metronome, no sound.
public struct StroopRealWorldConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var stimulusIntervalMs: Double
    public var trialCount: Int
    public var conflictTrials: Int
    public var matchTrials: Int
    /// Neutral end window without a new word after the last interval.
    public var neutralTailMs: Double
    public var practiceIntervalMs: Double
    public var practiceMatchTrials: Int
    public var practiceConflictTrials: Int
    public var rules: StroopSequenceRules
    public var palette: StroopPalette
    /// Larger than the display mode: the device stands at a distance.
    public var wordFontBasePoints: Double
    /// Go/no-go rule identifier (one clap on conflict, no clap on match).
    public var goNoGoRule: String
    /// Pacing version of this mode, stored with every session (with the full configuration it separates sessions in the
    /// comparability key). 1 = 33 × 1 200 ms + 400 ms (initial test version), 2 = 28 × 1 400 ms + 800 ms.
    public var timingVersion: Int

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 15,
                stimulusIntervalMs: Double = 1400, trialCount: Int = 28, conflictTrials: Int = 21, matchTrials: Int = 7,
                neutralTailMs: Double = 800, practiceIntervalMs: Double = 1800, practiceMatchTrials: Int = 3,
                practiceConflictTrials: Int = 3,
                rules: StroopSequenceRules = StroopSequenceRules(maxConditionRun: 5, maxMatchRun: 1),
                palette: StroopPalette = StroopPalette(), wordFontBasePoints: Double = 72,
                goNoGoRule: String = "clap-once-on-conflict", timingVersion: Int = 2) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.stimulusIntervalMs = stimulusIntervalMs
        self.trialCount = trialCount
        self.conflictTrials = conflictTrials
        self.matchTrials = matchTrials
        self.neutralTailMs = neutralTailMs
        self.practiceIntervalMs = practiceIntervalMs
        self.practiceMatchTrials = practiceMatchTrials
        self.practiceConflictTrials = practiceConflictTrials
        self.rules = rules
        self.palette = palette
        self.wordFontBasePoints = wordFontBasePoints
        self.goNoGoRule = goNoGoRule
        self.timingVersion = timingVersion
    }

    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }
    /// 28 × 1 400 ms = 39 200 ms (pacing v2; v1 was 33 × 1 200 ms = 39 600 ms).
    public var presentationPhaseMs: Double { Double(trialCount) * stimulusIntervalMs }
    /// Intervals + neutral tail must fill the training time exactly.
    public var isConsistent: Bool {
        abs(presentationPhaseMs + neutralTailMs - trainingDurationMs) < 0.001 && conflictTrials + matchTrials == trialCount
    }
    /// Planned onset of trial `i`, relative to the start of the training (active ms).
    public func plannedOnsetMs(_ i: Int) -> Double { Double(i) * stimulusIntervalMs }
}

public enum StroopModeConfiguration: Codable, Sendable, Hashable {
    case display(StroopDisplayConfiguration)
    case realWorld(StroopRealWorldConfiguration)

    public var mode: StroopMode {
        switch self {
        case .display: .display
        case .realWorld: .realWorld
        }
    }

    public var trainingDurationMs: Double {
        switch self {
        case .display(let c): c.trainingDurationMs
        case .realWorld(let c): c.trainingDurationMs
        }
    }

    public var preparationMs: Double {
        switch self {
        case .display(let c): Double(c.preparationSeconds) * 1000
        case .realWorld(let c): Double(c.preparationSeconds) * 1000
        }
    }

    public var relaxationSeconds: Int {
        switch self {
        case .display(let c): c.relaxationSeconds
        case .realWorld(let c): c.relaxationSeconds
        }
    }

    public var palette: StroopPalette {
        switch self {
        case .display(let c): c.palette
        case .realWorld(let c): c.palette
        }
    }

    public var display: StroopDisplayConfiguration? {
        if case .display(let c) = self { return c }
        return nil
    }

    public var realWorld: StroopRealWorldConfiguration? {
        if case .realWorld(let c) = self { return c }
        return nil
    }
}

// MARK: Reproducible randomness

/// Seed-based random numbers with an explicitly defined algorithm (SplitMix64 + rejection sampling + Fisher–Yates), so
/// a stored seed reproduces the same sequence independent of standard-library shuffling details.
public struct StroopRandom: Sendable {
    private var generator: SeededGenerator

    public init(seed: UInt64) { generator = SeededGenerator(seed: seed) }

    /// Uniform integer in 0..<n (unbiased).
    public mutating func int(_ n: Int) -> Int {
        precondition(n > 0)
        let bound = UInt64(n)
        let limit = UInt64.max - UInt64.max % bound
        while true {
            let v = generator.next()
            if v < limit { return Int(v % bound) }
        }
    }

    public mutating func shuffle<T>(_ a: inout [T]) {
        guard a.count > 1 else { return }
        for i in stride(from: a.count - 1, to: 0, by: -1) { a.swapAt(i, int(i + 1)) }
    }

    public mutating func shuffled<T>(_ a: [T]) -> [T] {
        var copy = a
        shuffle(&copy)
        return copy
    }
}

// MARK: Sequence generator

/// Builds the stimulus sequences. Rules:
/// - Display: blocks of 10 with exactly 4 match / 6 conflict. The 4 congruent pairs appear once per block; the 12
///   incongruent pairs are dealt from a shuffled deck in two halves of 6, so all 12 appear equally often over two blocks
///   and in every block each word and each ink colour occurs at most twice among the conflicts.
/// - Real world (default 7 match / 21 conflict, ≈ 25/75): the congruent pairs are used as evenly as possible (each once
///   or twice), every incongruent pair once plus a random selection of distinct pairs for the rest; matches never follow
///   each other and at most 5 conflicts follow each other.
/// - Both: no immediate repetition of the word or the ink colour (also across block borders), condition runs limited.
public enum StroopSequence {
    /// Bump when the algorithm changes (stored with every session).
    public static let generatorVersion = 1

    public struct Result: Sendable, Hashable {
        public var trials: [StroopTrialPlan]
        /// True only if the repetition rules had to be relaxed to complete the sequence (not expected to happen).
        public var rulesRelaxed: Bool
    }

    public static func display(seed: UInt64, configuration c: StroopDisplayConfiguration) -> Result {
        var rng = StroopRandom(seed: seed)
        var trials: [StroopTrialPlan] = []
        var relaxed = false
        var deck: [StroopStimulus] = []
        for block in 0..<c.plannedBlockCount {
            if deck.isEmpty { deck = balancedDeck(&rng) }
            let conflicts = Array(deck.prefix(c.conflictTrialsPerBlock))
            deck.removeFirst(min(c.conflictTrialsPerBlock, deck.count))
            let pool = Array(StroopStimulus.congruentPairs.prefix(c.matchTrialsPerBlock)) + conflicts
            let conditions = Array(repeating: StroopCondition.congruent, count: c.matchTrialsPerBlock)
                + Array(repeating: StroopCondition.incongruent, count: c.conflictTrialsPerBlock)
            let previous = trials.map(\.stimulus)
            let (stimuli, wasRelaxed) = arrange(conditions: conditions, pool: pool, history: previous, rules: c.rules, rng: &rng)
            relaxed = relaxed || wasRelaxed
            for s in stimuli { trials.append(StroopTrialPlan(id: trials.count, block: block, stimulus: s, mode: .display)) }
        }
        return Result(trials: trials, rulesRelaxed: relaxed)
    }

    public static func realWorld(seed: UInt64, configuration c: StroopRealWorldConfiguration) -> Result {
        var rng = StroopRandom(seed: seed)
        var conflicts: [StroopStimulus] = []
        while conflicts.count + StroopStimulus.incongruentPairs.count <= c.conflictTrials { conflicts += StroopStimulus.incongruentPairs }
        let extra = rng.shuffled(StroopStimulus.incongruentPairs)
        conflicts += extra.prefix(c.conflictTrials - conflicts.count)
        var matches: [StroopStimulus] = []
        while matches.count + StroopStimulus.congruentPairs.count <= c.matchTrials { matches += StroopStimulus.congruentPairs }
        // Remaining (partial) round: a random selection of distinct congruent pairs. Only drawn when needed, so seeds of
        // configurations without a partial round (e.g. pacing v1: 8 = 2 × 4) reproduce their sequences unchanged.
        if matches.count < c.matchTrials {
            matches += rng.shuffled(StroopStimulus.congruentPairs).prefix(c.matchTrials - matches.count)
        }
        for _ in 0..<50 {
            guard let conditions = goNoGoConditions(conflicts: c.conflictTrials, matches: c.matchTrials, rules: c.rules, rng: &rng)
            else { break }
            if let s = assign(conditions: conditions, pool: matches + conflicts, history: [], rules: c.rules, rng: &rng) {
                return Result(trials: s.enumerated().map { StroopTrialPlan(id: $0.offset, block: nil, stimulus: $0.element, mode: .realWorld) },
                              rulesRelaxed: false)
            }
        }
        let fallback = relaxedAssign(conditions: Array(repeating: StroopCondition.incongruent, count: c.conflictTrials)
            + Array(repeating: StroopCondition.congruent, count: c.matchTrials), pool: matches + conflicts, rng: &rng)
        return Result(trials: fallback.enumerated().map { StroopTrialPlan(id: $0.offset, block: nil, stimulus: $0.element, mode: .realWorld) },
                      rulesRelaxed: true)
    }

    /// 6 practice trials (3 match, 3 conflict) with different colours, same repetition rules (runs ≤ 2).
    public static func practice(seed: UInt64, mode: StroopMode, matches: Int = 3, conflicts: Int = 3) -> [StroopTrialPlan] {
        var rng = StroopRandom(seed: seed)
        let pool = Array(rng.shuffled(StroopStimulus.congruentPairs).prefix(matches))
            + Array(balancedDeck(&rng).prefix(conflicts))
        let conditions = Array(repeating: StroopCondition.congruent, count: matches) + Array(repeating: StroopCondition.incongruent, count: conflicts)
        let rules = StroopSequenceRules(maxConditionRun: 2)
        let (stimuli, _) = arrange(conditions: conditions, pool: pool, history: [], rules: rules, rng: &rng)
        return stimuli.enumerated().map { StroopTrialPlan(id: $0.offset, block: nil, stimulus: $0.element, mode: mode) }
    }

    // MARK: Internals

    /// The 12 incongruent pairs in random order, split so that each half of 6 holds every word and every ink at most twice.
    static func balancedDeck(_ rng: inout StroopRandom) -> [StroopStimulus] {
        for _ in 0..<500 {
            let d = rng.shuffled(StroopStimulus.incongruentPairs)
            if isBalanced(Array(d[0..<6])) && isBalanced(Array(d[6..<12])) { return d }
        }
        // Known balanced split (word i with ink i+1 / i+3, plus two of i+2 per half).
        let c = StroopColor.allCases
        func pair(_ w: Int, _ shift: Int) -> StroopStimulus { StroopStimulus(word: c[w], ink: c[(w + shift) % 4]) }
        return [pair(0, 1), pair(1, 1), pair(2, 1), pair(3, 1), pair(0, 2), pair(1, 2),
                pair(0, 3), pair(1, 3), pair(2, 3), pair(3, 3), pair(2, 2), pair(3, 2)]
    }

    static func isBalanced(_ half: [StroopStimulus]) -> Bool {
        StroopColor.allCases.allSatisfy { c in half.filter { $0.word == c }.count <= 2 && half.filter { $0.ink == c }.count <= 2 }
    }

    /// Shuffles the block's conditions (respecting runs that continue from `history`) and assigns the pool's stimuli.
    static func arrange(conditions: [StroopCondition], pool: [StroopStimulus], history: [StroopStimulus],
                        rules: StroopSequenceRules, rng: inout StroopRandom) -> ([StroopStimulus], Bool) {
        let previousConditions = history.map(\.condition)
        for _ in 0..<200 {
            let order = rng.shuffled(conditions)
            guard runsValid(previousConditions + order, rules: rules, from: previousConditions.count) else { continue }
            if let s = assign(conditions: order, pool: pool, history: history, rules: rules, rng: &rng) { return (s, false) }
        }
        return (relaxedAssign(conditions: conditions, pool: pool, rng: &rng), true)
    }

    static func runsValid(_ seq: [StroopCondition], rules: StroopSequenceRules, from start: Int = 0) -> Bool {
        var run = 0
        for (i, c) in seq.enumerated() {
            run = i > 0 && seq[i - 1] == c ? run + 1 : 1
            guard i >= start else { continue }
            if run > rules.maxConditionRun { return false }
            if c == .congruent, let m = rules.maxMatchRun, run > m { return false }
        }
        return true
    }

    /// Go/no-go order: matches separated by 1…maxConditionRun conflicts (gap method).
    static func goNoGoConditions(conflicts: Int, matches: Int, rules: StroopSequenceRules, rng: inout StroopRandom) -> [StroopCondition]? {
        let cap = rules.maxConditionRun
        let minInner = (rules.maxMatchRun ?? matches) < matches ? 1 : 0
        var gaps = [0] + Array(repeating: minInner, count: max(0, matches - 1)) + [0]
        var remaining = conflicts - gaps.reduce(0, +)
        guard remaining >= 0, conflicts <= gaps.count * cap else { return nil }
        while remaining > 0 {
            let open = gaps.indices.filter { gaps[$0] < cap }
            gaps[open[rng.int(open.count)]] += 1
            remaining -= 1
        }
        var seq: [StroopCondition] = []
        for (i, g) in gaps.enumerated() {
            seq += Array(repeating: .incongruent, count: g)
            if i < matches { seq.append(.congruent) }
        }
        return runsValid(seq, rules: rules) ? seq : nil
    }

    /// Depth-first assignment of pool stimuli to the given condition order without immediate word/ink repetition.
    /// Candidate order is randomised at every step; a node budget keeps it bounded.
    static func assign(conditions: [StroopCondition], pool: [StroopStimulus], history: [StroopStimulus],
                       rules: StroopSequenceRules, rng: inout StroopRandom) -> [StroopStimulus]? {
        var remaining = pool
        var out: [StroopStimulus] = []
        var budget = 20_000
        func fits(_ s: StroopStimulus, after p: StroopStimulus?) -> Bool {
            guard let p else { return true }
            if rules.avoidWordRepetition && s.word == p.word { return false }
            if rules.avoidInkRepetition && s.ink == p.ink { return false }
            return true
        }
        func step(_ i: Int) -> Bool {
            if i == conditions.count { return true }
            budget -= 1
            if budget < 0 { return false }
            let previous = out.last ?? history.last
            var seen = Set<StroopStimulus>()
            let candidates = rng.shuffled(Array(remaining.indices)).filter { idx in
                let s = remaining[idx]
                return s.condition == conditions[i] && fits(s, after: previous) && seen.insert(s).inserted
            }
            for idx in candidates {
                let s = remaining.remove(at: idx)
                out.append(s)
                if step(i + 1) { return true }
                out.removeLast()
                remaining.insert(s, at: idx)
            }
            return false
        }
        return step(0) ? out : nil
    }

    /// Last resort: the pool in random order, conditions as given, ignoring repetition rules (flagged as relaxed).
    static func relaxedAssign(conditions: [StroopCondition], pool: [StroopStimulus], rng: inout StroopRandom) -> [StroopStimulus] {
        var remaining = rng.shuffled(pool)
        return conditions.compactMap { c in
            guard let i = remaining.firstIndex(where: { $0.condition == c }) else { return nil }
            return remaining.remove(at: i)
        }
    }
}

// MARK: Display trials and engine

public enum StroopTrialOutcome: String, Codable, Sendable {
    /// MATCH or KONFLIKT was tapped (correct or not, see `correct`).
    case answered
    /// Still visible when the 45 s ended; not an error.
    case unansweredAtEnd
    /// Due but not yet on screen when the training ended.
    case notPresentedAtEnd
    /// Visible when the session was paused; withdrawn without evaluation (no RT across a pause).
    case cancelledByPause
    /// Visible when the session was ended early.
    case aborted
}

/// Why an estimated onset is not reliable enough for RT metrics.
public enum StroopOnsetIssue: String, Codable, Sendable {
    /// The display-link callback ran after its own target time; the estimate is extrapolated.
    case lateCallback
    /// Late callback without a known frame duration; the estimate is probably too early.
    case unadjustedEstimate
}

public struct StroopDisplayTrial: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var block: Int?
    public var word: StroopColor
    public var ink: StroopColor
    public var condition: StroopCondition
    public var expected: StroopResponse
    /// Active time (incl. preparation) and session time at which the word was due.
    public var plannedActiveMs: Double
    public var plannedSessionMs: Double
    /// Display-link timing of the frame that showed it (estimated, not a measured pixel onset).
    public var presentation: PresentationTiming?
    public var onsetActiveMs: Double?
    /// Estimated display time − planned onset (≥ 0); more than one frame = delayed frame.
    public var presentationDelayMs: Double?
    public var frameDelayed: Bool
    public var onsetIssue: StroopOnsetIssue?
    public var response: StroopResponse?
    /// `UITouch.timestamp` of the answer on the session clock.
    public var responseAtSessionMs: Double?
    /// Touch time − estimated display time.
    public var reactionTimeMs: Double?
    public var correct: Bool?
    public var outcome: StroopTrialOutcome?
    public var resolvedAtSessionMs: Double?

    public init(plan: StroopTrialPlan, plannedActiveMs: Double, plannedSessionMs: Double) {
        id = plan.id
        block = plan.block
        word = plan.word
        ink = plan.ink
        condition = plan.condition
        expected = plan.condition == .congruent ? .match : .conflict
        self.plannedActiveMs = plannedActiveMs
        self.plannedSessionMs = plannedSessionMs
        frameDelayed = false
    }

    public var onsetUncertain: Bool { onsetIssue != nil }
    public var stimulus: StroopStimulus { StroopStimulus(word: word, ink: ink) }
}

public enum StroopIgnoredReason: String, Codable, Sendable {
    /// Preparation, after the end or after an abort.
    case notInTraining
    /// No word visible: inter-trial interval (or the next word is not on screen yet).
    case interTrialInterval
    /// Touch stamped before the visible word was displayed (belongs to an earlier moment).
    case beforeOnset
    /// Touch stamped after the end of the training time.
    case afterEnd
    /// Touch stamped during a pause (delivered after resuming).
    case duringPause
}

public struct StroopInvalidTouch: Codable, Sendable, Hashable {
    public var response: StroopResponse
    public var timestampMs: Double
    public var reason: StroopIgnoredReason
    public var visibleTrialId: Int?
}

public enum StroopTouchResult: Equatable, Sendable {
    case answered(trialId: Int, correct: Bool, reactionTimeMs: Double)
    case ignored(StroopIgnoredReason)
}

public enum StroopEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    /// A word is due; the presentation layer draws it and reports the frame with `markPresented`.
    case trialActivated(Int)
    /// Real world: the screen shows no word (neutral end window).
    case neutral
    /// Real world: planned trials that were never on screen (late frames) – logged, not caught up.
    case trialsSkipped([Int])
    case finished
    case audio(ConvergenceAudioCue)
}

public struct StroopFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    public var countdown: Int?
    public var remainingSeconds: Int?
}

/// Clock-free display-mode engine: preparation, 45 s training, one word at a time, 200 ms inter-trial interval, end and
/// the single gong. The presentation layer passes monotonic session ms; the engine never reads a clock. All times are
/// derived from the active time (`PausableTimeline`), so pauses never count.
public struct StroopDisplayEngine: Sendable {
    public let configuration: StroopDisplayConfiguration
    public let seed: UInt64
    public let plan: [StroopTrialPlan]
    public let rulesRelaxed: Bool
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var lastCountdown: Int?
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [ConvergenceAudioCue] = []
    public private(set) var trials: [StroopDisplayTrial] = []
    public private(set) var invalidTouches: [StroopInvalidTouch] = []
    public private(set) var lastResumeAtMs: Double?
    /// Active time at which the next word is due (nil while a word is active).
    public private(set) var nextDueActiveMs: Double?

    public init(configuration: StroopDisplayConfiguration, seed: UInt64) {
        self.configuration = configuration
        self.seed = seed
        let s = StroopSequence.display(seed: seed, configuration: configuration)
        plan = s.trials
        rulesRelaxed = s.rulesRelaxed
    }

    public var preparationMs: Double { Double(configuration.preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { configuration.trainingDurationMs }

    /// The unresolved trial (visible or about to be shown). At most one exists.
    public var activeTrial: StroopDisplayTrial? { trials.last.flatMap { $0.outcome == nil ? $0 : nil } }
    /// The word currently on screen (answers are accepted only for it).
    public var visibleTrial: StroopDisplayTrial? { activeTrial.flatMap { $0.presentation != nil ? $0 : nil } }
    /// Due but not yet drawn.
    public var pendingTrial: StroopDisplayTrial? { activeTrial.flatMap { $0.presentation == nil ? $0 : nil } }

    private var isTraining: Bool { trainingStarted && !isFinished && !isAborted && !timeline.isPaused }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }

    /// A visible word is withdrawn without evaluation (its exposure would span the pause); after resuming the next word
    /// follows after the regular inter-trial interval. A due word that was not drawn yet stays due.
    public mutating func pause(atMs ms: Double) {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return }
        timeline.pause(atMs: ms)
        if visibleTrial != nil {
            resolveActive(.cancelledByPause, atMs: ms)
            nextDueActiveMs = timeline.activeMs(atMs: ms) + configuration.interTrialIntervalMs
        }
    }

    public mutating func resume(atMs ms: Double) {
        guard timeline.isPaused else { return }
        timeline.resume(atMs: ms)
        lastResumeAtMs = ms
    }

    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
        if let t = activeTrial { resolveActive(t.presentation == nil ? .notPresentedAtEnd : .aborted, atMs: ms) }
    }

    /// Advances to `ms` and returns what changed. Late frames jump straight to the current state.
    public mutating func tick(atMs ms: Double) -> [StroopEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [StroopEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted {
            trainingStarted = true
            nextDueActiveMs = preparationMs
            events.append(.trainingStarted)
        }
        if active - preparationMs >= trainingDurationMs {
            isFinished = true
            if let t = activeTrial { resolveActive(t.presentation == nil ? .notPresentedAtEnd : .unansweredAtEnd, atMs: ms) }
            nextDueActiveMs = nil
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
            return events
        }
        if activeTrial == nil, let due = nextDueActiveMs, active >= due, trials.count < plan.count {
            // Planned session time of the due moment = now − active time elapsed since it was due.
            trials.append(StroopDisplayTrial(plan: plan[trials.count], plannedActiveMs: due, plannedSessionMs: ms - (active - due)))
            nextDueActiveMs = nil
            events.append(.trialActivated(trials.count - 1))
        }
        return events
    }

    /// Reports that the pending word was drawn in the frame described by `timing`.
    public mutating func markPresented(trialId: Int, timing: PresentationTiming) {
        guard let i = trials.indices.last, trials[i].id == trialId, trials[i].outcome == nil, trials[i].presentation == nil
        else { return }
        trials[i].presentation = timing
        trials[i].onsetActiveMs = timeline.activeMs(atMs: timing.estimatedDisplayMs)
        let delay = max(0, timing.estimatedDisplayMs - trials[i].plannedSessionMs)
        trials[i].presentationDelayMs = delay
        trials[i].frameDelayed = delay > (timing.frameDurationMs ?? 1000.0 / 60) + 0.5
        switch timing.estimateMethod {
        case .nextFrameAfterLateCallback: trials[i].onsetIssue = .lateCallback
        case .lateCallbackUnadjusted: trials[i].onsetIssue = .unadjustedEstimate
        case .targetTimestamp, .simulated: trials[i].onsetIssue = nil
        }
    }

    /// A touch-down on MATCH or KONFLIKT, stamped `t` (its own timestamp, session ms) and handled at `now`. Only a touch
    /// stamped while the current word was visible counts; it resolves the word at once and starts the inter-trial interval.
    public mutating func respond(_ response: StroopResponse, atMs t: Double, processedAtMs now: Double) -> StroopTouchResult {
        func ignore(_ reason: StroopIgnoredReason) -> StroopTouchResult {
            invalidTouches.append(StroopInvalidTouch(response: response, timestampMs: t, reason: reason, visibleTrialId: visibleTrial?.id))
            return .ignored(reason)
        }
        guard isTraining else { return ignore(.notInTraining) }
        if let r = lastResumeAtMs, t < r { return ignore(.duringPause) }
        guard let trial = visibleTrial, let presented = trial.presentation else { return ignore(.interTrialInterval) }
        guard t >= presented.estimatedDisplayMs else { return ignore(.beforeOnset) }
        guard timeline.activeMs(atMs: t) - preparationMs < trainingDurationMs else { return ignore(.afterEnd) }
        let rt = t - presented.estimatedDisplayMs
        let correct = response == trial.expected
        let i = trials.count - 1
        trials[i].response = response
        trials[i].responseAtSessionMs = t
        trials[i].reactionTimeMs = rt
        trials[i].correct = correct
        resolveActive(.answered, atMs: now)
        nextDueActiveMs = timeline.activeMs(atMs: now) + configuration.interTrialIntervalMs
        return .answered(trialId: trial.id, correct: correct, reactionTimeMs: rt)
    }

    private mutating func resolveActive(_ outcome: StroopTrialOutcome, atMs ms: Double) {
        guard let i = trials.indices.last, trials[i].outcome == nil else { return }
        trials[i].outcome = outcome
        trials[i].resolvedAtSessionMs = ms
    }

    /// Pure view of the state at `ms` (does not advance the engine).
    public func frame(atMs ms: Double) -> StroopFrame {
        if isAborted { return StroopFrame(phase: .aborted) }
        if isFinished { return StroopFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return StroopFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return StroopFrame(phase: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        return StroopFrame(phase: paused ? .paused : .training, remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)))
    }
}

// MARK: Paced (real-world) engine

public struct StroopPacedTrial: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var word: StroopColor
    public var ink: StroopColor
    public var condition: StroopCondition
    public var expected: StroopExpected
    /// Planned onset: active ms since the training start (i × interval) and the session time it corresponded to.
    public var plannedOffsetMs: Double
    public var plannedSessionMs: Double?
    public var intervalMs: Double
    public var presentation: PresentationTiming?
    public var presentationDelayMs: Double?
    public var frameDelayed: Bool
    /// Never on screen: its interval had passed before a frame could show it. Not caught up.
    public var skipped: Bool
    /// A pause interrupted its interval (on screen or due). It is withdrawn at the pause, never shown again after
    /// resuming and never counted as a regular presentation.
    public var pausedDuringPresentation: Bool

    public init(plan: StroopTrialPlan, plannedOffsetMs: Double, intervalMs: Double) {
        id = plan.id
        word = plan.word
        ink = plan.ink
        condition = plan.condition
        expected = plan.expected
        self.plannedOffsetMs = plannedOffsetMs
        self.intervalMs = intervalMs
        frameDelayed = false
        skipped = false
        pausedDuringPresentation = false
    }

    public var stimulus: StroopStimulus { StroopStimulus(word: word, ink: ink) }
    /// Shown for its whole interval without a pause or skip.
    public var isRegularPresentation: Bool { presentation != nil && !skipped && !pausedDuringPresentation }
}

/// Fixed pacing: trial i is due at `preparation + i × interval` active ms (absolute target times, never chained timers),
/// followed by a neutral window. A late frame shows the trial whose interval contains the display time; trials whose
/// interval passed entirely are logged as skipped – never flashed afterwards. Used for the real-world training (28 ×
/// 1 400 ms + 800 ms, with gong) and its practice (6 × 1 800 ms, no gong).
public struct StroopPacedEngine: Sendable {
    public let intervalMs: Double
    public let preparationMs: Double
    public let neutralTailMs: Double
    public let playsCompletionGong: Bool
    public private(set) var trials: [StroopPacedTrial]
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var lastCountdown: Int?
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [ConvergenceAudioCue] = []
    /// Trial whose interval is running (nil before the first, in the neutral window and after the end).
    public private(set) var currentIndex: Int?
    public private(set) var inNeutralWindow = false

    public init(plan: [StroopTrialPlan], intervalMs: Double, preparationMs: Double, neutralTailMs: Double, playsCompletionGong: Bool) {
        self.intervalMs = intervalMs
        self.preparationMs = preparationMs
        self.neutralTailMs = neutralTailMs
        self.playsCompletionGong = playsCompletionGong
        trials = plan.enumerated().map { StroopPacedTrial(plan: $0.element, plannedOffsetMs: Double($0.offset) * intervalMs, intervalMs: intervalMs) }
    }

    public var presentationPhaseMs: Double { Double(trials.count) * intervalMs }
    public var trainingDurationMs: Double { presentationPhaseMs + neutralTailMs }
    public var presentedCount: Int { trials.filter { $0.presentation != nil }.count }
    public var regularPresentedCount: Int { trials.filter(\.isRegularPresentation).count }
    public var pauseInterruptedCount: Int { trials.filter(\.pausedDuringPresentation).count }
    public var skippedCount: Int { trials.filter(\.skipped).count }
    /// The trial due on screen right now but not yet drawn (never one interrupted by a pause).
    public var pendingTrial: StroopPacedTrial? {
        currentIndex.flatMap { trials[$0].presentation == nil && !trials[$0].pausedDuringPresentation ? trials[$0] : nil }
    }
    /// The word that may be on screen now: nil while paused, in the neutral window and after an interrupting pause.
    public var visibleTrial: StroopPacedTrial? {
        guard !timeline.isPaused, let i = currentIndex, trials[i].presentation != nil, !trials[i].pausedDuringPresentation else { return nil }
        return trials[i]
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }

    public mutating func pause(atMs ms: Double) {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return }
        timeline.pause(atMs: ms)
        // The running interval is interrupted: its word is withdrawn and not shown again after resuming (neutral screen
        // until the next planned onset). A due word that was not drawn yet is interrupted as well.
        if let i = currentIndex { trials[i].pausedDuringPresentation = true }
    }

    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }

    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
        currentIndex = nil
    }

    public mutating func tick(atMs ms: Double) -> [StroopEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [StroopEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        let t = active - preparationMs
        if t >= trainingDurationMs {
            closeCurrent(before: trials.count, events: &events)
            currentIndex = nil
            isFinished = true
            events.append(.finished)
            if playsCompletionGong, !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
            return events
        }
        if t >= presentationPhaseMs {
            if !inNeutralWindow {
                closeCurrent(before: trials.count, events: &events)
                currentIndex = nil
                inNeutralWindow = true
                events.append(.neutral)
            }
            return events
        }
        let k = min(trials.count - 1, Int((t / intervalMs).rounded(.down)))
        if k != currentIndex {
            closeCurrent(before: k, events: &events)
            currentIndex = k
            trials[k].plannedSessionMs = ms - (t - trials[k].plannedOffsetMs)
            events.append(.trialActivated(k))
        }
        return events
    }

    /// Marks the trials before `k` that never reached the screen as skipped (the current one and any jumped over).
    private mutating func closeCurrent(before k: Int, events: inout [StroopEngineEvent]) {
        var skipped: [Int] = []
        let from = currentIndex ?? 0
        for j in from..<max(from, min(k, trials.count)) where trials[j].presentation == nil && !trials[j].skipped
            && !trials[j].pausedDuringPresentation {
            trials[j].skipped = true
            skipped.append(j)
        }
        if !skipped.isEmpty { events.append(.trialsSkipped(skipped)) }
    }

    public mutating func markPresented(trialId: Int, timing: PresentationTiming) {
        guard trialId == currentIndex, trials[trialId].presentation == nil, !trials[trialId].skipped,
              !trials[trialId].pausedDuringPresentation else { return }
        trials[trialId].presentation = timing
        if let planned = trials[trialId].plannedSessionMs {
            let delay = max(0, timing.estimatedDisplayMs - planned)
            trials[trialId].presentationDelayMs = delay
            trials[trialId].frameDelayed = delay > (timing.frameDurationMs ?? 1000.0 / 60) + 0.5
        }
    }

    public func frame(atMs ms: Double) -> StroopFrame {
        if isAborted { return StroopFrame(phase: .aborted) }
        if isFinished { return StroopFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return StroopFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return StroopFrame(phase: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        return StroopFrame(phase: paused ? .paused : .training, remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)))
    }
}

// MARK: Display practice (untimed, with feedback; never part of the training metrics)

public struct StroopPracticeTrial: Codable, Sendable, Hashable {
    public var word: StroopColor
    public var ink: StroopColor
    public var condition: StroopCondition
    public var expected: StroopExpected
    /// Display practice: the tapped answer. nil in the real-world practice (no detection).
    public var response: StroopResponse?
    public var correct: Bool?

    public init(word: StroopColor, ink: StroopColor, condition: StroopCondition, expected: StroopExpected,
                response: StroopResponse? = nil, correct: Bool? = nil) {
        self.word = word
        self.ink = ink
        self.condition = condition
        self.expected = expected
        self.response = response
        self.correct = correct
    }
}

/// Six untimed practice decisions. Each answer gets a short explanation; no reaction times.
public struct StroopDisplayPractice: Sendable {
    public let plan: [StroopTrialPlan]
    public private(set) var trials: [StroopPracticeTrial] = []

    public init(seed: UInt64, configuration: StroopDisplayConfiguration) {
        plan = StroopSequence.practice(seed: seed, mode: .display, matches: configuration.practiceMatchTrials,
                                       conflicts: configuration.practiceConflictTrials)
    }

    public var current: StroopTrialPlan? { trials.count < plan.count ? plan[trials.count] : nil }
    public var isComplete: Bool { trials.count == plan.count }
    public var correctCount: Int { trials.filter { $0.correct == true }.count }

    /// Records the answer to the current word and returns whether it was right.
    @discardableResult
    public mutating func answer(_ response: StroopResponse) -> Bool? {
        guard let p = current else { return nil }
        let correct = (response == .match) == (p.condition == .congruent)
        trials.append(StroopPracticeTrial(word: p.word, ink: p.ink, condition: p.condition, expected: p.expected,
                                          response: response, correct: correct))
        return correct
    }

    /// Short German feedback for an answer to `p`.
    public static func feedback(for p: StroopTrialPlan, correct: Bool) -> String {
        if correct { return "Richtig." }
        return p.condition == .congruent
            ? "Wort und Schriftfarbe stimmen überein – richtig wäre MATCH."
            : "Wort und Schriftfarbe unterscheiden sich – richtig wäre KONFLIKT."
    }
}

/// What is kept of the practice: how often it was run and the last run. Not a training result.
public struct StroopPracticeSummary: Codable, Sendable, Hashable {
    public var runs: Int
    public var trials: [StroopPracticeTrial]

    public init(runs: Int, trials: [StroopPracticeTrial]) {
        self.runs = runs
        self.trials = trials
    }
}

// MARK: Colour check (no colour-vision test, no diagnosis)

/// Short check before training: the four ink colours are shown one at a time as plain patches and named by the user.
public struct StroopColorCheck: Codable, Sendable, Hashable {
    public var order: [StroopColor]
    public var answers: [StroopColor]
    public var skipped: Bool

    public init(order: [StroopColor], answers: [StroopColor] = [], skipped: Bool = false) {
        self.order = order
        self.answers = answers
        self.skipped = skipped
    }

    public static func make(seed: UInt64) -> StroopColorCheck {
        var rng = StroopRandom(seed: seed)
        return StroopColorCheck(order: rng.shuffled(StroopColor.allCases))
    }

    public var current: StroopColor? { answers.count < order.count && !skipped ? order[answers.count] : nil }
    public var isComplete: Bool { answers.count == order.count }
    public var mismatches: Int { zip(order, answers).filter { $0 != $1 }.count }
    public var allDistinguished: Bool { isComplete && mismatches == 0 }

    public mutating func answer(_ c: StroopColor) { if current != nil { answers.append(c) } }
}

/// Accessibility settings that change how colours look, captured at session start (shown to the user, never hidden).
public struct StroopColorContext: Codable, Sendable, Hashable {
    public var invertColors: Bool
    public var grayscale: Bool
    public var differentiateWithoutColor: Bool
    public var darkerSystemColors: Bool

    public init(invertColors: Bool, grayscale: Bool, differentiateWithoutColor: Bool, darkerSystemColors: Bool) {
        self.invertColors = invertColors
        self.grayscale = grayscale
        self.differentiateWithoutColor = differentiateWithoutColor
        self.darkerSystemColors = darkerSystemColors
    }

    /// Settings that alter the displayed ink colours themselves.
    public var altersInkColors: Bool { invertColors || grayscale }
}

// MARK: Feedback

public enum StroopRuleAnswer: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partly, difficult
}

public enum StroopDemandAnswer: String, Codable, Sendable, CaseIterable {
    case easy, appropriate, hard, tooHard
}

/// Subjective self-report after a session. Never an objective measure.
public struct StroopFeedback: Codable, Sendable, Hashable {
    public var rule: StroopRuleAnswer?
    public var demand: StroopDemandAnswer?
    public var recordedAt: Date
    /// Always true: the answers are the user's own assessment.
    public var isSelfReport: Bool

    public init(rule: StroopRuleAnswer?, demand: StroopDemandAnswer?, recordedAt: Date) {
        self.rule = rule
        self.demand = demand
        self.recordedAt = recordedAt
        isSelfReport = true
    }
}

// MARK: Records

public struct StroopDisplayData: Codable, Sendable, Hashable {
    public var trials: [StroopDisplayTrial]
    public var invalidTouches: [StroopInvalidTouch]
    /// Word size actually used on this screen (base size adapted to the width).
    public var wordFontPoints: Double?
    public var screenWidthPoints: Double?
    public var screenHeightPoints: Double?

    public init(trials: [StroopDisplayTrial] = [], invalidTouches: [StroopInvalidTouch] = []) {
        self.trials = trials
        self.invalidTouches = invalidTouches
    }
}

public struct StroopRealWorldData: Codable, Sendable, Hashable {
    public var trials: [StroopPacedTrial]
    public var wordFontPoints: Double?

    public init(trials: [StroopPacedTrial] = []) { self.trials = trials }

    public var plannedCount: Int { trials.count }
    public var presentedCount: Int { trials.filter { $0.presentation != nil }.count }
    public var regularPresentedCount: Int { trials.filter(\.isRegularPresentation).count }
    public var pauseInterruptedCount: Int { trials.filter(\.pausedDuringPresentation).count }
    public var skippedCount: Int { trials.filter(\.skipped).count }
}

/// Everything a Stroop-Klatschen session stores (in `SessionRecord.stroopClap`). Pause and relaxation records share
/// their shape with the other neurodrills. No clap data, no microphone data, no score.
public struct StroopClapRecord: Codable, Sendable, Hashable {
    public var modeId: StroopMode
    public var configuration: StroopModeConfiguration
    public var seed: UInt64
    public var generatorVersion: Int
    /// The planned stimulus sequence (display: all pre-generated blocks; real world: the 28 trials).
    public var plannedSequence: [StroopTrialPlan]
    public var sequenceRulesRelaxed: Bool
    public var plannedDurationSeconds: Double
    /// Active training time (preparation, pauses, practice and relaxation excluded).
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audioCues: [ConvergenceAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: StroopFeedback?
    public var colorCheck: StroopColorCheck?
    public var colorContext: StroopColorContext?
    public var practice: StroopPracticeSummary?
    public var display: StroopDisplayData?
    public var realWorld: StroopRealWorldData?

    public init(configuration: StroopModeConfiguration, seed: UInt64, plannedSequence: [StroopTrialPlan], sequenceRulesRelaxed: Bool) {
        modeId = configuration.mode
        self.configuration = configuration
        self.seed = seed
        generatorVersion = StroopSequence.generatorVersion
        self.plannedSequence = plannedSequence
        self.sequenceRulesRelaxed = sequenceRulesRelaxed
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
        switch configuration {
        case .display: display = StroopDisplayData()
        case .realWorld: realWorld = StroopRealWorldData()
        }
    }

    /// Sessions are comparable only with the same key: drill, version, mode, the full mode configuration (palette, words,
    /// rule, distribution, ITI / interval, trial count, practice, timing version) and the generator version.
    public var comparabilityKey: String {
        var key = "\(StroopClap.drillId)|v\(StroopClap.version)|\(modeId.rawValue)|g\(generatorVersion)|"
            + StroopColor.allCases.map(\.word).joined(separator: ",")
        if let data = try? FocusJSON.encoder().encode(configuration) {
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325 // FNV-1a 64
            for byte in data {
                hash ^= UInt64(byte)
                hash = hash &* 0x0000_0100_0000_01b3
            }
            key += "|" + String(hash, radix: 16)
        }
        return key
    }
}

// MARK: Metrics (display mode; task metrics only, recomputed from the raw trials)

public struct StroopConditionMetrics: Sendable, Hashable {
    public var answered: Int
    public var correct: Int
    /// correct / answered; nil without answers.
    public var accuracy: Double?
    /// RTs of correct answers with a reliable onset and at least the anticipation threshold.
    public var rtCount: Int
    public var medianRTMs: Double?
    public var sdRTMs: Double?
    public var madRTMs: Double?
}

public struct StroopDisplayMetrics: Sendable, Hashable {
    /// Trials that were on screen.
    public var presented: Int
    public var answered: Int
    public var correct: Int
    public var incorrect: Int
    public var unansweredAtEnd: Int
    public var notPresentedAtEnd: Int
    public var cancelledByPause: Int
    public var aborted: Int
    public var uncertainOnset: Int
    /// Answered faster than the anticipation threshold (kept, excluded from RT metrics).
    public var belowAnticipationThreshold: Int
    public var accuracy: Double?
    public var match: StroopConditionMetrics
    public var conflict: StroopConditionMetrics
    /// Median conflict RT − median match RT. Descriptive only: not a classic Stroop interference score.
    public var medianRTDifferenceMs: Double?
    /// Actual share of conflict trials among the presented words.
    public var presentedConflictShare: Double?

    public init(trials: [StroopDisplayTrial], anticipationThresholdMs: Double) {
        let shown = trials.filter { $0.presentation != nil }
        let answeredTrials = trials.filter { $0.outcome == .answered }
        presented = shown.count
        answered = answeredTrials.count
        correct = answeredTrials.filter { $0.correct == true }.count
        incorrect = answered - correct
        unansweredAtEnd = trials.filter { $0.outcome == .unansweredAtEnd }.count
        notPresentedAtEnd = trials.filter { $0.outcome == .notPresentedAtEnd }.count
        cancelledByPause = trials.filter { $0.outcome == .cancelledByPause }.count
        aborted = trials.filter { $0.outcome == .aborted }.count
        uncertainOnset = shown.filter(\.onsetUncertain).count
        belowAnticipationThreshold = answeredTrials.filter { ($0.reactionTimeMs ?? .infinity) < anticipationThresholdMs }.count
        accuracy = answered > 0 ? Double(correct) / Double(answered) : nil
        func metrics(_ c: StroopCondition) -> StroopConditionMetrics {
            let a = answeredTrials.filter { $0.condition == c }
            let k = a.filter { $0.correct == true }
            let rts = k.filter { !$0.onsetUncertain }.compactMap(\.reactionTimeMs).filter { $0 >= anticipationThresholdMs }
            return StroopConditionMetrics(answered: a.count, correct: k.count, accuracy: a.isEmpty ? nil : Double(k.count) / Double(a.count),
                                          rtCount: rts.count, medianRTMs: Statistics.median(rts),
                                          sdRTMs: rts.count >= 2 ? Statistics.standardDeviation(rts) : nil,
                                          madRTMs: Statistics.medianAbsoluteDeviation(rts))
        }
        match = metrics(.congruent)
        conflict = metrics(.incongruent)
        if let m = match.medianRTMs, let c = conflict.medianRTMs { medianRTDifferenceMs = c - m }
        presentedConflictShare = shown.isEmpty ? nil : Double(shown.filter { $0.condition == .incongruent }.count) / Double(shown.count)
    }
}

// MARK: History

/// History of the drill, separated by mode (never ranked across modes). Task metrics and descriptive lines only.
public enum StroopHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: StroopMode
        public let activeSeconds: Double
        public let completed: Bool
        public let comparabilityKey: String
        /// Display mode.
        public let answered: Int?
        public let accuracy: Double?
        /// Real world: words shown for their whole interval (not interrupted by a pause, not skipped).
        public let presented: Int?
        public let planned: Int?
        public let feedback: StroopFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: StroopMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == StroopClap.drillId, let r = s.stroopClap, r.modeId == mode else { return nil }
            let metrics = r.display.map { d in
                StroopDisplayMetrics(trials: d.trials, anticipationThresholdMs: r.configuration.display?.anticipationThresholdMs ?? 100)
            }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, comparabilityKey: r.comparabilityKey,
                         answered: metrics?.answered, accuracy: metrics?.accuracy,
                         presented: r.realWorld?.regularPresentedCount, planned: r.realWorld?.plannedCount, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: StroopMode) -> String { mode == .display ? "Stroop Decision" : "Stroop Go/No-Go" }

    /// "45 Sekunden · 58 Antworten · 91 % richtig" (display) / "40 Sekunden · 28 von 28 Reizen vollständig gezeigt" (real world).
    public static func summary(_ e: Entry) -> String {
        let duration = "\(Int(e.activeSeconds.rounded())) Sekunden"
        if e.mode == .display, let answered = e.answered {
            let acc = e.accuracy.map { " · \(Int(($0 * 100).rounded()))\u{00A0}% richtig" } ?? ""
            return "\(duration) · \(answered) \(answered == 1 ? "Antwort" : "Antworten")\(acc)"
        }
        if let presented = e.presented, let planned = e.planned {
            return "\(duration) · \(presented) von \(planned) Reizen vollständig gezeigt"
        }
        return duration
    }

    /// True if `e` ran a different configuration than the newest entry of the same mode (not directly comparable).
    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
