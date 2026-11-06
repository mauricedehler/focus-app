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
        case .focusedAttention: String(localized: "Neuroathletik · Fokussierte / Selektive Aufmerksamkeit")
        case .vestibuloOcularCoordination: String(localized: "Neuroathletik · Vestibulookuläre Koordination")
        case .breathRegulation: String(localized: "Breathwork · Stressregulation")
        case .orofacialSensorimotor: String(localized: "Neuroathletik · Orofaziale Sensomotorik")
        case .visuomotorCoordination: String(localized: "Neuroathletik · Visuomotorische Koordination")
        case .fingerCoordination: String(localized: "Neuroathletik · Fingerkoordination")
        default: rawValue
        }
    }
}

extension DrillCategory {
    /// Category without the "Neuroathletik · " prefix (card titles).
    var shortDisplayName: String {
        displayName.components(separatedBy: " · ").last ?? displayName
    }
}

extension AttentionSkill {
    /// Labels of the seven skills of the attention model (radar web; line breaks for compact layout).
    var radarLabel: String {
        switch self {
        case .arousalControl: String(localized: "Aktivierung &\nErregung")
        case .selectiveAttention: String(localized: "Selektive\nAufmerksamkeit")
        case .sustainedAttention: String(localized: "Dauer-\naufmerksamkeit")
        case .inhibitoryControl: String(localized: "Inhibitions-\nkontrolle")
        case .workingMemory: String(localized: "Arbeits-\ngedächtnis")
        case .cognitiveFlexibility: String(localized: "Kognitive\nFlexibilität")
        case .focusRecovery: String(localized: "Fokus-\nRückgewinnung")
        }
    }
}

#if canImport(UIKit)
extension DrillDefinition {
    /// Scientific illustration of the drill (nil for drills without one).
    var neuroVisual: NeuroVisual? {
        switch id {
        case PreciseSaccades.drillId: .saccades
        case Convergence.drillId: .convergence
        case PeripheralAttention.drillId: .peripheral
        case StroopClap.drillId: .stroop
        case VORCancellation.drillId: .vor
        case SmoothPursuit.drillId: .infinity
        case GazeStabilization.drillId: .gazeStab
        case TongueCircles.drillId: .tongueCircle
        case AntiSaccades.drillId: .antiSaccade
        case NeuroBallControl.drillId: .ballTracking
        case ThumbPinkySwitch.drillId: .thumbPinkyA
        case PhysiologicalSigh.drillId: .breathCurve
        case BoxBreathing.drillId: .boxSquare
        default: nil
        }
    }

    /// Number of training modes (library metadata).
    var modeCount: Int? {
        switch id {
        case PreciseSaccades.drillId: SaccadeMode.allCases.count
        case Convergence.drillId: ConvergenceVariant.allCases.count
        case PeripheralAttention.drillId: PeripheralMode.allCases.count
        case StroopClap.drillId: StroopMode.allCases.count
        case VORCancellation.drillId: VORMode.allCases.count
        case SmoothPursuit.drillId: PursuitVariant.allCases.count
        case GazeStabilization.drillId: GazeStabMode.allCases.count
        case TongueCircles.drillId: TongueVariant.allCases.count
        case AntiSaccades.drillId: AntiSaccadeMode.allCases.count
        case NeuroBallControl.drillId: BallControlVariant.offered.count
        case ThumbPinkySwitch.drillId: ThumbPinkyLevel.allCases.count
        case PhysiologicalSigh.drillId: BreathMode.modes(forDrill: PhysiologicalSigh.drillId).count
        case BoxBreathing.drillId: BreathMode.modes(forDrill: BoxBreathing.drillId).count
        case FourSevenEight.drillId: FourSevenEightVariant.allCases.count
        default: nil
        }
    }

    /// Equipment needed (same wording as the introduction tiles).
    var equipment: String? {
        switch id {
        case PreciseSaccades.drillId: "iPhone oder Daumen"
        case Convergence.drillId: "Finger oder Stift"
        case PeripheralAttention.drillId: "iPhone oder Hände"
        case StroopClap.drillId: "iPhone, Hände"
        case VORCancellation.drillId: "iPhone oder Daumen"
        case SmoothPursuit.drillId: "iPhone oder Daumen"
        case GazeStabilization.drillId: "iPhone oder Daumen"
        case TongueCircles.drillId: "Keins"
        case AntiSaccades.drillId: "iPhone oder Partner"
        case NeuroBallControl.drillId: "Weicher Ball, Augenklappe"
        case ThumbPinkySwitch.drillId: ThumbPinkyTexts.equipment
        case PhysiologicalSigh.drillId: BreathTexts.equipment
        case BoxBreathing.drillId: BoxBreathingTexts.equipment
        case FourSevenEight.drillId: FourSevenEightTexts.equipment
        default: nil
        }
    }

    /// Home V6 (D3): compact display title for the Home hero and quick list. Presentation only – the full `name` stays
    /// in the library, introductions, history and all stored data. Unique among the drills (tested).
    var homeTitle: String {
        switch id {
        case SmoothPursuit.drillId: "Daumen-Kreis"
        case PeripheralAttention.drillId: "Peripheres Sehen & Tippen"
        // Soft hyphen (U+00AD, invisible unless the line breaks there): "VOR-Unter-|drückung" fits the standard text
        // column, so the brain keeps the same position for all six drills.
        case VORCancellation.drillId: "VOR-Unter\u{00AD}drückung"
        default: name
        }
    }

    /// Home V6 (D5): one functional sentence describing the movement of the protocol (checked against the drill
    /// definitions; no effect or brain claims). Nil for drills without a Home text.
    var homeDescription: String? {
        switch id {
        case PreciseSaccades.drillId: "Blicksprünge zwischen zwei Zielen."
        case SmoothPursuit.drillId: "Einer liegenden Acht mit dem Blick folgen."
        case GazeStabilization.drillId: "Ruhendes Ziel fixieren, den Kopf langsam bewegen."
        case TongueCircles.drillId: "Langsame Zungenkreise mit leichtem Kontakt."
        case AntiSaccades.drillId: "Bei Bewegung zur Gegenseite schauen."
        case NeuroBallControl.drillId: "Ball werfen und fangen – Hand, Auge, Stand."
        case ThumbPinkySwitch.drillId: "Daumen und kleinen Finger beidhändig wechseln."
        case Convergence.drillId: "Fingerspitze zur Nase und zurück fixieren."
        case PeripheralAttention.drillId: "Zentral fixieren, den Rand wahrnehmen."
        case VORCancellation.drillId: "Ziel fixieren und mit dem Kopf mitdrehen."
        case StroopClap.drillId: "Wort und Schriftfarbe vergleichen."
        default: nil
        }
    }

    /// Home V7.3: short category of the Home training list (approved 28.10.2026) – describes what the user does, makes
    /// no claim about brain function. Home only: drill names, introductions, library categories and the data model keep
    /// `category`. VOR: head, trunk and target move together – "Mitbewegtes Ziel" describes the task, not the reflex.
    var homeCategory: String {
        switch id {
        case PreciseSaccades.drillId: "Blicksprünge"
        case Convergence.drillId: "Nah-Fern-Sehen"
        case PeripheralAttention.drillId: "Zentrum & Peripherie"
        case StroopClap.drillId: "Wort-Farb-Konflikt"
        // Soft hyphen (U+00AD, invisible unless the line breaks there; VoiceOver ignores it): at accessibility sizes
        // "Blickfolge-|bewegung" breaks at the word joint instead of "Blickfolgebewegu|ng" (V7.5).
        case SmoothPursuit.drillId: "Blickfolge\u{00AD}bewegung"
        case VORCancellation.drillId: "Mitbewegtes Ziel"
        // VOR × 1: the head moves, the target stays still – describes the task, not the reflex.
        case GazeStabilization.drillId: "Ruhendes Ziel"
        case TongueCircles.drillId: "Zungenkreise"
        case AntiSaccades.drillId: "Gegenblick"
        case NeuroBallControl.drillId: "Werfen & Fangen"
        case ThumbPinkySwitch.drillId: "Fingerwechsel"
        default: category.shortDisplayName
        }
    }

    /// Home V6/V7.3: SF Symbol of the quick list – one line-icon family, one colour, each showing the task:
    /// gaze (saccades), lying eight (pursuit), near ↔ far (convergence), central fixation with field (peripheral),
    /// balance and rotation (VOR, head and target turn together), clap (Stroop go/no-go).
    var homeSymbol: String {
        switch id {
        case PreciseSaccades.drillId: "eye"
        case SmoothPursuit.drillId: "infinity"
        case Convergence.drillId: "arrow.down.right.and.arrow.up.left"
        case PeripheralAttention.drillId: "scope"
        case VORCancellation.drillId: "gyroscope"
        case StroopClap.drillId: "hands.clap"
        case GazeStabilization.drillId: "dot.scope"
        case TongueCircles.drillId: "mouth"
        case AntiSaccades.drillId: "arrow.left.arrow.right"
        case NeuroBallControl.drillId: "tennisball"
        case ThumbPinkySwitch.drillId: "hand.raised.fingers.spread"
        default: "circle"
        }
    }

    /// "01", "02", … in catalog order.
    var neuroNumber: String? {
        DrillCatalog.all.firstIndex { $0.id == id }.map { String(format: "%02d", $0 + 1) }
    }
}
#endif

// Session Data Safety V1: precise status texts. Only a regularly completed session is a completed training;
// sessions without training time say so.
extension SessionOutcome {
    var displayName: String {
        switch self {
        case .completed: String(localized: "Abgeschlossen")
        case .unfinished: String(localized: "Unterbrochen – nicht abgeschlossen")
        case .endedAfterAppExit: String(localized: "Nach App-Ende beendet – nicht regulär abgeschlossen")
        case .cancelled: String(localized: "Abgebrochen")
        case .safetyStop: String(localized: "Sicherheitsstopp – nicht abgeschlossen")
        case .aborted: String(localized: "Beendet – nicht regulär abgeschlossen")
        }
    }
}

enum SessionStatusText {
    /// e.g. "Nach App-Ende beendet – nicht regulär abgeschlossen · keine Trainingszeit".
    static func line(_ session: SessionRecord) -> String {
        let outcome = SessionOutcome(session)
        let noTime = !outcome.isRegularlyCompleted && TrainingActivity.activeSeconds(session) == 0
        return outcome.displayName + (noTime ? String(localized: " · keine Trainingszeit") : "")
    }
}
