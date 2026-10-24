#if canImport(UIKit)
import SwiftUI
import FocusCore

// Konvergenz & Divergenz – UNDERSTAND (instructions) and the ready screen before EXECUTE. All paragraphs are the
// unchanged protocol texts of `ConvergenceInstructions`; only the step titles and the ready points are new (approved).

enum ConvergenceIntro {
    static let tiles = [("Dauer", "\(Int(ConvergenceConfiguration().trainingDurationSeconds)) Sekunden"),
                        ("Trainingsziel", "Kontrollierte Nahfixation"), ("Equipment", "Zeigefinger oder Stift")]

    /// Protocol paragraphs (split at the blank lines, text unchanged).
    static var positioning: [String] { ConvergenceInstructions.positioning.components(separatedBy: "\n\n") }
    static var execution: [String] { ConvergenceInstructions.execution.components(separatedBy: "\n\n") }

    static var steps: [InstructionStep] {
        let e = execution
        return [
            InstructionStep(id: 0, title: "Ausgangsposition", paragraphs: positioning, visual: .illustration(.convergence)),
            InstructionStep(id: 1, title: "Finger langsam annähern", paragraphs: [e[0], e[1], ConvergenceInstructions.fixationTargetHint],
                            visual: .stagedDemo(.convergence, stages: 3)),
            InstructionStep(id: 2, title: "Zurück und wiederholen", paragraphs: [e[2], e[3], e[4], ConvergenceInstructions.trainingHint],
                            visual: .stagedDemo(.convergence, stages: 3, reverse: true)),
            InstructionStep(id: 3, title: "Sicher trainieren",
                            paragraphs: ConvergenceInstructions.safetyItems, visual: .safety),
        ]
    }

    static let readyPoints = [
        "Aufrecht, Kopf ruhig, Fingerkuppe auf Augenhöhe",
        "Langsam zur Nase, Blick auf der Fingerkuppe",
        "Bei Unschärfe oder Doppelbildern der Fingerkuppe stoppen und den Finger wieder etwas entfernen.",
        "Eigenes Tempo – Präzision vor Geschwindigkeit",
    ]
}

struct ConvergenceInstructionsView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillInstructionsView(steps: ConvergenceIntro.steps,
                              onFinish: { InstructionGate.markCompleted(.convergence); router.show(.convergenceReady) },
                              onSkip: { router.show(.convergenceReady) })
            .navigationTitle(Convergence.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct ConvergenceReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = ConvergenceConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: Convergence.name,
            subtitle: "Realitätsmodus",
            instructionsRoute: InstructionGate.instructionsRoute(.convergence),
            facts: [("Rhythmus", "Selbstgesteuert"), ("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden")],
            points: ConvergenceIntro.readyPoints,
            safety: ConvergenceInstructions.safetyItems,
            flowNote: "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Während des Trainings ist es still – nur am Ende ein sanfter Gong. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. "
                + ConvergenceInstructions.noMeasurement
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "convergence-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.convergenceSession(configuration))
        }
    }
}
#endif
