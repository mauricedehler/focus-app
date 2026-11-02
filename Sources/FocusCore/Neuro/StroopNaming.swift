import Foundation

// Neurodrill 04 – the Stroop module, variants A and C (variant B "Stroop Reaction" is the existing Stroop-Klatschen,
// unchanged). Same drill id (`StroopClap.drillId`); sessions of these variants are stored in `SessionRecord.stroopNaming`,
// so existing Stroop-Klatschen sessions (`stroopClap`) are untouched and read exactly as before.
//
// A. Stroop Classic: name the ink colour of each word (aloud or quietly), ignore the word meaning.
// C. Stroop Movement: the same while doing a simple, chosen movement (seated marching by default).
//
// Both: 3 s preparation, 30 words at a fixed 1 500 ms pace (45 s), 18 incongruent (60 %) / 12 congruent (40 %), a
// separate practice of 4 words first. The words come from the existing paced engine (`StroopPacedEngine`: absolute
// target times on the pause-aware active time, late frames and skipped words logged, a word interrupted by a pause is
// withdrawn and never shown again). Nothing about the answers or the movement is measured: no speech recognition, no
// hit rate, no reaction time, no dual-task index – only which words were shown and when, plus optional self-reports.

/// The three variants of the Stroop module and their classification (variant level; presentation and documentation only,
/// never stored in sessions). All train inhibitory control first and selective attention second; the demands name the
/// further control processes without claiming they are measured.
public enum StroopModuleVariant: String, Sendable, CaseIterable {
    case classic, reaction, movement

    public var primarySkill: AttentionSkill { .inhibitoryControl }
    public var secondarySkills: [AttentionSkill] { [.selectiveAttention] }
    public var demands: [String] {
        switch self {
        case .classic: ["Inhibitionskontrolle", "Selektive Aufmerksamkeit", "Regelbeibehaltung"]
        case .reaction: ["Inhibitionskontrolle", "Selektive Aufmerksamkeit", "Regelbeibehaltung", "Reaktionshemmung"]
        case .movement: ["Inhibitionskontrolle", "Selektive Aufmerksamkeit", "Regelbeibehaltung", "Kognitiv-motorische Koordination"]
        }
    }

    /// Variant of a stored session (nil for other drills): Reaction sessions are `stroopClap`, the others `stroopNaming`.
    public static func of(_ s: SessionRecord) -> StroopModuleVariant? {
        guard s.drill?.drillId == StroopClap.drillId else { return nil }
        if s.stroopClap != nil { return .reaction }
        switch s.stroopNaming?.variant {
        case .classic: return .classic
        case .movement: return .movement
        case nil: return nil
        }
    }
}

public enum StroopNamingVariant: String, Codable, Sendable, CaseIterable {
    case classic
    case movement
}

/// Movement of Stroop Movement. Seated marching is the default (safest).
public enum StroopMovement: String, Codable, Sendable, CaseIterable {
    case seatedMarching = "seated-marching"
    case standingMarching = "standing-marching"
    case shoulderCircles = "shoulder-circles"

    public static let defaultMovement = StroopMovement.seatedMarching
}

/// Variant plus (for Movement) the chosen movement – what the instructions and the ready screen are about.
public struct StroopNamingSelection: Codable, Sendable, Hashable {
    public var variant: StroopNamingVariant
    public var movement: StroopMovement?

    public init(variant: StroopNamingVariant, movement: StroopMovement? = nil) {
        self.variant = variant
        self.movement = variant == .movement ? (movement ?? .defaultMovement) : nil
    }

    public static let classic = StroopNamingSelection(variant: .classic)
}

public struct StroopNamingConfiguration: Codable, Sendable, Hashable {
    public var selection: StroopNamingSelection
    /// Version of this protocol (timing, counts, practice). Stored with every session.
    public var protocolVersion: Int
    /// Version of the sequence generator (`StroopNamingSequence`). Stored with every session.
    public var sequenceVersion: Int
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var stimulusIntervalMs: Double
    public var trialCount: Int
    public var incongruentTrials: Int
    public var congruentTrials: Int
    public var practiceTrials: Int
    public var practiceIntervalMs: Double
    public var practice: Bool
    public var rules: StroopSequenceRules
    public var palette: StroopPalette
    public var wordFontBasePoints: Double

    public static let currentProtocolVersion = 1

    public init(selection: StroopNamingSelection, practice: Bool = true) {
        self.selection = selection
        protocolVersion = Self.currentProtocolVersion
        sequenceVersion = StroopNamingSequence.version
        trainingDurationSeconds = 45
        preparationSeconds = 3
        relaxationSeconds = 10
        stimulusIntervalMs = 1500
        trialCount = 30
        incongruentTrials = 18
        congruentTrials = 12
        practiceTrials = 4
        practiceIntervalMs = 2500
        self.practice = practice
        rules = StroopSequenceRules(maxConditionRun: 3)
        palette = StroopPalette()
        wordFontBasePoints = 64
    }

    public var variant: StroopNamingVariant { selection.variant }
    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }
    /// 30 × 1 500 ms = 45 000 ms: the presentation phase fills the training exactly (no neutral tail).
    public var isConsistent: Bool {
        abs(Double(trialCount) * stimulusIntervalMs - trainingDurationMs) < 0.001 && incongruentTrials + congruentTrials == trialCount
    }
}

// MARK: Sequence

/// Main sequence: all 12 incongruent pairs once plus 6 from a balanced half (each word and ink at most twice), and the
/// 4 congruent pairs three times – so every ink colour appears 7–8 times and every word 7–8 times. Order: conditions
/// shuffled with runs ≤ 3, no immediate repetition of word or ink (existing `StroopSequence` arrangement). Same seed →
/// same sequence; different seeds → different sequences. Practice: 2 congruent + 2 incongruent, separate seed stream.
public enum StroopNamingSequence {
    public static let version = 1
    /// Documented sequence of the tests.
    public static let fixtureSeed: UInt64 = 0x5_7200_0004

    public static func main(seed: UInt64, configuration c: StroopNamingConfiguration) -> StroopSequence.Result {
        var rng = StroopRandom(seed: seed)
        var incongruent: [StroopStimulus] = []
        while incongruent.count + StroopStimulus.incongruentPairs.count <= c.incongruentTrials { incongruent += StroopStimulus.incongruentPairs }
        if incongruent.count < c.incongruentTrials {
            incongruent += StroopSequence.balancedDeck(&rng).prefix(c.incongruentTrials - incongruent.count)
        }
        var congruent: [StroopStimulus] = []
        while congruent.count < c.congruentTrials { congruent += StroopStimulus.congruentPairs }
        congruent = Array(congruent.prefix(c.congruentTrials))
        let conditions = Array(repeating: StroopCondition.congruent, count: c.congruentTrials)
            + Array(repeating: StroopCondition.incongruent, count: c.incongruentTrials)
        let (stimuli, relaxed) = StroopSequence.arrange(conditions: conditions, pool: congruent + incongruent, history: [],
                                                        rules: c.rules, rng: &rng)
        return StroopSequence.Result(trials: stimuli.enumerated().map { StroopTrialPlan(id: $0.offset, block: nil, stimulus: $0.element, mode: .display) },
                                     rulesRelaxed: relaxed)
    }

    public static func practice(seed: UInt64) -> [StroopTrialPlan] {
        StroopSequence.practice(seed: seed ^ 0x9E37_79B9, mode: .display, matches: 2, conflicts: 2)
    }
}

// MARK: Records

/// What was shown for one word (planned vs. actual). No answer, no correctness, no reaction time.
public struct StroopNamingTrialLog: Codable, Sendable, Hashable {
    public var id: Int
    public var word: StroopColor
    public var ink: StroopColor
    public var condition: StroopCondition
    /// Planned onset (active ms since the training start).
    public var plannedOffsetMs: Double
    public var presentation: PresentationTiming?
    public var presentationDelayMs: Double?
    /// Drawn more than one frame after its planned time.
    public var frameDelayed: Bool
    /// Never on screen (its interval passed before a frame could show it); not caught up.
    public var skipped: Bool
    /// A pause interrupted its interval: withdrawn, not shown again, not a regular presentation.
    public var pausedDuringPresentation: Bool

    public init(_ t: StroopPacedTrial) {
        id = t.id
        word = t.word
        ink = t.ink
        condition = t.condition
        plannedOffsetMs = t.plannedOffsetMs
        presentation = t.presentation
        presentationDelayMs = t.presentationDelayMs
        frameDelayed = t.frameDelayed
        skipped = t.skipped
        pausedDuringPresentation = t.pausedDuringPresentation
    }

    public var isRegularPresentation: Bool { presentation != nil && !skipped && !pausedDuringPresentation }
}

/// Timing summary of the shown words. `isReliable` is false when words were skipped or more than 10 % were drawn late
/// – the session then carries no seemingly precise timing data (the log stays, flagged).
public struct StroopNamingTiming: Codable, Sendable, Hashable {
    public var presented: Int
    public var regular: Int
    public var frameDelayed: Int
    public var skipped: Int
    public var pauseInterrupted: Int
    public var maxDelayMs: Double?
    public var isReliable: Bool

    public init(_ log: [StroopNamingTrialLog]) {
        presented = log.filter { $0.presentation != nil }.count
        regular = log.filter(\.isRegularPresentation).count
        frameDelayed = log.filter(\.frameDelayed).count
        skipped = log.filter(\.skipped).count
        pauseInterrupted = log.filter(\.pausedDuringPresentation).count
        maxDelayMs = log.compactMap(\.presentationDelayMs).max()
        isReliable = skipped == 0 && Double(frameDelayed) <= 0.1 * Double(max(1, presented))
    }
}

public enum StroopNamingAnswer: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partlyDifficult, oftenDifficult
}

public enum StroopNamingErrorEstimate: String, Codable, Sendable, CaseIterable {
    case none, oneOrTwo = "1-2", threeOrFour = "3-4", fiveOrMore = "5+", notSure = "not-sure"
}

/// Optional self-report. Unanswered stays nil – never 0. `movement` only for Stroop Movement.
public struct StroopNamingFeedback: Codable, Sendable, Hashable {
    public var naming: StroopNamingAnswer?
    public var movement: StroopNamingAnswer?
    /// 0…10.
    public var exertion: Int?
    public var errors: StroopNamingErrorEstimate?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(naming: StroopNamingAnswer?, movement: StroopNamingAnswer?, exertion: Int?, errors: StroopNamingErrorEstimate?,
                recordedAt: Date) {
        self.naming = naming
        self.movement = movement
        self.exertion = exertion.map { min(10, max(0, $0)) }
        self.errors = errors
        self.recordedAt = recordedAt
        isSelfReport = true
    }
}

/// Everything a Stroop Classic / Movement session stores (in `SessionRecord.stroopNaming`).
public struct StroopNamingRecord: Codable, Sendable, Hashable {
    public var variant: StroopNamingVariant
    public var movement: StroopMovement?
    public var configuration: StroopNamingConfiguration
    public var protocolVersion: Int
    public var sequenceVersion: Int
    public var seed: UInt64
    public var sequenceRulesRelaxed: Bool
    public var plannedCount: Int
    public var plannedIncongruent: Int
    public var plannedCongruent: Int
    public var trials: [StroopNamingTrialLog]
    public var timing: StroopNamingTiming?
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var practiceRuns: Int
    /// The shared colour check before practice / training (as in Stroop Reaction) and the colour-related accessibility
    /// settings at the start. Optional; never a colour-vision test.
    public var colorCheck: StroopColorCheck?
    public var colorContext: StroopColorContext?
    public var audioCues: [ConvergenceAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: StroopNamingFeedback?

    public init(configuration: StroopNamingConfiguration, seed: UInt64, sequence: StroopSequence.Result) {
        variant = configuration.variant
        movement = configuration.selection.movement
        self.configuration = configuration
        protocolVersion = configuration.protocolVersion
        sequenceVersion = configuration.sequenceVersion
        self.seed = seed
        sequenceRulesRelaxed = sequence.rulesRelaxed
        plannedCount = sequence.trials.count
        plannedIncongruent = sequence.trials.filter { $0.condition == .incongruent }.count
        plannedCongruent = sequence.trials.filter { $0.condition == .congruent }.count
        trials = []
        activeTrainingMs = 0
        pauses = []
        practiceRuns = 0
        audioCues = []
    }

    public var presentedIncongruent: Int { trials.filter { $0.presentation != nil && $0.condition == .incongruent }.count }
    public var presentedCongruent: Int { trials.filter { $0.presentation != nil && $0.condition == .congruent }.count }

    /// Comparable only with the same key: drill, variant, movement, protocol and sequence version and the configuration
    /// (practice and seed excluded – they do not change the training task).
    public var comparabilityKey: String {
        var c = configuration
        c.practice = true
        var key = "\(StroopClap.drillId)|\(variant.rawValue)|\(movement?.rawValue ?? "-")|p\(protocolVersion)|s\(sequenceVersion)"
        if let data = try? FocusJSON.encoder().encode(c) {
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

// MARK: History

public enum StroopNamingHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let variant: StroopNamingVariant
        public let movement: StroopMovement?
        public let activeSeconds: Double
        public let completed: Bool
        public let regular: Int
        public let planned: Int
        public let comparabilityKey: String
        public let feedback: StroopNamingFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], variant: StroopNamingVariant) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == StroopClap.drillId, let r = s.stroopNaming, r.variant == variant else { return nil }
            return Entry(id: s.id, date: s.createdAt, variant: r.variant, movement: r.movement, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, regular: r.trials.filter(\.isRegularPresentation).count, planned: r.plannedCount,
                         comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ v: StroopNamingVariant) -> String { v == .classic ? "Stroop Classic" : "Stroop Movement" }

    /// "45 Sekunden · 30 von 30 Wörtern vollständig gezeigt" (+ " · Sitzendes Marschieren").
    public static func summary(_ e: Entry) -> String {
        var s = "\(Int(e.activeSeconds.rounded())) Sekunden · \(e.regular) von \(e.planned) Wörtern vollständig gezeigt"
        if let m = e.movement { s += " · " + StroopNamingTexts.movementName(m) }
        return s
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.variant == e.variant }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
