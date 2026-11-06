import Foundation

// FOCUS Breathwork Library (03.11.2026): the four areas of the library opened by "Alle anzeigen". The grouping is
// presentation and navigation only – drill ids, modes, configurations and stored sessions are unchanged. Box Breathing
// belongs to Daily Regulation (a structured exercise of several minutes); the Physiologischer Seufzer appears in both
// Quick Reset (1–3 cycles) and Daily Regulation (5 minutes) with its two existing modes. 4-7-8 Breathing (BREATH-004,
// B4.4) is the first exercise of Sleep & Recovery.

public enum BreathworkCategory: String, CaseIterable, Sendable, Identifiable {
    case quickReset = "quick-reset"
    case dailyRegulation = "daily-regulation"
    case sleepRecovery = "sleep-recovery"
    case performanceActivation = "performance-activation"

    public var id: String { rawValue }

    public var number: String {
        switch self {
        case .quickReset: "01"
        case .dailyRegulation: "02"
        case .sleepRecovery: "03"
        case .performanceActivation: "04"
        }
    }

    public var title: String {
        switch self {
        case .quickReset: "Quick Reset"
        case .dailyRegulation: "Daily Regulation"
        case .sleepRecovery: "Sleep & Recovery"
        case .performanceActivation: "Performance & Activation"
        }
    }

    /// The area's purpose as approved (03.11.2026) – a description of use, no promised effect.
    public var goal: String {
        switch self {
        case .quickReset: "Kurzfristige Atemregulation"
        case .dailyRegulation: "Bewusste Atemregulation im Alltag"
        case .sleepRecovery: "Abendliche Entspannung und Vorbereitung auf den Schlaf"
        case .performanceActivation: "Bewusste Aktivierung und Vorbereitung auf anspruchsvolle Aufgaben"
        }
    }

    /// The existing modes of the area, in display order. Empty for areas without an implemented protocol yet – those
    /// show an empty state and offer no start.
    public var modes: [BreathMode] {
        switch self {
        case .quickReset: [.quickReset]
        case .dailyRegulation: [.dailyRegulation, .classicBox, .customBox]
        case .sleepRecovery: [.fourSevenEight]
        case .performanceActivation: []
        }
    }

    public var isAvailable: Bool { !modes.isEmpty }

    /// The empty state of an area without exercises yet (approved wording, 04.11.2026) – nil for areas with exercises.
    /// Announces planned content only: no exercise, duration or effect.
    public var upcoming: (title: String, text: String)? {
        switch self {
        case .quickReset, .dailyRegulation, .sleepRecovery: nil
        case .performanceActivation:
            ("Neue Inhalte in Vorbereitung",
             "Hier entstehen zukünftig Atemtechniken zur bewussten Aktivierung und Vorbereitung auf anspruchsvolle Aufgaben.")
        }
    }

    /// The breathing exercises (drills) behind the area's modes, without duplicates, in display order.
    public var drillIds: [String] {
        var seen = Set<String>()
        return modes.map(\.drillId).filter { seen.insert($0).inserted }
    }

    /// "1 Übung" / "3 Übungen" – the number of startable modes; nil for an empty area.
    public var countText: String? {
        switch modes.count {
        case 0: nil
        case 1: "1 Übung"
        default: "\(modes.count) Übungen"
        }
    }

    /// Duration line of a mode as on the existing cards (no invented times).
    public static func durationText(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "1–3 Zyklen"
        case .dailyRegulation: "5 Min"
        case .classicBox: "3 Min"
        case .customBox: "1–5 Min"
        case .fourSevenEight: FourSevenEightTexts.durationText
        }
    }

    /// Display title of a mode inside the library: the exercise, and for Box Breathing its variant.
    public static func modeTitle(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset, .dailyRegulation: PhysiologicalSigh.name
        case .classicBox: "\(BoxBreathing.name) – Classic"
        case .customBox: "\(BoxBreathing.name) – Custom"
        case .fourSevenEight: FourSevenEight.name
        }
    }
}
