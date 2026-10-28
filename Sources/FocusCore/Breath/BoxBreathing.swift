import Foundation

// BREATH-002 – Box Breathing. Phase B1: drill definition, breathing pattern and configuration as data on the shared
// breathwork engine (`BreathSequence`, `BreathSessionEngine`, `BreathSessionRun`, `BreathRecord`). No UI, no score.
// Science and limits: docs/BREATH_002_SCIENCE.md; architecture: docs/BREATH_002_ARCHITECTURE.md.
//
// Not yet in `DrillCatalog.breathwork` / `registry()`: that would show the card in the Breathwork tab (no screens
// before C1) and needs `NeuroResetTests`, which the design workshop is editing (B1 conflict note in the architecture doc).

public enum BoxBreathing {
    public static let drillId = "breath-box-breathing"
    /// Product code of the breathwork library.
    public static let code = "BREATH-002"
    public static let version = 1
    public static let name = "Box Breathing"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .breathRegulation,
        primarySkill: .arousalControl,
        secondarySkills: [],
        phase: .regulate,
        paradigm: .pacedBreathing,
        // Classification (Phase A, approved for B1):
        // - E1: small RCTs show short-term less perceived stress / state anxiety versus passive or no control, but no
        //   advantage over active comparators (mindfulness, prolonged exhalation; Balban 2023, McAllister 2026); HRV and
        //   cortisol mostly unchanged. Our implementation is not validated. No evidence for better concentration or
        //   cognitive performance – the tier must never be used for such wording.
        // - cognitiveCore, in the same "behavioral core drill" sense as BREATH-001 (no dedicated respiratory role).
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Conscious regulation of breathing through a guided, even rhythm of four phases: inhale, hold, "
                + "exhale, hold. Possible secondary benefit: short-term reduction of perceived stress.",
            rationale: "Breathwork drill for deliberate breath regulation. Small randomized trials report short-term reductions "
                + "of perceived stress and state anxiety compared with normal breathing or passive control; compared with "
                + "active practices (mindfulness, prolonged exhalation) no clear advantage was found, and HRV and cortisol were "
                + "mostly unchanged. Few, small, heterogeneous studies; no long-term data; our implementation not validated. "
                + "Breathing is not measured; the figure is a modelled guide. The CO2 tolerance test is not used (not validated, "
                + "no norms). No claim about concentration, attention or cognitive performance, CO2 tolerance, the nervous "
                + "system or any medical outcome. Timing values are design parameters, not a validated optimal dose.",
            references: [
                "Balban MY, Neri E, Kogon MM, et al. Brief structured respiration practices enhance mood and reduce physiological "
                    + "arousal. Cell Rep Med. 2023;4(1):100895. doi:10.1016/j.xcrm.2022.100895 (NCT05304000)",
                "Dujawara A, Ali K, Kumari S. Systematic Review of Randomised Controlled Trials Evaluating Box Breathing for "
                    + "Stress, Autonomic, and Clinical Outcomes. Appl Psychophysiol Biofeedback. 2026. doi:10.1007/s10484-026-09812-7",
                "McAllister MJ, Martaindale MH, Sutton N, Andersen JP. Box breathing and prolonged exhalation reduces markers of "
                    + "physiological stress reactivity in response to a virtual trier social stress test. Compr Psychoneuroendocrinol. "
                    + "2026. doi:10.1016/j.cpnec.2026.100360",
            ]
        ),
        safety: SafetyMetadata(
            loadedModalities: [],
            stopCriteria: [.meaningfulDizziness, .nausea, .unusualNeurologicalSymptoms, .worseningWellbeing],
            neverDuring: UnsafeContext.allCases,
            // Breath-specific signs stay here – `SafetyStopCriterion` is shared by all drills and stays unchanged.
            notes: "Short, relaxed holds without straining; no maximal breaths, no hyperventilation, no long or progressively "
                + "extended holds. Holds may be shortened or skipped at any time. On uncomfortable air hunger, dizziness, "
                + "light-headedness, tingling, shortness of breath or discomfort: breathe normally and end the exercise. Never "
                + "in or near water (`UnsafeContext` has no water case; it is shared by all drills and stays unchanged), not "
                + "directly after intense exertion. With heart, lung or airway conditions, in pregnancy or with a history of "
                + "panic attacks: seek medical advice first."
        ),
        nominalDurationSeconds: Int(BoxBreathingConfiguration.classicTargetSeconds),
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Breathing pattern

/// Four phases of one box cycle in milliseconds: INHALE → HOLD_FULL → EXHALE → HOLD_EMPTY. Design parameters (not a
/// validated dose), versioned. A hold of 0 s is skipped. Equal phases = the classic box; otherwise a custom rhythm.
public struct BoxPattern: Codable, Sendable, Hashable {
    public var version: Int
    public var inhaleMs: Double
    public var holdFullMs: Double
    public var exhaleMs: Double
    public var holdEmptyMs: Double

    public static let currentVersion = 1

    /// Allowed whole seconds per phase (Custom Box; docs/BREATH_002_SCIENCE.md §8): holds never longer than 6 s, never
    /// required (0 = skipped); inhale and exhale at least 3 s, so a cycle never exceeds 10 breaths per minute.
    public static let inhaleSeconds = 3...6
    public static let holdFullSeconds = 0...6
    public static let exhaleSeconds = 3...8
    public static let holdEmptySeconds = 0...6

    public init(inhaleMs: Double, holdFullMs: Double, exhaleMs: Double, holdEmptyMs: Double) {
        version = Self.currentVersion
        self.inhaleMs = inhaleMs
        self.holdFullMs = holdFullMs
        self.exhaleMs = exhaleMs
        self.holdEmptyMs = holdEmptyMs
    }

    /// Classic Box: 4 s inhale, 4 s hold, 4 s exhale, 4 s hold.
    public static let classic = BoxPattern(inhaleMs: 4000, holdFullMs: 4000, exhaleMs: 4000, holdEmptyMs: 4000)

    /// Custom Box from whole seconds; values outside the allowed ranges are clamped (never a longer hold than allowed).
    public static func custom(inhaleSeconds: Int, holdFullSeconds: Int, exhaleSeconds: Int, holdEmptySeconds: Int) -> BoxPattern {
        func ms(_ v: Int, _ r: ClosedRange<Int>) -> Double { Double(min(r.upperBound, max(r.lowerBound, v))) * 1000 }
        return BoxPattern(inhaleMs: ms(inhaleSeconds, Self.inhaleSeconds), holdFullMs: ms(holdFullSeconds, Self.holdFullSeconds),
                          exhaleMs: ms(exhaleSeconds, Self.exhaleSeconds), holdEmptyMs: ms(holdEmptySeconds, Self.holdEmptySeconds))
    }

    public var cycleMs: Double { inhaleMs + holdFullMs + exhaleMs + holdEmptyMs }

    /// All four phases equally long – only then is it a classic, equal-sided box.
    public var isEqualSided: Bool { inhaleMs == holdFullMs && holdFullMs == exhaleMs && exhaleMs == holdEmptyMs }

    public func durationMs(_ phase: BreathPhase) -> Double {
        switch phase {
        case .inhale: inhaleMs
        case .holdFull: holdFullMs
        case .exhale: exhaleMs
        case .holdEmpty: holdEmptyMs
        case .topUp: 0
        }
    }

    /// Modelled level: the inhale rises 0 → 1, the full hold stays at 1, the exhale falls 1 → 0, the empty hold stays at 0.
    /// Holds of 0 s are dropped by `BreathSequence`.
    public var sequence: BreathSequence {
        BreathSequence([
            BreathSegment(phase: .inhale, durationMs: inhaleMs, fromLevel: 0, toLevel: 1),
            BreathSegment(phase: .holdFull, durationMs: holdFullMs, fromLevel: 1, toLevel: 1),
            BreathSegment(phase: .exhale, durationMs: exhaleMs, fromLevel: 1, toLevel: 0),
            BreathSegment(phase: .holdEmpty, durationMs: holdEmptyMs, fromLevel: 0, toLevel: 0),
        ])
    }

    /// Structural rules: whole seconds inside the allowed ranges.
    public func validationIssues() -> [String] {
        var issues: [String] = []
        for (label, ms, range) in [("inhale", inhaleMs, Self.inhaleSeconds), ("hold after inhale", holdFullMs, Self.holdFullSeconds),
                                   ("exhale", exhaleMs, Self.exhaleSeconds), ("hold after exhale", holdEmptyMs, Self.holdEmptySeconds)] {
            let seconds = ms / 1000
            if seconds != seconds.rounded() { issues.append("\(label) must be whole seconds") }
            if !(Double(range.lowerBound)...Double(range.upperBound)).contains(seconds) {
                issues.append("\(label) must lie in \(range.lowerBound)…\(range.upperBound) s")
            }
        }
        return issues
    }
}

// MARK: Configuration

/// One box breathing session: pattern, target time (the session ends after the full cycle that reaches it), preparation
/// and the optional cues (off by default). Built only through `classic` / `custom`, so every value lies in its limits.
public struct BoxBreathingConfiguration: Codable, Sendable, Hashable {
    /// Classic Box: 3 minutes.
    public static let classicTargetSeconds: Double = 180
    /// Custom Box: 1–5 whole minutes (5 min = the longest studied daily dose).
    public static let customDurationMinutes = 1...5

    public private(set) var pattern: BoxPattern
    public private(set) var targetDurationSeconds: Double
    public var preparationSeconds: Int
    /// Optional, off by default.
    public var hapticCues: Bool
    /// Optional end sound, off by default.
    public var completionSound: Bool

    private init(pattern: BoxPattern, targetDurationSeconds: Double, preparationSeconds: Int, hapticCues: Bool, completionSound: Bool) {
        self.pattern = pattern
        self.targetDurationSeconds = targetDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.hapticCues = hapticCues
        self.completionSound = completionSound
    }

    /// Classic Box: 4-4-4-4 s, target 3 min.
    public static func classic(preparationSeconds: Int = 3, hapticCues: Bool = false, completionSound: Bool = false) -> Self {
        Self(pattern: .classic, targetDurationSeconds: classicTargetSeconds, preparationSeconds: preparationSeconds,
             hapticCues: hapticCues, completionSound: completionSound)
    }

    /// Custom Box: pattern from whole seconds (clamped), duration in whole minutes (clamped to 1…5). Defaults = Classic.
    public static func custom(inhaleSeconds: Int = 4, holdFullSeconds: Int = 4, exhaleSeconds: Int = 4, holdEmptySeconds: Int = 4,
                              durationMinutes: Int = 3, preparationSeconds: Int = 3, hapticCues: Bool = false,
                              completionSound: Bool = false) -> Self {
        let minutes = min(customDurationMinutes.upperBound, max(customDurationMinutes.lowerBound, durationMinutes))
        return Self(pattern: .custom(inhaleSeconds: inhaleSeconds, holdFullSeconds: holdFullSeconds, exhaleSeconds: exhaleSeconds,
                                     holdEmptySeconds: holdEmptySeconds),
                    targetDurationSeconds: Double(minutes) * 60, preparationSeconds: preparationSeconds,
                    hapticCues: hapticCues, completionSound: completionSound)
    }

    /// Full cycles needed to reach the target (never cuts a cycle), same rule as Daily Regulation.
    public var plannedCycles: Int {
        let cycle = pattern.cycleMs
        guard cycle > 0 else { return 0 }
        return max(1, Int((targetDurationSeconds * 1000 / cycle - 1e-9).rounded(.up)))
    }
}

// MARK: Texts (German UI copy; functional, no physiological claims)

/// BREATH-002 texts: phase words, mode names, safety (B1); DISCOVER, configuration and instructions in
/// BoxBreathingContent.swift (B2).
public enum BoxBreathingTexts {
    /// Short phase word (session, VoiceOver cue).
    public static func phaseName(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen"
        case .holdFull, .holdEmpty: "Halten"
        case .exhale: "Ausatmen"
        case .topUp: BreathTexts.phaseName(.topUp)
        }
    }

    /// Longer title, e.g. for the accessibility value: the two holds are told apart.
    public static func phaseTitle(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Ruhig einatmen"
        case .holdFull: "Halten nach dem Einatmen"
        case .exhale: "Ruhig ausatmen"
        case .holdEmpty: "Halten nach dem Ausatmen"
        case .topUp: BreathTexts.phaseTitle(.topUp)
        }
    }

    public static func announcement(_ phase: BreathPhase) -> String { phaseName(phase) }

    public static func phaseInstruction(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Atme ruhig durch die Nase ein – nicht bis zum Maximum."
        case .holdFull: "Halte den Atem locker, ohne zu pressen. Kehle und Schultern bleiben entspannt."
        case .exhale: "Atme ruhig und gleichmäßig aus."
        case .holdEmpty: "Bleib kurz ruhig, ohne zu pressen. Wird der Atemdrang unangenehm, atme früher wieder ein."
        case .topUp: BreathTexts.phaseInstruction(.topUp)
        }
    }

    public static func modeTitle(_ mode: BreathMode) -> String {
        switch mode {
        case .classicBox: "Classic Box"
        case .customBox: "Custom Box"
        case .quickReset, .dailyRegulation: BreathTexts.modeTitle(mode)
        }
    }

    public static func modeDescription(_ mode: BreathMode) -> String {
        switch mode {
        case .classicBox: "Vier gleich lange Phasen von je 4 Sekunden, etwa 3 Minuten. Die Übung endet nach einem vollständigen Zyklus."
        case .customBox: "Du stellst die vier Phasen und die Dauer selbst ein. Atempausen mit 0 Sekunden entfallen."
        case .quickReset, .dailyRegulation: BreathTexts.modeDescription(mode)
        }
    }

    public static let modeEvidence = "Box Breathing wurde in kleinen Studien als kurze Übung untersucht. Im Vergleich mit anderen "
        + "aktiven Atem- oder Achtsamkeitsübungen zeigte sich bisher kein klarer Vorteil."

    /// Title of a custom configuration whose phases differ: it is not an equal-sided box.
    public static let customRhythmTitle = "Eigener Rhythmus"

    public static let endNote = "Nach dem Trainingsziel wird der laufende Zyklus noch vollständig beendet, dann endet die Übung."

    /// e.g. "Einatmen 4 s · Halten 4 s · Ausatmen 4 s · Halten 4 s" (a skipped hold shows "0 s").
    public static func timing(_ p: BoxPattern) -> String {
        [(BreathPhase.inhale, p.inhaleMs), (.holdFull, p.holdFullMs), (.exhale, p.exhaleMs), (.holdEmpty, p.holdEmptyMs)]
            .map { "\(phaseName($0.0)) \(Int(($0.1 / 1000).rounded())) s" }
            .joined(separator: " · ")
    }

    public static let safetyItems = [
        "Übe sitzend oder liegend an einem sicheren Ort.",
        "Atme ruhig und nicht bis zum Maximum ein. Halte locker, ohne zu pressen.",
        "Du kannst jede Atempause jederzeit verkürzen oder auslassen.",
        "Bei unangenehmem Atemdrang, Schwindel, Benommenheit, Kribbeln, Atemnot oder Unwohlsein: normal weiteratmen und die Übung beenden.",
        "Nicht beim Autofahren, im oder am Wasser oder in anderen gefährlichen Situationen üben – und nicht direkt nach starker Anstrengung.",
        "Bei Herz-, Lungen- oder Atemwegserkrankungen, in der Schwangerschaft oder wenn du schon Panikattacken hattest: vorher ärztlich abklären.",
    ]

    public static var allUserFacing: [String] {
        let phases: [BreathPhase] = [.inhale, .holdFull, .exhale, .holdEmpty]
        let modes = BreathMode.modes(forDrill: BoxBreathing.drillId)
        let custom = BoxBreathingConfiguration.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2)
        return phases.flatMap { [phaseName($0), phaseTitle($0), announcement($0), phaseInstruction($0)] }
            + modes.flatMap { [modeTitle($0), modeDescription($0)] }
            + [modeEvidence, customRhythmTitle, endNote, timing(.classic)] + safetyItems
            + [subtitle, goal, possibleBenefit, equipment, durationTile, coreStatement, introDescription, whyFourPhasesTitle,
               whyFourPhases, selfRegulationTitle, selfRegulation, holdsTitle, holdsNote, evidenceNote, introNote, modeChoiceTitle,
               noScoreNote, designParameterNote, modesNote, skipped, unequalNote, sessionPending, figureNote, customTitle, durationTitle,
               instructionsDone, instructionsOpen, finishingNote, holdHint, holdHintSpoken,
               endExplanation(.classic()), endExplanation(custom), spokenPattern(custom.pattern)]
            + readyPoints + readySafety
            + [BoxPattern.classic, custom.pattern].flatMap { BoxBreathingInstructions.steps($0).flatMap { [$0.title] + $0.paragraphs } }
    }
}
