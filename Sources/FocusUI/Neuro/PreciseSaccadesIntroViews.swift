#if canImport(UIKit)
import SwiftUI
import FocusCore

// Präzise Sakkaden – premium introduction: introduction → mode selection → instructions (for the chosen mode) →
// ready → existing training screen. Every instruction text is an unchanged protocol text from
// `DisplaySaccadePreparationView` / `RealWorldSaccadePreparationView` / `SaccadeTexts`; only the short step titles are new.

struct PreciseSaccadesIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "01", title: "Präzise Sakkaden", category: PreciseSaccades.drill.category.shortDisplayName, visual: .saccades,
            tiles: [("Dauer", "30 Sekunden"), ("Trainingsziel", "Kontrollierte Blickwechsel"), ("Equipment", "iPhone oder deine Daumen")],
            description: "Gezielte horizontale Blickwechsel zwischen zwei Zielen mit anschließender ruhiger Fixation.",
            note: SaccadeTexts.noMeasurement,
            onPrepare: { router.show(.saccadeModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(PreciseSaccades.drillId)) }, drillId: PreciseSaccades.drillId)
    }
}

/// Instructions for the chosen mode. Step titles are new; all paragraphs are the protocol texts, complete.
enum SaccadeInstructions {
    static func steps(for mode: SaccadeMode) -> [InstructionStep] {
        switch mode {
        case .display:
            let p = DisplaySaccadePreparationView.steps
            return [
                InstructionStep(id: 0, title: "Gerät ausrichten", paragraphs: [p[0], p[1]], visual: .illustration(.deviceLandscape)),
                InstructionStep(id: 1, title: "Kopf ruhig halten", paragraphs: [p[2]], visual: .illustration(.saccades)),
                InstructionStep(id: 2, title: "Erst scharf, dann springen", paragraphs: [p[3]], visual: .saccadeDemo),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: SaccadeTexts.safetyItems(.display), visual: .safety),
            ]
        case .realWorld:
            let p = RealWorldSaccadePreparationView.positioning
            return [
                InstructionStep(id: 0, title: "Position einnehmen",
                                paragraphs: ["Trainiere kontrollierte Blicksprünge zwischen deinen beiden Daumennägeln.", p[0], p[1], p[2]],
                                visual: .illustration(.thumbs)),
                InstructionStep(id: 1, title: "Daumen ausrichten", paragraphs: [p[3], p[4], p[5], p[6]], visual: .illustration(.thumbsDistance)),
                InstructionStep(id: 2, title: "Blickwechsel", paragraphs: [RealWorldSaccadePreparationView.training], visual: .saccadeDemo),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: SaccadeTexts.safetyItems(.realWorld), visual: .safety),
            ]
        }
    }
}

struct SaccadeInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: SaccadeMode

    var body: some View {
        DrillInstructionsView(steps: SaccadeInstructions.steps(for: mode),
                              onFinish: { InstructionGate.markCompleted(.saccades(mode)); router.show(.saccadeReady(mode)) },
                              onSkip: { router.show(.saccadeReady(mode)) })
            .navigationTitle(mode.displayName)
            .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
