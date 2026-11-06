import Foundation

// BREATH-004 4-7-8 Breathing (B4.2, core only) – Breathwork → Sleep & Recovery. A structured slow-breathing technique
// that may support relaxation and preparing for sleep: inhale, a relaxed hold, a long exhale. Two fixed timings of the
// same ratio 4 : 7 : 8 (Classic 1 s per count, Gentle start 0.75 s per count), four full cycles, no progression, no score.
//
// Built on the shared phase engine (`BreathSequence` → `BreathSessionEngine` → `BreathSessionRun`) as the third
// phase-based breathwork drill – no second timer. The 7-s hold exists only in this explicit mode; the Box Breathing
// Custom limits (`BoxPattern`, holds ≤ 6 s) stay unchanged. One difference to BREATH-001/-002: after a pause the session
// does not continue inside the interrupted cycle (e.g. in the middle of a hold) but starts a new, full cycle
// (`restartsInterruptedCycle`); the full cycles done stay, the interrupted one never counts as completed.
//
// Science and limits: docs/BREATH_004_ARCHITECTURE.md §6–§7, §14.6. In `DrillCatalog.breathwork` and the only exercise
// of `BreathworkCategory.sleepRecovery` (B4.4); screens: FocusUI/Breathwork/FourSevenEightViews.swift (B4.3).

public enum FourSevenEight {
    public static let drillId = "breath-four-seven-eight"
    public static let version = 1
    public static let code = "BREATH-004"
    public static let name = "4-7-8 Breathing"
    /// Planned full cycles of both variants (v1: fixed, no option).
    public static let cycles = 4

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .breathRegulation,
        primarySkill: .arousalControl,
        secondarySkills: [],
        phase: .regulate,
        paradigm: .pacedBreathing,
        // Classification (B4.1, approved): E1 – few small studies with short-term effects (HRV, state anxiety); no
        // evidence of a sleep effect specific to 4-7-8, none for a superiority over other slow-breathing rhythms, none
        // that a 7-s hold is optimal. Our implementation is not validated. cognitiveCore as for BREATH-001/-002.
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Slow, structured breathing for winding down: a calm inhale, a relaxed hold, a long exhale in "
                + "the ratio 4 : 7 : 8. Possible secondary benefit: short-term relaxation as part of an evening routine.",
            rationale: "Breathwork drill for slow, paced breathing. Small studies report short-term changes (heart-rate "
                + "variability, state anxiety) after 4-7-8 breathing; a sleep effect specific to this technique is not "
                + "established, a comparison suggests other slow rhythms are at least as effective, and a 7-s hold is not "
                + "known to be optimal. The common instruction counts – the ratio matters, not the exact seconds; the "
                + "timings are design parameters. Breathing is not measured. No claim about falling asleep, the nervous "
                + "system, CO2, concentration or any medical outcome.",
            references: [
                "Vierra J, Boonla O, Prasertsri P. Effects of sleep deprivation and 4-7-8 breathing control on heart rate "
                    + "variability, blood pressure, blood glucose, and endothelial function in healthy young adults. Physiol "
                    + "Rep. 2022. doi:10.14814/phy2.15389",
                "Aktaş GK, Eskici İlgin V. The effect of deep breathing exercise and 4-7-8 breathing techniques applied to "
                    + "patients after bariatric surgery on anxiety and quality of life. Obes Surg. 2023;33(3):920–929.",
                "Zaccaro A, Piarulli A, Laurino M, et al. How breath-control can change your life: a systematic review on "
                    + "psycho-physiological correlates of slow breathing. Front Hum Neurosci. 2018;12:353. doi:10.3389/fnhum.2018.00353",
            ]
        ),
        safety: SafetyMetadata(
            loadedModalities: [],
            stopCriteria: [.meaningfulDizziness, .nausea, .unusualNeurologicalSymptoms, .worseningWellbeing],
            neverDuring: UnsafeContext.allCases,
            // Breath-specific signs stay here – `SafetyStopCriterion` is shared by all drills and stays unchanged.
            notes: "No maximal inhale, a relaxed hold without straining (never forced), a slow exhale without pressing. The "
                + "rhythm is an offer: shorten the hold or breathe normally at any time. Stop with dizziness, air hunger, "
                + "anxiety or discomfort and breathe normally. Sitting or lying only; never while driving, in or near water "
                + "or in unsafe situations. With respiratory or cardiovascular conditions, in pregnancy or when unsure, ask "
                + "a doctor first. After a pause the session restarts with a full cycle – never in the middle of a hold."
        ),
        nominalDurationSeconds: Int(FourSevenEightVariant.classic.cycleMs * Double(cycles) / 1000),
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

/// The two fixed timings of the same ratio 4 : 7 : 8 – different time scales of one count, not different techniques.
public enum FourSevenEightVariant: String, Codable, Sendable, CaseIterable {
    /// One count = 1 s: 4 / 7 / 8 s, 19 s per cycle.
    case classic
    /// "Ruhiger Einstieg", one count = 0.75 s: 3 / 5.25 / 6 s, 14.25 s per cycle.
    case gentle

    /// Seconds per count (the ratio stays 4 : 7 : 8).
    public var secondsPerCount: Double {
        switch self {
        case .classic: 1
        case .gentle: 0.75
        }
    }

    /// Counts of inhale, hold and exhale – the same for both variants.
    public static let counts = (inhale: 4.0, hold: 7.0, exhale: 8.0)

    public var inhaleMs: Double { Self.counts.inhale * secondsPerCount * 1000 }
    public var holdMs: Double { Self.counts.hold * secondsPerCount * 1000 }
    public var exhaleMs: Double { Self.counts.exhale * secondsPerCount * 1000 }
    public var cycleMs: Double { inhaleMs + holdMs + exhaleMs }

    /// Inhale 0 → 1, relaxed hold at the reached level, long exhale 1 → 0. The level is a modelled guide (figure),
    /// never a measured or a "maximal" breath.
    public var sequence: BreathSequence {
        BreathSequence([
            BreathSegment(phase: .inhale, durationMs: inhaleMs, fromLevel: 0, toLevel: 1),
            BreathSegment(phase: .holdFull, durationMs: holdMs, fromLevel: 1, toLevel: 1),
            BreathSegment(phase: .exhale, durationMs: exhaleMs, fromLevel: 1, toLevel: 0),
        ])
    }
}

/// One 4-7-8 session: variant, the fixed four cycles, preparation and the optional end cues (gong and haptics both off by
/// default, each switchable on its own).
public struct FourSevenEightConfiguration: Codable, Sendable, Hashable {
    public static let currentProtocolVersion = 1

    public private(set) var variant: FourSevenEightVariant
    public private(set) var cycles: Int
    public private(set) var protocolVersion: Int
    public var preparationSeconds: Int
    /// Optional haptic at every phase start (off by default).
    public var hapticCues: Bool
    /// Optional end gong (off by default; follows the silent switch).
    public var completionSound: Bool

    public init(variant: FourSevenEightVariant = .classic, preparationSeconds: Int = 3, hapticCues: Bool = false,
                completionSound: Bool = false) {
        self.variant = variant
        cycles = FourSevenEight.cycles
        protocolVersion = Self.currentProtocolVersion
        self.preparationSeconds = preparationSeconds
        self.hapticCues = hapticCues
        self.completionSound = completionSound
    }

    public var sequence: BreathSequence { variant.sequence }
    public var plannedTrainingMs: Double { Double(cycles) * variant.cycleMs }

    /// Empty for every configuration built through the initializer; catches decoded values outside the protocol.
    public func validationIssues() -> [String] {
        var issues: [String] = []
        if cycles != FourSevenEight.cycles { issues.append("cycles must be \(FourSevenEight.cycles)") }
        if preparationSeconds < 0 { issues.append("preparation must be >= 0 s") }
        if protocolVersion < 1 { issues.append("protocol version must be >= 1") }
        return issues
    }
}

/// A cycle interrupted by a pause (BREATH-004): it never counts as completed; the session continues with a new, full
/// cycle. Its guided time stays part of the actually guided breathing time.
public struct BreathInterruptedCycle: Codable, Sendable, Hashable {
    /// The interrupted cycle (1-based; the next cycle started anew has the same number).
    public var cycle: Int
    /// Phase in which the pause began.
    public var phase: BreathPhase
    /// Guided time of this cycle up to the pause (part of the actually guided time, not of a completed cycle).
    public var guidedMs: Double
    /// Session time at which the pause began.
    public var pausedAtSessionMs: Double

    public init(cycle: Int, phase: BreathPhase, guidedMs: Double, pausedAtSessionMs: Double) {
        self.cycle = cycle
        self.phase = phase
        self.guidedMs = guidedMs
        self.pausedAtSessionMs = pausedAtSessionMs
    }
}

// MARK: Texts (core minimum for B4.2; the complete wording follows in B4.3)

public enum FourSevenEightTexts {
    public static func variantTitle(_ v: FourSevenEightVariant) -> String {
        switch v {
        case .classic: "Klassisch"
        case .gentle: "Ruhiger Einstieg"
        }
    }

    /// Both variants as what they are: the same ratio on two time scales.
    public static func variantDescription(_ v: FourSevenEightVariant) -> String {
        switch v {
        case .classic: "Einatmen 4 · Halten 7 · Ausatmen 8 Sekunden – eine Zählzeit pro Sekunde."
        case .gentle: "Dasselbe Verhältnis 4 : 7 : 8, etwas schneller gezählt: 3 · 5,25 · 6 Sekunden."
        }
    }

    public static let durationText = "4 Zyklen · ca. 1 Min"
    public static let modeDescription = "Vier ruhige Zyklen: einatmen, locker halten, lang ausatmen – im Verhältnis 4 : 7 : 8."
    public static let modeEvidence = "4-7-8 wurde nur in wenigen kleinen Studien untersucht; eine besondere Wirkung auf das "
        + "Einschlafen ist nicht belegt."
    public static let endNote = "Nach vier vollständigen Zyklen endet die Übung; danach atmest du normal weiter."

    /// e.g. "4 s · 7 s · 8 s" / "3 s · 5,25 s · 6 s".
    public static func timing(_ v: FourSevenEightVariant) -> String {
        [v.inhaleMs, v.holdMs, v.exhaleMs].map { ms in
            let s = ms / 1000
            return (s == s.rounded() ? String(Int(s)) : String(format: "%.2f", s).replacingOccurrences(of: ".", with: ",")) + " s"
        }.joined(separator: " · ")
    }

    /// Phase words (also the VoiceOver cue, one per phase start).
    public static func spokenCue(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen"
        case .holdFull, .holdEmpty: "Halten"
        case .exhale: "Ausatmen"
        case .topUp: "Nachatmen"
        }
    }

    /// Whole seconds left in a phase (the session countdown), rounded up, at least 1.
    public static func secondsLeft(phase: BreathPhase, progress: Double, variant: FourSevenEightVariant) -> Int {
        let duration: Double = switch phase {
        case .inhale: variant.inhaleMs
        case .holdFull, .holdEmpty: variant.holdMs
        case .exhale: variant.exhaleMs
        case .topUp: 0
        }
        let remaining = duration * (1 - min(1, max(0, progress)))
        return max(1, Int((remaining / 1000 - 1e-9).rounded(.up)))
    }

    /// Shown in the pause before continuing (the next cycle starts anew).
    public static let pauseNote = "Atme zunächst ganz normal. Beim Fortsetzen beginnt ein neuer, vollständiger Zyklus."
}
