import Foundation
import FocusCore

// User-facing names live in the UI layer, keeping the domain free of presentation text.

extension SessionKind {
    var displayName: String {
        switch self {
        case .assessment: String(localized: "Assessment")
        case .primer: String(localized: "Primer")
        case .training: String(localized: "Training")
        case .transfer: String(localized: "Fokus-Session")
        }
    }
}

extension SessionPhase {
    var displayName: String {
        switch self {
        case .created: String(localized: "Angelegt")
        case .readiness: String(localized: "Readiness-Check")
        case .running: String(localized: "Läuft")
        case .interrupted: String(localized: "Unterbrochen")
        case .completed: String(localized: "Abgeschlossen")
        case .aborted: String(localized: "Abgebrochen")
        }
    }
}

extension SafetyStopCriterion {
    var displayName: String {
        switch self {
        case .meaningfulDizziness: String(localized: "Deutlicher Schwindel")
        case .nausea: String(localized: "Übelkeit")
        case .doubleVision: String(localized: "Doppelbilder")
        case .strongHeadache: String(localized: "Starke Kopfschmerzen")
        case .significantVisualDiscomfort: String(localized: "Deutliche visuelle Beschwerden")
        case .unusualNeurologicalSymptoms: String(localized: "Ungewöhnliche neurologische Symptome")
        case .worseningWellbeing: String(localized: "Verschlechtertes Wohlbefinden")
        }
    }
}

extension UnsafeContext {
    var displayName: String {
        switch self {
        case .driving: String(localized: "Autofahren")
        case .cyclingInTraffic: String(localized: "Radfahren im Verkehr")
        case .operatingMachinery: String(localized: "Bedienen von Maschinen")
        case .unsafeMovementEnvironment: String(localized: "Unsicheren Bewegungsumgebungen")
        }
    }
}

extension NeuroRole {
    var displayName: String {
        switch self {
        case .neuroCore: String(localized: "Neuro Core")
        case .neuroPrimer: String(localized: "Neuro Primer")
        case .neuroSupport: String(localized: "Neuro Support")
        case .experimental: String(localized: "Experimentell")
        case .cognitiveCore: String(localized: "Cognitive Core")
        case .none: String(localized: "Kein Neuro-Drill")
        }
    }
}

extension DrillCategory {
    var displayName: String {
        switch self {
        case .oculomotorControl: String(localized: "Neuroathletik · Okulomotorische Kontrolle")
        case .visualControl: String(localized: "Neuroathletik · Visuelle Kontrolle")
        case .visualAttentionControl: String(localized: "Neuroathletik · Visuelle Aufmerksamkeitskontrolle")
        default: rawValue
        }
    }
}
