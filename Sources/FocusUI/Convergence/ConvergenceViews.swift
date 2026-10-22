#if canImport(UIKit)
import SwiftUI
import FocusCore

extension ConvergenceFixationAnswer {
    var displayName: String {
        switch self {
        case .clearThroughout: String(localized: "Durchgehend klar")
        case .mostlyClear: String(localized: "Meistens klar")
        case .partlyDifficult: String(localized: "Teilweise schwierig")
        case .notReliable: String(localized: "Nicht zuverlässig möglich")
        }
    }
}

extension ConvergenceSymptom {
    var displayName: String {
        switch self {
        case .eyeStrain: String(localized: "Augenbeschwerden")
        case .headache: String(localized: "Kopfschmerzen")
        case .dizziness: String(localized: "Schwindel")
        case .doubleVisionOrVisualDisturbance: String(localized: "Doppelbilder / andere Sehstörungen")
        }
    }
}

// MARK: Preparation (the drill's entry screen — one mode only, no mode selection)

struct ConvergencePreparationView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = ConvergenceConfiguration()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Convergence.name).font(.title2.weight(.semibold))
                    Text(Convergence.alternativeTitle).font(.subheadline).foregroundStyle(.secondary)
                    Text(ConvergenceInstructions.subtitle).padding(.top, 4)
                }
                .padding(.vertical, 4)
            }
            Section {
                InstructionVideoView(resourceName: "convergence-real-world-demo", fileExtension: "mp4")
            } header: {
                Text("Demonstration")
            }
            Section("Positionierung") {
                Text(ConvergenceInstructions.positioning)
            }
            Section("Ausführung") {
                Text(ConvergenceInstructions.execution)
            }
            Section("Trainingshinweis") {
                Text(ConvergenceInstructions.trainingHint).font(.headline)
            }
            Section {
                Text(ConvergenceInstructions.safety)
                Text(ConvergenceInstructions.penSafety).foregroundStyle(.secondary)
                Text(ConvergenceInstructions.recurringComplaints).foregroundStyle(.secondary)
            } header: {
                Text("Sicherheit")
            }
            Section {
                LabeledContent("Dauer", value: "\(Int(configuration.trainingDurationSeconds)) Sekunden")
                LabeledContent("Rhythmus", value: "Selbstgesteuert")
                Button("Training starten") { router.show(.convergenceSession(configuration)) }
                    .font(.headline)
            } footer: {
                Text("Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Während des Trainings ist es still – nur am Ende ein sanfter Gong. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. "
                     + ConvergenceInstructions.noMeasurement)
            }
            Section {
                NavigationLink(value: AppRoute.neuroDrillHistory(Convergence.drillId)) {
                    Label("Verlauf", systemImage: "list.bullet")
                }
            }
        }
        .navigationTitle(Convergence.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Training

struct ConvergenceSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: ConvergenceSessionController?
    let configuration: ConvergenceConfiguration

    var body: some View {
        Group {
            if let c = controller {
                content(c)
            } else {
                Color.black.ignoresSafeArea()
            }
        }
        .onAppear {
            guard controller == nil else { return }
            let c = ConvergenceSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    @ViewBuilder
    private func content(_ c: ConvergenceSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            ConvergenceRelaxationView(controller: c)
        case .finished, .aborted:
            if let session = c.result {
                ConvergenceCompletionView(controller: c, session: session) {
                    router.path = [.neuroDrill(Convergence.drillId)]
                }
            }
        case .failed(let message):
            ContentUnavailableView("Start nicht möglich", systemImage: "xmark.octagon", description: Text(message))
        default:
            training(c)
        }
    }

    /// Black screen, countdown in the centre, title below, discreet pause at the bottom. Nothing moves.
    private func training(_ c: ConvergenceSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 10) {
                Spacer()
                if c.countdown != nil {
                    Text("Vorbereitung").font(.footnote).foregroundStyle(.white.opacity(0.45))
                }
                Text(timerText(c))
                    .font(.system(size: 64, weight: .light).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.85))
                Text(Convergence.name)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                if !c.isPaused {
                    Button("Pause") { c.pause() }
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 12)
                }
            }
            .transaction { $0.animation = nil }
            if c.isPaused { pausedOverlay(c) }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func pausedOverlay(_ c: ConvergenceSessionController) -> some View {
        VStack(spacing: 20) {
            Text("Pausiert").font(.title3.weight(.semibold)).foregroundStyle(.white)
            if case .paused(.appBackgrounded) = c.stage {
                Text("Die App war im Hintergrund. Die Übungszeit ist angehalten.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
            }
            Button("Fortsetzen") { c.resume() }.buttonStyle(.borderedProminent)
            Button("Training beenden", role: .cancel) { c.abort() }.foregroundStyle(.white.opacity(0.7))
        }
        .padding(32)
        .background(.black.opacity(0.85))
    }

    private func timerText(_ c: ConvergenceSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationSeconds)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Relaxation (optional, 10 s, not part of the training time, no sound)

struct ConvergenceRelaxationView: View {
    let controller: ConvergenceSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(ConvergenceInstructions.relaxationTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Text(ConvergenceInstructions.relaxationText)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Text("\(controller.relaxationRemainingSeconds ?? 0)")
                    .font(.title2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.top, 8)
                Spacer()
                Button("Überspringen") { controller.skipRelaxation() }
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.bottom, 12)
            }
            .transaction { $0.animation = nil }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

// MARK: Result

struct ConvergenceCompletionView: View {
    let controller: ConvergenceSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var fixation: ConvergenceFixationAnswer?
    @State private var noSymptoms = false
    @State private var symptoms: Set<ConvergenceSymptom> = []

    var body: some View {
        let record = session.convergence
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.phase == .completed ? "Training abgeschlossen" : "Training beendet")
                        .font(.title2.weight(.semibold))
                    Text(Convergence.name).foregroundStyle(.secondary)
                }
                LabeledContent("Trainingsdauer", value: "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden")
                LabeledContent("Trainingsmodus", value: "Realitätsmodus")
                LabeledContent("Rhythmus", value: "Selbstgesteuert")
            }
            if let error = controller.saveError {
                Section("Speichern") { Text(error).foregroundStyle(.red) }
            }
            Section("Wie gut konntest du die Fingerkuppe während der Bewegung fixieren?") {
                ForEach(ConvergenceFixationAnswer.allCases, id: \.self) { answer in
                    choice(answer.displayName, selected: fixation == answer) { fixation = answer }
                }
            }
            Section("Sind Beschwerden aufgetreten?") {
                choice("Keine", selected: noSymptoms) { noSymptoms = true; symptoms = [] }
                ForEach(ConvergenceSymptom.allCases, id: \.self) { s in
                    choice(s.displayName, selected: symptoms.contains(s)) {
                        noSymptoms = false
                        if symptoms.contains(s) { symptoms.remove(s) } else { symptoms.insert(s) }
                    }
                }
            }
            if !symptoms.isEmpty {
                Section {
                    Text("Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden bitte fachlich abklären.")
                } header: {
                    Text("Sicherheitshinweis")
                }
            }
            Section {
                Button("Training beenden") {
                    if hasAnswers {
                        controller.saveFeedback(ConvergenceFeedback(
                            fixation: fixation, symptoms: ConvergenceSymptom.allCases.filter(symptoms.contains),
                            symptomsAnswered: noSymptoms || !symptoms.isEmpty, recordedAt: .now))
                        // Stay on the screen if the answers could not be saved (the error is shown above).
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .font(.headline)
            } footer: {
                Text("Deine Antworten sind eine Selbstauskunft. " + ConvergenceInstructions.noMeasurement)
            }
        }
        .navigationTitle(Convergence.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private var hasAnswers: Bool { fixation != nil || noSymptoms || !symptoms.isEmpty }

    private func choice(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).foregroundStyle(.primary)
                Spacer()
                if selected { Image(systemName: "checkmark").foregroundStyle(.tint) }
            }
        }
    }
}

// MARK: History (separate from all other drills)

struct ConvergenceHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let entries = ConvergenceHistory.entries(model.sessions)
        List {
            Section(Convergence.name) {
                if entries.isEmpty {
                    Text("Noch keine Sessions.").foregroundStyle(.secondary)
                }
                ForEach(entries) { e in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ConvergenceHistory.summary(activeSeconds: e.activeSeconds))
                        Text(e.date.formatted(.dateTime.day().month().year().hour().minute())
                             + (e.completed ? "" : " · beendet vor Ablauf"))
                            .font(.footnote).foregroundStyle(.secondary)
                        if let fixation = e.feedback?.fixation {
                            Text("Fixation laut Selbstauskunft: \(fixation.displayName)").font(.footnote).foregroundStyle(.secondary)
                        }
                        if e.feedback?.reportedSymptoms == true {
                            Text("Beschwerden angegeben").font(.footnote).foregroundStyle(.orange)
                        }
                    }
                }
            }
        }
        .navigationTitle("Verlauf")
    }
}
#endif
