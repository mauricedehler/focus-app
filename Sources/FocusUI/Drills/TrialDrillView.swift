#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Calm session flow: readiness → instructions → practice → (hold) → main block → results.
/// No trial-by-trial feedback, no animation, no score during the task.
struct TrialDrillView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: TrialDrillController?
    let drillId: String

    var body: some View {
        Group {
            if let controller {
                content(controller)
            } else {
                ContentUnavailableView("Drill nicht verfügbar", systemImage: "exclamationmark.triangle")
            }
        }
        .onAppear {
            if controller == nil, let drill = model.drillRegistry.drill(id: drillId) {
                controller = TrialDrillController(drill: drill, difficultyLevel: 1, model: model)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            controller?.scenePhaseChanged(isActive: phase == .active)
        }
        .onDisappear { controller?.viewDisappeared() }
    }

    @ViewBuilder
    private func content(_ c: TrialDrillController) -> some View {
        let texts = DrillTexts.forDrill(c.drill)
        switch c.stage {
        case .readiness:
            ReadinessView(controller: c)
        case .primer:
            if let primer = c.primerController {
                FixationPrimerView(controller: primer, onSkip: { c.continueWithoutPrimer() })
            }
        case .safetyStop:
            VStack(spacing: 24) {
                Spacer()
                Text("Übung beendet").font(.title2.weight(.semibold))
                Text("Du hast Beschwerden angegeben. Deine Angaben sind gespeichert. Stable Response startet nicht automatisch – mach eine Pause. Wenn Beschwerden anhalten, wende dich an eine medizinische Fachperson.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
                Button("Zur Startseite") { router.popToRoot() }
                    .buttonStyle(.borderedProminent)
                Spacer()
            }
            .navigationBarBackButtonHidden()
        case .instructions:
            DrillInstructionsView(controller: c, texts: texts)
        case .conditionTransition:
            message(title: "Zweiter Teil",
                    text: "Gleiche Regel: Ziffern antippen, bei 3 nicht. Zusätzlich erscheinen ab und zu kleine graue Ringe am Rand – beachte sie nicht.",
                    primary: "Weiter") { c.continueAfterConditionTransition() }
                secondary: { c.cancel() }
        case .thoughtProbe:
            ThoughtProbeView(controller: c)
        case .assessmentReport:
            AssessmentReportView(controller: c)
        case .practice, .main:
            running(c)
        case .practiceDone:
            message(title: "Übung beendet", text: texts?.practiceDone ?? "", primary: "Hauptteil starten") { c.continueToMainBlock() }
                secondary: { c.cancel() }
        case .interrupted:
            message(title: "Unterbrochen",
                    text: "Der laufende Durchgang wurde nicht gewertet. Du kannst fortsetzen oder die Session beenden – bisherige Daten bleiben gespeichert.",
                    primary: "Fortsetzen") { c.resumeAfterInterruption() }
                secondary: { c.cancel() }
        case .finished:
            if let session = c.result {
                DrillResultView(session: session, drill: c.drill, liveFrames: c.frameStatistics, saveError: c.saveError,
                                showsHistoryLink: true)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Fertig") { router.popToRoot() }
                        }
                    }
                    .navigationBarBackButtonHidden()
            } else {
                ContentUnavailableView("Keine Daten", systemImage: "tray")
            }
        case .failed(let message):
            ContentUnavailableView("Start nicht möglich", systemImage: "xmark.octagon", description: Text(message))
        }
    }

    private func running(_ c: TrialDrillController) -> some View {
        VStack(spacing: 0) {
            Text(c.stage == .practice ? "Übung" : " ")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
            StimulusCanvas(view: c.canvas)
                .onAppear { c.canvasAppeared() }
            Button("Beenden", role: .cancel) { c.cancel() }
                .font(.footnote)
                .padding(.bottom, 12)
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .persistentSystemOverlays(.hidden)
    }

    private func message(title: String, text: String, primary: String, action: @escaping () -> Void,
                         secondary: @escaping () -> Void) -> some View {
        VStack(spacing: 24) {
            Spacer()
            Text(title).font(.title2.weight(.semibold))
            Text(text)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Button(primary, action: action)
                .buttonStyle(.borderedProminent)
            Button("Session beenden", role: .cancel, action: secondary)
                .font(.footnote)
            Spacer()
        }
        .navigationBarBackButtonHidden()
    }
}

/// Instructions + start. Separate view so `@Bindable` tracks the controller's settings correctly.
private struct DrillInstructionsView: View {
    @Bindable var controller: TrialDrillController
    let texts: DrillTexts?

    var body: some View {
        List {
            Section {
                ForEach(texts?.instructions ?? [], id: \.self) { line in
                    Text(line)
                }
            }
            Section {
                Text("Nicht während des Autofahrens oder anderer Tätigkeiten durchführen, die Aufmerksamkeit erfordern.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            #if DEBUG
            Section {
                Toggle("Testmodus: synthetische Antworten", isOn: $controller.useSyntheticResponses)
            } footer: {
                Text("Nur Debug. Antworten werden per Software erzeugt und laufen durch denselben Antwortpfad. Die Session wird als synthetisch markiert.")
            }
            #endif
            Section {
                Button(controller.hasPractice ? "Übung starten" : "Start") { controller.start() }
            }
        }
        .navigationTitle(texts?.title ?? controller.drill.name)
    }
}
#endif
