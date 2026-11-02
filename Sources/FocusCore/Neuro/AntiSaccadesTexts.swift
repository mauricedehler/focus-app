import Foundation

/// German UI copy of Neurodrill 09 – Anti-Sakkaden. "Spec" = wording of the product briefing; "new" = added for the app
/// (to be approved).
public enum AntiSaccadeTexts {
    // MARK: Modes (new)

    public static let displayTitle = "Display-Modus"
    public static let realWorldTitle = "Realitätsmodus"
    public static let displaySubtitle = "Display-Training"
    public static let realWorldSubtitle = "Realitäts-Training mit Partner"
    public static let displayDescription = "Fixiere den grünen Punkt in der Mitte. Dreht sich ein äußerer Punkt, schaust du "
        + "bewusst zum anderen, ruhigen Punkt – und zurück zur Mitte."
    public static let realWorldDescription = "Eine zweite Person hält zwei Finger links und rechts. Bewegt sich ein Finger, "
        + "schaust du zum gegenüberliegenden Finger – und zurück zur Mitte."

    // MARK: DISCOVER / UNDERSTAND (new, within the spec limits)

    public static let introDescription = "Bei dieser Übung tust du bewusst das Gegenteil dessen, was dein Blick automatisch "
        + "tun will: Bewegt sich etwas am Rand, schaust du nicht hin, sondern zur Gegenseite."
    public static let introScience = "Die Anti-Sakkaden-Aufgabe ist ein etabliertes Forschungsparadigma für die Hemmung "
        + "reizgesteuerter Blickbewegungen. Hier dient sie als Übung; ein Effekt auf Konzentration oder Selbstkontrolle im "
        + "Alltag ist damit nicht nachgewiesen."
    public static let introNote = "Die App misst deine Augenbewegungen nicht – keine Trefferquote, keine Reaktionszeit, kein "
        + "Score. Gespeichert werden Übungszeit, die gezeigten Reize und auf Wunsch deine eigene Einschätzung."

    // MARK: Display instructions (spec, steps 1–5)

    public static let displaySteps = [
        "Fixiere den grünen Punkt in der Mitte.",
        "Einer der äußeren Punkte beginnt kurz zu rotieren.",
        "Bewege deinen Blick bewusst zum gegenüberliegenden, nicht bewegten Punkt.",
        "Führe deinen Blick zum Mittelpunkt zurück.",
        "Warte auf den nächsten Reiz.",
    ]
    /// New: landscape and practice.
    public static let displayNote = "Das Training läuft im Querformat. Halte das Smartphone bequem vor dich, etwa in "
        + "Lesedistanz. Vor dem Training gibt es eine kurze Übungsrunde mit Hinweis auf die richtige Seite."

    // MARK: Real-world instructions (spec, steps 1–6)

    public static let realWorldSteps = [
        "Setze dich aufrecht und entspannt hin.",
        "Halte deinen Kopf möglichst ruhig.",
        "Lass zwei Finger oder Zielpunkte links und rechts positionieren.",
        "Eine zweite Person gibt die Reize.",
        "Bewegt sich ein Finger, schau bewusst zum gegenüberliegenden Finger.",
        "Führe deinen Blick anschließend zur Mitte zurück.",
    ]
    /// New: partner guidance and the limitation without a partner.
    public static let partnerNote = "So gibt deine Partnerin oder dein Partner die Reize: beide Zeigefinger etwa schulterbreit "
        + "vor dein Gesicht halten, in unregelmäßigen Abständen einen Finger kurz bewegen, mal links, mal rechts – nicht "
        + "immer dieselbe Seite."
    public static let noPartnerNote = "Ohne zweite Person funktioniert der Realitätsmodus nicht: Wenn du die Reize selbst "
        + "gibst, weißt du vorher, welche Seite kommt. Nutze dann den Display-Modus."
    public static let realWorldNoRating = "Der Realitätsmodus wird nicht bewertet: kein Eye-Tracking, keine Fehlerzahl."

    // MARK: Safety (spec)

    public static let safety = [
        "Beginne im Sitzen.",
        "Wähle einen angenehmen Blickbewegungsumfang.",
        "Keine maximalen Augenrotationen.",
        "Halte den Kopf locker und möglichst ruhig.",
        "Normales Blinzeln ist erlaubt.",
        "Bei Schmerzen, Schwindel, Doppelbildern oder anderen Beschwerden beende die Übung.",
    ]
    public static var safetyItems: [String] { safety + [NeuroSafety.recurringDoubleVision, NeuroSafety.urgent] }

    // MARK: Training (new)

    public static let practiceTitle = "Übungsrunde"
    public static let practiceIntro = "Vier langsame Reize. Der Pfeil zeigt dir, wohin du schauen sollst."
    public static func practiceHint(_ target: SaccadeSide) -> String {
        target == .left ? "← Schau nach links" : "Schau nach rechts →"
    }
    public static let practiceDoneTitle = "Übungsrunde beendet"
    public static let practiceDoneText = "Im Training gibt es keinen Pfeil mehr: Schau bei jeder Drehung zur Gegenseite und dann zurück zur Mitte."
    public static let realWorldInstruction = "Partner bewegt einen Finger – schau zum anderen Finger, dann zurück zur Mitte."

    // MARK: Cool-down (new)

    public static let coolDownTitle = "Entspanne deinen Blick"
    public static let coolDownText = "Schau entspannt geradeaus in die Ferne und blinzle ein paar Mal."

    // MARK: Feedback (spec)

    public static let mistakesQuestion = "Wie häufig hast du versehentlich zum bewegten Ziel geschaut?"
    public static func name(_ e: AntiSaccadeMistakeEstimate) -> String {
        switch e {
        case .never: "Keinmal"
        case .oneOrTwo: "1–2 Mal"
        case .threeOrFour: "3–4 Mal"
        case .fiveOrMore: "5 Mal oder häufiger"
        case .notSure: "Nicht sicher"
        }
    }
    public static let selfReportNote = "Eine Selbsteinschätzung, freiwillig – die App zählt keine Fehler und misst keine "
        + "Reaktionszeit."
    public static let displayNoMeasurement = "Gespeichert werden Übungszeit, gezeigte Reize und deine Selbsteinschätzung. "
        + "Deine Augenbewegungen werden nicht gemessen."
    public static let lateNote = "Einzelne Reize wurden verspätet dargestellt oder durch eine Pause unterbrochen; sie sind "
        + "in den Daten gekennzeichnet."

    public static var allUserFacing: [String] {
        [displayTitle, realWorldTitle, displaySubtitle, realWorldSubtitle, displayDescription, realWorldDescription,
         introDescription, introScience, introNote, displayNote, partnerNote, noPartnerNote, realWorldNoRating, practiceTitle,
         practiceIntro, practiceDoneTitle, practiceDoneText, realWorldInstruction, coolDownTitle, coolDownText, mistakesQuestion,
         selfReportNote, displayNoMeasurement, lateNote]
            + displaySteps + realWorldSteps + safety
            + [practiceHint(.left), practiceHint(.right)] + AntiSaccadeMistakeEstimate.allCases.map(name)
    }
}
