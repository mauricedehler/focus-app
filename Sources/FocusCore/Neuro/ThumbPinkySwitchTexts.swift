import Foundation

/// German UI copy of Neurodrill 11 – Thumb–Pinky Switch. "Spec" = wording of the product briefing; "new" = wording added
/// for the app (to be approved).
public enum ThumbPinkyTexts {
    // MARK: DISCOVER (spec)

    public static let description = "Trainiere die präzise Koordination beider Hände durch einen kontrollierten Wechsel zwischen Daumen und kleinem Finger."
    public static let trainingGoal = "Bimanuelle Koordination"
    public static let duration = "30–60 Sekunden"
    public static let equipment = "Keines"
    /// New: evidence and what is (not) measured.
    public static let scienceNote = "Die Mechanismen bimanueller Koordination und motorischen Lernens sind gut untersucht. "
        + "Dass genau diese Übung die allgemeine Konzentration verbessert, ist nicht ausreichend belegt."
    public static let introNote = "Training ohne Messung: Die App sieht deine Finger nicht. Gespeichert werden Level, "
        + "Übungszeit und auf Wunsch deine Selbsteinschätzung."

    // MARK: UNDERSTAND (spec)

    public static let stepTitles = ["Vorbereitung", "Position A", "Position B", "Kontinuierlicher Wechsel"]
    public static let preparation = "Halte beide Hände nebeneinander vor deine Brust. Deine Handflächen zeigen zu dir. Schließe beide Hände locker zu Fäusten."
    public static let positionA = "Strecke links den kleinen Finger und rechts den Daumen aus."
    public static let positionB = "Wechsle gleichzeitig: links den Daumen und rechts den kleinen Finger öffnen."
    public static let continuous = "Wiederhole die Bewegung kontrolliert. Beide Hände wechseln möglichst gleichzeitig."
    /// New (spec movement rules, condensed).
    public static let details = [
        "Die Hände berühren sich leicht und bleiben nebeneinander.",
        "Die Handflächen bleiben zu dir gerichtet, die Handgelenke drehen nicht mit.",
        "Zeige-, Mittel- und Ringfinger bleiben geschlossen – es bewegen sich nur Daumen und kleiner Finger.",
    ]
    public static let precisionFirst = "Präzision hat Vorrang vor Geschwindigkeit."
    /// New: the pictograms show the hands as the user sees them.
    public static let viewNote = "Die Abbildungen zeigen deine Hände so, wie du sie selbst siehst: links ist deine linke Hand."
    public static let positionNameA = "Position A"
    public static let positionNameB = "Position B"

    public static func extendedLine(_ p: ThumbPinkyPosition) -> String {
        "Links \(fingerName(p.leftExtended)) · rechts \(fingerName(p.rightExtended))"
    }

    public static func fingerName(_ f: ThumbPinkyFinger) -> String { f == .thumb ? "Daumen" : "kleiner Finger" }

    // MARK: Levels (spec)

    public static func levelName(_ l: ThumbPinkyLevel) -> String {
        switch l {
        case .control: "Control"
        case .coordination: "Coordination"
        case .precision: "Precision"
        }
    }

    public static func levelInstruction(_ l: ThumbPinkyLevel) -> String {
        switch l {
        case .control: "Wechsle langsam und kontrolliert zwischen beiden Fingerpositionen."
        case .coordination: "Verbinde beide Bewegungen zu einem gleichmäßigen, flüssigen Rhythmus."
        case .precision: "Steigere das Tempo nur so weit, wie du beide Hände präzise koordinieren kannst."
        }
    }

    public static func levelGoal(_ l: ThumbPinkyLevel) -> String {
        switch l {
        case .control: "Die Bewegung korrekt erlernen."
        case .coordination: "Zeitliche Synchronisation und Bewegungsfluss."
        case .precision: "Bewegungspräzision bei erhöhter Geschwindigkeit."
        }
    }

    /// "LEVEL 01 – CONTROL".
    public static func levelLabel(_ l: ThumbPinkyLevel) -> String {
        "Level \(String(format: "%02d", l.number)) – \(levelName(l))"
    }

    public static let levelChoiceTitle = "Trainingslevel wählen"
    /// New: levels are variants, all available.
    public static let levelNote = "Die Level sind Trainingsvarianten, keine geprüften Schwierigkeitsgrade. Alle sind jederzeit wählbar."

    // MARK: Safety (spec)

    public static let safety = [
        "Bewege nur Daumen und kleinen Finger, ohne Kraft und ohne Druck.",
        "Halte Hände und Schultern locker.",
        "Bei Schmerzen, Krämpfen oder deutlichem Unwohlsein beende das Training.",
    ]

    // MARK: Training (new)

    public static let preparationTitle = "Gleich geht es los"
    public static let preparationInstruction = "Hände nebeneinander vor die Brust, Handflächen zu dir, locker zu Fäusten schließen."
    public static let switchHint = "A ⇄ B im eigenen Rhythmus"
    public static let noMeasurement = "Die App misst weder deine Fingerbewegungen noch ihre Genauigkeit. Gespeichert werden "
        + "Level, Übungszeit und deine Selbsteinschätzung."
    public static let noLookNote = "Am Ende ertönt ein sanfter Gong. Bei eingeschaltetem Stummschalter ist er möglicherweise nicht zu hören."

    // MARK: Completion (spec)

    public static let completedTitle = "Training abgeschlossen"
    public static let endedTitle = "Training beendet"
    public static let controlQuestion = "Wie kontrolliert hat sich die Bewegung angefühlt?"
    public static let selfReportNote = "Freiwillig. Deine Antwort ist eine subjektive Einschätzung – keine Messung deiner Motorik."

    public static func name(_ a: ThumbPinkyControlAnswer) -> String {
        switch a {
        case .stillDifficult: "Noch schwierig"
        case .increasinglySmooth: "Zunehmend flüssig"
        case .veryControlled: "Sehr kontrolliert"
        }
    }

    public static var allUserFacing: [String] {
        [ThumbPinkySwitch.name, ThumbPinkySwitch.subtitle, ThumbPinkySwitch.germanName, description, trainingGoal, duration,
         equipment, scienceNote, introNote, preparation, positionA, positionB, continuous, precisionFirst, viewNote,
         positionNameA, positionNameB, levelChoiceTitle, levelNote, preparationTitle, preparationInstruction, switchHint,
         noMeasurement, noLookNote, completedTitle, endedTitle, controlQuestion, selfReportNote]
            + stepTitles + details + safety
            + ThumbPinkyPosition.allCases.map(extendedLine)
            + ThumbPinkyLevel.allCases.flatMap { [levelName($0), levelInstruction($0), levelGoal($0), levelLabel($0)] }
            + ThumbPinkyControlAnswer.allCases.map(name)
    }
}
