import Foundation

// Neuro Library 2.0, Step D: the content of the premium exercise detail page, as data per drill (CLAUDE.md: drills as
// data, not hard-coded screens). One profile per drill that has the new page; drills without a profile keep their
// previous introduction. Texts follow the user-facing language rule (no anatomy terms, no effect promises); durations
// come from the drill's real configuration, never invented.

public struct ExerciseProfile: Sendable, Hashable {
    public struct Fact: Sendable, Hashable {
        /// SF Symbol name of the small icon above the label.
        public let symbol: String
        public let label: String
        public let value: String
    }

    public let drillId: String
    public let title: String
    public let subtitle: String
    public let facts: [Fact]
    /// "Warum ist das wichtig?" – what the exercise trains directly, and what is not (yet) shown.
    public let why: String
    /// What the app measures and stores (the drill's existing note, unchanged).
    public let measurementNote: String

    public static func profile(for drillId: String) -> ExerciseProfile? { all[drillId] }

    public static let all: [String: ExerciseProfile] = [PreciseSaccades.drillId: saccades]

    /// Präzise Sakkaden. Duration: the training time of both modes' default configuration (the same 30 s; the ready
    /// screen shows the 3 s preparation separately).
    public static let saccades = ExerciseProfile(
        drillId: PreciseSaccades.drillId,
        title: "Präzise Sakkaden",
        subtitle: "Schnelle, präzise Blicksprünge",
        facts: [
            Fact(symbol: "scope", label: "Ziel", value: "Visuelle Präzision und Blickkontrolle"),
            Fact(symbol: "eye", label: "System", value: "Visuelles und okulomotorisches System"),
            Fact(symbol: "clock", label: "Dauer", value: durationText(seconds: [DisplaySaccadeConfiguration().trainingDurationSeconds,
                                                                                 RealWorldSaccadeConfiguration().trainingDurationSeconds])),
        ],
        // Text approved by the user (31.10.2026); paragraphs separated by a blank line.
        why: "Sakkaden sind schnelle Augenbewegungen, mit denen du deinen Blick gezielt von einem Punkt zum nächsten lenkst – "
            + "beispielsweise beim Lesen oder im Sport.\n\n"
            + "In dieser Übung trainierst du kontrollierte Blickwechsel und die anschließende ruhige Fixation.\n\n"
            + "Ob dieses Training auch deine allgemeine Konzentration verbessert, ist wissenschaftlich noch nicht ausreichend geklärt.",
        measurementNote: "Ohne Eye-Tracking misst die App keine Augenbewegungen. Gespeichert werden nur Trainingsparameter und deine Rückmeldung."
    )

    /// "30 Sekunden" when every mode lasts the same, otherwise "30–60 Sekunden".
    static func durationText(seconds: [Double]) -> String {
        let values = seconds.map { Int($0.rounded()) }
        guard let low = values.min(), let high = values.max() else { return "" }
        let unit = high == 1 ? "Sekunde" : "Sekunden"
        return low == high ? "\(low) \(unit)" : "\(low)–\(high) \(unit)"
    }
}
