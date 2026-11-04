import Foundation

// BREATH-003 Breath & Focus – a training family of its own inside the Breathwork tab: breath-based attention practice.
// Not a breathing technique: the natural breath is the anchor of the attention and is never paced, held or counted.
// First exercise: Interoceptive Focus (working title) – sit, notice the sensations of the natural breath, notice when the
// mind wanders and return calmly. Wandering is no error; noticing and returning is the practice.
//
// Time-based (preparation, training time, end) on the phase-free timer pattern (`PausableTimeline`) – none of the cyclic
// breathwork engine (`BreathSequence`, `BreathSessionEngine`, `BreathMode`) is used or changed. No score, no focus value.
// Science and limits: docs/BREATH_003_ARCHITECTURE.md §2 (final texts are checked against the original sources in B3.3).
//
// Not yet in `DrillCatalog.breathwork` / `registry()`: that is B3.4 (card, navigation, catalog).

/// The training family (presentation and navigation only – stored sessions reference the exercise's drill id).
public enum BreathFocusFamily {
    public static let id = "breath-focus"
    /// Working titles (E6), shown on the Breathwork card and the family page.
    public static let title = "Breath & Focus"
    public static let subtitle = "Trainiere deine Aufmerksamkeit mit deinem Atem."
    public static let exercises: [BreathFocusExercise] = BreathFocusExercise.allCases

    public static var isAvailable: Bool { !exercises.isEmpty }

    /// "1 Übung" / "3 Übungen"; nil while the family has no exercise.
    public static var countText: String? {
        switch exercises.count {
        case 0: nil
        case 1: "1 Übung"
        default: "\(exercises.count) Übungen"
        }
    }
}

/// One exercise of the family. Later exercises are further cases with their own drill and texts, sharing configuration,
/// engine, record and history.
public enum BreathFocusExercise: String, Codable, Sendable, CaseIterable {
    case interoceptiveFocus = "interoceptive-focus"

    public var drillId: String {
        switch self {
        case .interoceptiveFocus: InteroceptiveFocus.drillId
        }
    }

    public var drillVersion: Int {
        switch self {
        case .interoceptiveFocus: InteroceptiveFocus.version
        }
    }

    public var drill: DrillDefinition {
        switch self {
        case .interoceptiveFocus: InteroceptiveFocus.drill
        }
    }

    public var title: String {
        switch self {
        case .interoceptiveFocus: InteroceptiveFocus.name
        }
    }

    /// Short functional description – no promised effect.
    public var subtitle: String {
        switch self {
        case .interoceptiveFocus: "Aufmerksamkeit beim natürlichen Atem halten und zurückführen"
        }
    }

    /// Duration line for the family page: the default and the range of the allowed durations.
    public var durationText: String {
        let d = BreathFocusConfiguration.durationMinutes
        return "\(BreathFocusConfiguration.defaultDurationMinutes) Min · \(d.first ?? 0)–\(d.last ?? 0) Min wählbar"
    }

    /// The whole row as one VoiceOver sentence.
    public var accessibilitySummary: String {
        let d = BreathFocusConfiguration.durationMinutes
        return "\(title). \(subtitle). Standard \(BreathFocusConfiguration.defaultDurationMinutes) Minuten, "
            + "wählbar \(d.first ?? 0) bis \(d.last ?? 0) Minuten."
    }
}

/// BREATH-003 Interoceptive Focus (working title).
public enum InteroceptiveFocus {
    public static let drillId = "breath-interoceptive-focus"
    public static let version = 1
    public static let code = "BREATH-003"
    public static let name = "Interoceptive Focus"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .focusedAttention,
        primarySkill: .sustainedAttention,
        secondarySkills: [.focusRecovery],
        phase: .sustain,
        paradigm: .breathFocusedAttention,
        // Classification (B3.1, approved):
        // - E1: breath-focused attention is studied mainly as repeated practice over weeks, with small, heterogeneous
        //   effects on some attention measures; single sessions show small, inconsistent short-term effects. Our
        //   implementation is not validated. No transfer, no cognitive improvement and no medical outcome is claimed.
        // - cognitiveCore: a behavioural attention practice, no neuro drill.
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Attention regulation with the natural breath as anchor: sustaining attention on the sensations "
                + "of breathing, noticing mind-wandering and returning (focused attention). The breath is never paced, held "
                + "or counted.",
            rationale: "Attention practice informed by research on focused-attention meditation (cycle of mind-wandering, "
                + "awareness, shifting back and sustained focus) and interoceptive attention. Evidence comes mostly from "
                + "repeated practice over weeks, with small and heterogeneous effects; single sessions show small, "
                + "inconsistent short-term effects. No evidence that one session changes the brain or attention lastingly, "
                + "no validated optimal duration – 17 minutes is a design default inspired by a practice described by "
                + "Andrew Huberman. Nothing is measured; no focus value, no score. Not a treatment (no ADHD or medical "
                + "claims). Final texts are checked against the original sources before release.",
            references: [
                "Lutz A, Slagter HA, Dunne JD, Davidson RJ. Attention regulation and monitoring in meditation. Trends Cogn Sci. 2008.",
                "Hasenkamp W, Wilson-Mendenhall CD, Duncan E, Barsalou LW. Mind wandering and attention during focused "
                    + "meditation. NeuroImage. 2012.",
                "Basso JC, McHale A, Ende V, Oberlin DJ, Suzuki WA. Brief, daily meditation enhances attention, memory, mood, "
                    + "and emotional regulation in non-experienced meditators. Behav Brain Res. 2019.",
                "Leyland A, Rowse G, Emerson LM. Experimental effects of mindfulness inductions on self-regulation: systematic "
                    + "review and meta-analysis. Emotion. 2019.",
                "Garfinkel SN, Seth AK, Barrett AB, Suzuki K, Critchley HD. Knowing your own heart: distinguishing interoceptive "
                    + "accuracy from interoceptive awareness. Biol Psychol. 2015.",
                "Britton WB, Lindahl JR, Cooper DJ, Canby NK, Palitsky R. Defining and measuring meditation-related adverse "
                    + "effects in mindfulness-based programs. Clin Psychol Sci. 2021.",
            ]
        ),
        safety: SafetyMetadata(
            loadedModalities: [],
            stopCriteria: [.meaningfulDizziness, .nausea, .unusualNeurologicalSymptoms, .worseningWellbeing],
            neverDuring: UnsafeContext.allCases,
            // Practice-specific signs stay here – `SafetyStopCriterion` is shared by all drills and stays unchanged.
            notes: "Natural breathing only: no pacing, no holds, no deep or fast breathing. Eyes may stay open; open them and "
                + "stop at any time. Stop with anxiety, panic, a feeling of unreality, dizziness or any discomfort and breathe "
                + "normally. Attention to body signals can increase anxiety in people prone to panic; with a mental health "
                + "condition, clarify the practice with a professional first. Never while driving or in unsafe situations."
        ),
        nominalDurationSeconds: BreathFocusConfiguration.defaultDurationMinutes * 60,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: [],
        primaryTarget: .internalFocusControl,
        secondaryTargets: [.attentionStability, .focusRecovery]
    )
}

// MARK: Configuration

/// One session: exercise, training time (E2: 5 / 10 / 13 / 17 / 20 min, default 17), a calm preparation and the end
/// signal (E1: gong and haptic, both on). Built only through `init(exercise:durationMinutes:)` (nil outside the allowed
/// durations), so every stored value lies in its limits.
public struct BreathFocusConfiguration: Codable, Sendable, Hashable {
    /// Allowed training times in minutes (design parameters, not a validated dose).
    public static let durationMinutes = [5, 10, 13, 17, 20]
    /// Default: 17 minutes – inspired by a practice described by Andrew Huberman, not a validated optimal duration.
    public static let defaultDurationMinutes = 17
    /// Time to settle in and close the eyes before the training time starts (not training time).
    public static let defaultPreparationSeconds = 10
    public static let currentProtocolVersion = 1

    public private(set) var exercise: BreathFocusExercise
    public private(set) var protocolVersion: Int
    public private(set) var durationMinutes: Int
    public private(set) var preparationSeconds: Int
    /// End gong (respects the ring/silent switch and the volume – it is never forced).
    public var completionSound: Bool
    /// End haptic (works with the silent switch on, if the device and the system haptics setting allow it).
    public var completionHaptic: Bool

    public init?(exercise: BreathFocusExercise = .interoceptiveFocus, durationMinutes: Int = Self.defaultDurationMinutes,
                 completionSound: Bool = true, completionHaptic: Bool = true) {
        guard Self.durationMinutes.contains(durationMinutes) else { return nil }
        self.exercise = exercise
        protocolVersion = Self.currentProtocolVersion
        self.durationMinutes = durationMinutes
        preparationSeconds = Self.defaultPreparationSeconds
        self.completionSound = completionSound
        self.completionHaptic = completionHaptic
    }

    /// The default session: Interoceptive Focus, 17 minutes, gong and haptic.
    public static let standard = BreathFocusConfiguration()!

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { Double(durationMinutes) * 60_000 }

    /// Empty for every configuration built through the initializer; catches decoded values outside the limits.
    public func validationIssues() -> [String] {
        var issues: [String] = []
        if !Self.durationMinutes.contains(durationMinutes) { issues.append("duration must be one of \(Self.durationMinutes) min") }
        if preparationSeconds < 0 { issues.append("preparation must be >= 0 s") }
        if protocolVersion < 1 { issues.append("protocol version must be >= 1") }
        return issues
    }
}
