#if canImport(UIKit)
import SwiftUI
import FocusCore

extension PeripheralMode {
    var displayName: String {
        switch self {
        case .display: String(localized: "Display-Modus")
        case .realWorld: String(localized: "Realitätsmodus")
        }
    }
}

extension PeripheralFixationAnswer {
    var displayName: String {
        switch self {
        case .throughout: String(localized: "Durchgehend")
        case .mostly: String(localized: "Meistens")
        case .partly: String(localized: "Teilweise")
        case .notReliable: String(localized: "Nicht zuverlässig")
        }
    }
}

// MARK: Mode selection (two equal options, nothing preselected)

struct PeripheralModeSelectionView: View {
    var body: some View {
        List {
            Section {
                Text(PeripheralInstructions.noMeasurement)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            modeSection(title: "Display-Modus", text: PeripheralInstructions.displayOptionText,
                        button: "Display-Modus wählen", route: .peripheralPreparation(.display))
            modeSection(title: "Realitätsmodus", text: PeripheralInstructions.realWorldOptionText,
                        button: "Realitätsmodus wählen", route: .peripheralPreparation(.realWorld))
            Section {
                NavigationLink(value: AppRoute.neuroDrillHistory(PeripheralAttention.drillId)) {
                    Label("Verlauf", systemImage: "list.bullet")
                }
            }
        }
        .navigationTitle("Peripheres Sehen & Tippen")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeSection(title: String, text: String, button: String, route: AppRoute) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(text).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
            NavigationLink(value: route) { Text(button) }
        }
    }
}

// MARK: Preparation

struct PeripheralDisplayPreparationView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PeripheralDisplayConfiguration()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Peripheres Sehen").font(.title2.weight(.semibold))
                    Text("Display-Training").foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section("Anleitung") {
                ForEach(Array(PeripheralInstructions.displaySteps.enumerated()), id: \.offset) { i, step in
                    Text("\(i + 1). \(step)")
                }
                Text(PeripheralInstructions.displayGaze).font(.headline)
            }
            Section("Sicherheit") {
                ForEach(PeripheralInstructions.displaySafety, id: \.self) { Text($0).foregroundStyle(.secondary) }
            }
            Section {
                LabeledContent("Dauer", value: "\(Int(configuration.trainingDurationSeconds)) Sekunden")
                LabeledContent("Zeit pro Ziel", value: "\(Int(configuration.targetTimeoutSeconds)) Sekunden")
                Button("Training starten") { router.show(.peripheralSession(.display(configuration))) }
                    .font(.headline)
            } footer: {
                Text("Das Training läuft im Querformat. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong. "
                     + PeripheralInstructions.noMeasurement)
            }
        }
        .navigationTitle("Peripheres Sehen")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PeripheralRealWorldPreparationView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PeripheralRealWorldConfiguration()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Peripheres Tippen").font(.title2.weight(.semibold))
                    Text("Realitäts-Training").foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section {
                InstructionVideoView(resourceName: "peripheral-real-world-demo", fileExtension: "mp4")
            } header: {
                Text("Demonstration")
            }
            Section("Positionierung") {
                ForEach(Array(PeripheralInstructions.realWorldPositioning.enumerated()), id: \.offset) { i, step in
                    Text("\(i + 1). \(step)")
                }
            }
            Section("Training") {
                Text(PeripheralInstructions.realWorldTraining)
            }
            Section("Sicherheit") {
                ForEach(PeripheralInstructions.realWorldSafety, id: \.self) { Text($0).foregroundStyle(.secondary) }
            }
            Section {
                LabeledContent("Dauer", value: "\(Int(configuration.trainingDurationSeconds)) Sekunden")
                LabeledContent("Rhythmus", value: "Selbstgesteuert")
                Button("Training starten") { router.show(.peripheralSession(.realWorld(configuration))) }
                    .font(.headline)
            } footer: {
                Text("Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Kein Metronom, keine Signale – nur ein sanfter Gong am Ende. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. "
                     + PeripheralInstructions.realWorldNoMeasurement)
            }
        }
        .navigationTitle("Peripheres Tippen")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Training

struct PeripheralTargetsRepresentable: UIViewRepresentable {
    let view: PeripheralTargetsView
    func makeUIView(context: Context) -> PeripheralTargetsView { view }
    func updateUIView(_ uiView: PeripheralTargetsView, context: Context) {}
}

struct PeripheralSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: PeripheralSessionController?
    let configuration: PeripheralModeConfiguration

    /// The display training runs in landscape; the real-world mode keeps the app orientation (portrait).
    private var requiresLandscape: Bool { configuration.display?.orientation == .landscape }

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let c = controller {
                    content(c)
                } else if requiresLandscape {
                    rotateHint
                } else {
                    Color.black.ignoresSafeArea()
                }
            }
            .onAppear {
                if requiresLandscape { OrientationLock.set(.landscape) }
                startIfReady(size: geometry.size)
            }
            .onChange(of: geometry.size) { _, size in startIfReady(size: size) }
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onChange(of: controller?.stage) { _, stage in
            if stage == .relaxing || stage == .finished || stage == .aborted { OrientationLock.set(.portrait) }
        }
        .onDisappear {
            controller?.viewDisappeared()
            OrientationLock.set(.portrait)
        }
    }

    /// Starts only once the layout is landscape where required, so the targets are laid out in the final geometry and
    /// no preparation time is lost while rotating.
    private func startIfReady(size: CGSize) {
        guard controller == nil, size.width > 0, !requiresLandscape || size.width > size.height else { return }
        let c = PeripheralSessionController(configuration: configuration, layoutSize: size, model: model)
        controller = c
        c.start()
    }

    private var rotateHint: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "rotate.right").font(.largeTitle).foregroundStyle(.white.opacity(0.7))
                Text("Halte dein Gerät waagerecht").font(.headline).foregroundStyle(.white)
                Text("Das Training startet im Querformat.").font(.footnote).foregroundStyle(.white.opacity(0.6))
                Button("Zurück") { if !router.path.isEmpty { router.path.removeLast() } }
                    .font(.footnote).foregroundStyle(.white.opacity(0.6)).padding(.top, 8)
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func content(_ c: PeripheralSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            PeripheralRelaxationView(controller: c)
        case .finished, .aborted:
            if let session = c.result {
                PeripheralCompletionView(controller: c, session: session) {
                    router.path = [.neuroDrill(PeripheralAttention.drillId)]
                }
            }
        case .failed(let message):
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Start nicht möglich").font(.headline).foregroundStyle(.white)
                    Text(message).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                    Button("Zurück") { router.path = [.neuroDrill(PeripheralAttention.drillId)] }
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(32)
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        default:
            training(c)
        }
    }

    private func training(_ c: PeripheralSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let targets = c.targetsView {
                PeripheralTargetsRepresentable(view: targets)
                displayOverlay(c)
            } else {
                realWorldOverlay(c)
            }
            if c.isPaused { pausedOverlay(c) }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        // Targets at the top and bottom lie on the physical screen edge (no safe-area inset there in landscape).
        // Without this, iOS delays or swallows taps there for Notification Center / Home gestures.
        .defersSystemGestures(on: .all)
    }

    /// Timer and controls sit exactly in the areas `PeripheralLayout` keeps free of targets.
    private func displayOverlay(_ c: PeripheralSessionController) -> some View {
        VStack(spacing: 0) {
            Text(timerText(c))
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: PeripheralLayout.timerArea.width, height: PeripheralLayout.timerArea.height)
            Spacer()
            if !c.isPaused {
                HStack(spacing: 32) {
                    Button("Pause") { c.pause() }
                    Button("Beenden") { c.abort() }
                }
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.4))
                .frame(width: PeripheralLayout.controlArea.width, height: PeripheralLayout.controlArea.height)
            }
        }
    }

    private func realWorldOverlay(_ c: PeripheralSessionController) -> some View {
        VStack(spacing: 10) {
            Spacer()
            if c.countdown != nil {
                Text("Vorbereitung").font(.footnote).foregroundStyle(.white.opacity(0.45))
            }
            Text(timerText(c))
                .font(.system(size: 64, weight: .light).monospacedDigit())
                .foregroundStyle(.white.opacity(0.85))
            Text("Peripheres Tippen").font(.footnote).foregroundStyle(.white.opacity(0.5))
            Spacer()
            if !c.isPaused {
                Button("Pause") { c.pause() }
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.bottom, 12)
            }
        }
        .transaction { $0.animation = nil }
    }

    private func pausedOverlay(_ c: PeripheralSessionController) -> some View {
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.9))
    }

    private func timerText(_ c: PeripheralSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Relaxation (optional, 10 s, not part of the training time, no sound)

struct PeripheralRelaxationView: View {
    let controller: PeripheralSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(PeripheralInstructions.relaxationTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Text(PeripheralInstructions.relaxationText)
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

struct PeripheralCompletionView: View {
    let controller: PeripheralSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var fixation: PeripheralFixationAnswer?
    @State private var noSymptoms = false
    @State private var symptoms: Set<ConvergenceSymptom> = []

    var body: some View {
        let record = session.peripheralAttention
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.phase == .completed ? "Training abgeschlossen" : "Training beendet")
                        .font(.title2.weight(.semibold))
                    Text(PeripheralAttention.name).foregroundStyle(.secondary)
                }
                LabeledContent("Trainingsmodus", value: record?.modeId.displayName ?? "–")
                LabeledContent("Aktive Trainingszeit", value: "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden")
                LabeledContent("Ausführung", value: "Selbstgesteuert")
                if let display = record?.display {
                    LabeledContent("Gültige Berührungen", value: "\(display.hitCount)")
                    LabeledContent("Timeouts", value: "\(display.timeoutCount)")
                }
            } footer: {
                if record?.display != nil {
                    Text("Berührungen und Timeouts beschreiben nur die Aufgabe – keine Aussage über deine Aufmerksamkeitsfähigkeit.")
                }
            }
            if let error = controller.saveError {
                Section("Speichern") { Text(error).foregroundStyle(.red) }
            }
            Section("Wie gut konntest du den zentralen Fixationspunkt im Blick behalten?") {
                ForEach(PeripheralFixationAnswer.allCases, id: \.self) { answer in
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
                        controller.saveFeedback(PeripheralFeedback(
                            fixation: fixation, symptoms: ConvergenceSymptom.allCases.filter(symptoms.contains),
                            symptomsAnswered: noSymptoms || !symptoms.isEmpty, recordedAt: .now))
                        // Stay on the screen if the answers could not be saved (the error is shown above).
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .font(.headline)
            } footer: {
                Text("Deine Antworten sind eine Selbstauskunft. " + PeripheralInstructions.noMeasurement)
            }
        }
        .navigationTitle("Peripheres Sehen & Tippen")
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

// MARK: History (separated by mode; no comparison between the modes)

struct PeripheralHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            ForEach(PeripheralMode.allCases, id: \.self) { mode in
                let entries = PeripheralHistory.entries(model.sessions, mode: mode)
                Section(PeripheralHistory.title(mode)) {
                    if entries.isEmpty {
                        Text("Noch keine Sessions.").foregroundStyle(.secondary)
                    }
                    ForEach(entries) { e in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(PeripheralHistory.summary(e))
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
        }
        .navigationTitle("Verlauf")
    }
}
#endif
