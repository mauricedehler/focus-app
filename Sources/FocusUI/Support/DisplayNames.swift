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

/// User-facing primer texts. Functional wording only; no effect claims.
enum PrimerTexts {
    /// e.g. "Primer: Central Fixation · 45 s", "Kein Primer", "Primer: nicht erfasst" (older sessions).
    static func summary(_ link: PrimerLink?) -> String {
        guard let link else { return String(localized: "Primer: nicht erfasst") }
        switch link.condition {
        case .none:
            return String(localized: "Kein Primer")
        case .centralFixation:
            let seconds = link.completedDurationSeconds.map { " · \(Int($0.rounded())) s" } ?? ""
            let state = link.stoppedForSymptoms ? String(localized: " · wegen Beschwerden beendet")
                : link.completed ? "" : String(localized: " · vorzeitig beendet")
            return String(localized: "Primer: Central Fixation") + seconds + state
        }
    }
}

extension PrimerSymptom {
    var displayName: String {
        switch self {
        case .eyeStrain: String(localized: "Augenbelastung")
        case .dizziness: String(localized: "Schwindel")
        case .headache: String(localized: "Kopfschmerz")
        case .nausea: String(localized: "Übelkeit")
        case .doubleVision: String(localized: "Doppelbilder")
        case .other: String(localized: "Sonstiges")
        }
    }
}
