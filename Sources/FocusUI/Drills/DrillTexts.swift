import Foundation
import FocusCore

/// User-facing German texts for a drill. Kept in the UI layer; behavioral, no neuro claims.
struct DrillTexts {
    let title: String
    let instructions: [String]
    let practiceDone: String

    static func forDrill(_ drill: DrillDefinition) -> DrillTexts? {
        switch drill.id {
        case DrillCatalog.stableResponse.id:
            let practice = drill.difficulty(level: 1)?.structure.practiceTrials ?? 0
            let minutes = max(1, Int((Double(drill.nominalDurationSeconds) / 60).rounded()))
            return DrillTexts(
                title: "Stable Response",
                instructions: [
                    "Sobald in der Mitte ein Punkt erscheint, tippe auf den Bildschirm.",
                    "Es geht nicht um Höchstgeschwindigkeit: Reagiere schnell genug, genau und möglichst gleichmäßig.",
                    "Tippe nicht, bevor der Punkt erscheint. Die Abstände zwischen den Punkten sind bewusst unregelmäßig.",
                    "Ablauf: kurze Übung (\(practice) Durchgänge), danach etwa \(minutes) Minuten Hauptteil ohne Unterbrechung.",
                    "Während der Aufgabe gibt es keine Rückmeldung. Die Ergebnisse siehst du am Ende.",
                ],
                practiceDone: "Jetzt folgt der Hauptteil. Er läuft ohne Pause durch – am Ende siehst du deine Ergebnisse."
            )
        case DrillCatalog.continuousShapes.id:
            let practice = drill.difficulty(level: 1)?.structure.practiceTrials ?? 0
            let minutes = max(1, Int((Double(drill.nominalDurationSeconds) / 60).rounded()))
            return DrillTexts(
                title: "Continuous Shapes",
                instructions: [
                    "In der Mitte erscheinen nacheinander Formen.",
                    "Kreis: tippe auf den Bildschirm. Dreieck: nicht tippen.",
                    "Kreise kommen oft, Dreiecke selten. Bleib bei jeder Form aufmerksam.",
                    "Reagiere zügig, aber genau – Fehler bei Dreiecken zählen genauso wie verpasste Kreise.",
                    "Ablauf: kurze Übung (\(practice) Durchgänge), danach etwa \(minutes) Minuten Hauptteil ohne Unterbrechung.",
                    "Während der Aufgabe gibt es keine Rückmeldung. Die Ergebnisse siehst du am Ende.",
                ],
                practiceDone: "Jetzt folgt der Hauptteil. Er läuft ohne Pause durch – am Ende siehst du deine Ergebnisse."
            )
        default:
            return nil
        }
    }
}

extension DataQualityStatus {
    var displayName: String {
        switch self {
        case .usable: String(localized: "Verwendbar")
        case .timingCaution: String(localized: "Mit Vorbehalt")
        case .invalid: String(localized: "Nicht auswertbar")
        }
    }
}

extension DataQualityReason {
    var displayName: String {
        switch self {
        case .sessionNotCompleted: String(localized: "Session nicht vollständig abgeschlossen")
        case .tooFewValidTrials: String(localized: "Zu wenige gültige Durchgänge")
        case .tooFewReactionTimes: String(localized: "Zu wenige Reaktionszeiten")
        case .interruptions: String(localized: "Unterbrechung während der Session")
        case .invalidTrialsPresent: String(localized: "Einzelne Durchgänge ungültig")
        case .simulatorTiming: String(localized: "Simulator – Timing nicht aussagekräftig")
        case .syntheticResponses: String(localized: "Testmodus – synthetische Antworten")
        case .frequentLateCallbacks: String(localized: "Häufig verspätete Darstellungs-Callbacks")
        case .unadjustedLateCallbacks: String(localized: "Darstellungszeit teils nicht korrigierbar")
        case .onsetErrorsBeyondOneFrame: String(localized: "Reize öfter > 1 Frame vom Plan entfernt")
        }
    }
}

extension TimeOnTaskSegment.Position {
    var displayName: String {
        switch self {
        case .early: String(localized: "Anfang")
        case .middle: String(localized: "Mitte")
        case .late: String(localized: "Ende")
        }
    }
}
