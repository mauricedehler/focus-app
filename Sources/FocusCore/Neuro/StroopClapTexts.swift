import Foundation

/// German UI copy of Stroop-Klatschen, kept in the core so it can be checked for completeness and wording. Texts marked
/// "spec" are taken verbatim from the drill specification; all others are new wording that needs approval.
public enum StroopTexts {
    // MARK: Mode selection (spec)

    public static let displayTitle = "Display-Modus"
    public static let displaySubtitle = "Stroop Decision"
    public static let displayDescription = "Vergleiche Wort und Schriftfarbe und wähle so schnell und genau wie möglich die passende Antwort."
    public static let displayButton = "Display-Modus wählen"
    public static let realWorldTitle = "Realitätsmodus"
    public static let realWorldSubtitle = "Stroop Go/No-Go"
    public static let realWorldDescription = "Erkenne widersprüchliche Farbwörter und reagiere mit einer kontrollierten Klatschbewegung."
    public static let realWorldButton = "Realitätsmodus wählen"

    // MARK: Introduction (new)

    public static let introDescription = "Eine Stroop-basierte Entscheidungsaufgabe: Du vergleichst die Bedeutung eines Farbworts "
        + "mit seiner Schriftfarbe. Im Display-Modus entscheidest du zwischen MATCH und KONFLIKT, im Realitätsmodus klatschst "
        + "du nur bei einem Konflikt."
    public static let introNote = "Das ist nicht der klassische Stroop-Farbbenennungstest. Die App misst im Display-Modus "
        + "Antworten und Reaktionszeiten dieser Aufgabe, aber keine allgemeine Konzentrations- oder Hemmungsfähigkeit. "
        + "Im Realitätsmodus wird dein Klatschen nicht erfasst."

    // MARK: Display instructions (spec, one sentence per entry)

    public static let displayInstruction = [
        "Auf dem Bildschirm erscheinen Farbwörter.",
        "Manchmal stimmen das Wort und seine Schriftfarbe überein.",
        "Manchmal unterscheiden sie sich.",
        "Wenn Wort und Schriftfarbe übereinstimmen, tippe auf MATCH.",
        "Wenn sie nicht übereinstimmen, tippe auf KONFLIKT.",
        "Reagiere möglichst zügig, aber achte auf die richtige Entscheidung.",
    ]
    public static let exampleMatch = "Beispiel MATCH: das Wort ROT in roter Schrift."
    public static let exampleConflict = "Beispiel KONFLIKT: das Wort ROT in blauer Schrift."
    public static let displayPracticeNote = "Vor dem Training übst du mit 6 Wörtern. Bei einem Fehler zeigt dir die App, welche Antwort richtig gewesen wäre. Die Übung zählt nicht zum Training."

    // MARK: Real-world instructions (spec)

    public static let realWorldInstruction = """
        Stelle dein Smartphone oder Tablet stabil vor dir auf.

        Halte beide Hände frei.

        Auf dem Bildschirm erscheinen nacheinander Farbwörter.

        Wenn Wort und Schriftfarbe nicht übereinstimmen, klatsche einmal kontrolliert in deine Hände.

        Wenn sie übereinstimmen, lasse deine Hände ruhig.

        Du musst die Wörter nicht laut vorlesen.

        Konzentriere dich auf eine präzise, kontrollierte Reaktion.
        """
    public static var realWorldParagraphs: [String] { realWorldInstruction.components(separatedBy: "\n\n") }
    public static let realWorldPracticeNote = "Vor dem Training zeigt die App 6 langsame Übungswörter und blendet die richtige Reaktion ein. Die Übung zählt nicht zum Training."

    // MARK: Safety (real world: the spec's points as sentences; display: the applicable subset)

    public static let realWorldSafety = [
        "Klatsche kontrolliert und nicht übermäßig kräftig.",
        "Stelle das Gerät stabil auf.",
        "Trainiere nicht während des Gehens.",
        "Pausiere oder beende das Training bei Beschwerden.",
        "Setze dich nicht unnötig unter Leistungsdruck.",
    ]
    public static let displaySafety = [
        "Trainiere nicht während des Gehens.",
        "Pausiere oder beende das Training bei Beschwerden.",
        "Setze dich nicht unnötig unter Leistungsdruck.",
    ]

    // MARK: Practice

    /// Real-world practice: the correct reaction under the word (spec).
    public static func practiceHint(_ e: StroopExpected) -> String {
        switch e {
        case .clap, .conflict: "Einmal klatschen"
        case .withhold, .match: "Hände ruhig lassen"
        }
    }
    public static let practiceDoneTitle = "Übung abgeschlossen"
    public static let practiceDoneText = "Die Übung zählt nicht zum Training. Wenn du bereit bist, starte das Training – nach 3 Sekunden Vorbereitung beginnt die Trainingszeit."

    // MARK: Colour check (new; no colour-vision test)

    public static let colorCheckTitle = "Farben prüfen"
    public static let colorCheckText = "Die Übung setzt voraus, dass du die vier Schriftfarben auf diesem Bildschirm sicher unterscheiden kannst. Tippe für jedes Farbfeld den passenden Namen an."
    public static let colorCheckHint = "Die Farben waren auf diesem Bildschirm nicht eindeutig zu unterscheiden. Das ist keine Prüfung des Farbsehens und keine Diagnose. "
        + "Prüfe Helligkeit, Night Shift, True Tone und Farbfilter in den Bedienungshilfen. Wenn du die Farben grundsätzlich schwer unterscheiden kannst, ist diese Übung für dich weniger geeignet."
    public static let colorCheckPassed = "Alle vier Farben wurden richtig benannt."
    public static let colorSettingsWarning = "Auf deinem Gerät ist eine Einstellung aktiv, die Farben verändert (Farben umkehren oder Graustufen). Die Schriftfarben erscheinen dadurch anders als vorgesehen."

    // MARK: Cool-down (spec)

    public static let coolDownTitle = "Entspanne deinen Blick"
    public static let coolDownText = """
        Löse deinen Blick vom Bildschirm.

        Schließe deine Augen oder schaue entspannt in die Ferne.

        Lass deine Schultern locker und atme ruhig weiter.
        """

    // MARK: Feedback (spec)

    public static let ruleQuestion = "Wie gut konntest du die Regel umsetzen?"
    public static let demandQuestion = "Wie anspruchsvoll war die Übung?"

    public static func name(_ a: StroopRuleAnswer) -> String {
        switch a {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partly: "Teilweise"
        case .difficult: "Schwierig"
        }
    }

    public static func name(_ a: StroopDemandAnswer) -> String {
        switch a {
        case .easy: "Leicht"
        case .appropriate: "Angemessen"
        case .hard: "Schwer"
        case .tooHard: "Zu schwer"
        }
    }

    // MARK: Results (new)

    public static let rtNote = "Reaktionszeit = Zeit zwischen der geschätzten Darstellung des Worts und deiner Berührung. "
        + "Der tatsächliche Bildaufbau wird nicht direkt gemessen; die Werte sind vorläufig und keine Messung deiner Verarbeitungsgeschwindigkeit."
    public static let taskOnly = "Antworten und Reaktionszeiten beschreiben nur diese Aufgabe – keine Aussage über deine Konzentrations- oder Hemmungsfähigkeit."
    public static let differenceLabel = "Differenz der Mediane (Konflikt − Match)"
    public static let distributionNote = "Vollständige Zehnerblöcke enthalten genau 4 Match- und 6 Konflikt-Wörter. Weil die Anzahl der Wörter von deinem Tempo abhängt, "
        + "kann der letzte Block unvollständig sein – die gezeigte Verteilung ist dann nur näherungsweise 40/60."
    public static let realWorldNoMeasurement = "Die App erfasst kein Klatschen, nutzt kein Mikrofon und bewertet keine Bewegungen. "
        + "Gespeichert werden die gezeigten Wörter, die Trainingszeit und deine Rückmeldung."

    /// Every user-facing text (for wording checks).
    public static var allUserFacing: [String] {
        [displayTitle, displaySubtitle, displayDescription, displayButton, realWorldTitle, realWorldSubtitle, realWorldDescription,
         realWorldButton, introDescription, introNote, exampleMatch, exampleConflict, displayPracticeNote, realWorldInstruction,
         realWorldPracticeNote, practiceDoneTitle, practiceDoneText, colorCheckTitle, colorCheckText, colorCheckHint, colorCheckPassed,
         colorSettingsWarning, coolDownTitle, coolDownText, ruleQuestion, demandQuestion, rtNote, taskOnly, differenceLabel,
         distributionNote, realWorldNoMeasurement]
            + displayInstruction + realWorldSafety + displaySafety
    }
}
