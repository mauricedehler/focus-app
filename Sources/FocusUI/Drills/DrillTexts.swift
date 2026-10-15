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
            let duration = durationText(drill.nominalDurationSeconds)
            return DrillTexts(
                title: "Stable Response",
                instructions: [
                    "Sobald in der Mitte ein Punkt erscheint, tippe auf den Bildschirm.",
                    "Tippe auf den Punkt so schnell wie möglich, ohne unnötig vorzeitig zu reagieren.",
                    "Tippe nicht, bevor der Punkt erscheint. Die Abstände zwischen den Punkten sind bewusst unregelmäßig.",
                    "Ablauf: kurze Übung (\(practice) Durchgänge), danach etwa \(duration) Hauptteil ohne Unterbrechung.",
                    "Während der Aufgabe gibt es keine Rückmeldung. Die Ergebnisse siehst du am Ende.",
                ],
                practiceDone: "Jetzt folgt der Hauptteil. Er läuft ohne Pause durch – am Ende siehst du deine Ergebnisse."
            )
        case DrillCatalog.continuousShapes.id:
            let practice = drill.difficulty(level: 1)?.structure.practiceTrials ?? 0
            let duration = durationText(drill.nominalDurationSeconds)
            return DrillTexts(
                title: "Continuous Shapes",
                instructions: [
                    "In der Mitte erscheinen nacheinander Formen.",
                    "Kreis: tippe auf den Bildschirm. Dreieck: nicht tippen.",
                    "Kreise kommen oft, Dreiecke selten. Bleib bei jeder Form aufmerksam.",
                    "Reagiere zügig, aber genau – Fehler bei Dreiecken zählen genauso wie verpasste Kreise.",
                    "Ablauf: kurze Übung (\(practice) Durchgänge), danach etwa \(duration) Hauptteil ohne Unterbrechung.",
                    "Während der Aufgabe gibt es keine Rückmeldung. Die Ergebnisse siehst du am Ende.",
                ],
                practiceDone: "Jetzt folgt der Hauptteil. Er läuft ohne Pause durch – am Ende siehst du deine Ergebnisse."
            )
        case DrillCatalog.fCPT.id:
            let practice = drill.difficulty(level: 1)?.structure.practiceTrials ?? 0
            return DrillTexts(
                title: "F-CPT",
                instructions: [
                    "Ein Aufmerksamkeits-Check von etwa 5 Minuten. Kein Training, keine Diagnose.",
                    "In der Mitte erscheinen nacheinander Ziffern. Tippe bei jeder Ziffer auf den Bildschirm – nur bei der 3 nicht.",
                    "Reagiere zügig und genau. Fehler bei der 3 zählen genauso wie verpasste Ziffern.",
                    "Ablauf: kurze Übung (\(practice) Durchgänge), etwa 2½ Minuten Teil 1, kurze Pause, etwa 1½ Minuten Teil 2 mit kleinen Ringen am Rand.",
                    "Zwischendurch fragt die App zwei- bis dreimal kurz, wo deine Aufmerksamkeit gerade war.",
                    "Während der Aufgabe gibt es keine Rückmeldung. Die Ergebnisse siehst du am Ende.",
                ],
                practiceDone: "Jetzt folgt Teil 1. Er läuft etwa 2½ Minuten – am Ende siehst du deine Ergebnisse."
            )
        default:
            return nil
        }
    }

    /// "50 Sekunden" for short parts (rounded to 10 s), otherwise whole minutes.
    static func durationText(_ seconds: Int) -> String {
        if seconds < 120 {
            return "\(max(10, Int((Double(seconds) / 10).rounded()) * 10)) Sekunden"
        }
        let minutes = Int((Double(seconds) / 60).rounded())
        return minutes == 1 ? "1 Minute" : "\(minutes) Minuten"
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
