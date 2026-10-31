#if canImport(UIKit)
import SwiftUI
import FocusCore

// Präzise Sakkaden: detail page (ExerciseDetailView, Neuro Library 2.0) → mode selection → instructions (for the
// chosen mode) → ready → existing training screen. Every instruction text is an unchanged protocol text from
// `DisplaySaccadePreparationView` / `RealWorldSaccadePreparationView` / `SaccadeTexts`; only the short step titles are new.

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
                              // E5: the instructions replace themselves with the ready screen (back never reopens them).
                              onFinish: { InstructionGate.markCompleted(.saccades(mode)); AdaptiveNavigation.replaceTop(with: .saccadeReady(mode), router: router) },
                              onSkip: { AdaptiveNavigation.replaceTop(with: .saccadeReady(mode), router: router) },
                              // LEARN: the required instructions cannot be skipped; a voluntary repeat can.
                              allowsSkip: InstructionGate.isCompleted(.saccades(mode)))
            .navigationTitle(mode.displayName)
            .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
