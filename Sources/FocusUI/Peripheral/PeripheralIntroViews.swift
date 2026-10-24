#if canImport(UIKit)
import SwiftUI
import FocusCore

// Peripheres Sehen & Peripheres Tippen – DISCOVER (introduction) and UNDERSTAND (instructions per mode). All paragraphs
// are the unchanged protocol texts of `PeripheralInstructions`; only step titles and ready points are new (approved).

enum PeripheralIntro {
    static var steps: [PeripheralMode: [InstructionStep]] {
        let d = PeripheralInstructions.displaySteps
        let p = PeripheralInstructions.realWorldPositioning
        let t = PeripheralInstructions.realWorldTraining.components(separatedBy: "\n\n")
        return [
            .display: [
                InstructionStep(id: 0, title: "Gerät ausrichten", paragraphs: [d[0], d[1]], visual: .illustration(.peripheralDevice)),
                InstructionStep(id: 1, title: "Fadenkreuz fixieren", paragraphs: [d[2], PeripheralInstructions.displayGaze],
                                visual: .illustration(.fixationField)),
                InstructionStep(id: 2, title: "Periphere Ziele erkennen und antippen", paragraphs: [d[3], d[4]],
                                visual: .stagedDemo(.peripheral, stages: 4)),
                InstructionStep(id: 3, title: "Neuer Punkt oder Timeout", paragraphs: [d[5], d[6]], visual: .illustration(.peripheralTimeout)),
                InstructionStep(id: 4, title: "Sicher trainieren", paragraphs: PeripheralInstructions.displaySafetyItems,
                                visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Position und Wandpunkt", paragraphs: Array(p[0...3]), visual: .illustration(.wallFixation)),
                InstructionStep(id: 1, title: "Arme und Hände ausrichten", paragraphs: [p[4], p[5]], visual: .illustration(.handsField)),
                InstructionStep(id: 2, title: "Finger im Augenwinkel", paragraphs: [t[0], t[1]], visual: .illustration(.handsField)),
                InstructionStep(id: 3, title: "Zeigefinger zur Nase", paragraphs: [t[2], PeripheralInstructions.realWorldNoseGaze] + Array(t[3...5]), visual: .stagedDemo(.handsToNose, stages: 3)),
                InstructionStep(id: 4, title: "Sicher trainieren", paragraphs: PeripheralInstructions.realWorldSafetyItems,
                                visual: .safety),
            ],
        ]
    }

    /// Time window taken from the training configuration, so the point always matches the protocol.
    static var displayPoints: [String] {
        let timeout = Int(PeripheralDisplayConfiguration().targetTimeoutSeconds)
        return ["Querformat, stabil, angenehmer Abstand", "Blick möglichst ruhig auf dem Fadenkreuz",
                "Grüne Punkte am Rand antippen, ohne hinzuschauen", "Ohne Treffer verschwindet ein Punkt nach \(timeout) Sekunden"]
    }

    static let realWorldPoints = [
        "Kleiner Fixationspunkt an der Wand, z. B. ungefähr zwei Meter Abstand",
        "Arme bequem seitlich, Fingerbewegungen im Augenwinkel",
        "Linker, dann rechter Zeigefinger kontrolliert zur Nase und zurück",
        "Blick möglichst auf dem Wandpunkt – im eigenen Tempo",
    ]
}

struct PeripheralIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "03", title: PeripheralAttention.name, category: PeripheralAttention.drill.category.shortDisplayName,
            visual: .peripheral,
            tiles: [("Dauer", "\(Int(PeripheralDisplayConfiguration().trainingDurationSeconds)) Sekunden"),
                    ("Trainingsziel", "Periphere Wahrnehmung bei zentraler Fixation"), ("Equipment", "iPhone oder deine Hände")],
            description: PeripheralInstructions.displayOptionText + "\n\n" + PeripheralInstructions.realWorldOptionText,
            note: PeripheralInstructions.noMeasurement,
            onPrepare: { router.show(.peripheralModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(PeripheralAttention.drillId)) }, drillId: PeripheralAttention.drillId)
    }
}

struct PeripheralInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: PeripheralMode

    var body: some View {
        DrillInstructionsView(steps: PeripheralIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.peripheral(mode)); router.show(.peripheralReady(mode)) },
                              onSkip: { router.show(.peripheralReady(mode)) })
            .navigationTitle(mode == .display ? "Peripheres Sehen" : "Peripheres Tippen")
            .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
