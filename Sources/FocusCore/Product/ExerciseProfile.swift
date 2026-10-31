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

    /// One numbered point of the REMEMBER screen (Step E4). `isSafety`: the stop criteria (warm-gold safety accent).
    public struct ReminderPoint: Sendable, Hashable {
        public let label: String
        public let text: String
        public let isSafety: Bool
    }

    public let drillId: String
    public let title: String
    public let subtitle: String
    public let facts: [Fact]
    /// "Warum ist das wichtig?" – what the exercise trains directly, and what is not (yet) shown.
    public let why: String
    /// What the app measures and stores (the drill's existing note, unchanged).
    public let measurementNote: String
    /// REMEMBER points per mode raw value (approved texts, exact); empty = no REMEMBER screen (ready screen instead).
    public let reminders: [String: [ReminderPoint]]

    public func reminder(mode: String) -> [ReminderPoint]? { reminders[mode].flatMap { $0.isEmpty ? nil : $0 } }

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
        measurementNote: "Ohne Eye-Tracking misst die App keine Augenbewegungen. Gespeichert werden nur Trainingsparameter und deine Rückmeldung.",
        // REMEMBER texts approved by the user (31.10.2026), checked against the protocol texts; point 03 is the
        // protocol's stop sentence unchanged (SaccadeTexts.safety), so REMEMBER and READY never differ.
        reminders: [
            SaccadeMode.display.rawValue: [
                ReminderPoint(label: "Haltung", text: "Halte das Gerät im Querformat etwa 50–60 cm vor dir. Halte deinen Kopf entspannt und möglichst ruhig.",
                              isSafety: false),
                ReminderPoint(label: "Ausführung", text: "Wechsle erst zum anderen Punkt, wenn du das Ziel scharf und sauber siehst. Du bestimmst den "
                              + "Rhythmus – Präzision ist wichtiger als Geschwindigkeit.", isSafety: false),
                ReminderPoint(label: "Sicherheit", text: stopSentence, isSafety: true),
            ],
            SaccadeMode.realWorld.rawValue: [
                ReminderPoint(label: "Vorbereitung", text: "Strecke beide Arme nach vorne, die Daumen nach oben. Die Daumennägel sind auf Augenhöhe, "
                              + "etwa 20–25 cm auseinander.", isSafety: false),
                ReminderPoint(label: "Ausführung", text: "Wechsle erst zum anderen Daumennagel, wenn du das Ziel klar und scharf siehst – in deinem "
                              + "eigenen Tempo. Halte den Kopf ruhig, ohne den Nacken anzuspannen.", isSafety: false),
                ReminderPoint(label: "Sicherheit", text: stopSentence, isSafety: true),
            ],
        ]
    )

    /// The saccade protocol's stop sentence (identical to `SaccadeTexts.safety`, tested).
    static let stopSentence = "Beende die Übung bei Schwindel, Doppelbildern, Kopfschmerzen oder deutlichen Augenbeschwerden."

    /// "30 Sekunden" when every mode lasts the same, otherwise "30–60 Sekunden".
    static func durationText(seconds: [Double]) -> String {
        let values = seconds.map { Int($0.rounded()) }
        guard let low = values.min(), let high = values.max() else { return "" }
        let unit = high == 1 ? "Sekunde" : "Sekunden"
        return low == high ? "\(low) \(unit)" : "\(low)–\(high) \(unit)"
    }
}
