import Foundation

/// German UI copy of the Stroop module (variants overview, Stroop Classic, Stroop Movement). "Spec" = wording of the
/// product briefing; "new" = added for the app (to be approved). Stroop Reaction keeps its existing `StroopTexts`.
public enum StroopNamingTexts {
    // MARK: Variants overview (spec)

    public static let overviewTitle = "Variante wählen"
    public static let classicTitle = "Stroop Classic"
    public static let classicSubtitle = "Farbkontrolle"
    public static let reactionTitle = "Stroop Reaction"
    public static let reactionSubtitle = "Reaktionshemmung"
    public static let movementTitle = "Stroop Movement"
    public static let movementSubtitle = "Denken & Bewegung"
    /// New: one line per card.
    public static let classicCard = "Benenne die Schriftfarbe jedes Wortes – laut oder leise. Keine Tasten, kein Klatschen."
    public static let reactionCard = "Das bekannte Stroop-Klatschen: Entscheidung per Taste oder Klatschen bei Konflikt."
    public static let movementCard = "Benenne die Schriftfarbe und führe dabei eine einfache, ruhige Bewegung aus."
    public static let overviewNote = "Die drei Varianten haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen."

    // MARK: DISCOVER / UNDERSTAND (spec)

    public static let explanation = "Bei der Stroop-Aufgabe musst du die Schriftfarbe beachten und die Bedeutung des "
        + "geschriebenen Wortes ignorieren. In der Bewegungsvariante führst du zusätzlich eine kontrollierte Bewegung aus."
    public static let discover = "Du trainierst eine Aufgabe, bei der geschriebene Wörter und ihre Schriftfarben miteinander in Konflikt stehen können."
    public static let understand = "Benenne die Farbe, in der das Wort geschrieben ist. Ignoriere die Bedeutung des Wortes."
    public static let movementUnderstand = "Führe zusätzlich eine einfache Bewegung aus. Behalte die Farbregel bei, auch wenn "
        + "deine Aufmerksamkeit zwischen Bewegung und Bildschirm aufgeteilt wird."
    public static let scienceNote = "Die Aufgabe beansprucht kognitive Kontrollprozesse. Eine Verbesserung der allgemeinen "
        + "Konzentrationsfähigkeit durch dieses Training ist nicht garantiert."
    /// New: example and what is (not) recorded.
    public static let example = "Beispiel: Das Wort GRÜN ist rot geschrieben – richtig ist „Rot“."
    public static let sayItNote = "Sprich die Farbe laut oder leise aus. Die App hört nicht zu und bewertet deine Antworten nicht."
    public static let noMeasurement = "Gespeichert wird nur, welche Wörter wann gezeigt wurden, und auf Wunsch deine "
        + "Selbsteinschätzung. Keine Spracherkennung, keine Trefferquote, keine Reaktionszeit, keine Bewegungsmessung."
    /// New: note of the module introduction (replaces the Stroop-Klatschen-only note there; that text stays unchanged
    /// for Stroop Reaction).
    public static let moduleNote = "Stroop Reaction misst im Display-Modus Antworten und Reaktionszeiten dieser Aufgabe – "
        + "keine allgemeine Konzentrations- oder Hemmungsfähigkeit. Stroop Classic und Stroop Movement messen nichts: keine "
        + "Spracherkennung, keine Trefferquote, keine Bewegungsmessung."
    public static let colorNote = "Die Schriftfarbe ist hier der eigentliche Reiz. Wenn du Rot, Grün, Blau und Gelb nicht "
        + "sicher unterscheiden kannst, ist diese Variante möglicherweise nicht geeignet."

    // MARK: Movement (spec)

    public static func movementName(_ m: StroopMovement) -> String {
        switch m {
        case .seatedMarching: "Sitzendes Marschieren"
        case .standingMarching: "Stehendes Marschieren"
        case .shoulderCircles: "Schulterkreise"
        }
    }

    public static func movementDescription(_ m: StroopMovement) -> String {
        switch m {
        case .seatedMarching: "Im Sitzen abwechselnd ein Knie leicht anheben."
        case .standingMarching: "Langsame Schritte auf der Stelle. Nur wenn du sicher stehst."
        case .shoulderCircles: "Kleine, kontrollierte Kreise mit den Schultern."
        }
    }

    public static let movementChoiceTitle = "Bewegung wählen"
    public static let movementDefaultNote = "Standard: Sitzendes Marschieren."

    // MARK: Safety (spec)

    public static let safety = [
        "Bewege dich langsam und kontrolliert, in deinem eigenen Tempo.",
        "Du kannst die Bewegung jederzeit verkleinern oder pausieren.",
        "Bei Schwindel, Schmerzen, Gleichgewichtsproblemen oder anderen Beschwerden brich die Übung ab.",
        "Nicht während des Autofahrens oder bei Tätigkeiten, bei denen geteilte Aufmerksamkeit gefährlich wäre.",
    ]
    /// New: classic safety (no movement).
    public static let classicSafety = [
        "Setze dich bequem hin und halte das Smartphone in angenehmer Lesedistanz.",
        "Bei Kopfschmerzen, Augenbeschwerden oder anderen Beschwerden beende die Übung.",
        "Nicht während des Autofahrens oder bei Tätigkeiten, bei denen geteilte Aufmerksamkeit gefährlich wäre.",
    ]
    public static let standingNote = "Stehendes Marschieren nur mit sicherem Stand, etwas zum Festhalten in Reichweite und freiem Platz um dich herum."
    public static let noForcedExercise = "Keine Kniebeugen, keine Liegestütze, keine vorgegebene Geschwindigkeit."
    public static func safetyItems(_ s: StroopNamingSelection) -> [String] {
        switch s.variant {
        case .classic: classicSafety
        case .movement: safety + [noForcedExercise] + (s.movement == .standingMarching ? [standingNote] : [])
        }
    }

    // MARK: Training (new)

    public static let practiceTitle = "Übung"
    public static let practiceIntro = "Vier langsame Wörter, mit Hinweis auf die richtige Farbe. Danach startet das Training."
    public static func colorName(_ c: StroopColor) -> String {
        switch c {
        case .red: "Rot"
        case .blue: "Blau"
        case .green: "Grün"
        case .yellow: "Gelb"
        }
    }
    public static func practiceHint(_ ink: StroopColor) -> String { "Sag: \(colorName(ink))" }
    public static let practiceDoneTitle = "Übung beendet"
    public static let practiceDoneText = "Im Training gibt es keinen Hinweis: Benenne bei jedem Wort nur die Schriftfarbe."
    public static let wordAccessibilityLabel = "Farbwort"

    // MARK: Cool-down (new)

    public static let coolDownTitle = "Komm zur Ruhe"
    public static let coolDownText = "Beende die Bewegung, atme ruhig und lass den Blick entspannt in die Ferne gehen."

    // MARK: Feedback (spec)

    public static let namingQuestion = "Wie gut konntest du die Schriftfarben benennen?"
    public static let movementQuestion = "Wie gut konntest du die Bewegung gleichzeitig ausführen?"
    public static let exertionQuestion = "Wie anstrengend war die Aufgabe?"
    public static let errorsQuestion = "Wie viele Fehler hast du ungefähr bemerkt?"
    public static let selfReportNote = "Alle Antworten sind freiwillige Selbsteinschätzungen – keine Trefferquote, keine Messung."
    public static let timingNote = "Einzelne Wörter wurden verspätet gezeigt, übersprungen oder durch eine Pause unterbrochen; sie sind in den Daten gekennzeichnet."

    public static func name(_ a: StroopNamingAnswer) -> String {
        switch a {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partlyDifficult: "Teilweise schwierig"
        case .oftenDifficult: "Häufig schwierig"
        }
    }

    public static func name(_ e: StroopNamingErrorEstimate) -> String {
        switch e {
        case .none: "Keine"
        case .oneOrTwo: "1–2"
        case .threeOrFour: "3–4"
        case .fiveOrMore: "5 oder mehr"
        case .notSure: "Nicht sicher"
        }
    }

    public static var allUserFacing: [String] {
        [overviewTitle, classicTitle, classicSubtitle, reactionTitle, reactionSubtitle, movementTitle, movementSubtitle,
         classicCard, reactionCard, movementCard, overviewNote, explanation, discover, understand, movementUnderstand,
         scienceNote, example, sayItNote, noMeasurement, moduleNote, colorNote, movementChoiceTitle, movementDefaultNote, standingNote,
         noForcedExercise, practiceTitle, practiceIntro, practiceDoneTitle, practiceDoneText, wordAccessibilityLabel,
         coolDownTitle, coolDownText, namingQuestion, movementQuestion, exertionQuestion, errorsQuestion, selfReportNote, timingNote]
            + safety + classicSafety
            + StroopMovement.allCases.flatMap { [movementName($0), movementDescription($0)] }
            + StroopNamingAnswer.allCases.map(name) + StroopNamingErrorEstimate.allCases.map(name)
    }
}
