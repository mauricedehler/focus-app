#if canImport(UIKit)
import SwiftUI
import AVKit
import FocusCore

extension SaccadeMode {
    var displayName: String {
        switch self {
        case .display: String(localized: "Display-Modus")
        case .realWorld: String(localized: "Realitätsmodus")
        }
    }
}

extension FixationClarityAnswer {
    var displayName: String {
        switch self {
        case .yesThroughout: String(localized: "Ja, durchgehend")
        case .mostly: String(localized: "Meistens")
        case .partially: String(localized: "Teilweise")
        case .no: String(localized: "Nein")
        }
    }
}

extension SaccadeSymptom {
    var displayName: String {
        switch self {
        case .eyeStrain: String(localized: "Augenbeschwerden")
        case .headache: String(localized: "Kopfschmerzen")
        case .dizziness: String(localized: "Schwindel")
        case .visualDisturbance: String(localized: "Doppelbilder / andere Sehstörungen")
        }
    }
}

enum SaccadeTexts {
    static let safety = "Beende die Übung bei Schwindel, Doppelbildern, Kopfschmerzen oder deutlichen Augenbeschwerden."
    static let noMeasurement = "Ohne Eye-Tracking misst die App keine Augenbewegungen. Gespeichert werden nur Trainingsparameter und deine Rückmeldung."

    static func durationText(_ seconds: Double) -> String { "\(Int(seconds.rounded())) Sekunden" }

    /// `legacyBPM`: only for sessions of the removed paced pre-release variant.
    static func summary(mode: SaccadeMode, activeSeconds: Double, legacyBPM: Int?) -> String {
        let duration = durationText(activeSeconds)
        switch mode {
        case .display: return "\(duration) · \(legacyBPM.map { "\($0) BPM (frühere Version)" } ?? "Selbstgesteuert")"
        case .realWorld: return "\(duration) · Selbstgesteuert"
        }
    }
}

// MARK: Mode selection

/// Two equal options; nothing is preselected.
struct PreciseSaccadesModeSelectionView: View {
    var body: some View {
        List {
            Section {
                Text("Gezielte horizontale Blickwechsel zwischen zwei Zielen mit anschließender ruhiger Fixation.")
                Text(SaccadeTexts.noMeasurement)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            modeSection(title: "Display-Modus",
                        text: "Trainiere kontrollierte Blickwechsel zwischen zwei Punkten auf deinem Bildschirm.",
                        button: "Display-Modus starten", route: .saccadePreparation(.display))
            modeSection(title: "Realitätsmodus",
                        text: "Trainiere mit deinen Daumen als Blickziele. Du bestimmst selbst den Rhythmus.",
                        button: "Realitätsmodus starten", route: .saccadePreparation(.realWorld))
            Section {
                NavigationLink(value: AppRoute.neuroDrillHistory(PreciseSaccades.drillId)) {
                    Label("Verlauf", systemImage: "list.bullet")
                }
            }
        }
        .navigationTitle("Präzise Sakkaden")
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

struct DisplaySaccadePreparationView: View {
    @Environment(AppRouter.self) private var router
    @State private var color = SaccadeTargetColor.brightGreen
    @State private var largeTargets = false
    @State private var dimmed = false

    var body: some View {
        List {
            Section {
                Text("Display-Training").font(.headline)
                ForEach(Array(Self.steps.enumerated()), id: \.offset) { i, step in
                    Text("\(i + 1). \(step)")
                }
            }
            Section {
                Text(SaccadeTexts.safety).foregroundStyle(.secondary)
            } header: {
                Text("Sicherheit")
            }
            Section {
                LabeledContent("Rhythmus", value: "Selbstgesteuert")
                LabeledContent("Dauer", value: "30 Sekunden")
            } header: {
                Text("Ablauf")
            } footer: {
                Text("Beide Punkte bleiben die ganze Zeit gleich hell – es gibt kein Tempo und kein Wechselsignal. Das Training läuft im Querformat, damit die Punkte weit auseinanderliegen. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong.")
            }
            Section("Darstellung") {
                Picker("Zielfarbe", selection: $color) {
                    Text("Grün").tag(SaccadeTargetColor.brightGreen)
                    Text("Orange").tag(SaccadeTargetColor.brightOrange)
                }
                Toggle("Größere Zielpunkte", isOn: $largeTargets)
                Toggle("Gedämpfte Helligkeit", isOn: $dimmed)
            }
            Section {
                Button("Training starten") { router.show(.saccadeSession(.display(configuration))) }
            }
        }
        .navigationTitle("Präzise Sakkaden")
    }

    private var configuration: DisplaySaccadeConfiguration {
        DisplaySaccadeConfiguration(targetSizePoints: largeTargets ? 28 : 20, color: color,
                                    targetOpacity: dimmed ? 0.7 : 1)
    }

    static let steps = [
        "Halte dein Gerät waagerecht (Querformat) in einem angenehmen Abstand vor dein Gesicht, ungefähr 50–60 cm, sofern du beide Ziele klar erkennen kannst.",
        "Richte den Bildschirm möglichst frontal zu deinen Augen aus.",
        "Halte deinen Kopf entspannt und möglichst ruhig.",
        "Fixiere zuerst den linken Punkt. Sobald du ihn scharf und sauber siehst, springe mit dem Blick direkt zum rechten Punkt – und von dort wieder zurück, sobald er scharf und sauber erscheint. Du bestimmst den Rhythmus selbst. Präzision vor Geschwindigkeit.",
        "Vermeide extreme oder schmerzhafte Augenbewegungen.",
    ]
}

struct RealWorldSaccadePreparationView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            Section {
                Text("Realitäts-Training").font(.headline)
                Text("Trainiere kontrollierte Blicksprünge zwischen deinen beiden Daumennägeln.")
            }
            Section {
                InstructionVideoView(resourceName: "precise-saccades-real-world-demo", fileExtension: "mp4")
            } header: {
                Text("Demonstration")
            }
            Section("Positionierung") {
                ForEach(Array(Self.positioning.enumerated()), id: \.offset) { i, step in Text("\(i + 1). \(step)") }
            }
            Section("Training") {
                Text(Self.training)
            }
            Section {
                Text(SaccadeTexts.safety).foregroundStyle(.secondary)
            } header: {
                Text("Sicherheit")
            } footer: {
                Text("Dauer 30 Sekunden nach 3 Sekunden Vorbereitung. Kein Metronom, keine Signale – nur ein sanfter Gong am Ende. Lass die App während des Trainings geöffnet; beim Sperren des iPhones pausiert die Übung.")
            }
            Section {
                Button("Training starten") { router.show(.saccadeSession(.realWorld(RealWorldSaccadeConfiguration()))) }
            }
        }
        .navigationTitle("Präzise Sakkaden")
    }

    static let positioning = [
        "Setze oder stelle dich aufrecht und entspannt hin.",
        "Strecke beide Arme bequem nach vorne.",
        "Bilde mit beiden Händen eine Faust.",
        "Strecke beide Daumen nach oben.",
        "Positioniere beide Daumennägel ungefähr auf Augenhöhe.",
        "Halte die Daumen ungefähr 20–25 cm auseinander.",
        "Halte den Kopf möglichst ruhig, ohne den Nacken anzuspannen.",
    ]

    static let training = """
        Fixiere zunächst deinen linken Daumennagel.

        Sobald du ihn klar und scharf erkennst, springe mit deinem Blick direkt zum rechten Daumennagel.

        Halte deinen Blick dort ruhig.

        Sobald der rechte Daumennagel klar erscheint, wechsle zurück zum linken Daumen.

        Wiederhole die Blickwechsel in deinem eigenen Tempo.

        Präzision vor Geschwindigkeit.
        """
}

/// Plays a bundled demonstration video. If the asset is not part of the app yet, says so plainly instead of
/// showing a stand-in.
struct InstructionVideoView: View {
    let resourceName: String
    let fileExtension: String

    var body: some View {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: fileExtension) {
            VideoPlayer(player: AVPlayer(url: url))
                .frame(height: 220)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "video.slash").font(.title2).foregroundStyle(.secondary)
                Text("Demonstrationsvideo noch nicht verfügbar").font(.subheadline.weight(.semibold))
                Text("Das Video ist in dieser Version noch nicht enthalten. Folge der schriftlichen Anleitung unten.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }
}

// MARK: Training

struct SaccadeTargetsRepresentable: UIViewRepresentable {
    let view: SaccadeTargetsView
    func makeUIView(context: Context) -> SaccadeTargetsView { view }
    func updateUIView(_ uiView: SaccadeTargetsView, context: Context) {}
}

struct SaccadeSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: SaccadeSessionController?
    let configuration: SaccadeModeConfiguration

    /// Display training runs in landscape (wider target distance); real-world mode keeps the app orientation.
    private var requiresLandscape: Bool { configuration.display?.orientation == .landscape }

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let c = controller {
                    content(c)
                } else if requiresLandscape {
                    rotateHint
                } else {
                    Color.black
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
            if stage == .finished || stage == .aborted { OrientationLock.set(.portrait) }
        }
        .onDisappear {
            controller?.viewDisappeared()
            OrientationLock.set(.portrait)
        }
    }

    /// The session (and its 3-second preparation) starts only once the layout is landscape where required,
    /// so the targets are laid out in the final geometry and no preparation time is lost while rotating.
    private func startIfReady(size: CGSize) {
        guard controller == nil, size.width > 0, !requiresLandscape || size.width > size.height else { return }
        let c = SaccadeSessionController(configuration: configuration, model: model)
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
    private func content(_ c: SaccadeSessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result {
                SaccadeCompletionView(controller: c, session: session) {
                    router.path = [.neuroDrill(PreciseSaccades.drillId)]
                }
            }
        case .failed(let message):
            ContentUnavailableView("Start nicht möglich", systemImage: "xmark.octagon", description: Text(message))
        default:
            training(c)
        }
    }

    private func training(_ c: SaccadeSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let targets = c.targetsView {
                SaccadeTargetsRepresentable(view: targets)
            }
            VStack {
                Text(timerText(c))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.top, 8)
                Spacer()
                if !c.isPaused {
                    Button("Pause") { c.pause() }
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 12)
                }
            }
            if c.isPaused { pausedOverlay(c) }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func pausedOverlay(_ c: SaccadeSessionController) -> some View {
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

    private func timerText(_ c: SaccadeSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000)
        return String(format: "00:%02d", s)
    }
}

// MARK: Completion

struct SaccadeCompletionView: View {
    let controller: SaccadeSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var clarity: FixationClarityAnswer?
    @State private var noSymptoms = false
    @State private var symptoms: Set<SaccadeSymptom> = []
    @State private var saved = false

    var body: some View {
        let record = session.preciseSaccades
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.phase == .completed ? "Training abgeschlossen" : "Training beendet")
                        .font(.title2.weight(.semibold))
                    Text("Präzise Sakkaden").foregroundStyle(.secondary)
                }
                LabeledContent("Trainingsmodus", value: record?.modeId.displayName ?? "–")
                LabeledContent("Trainingsdauer", value: SaccadeTexts.durationText((record?.activeTrainingMs ?? 0) / 1000))
                LabeledContent("Rhythmus", value: "Selbstgesteuert")
            }
            if let error = controller.saveError {
                Section("Speichern") { Text(error).foregroundStyle(.red) }
            }
            Section("Konntest du dein Blickziel nach jedem Wechsel klar und ruhig fixieren?") {
                ForEach(FixationClarityAnswer.allCases, id: \.self) { answer in
                    choice(answer.displayName, selected: clarity == answer) { clarity = answer }
                }
            }
            Section("Sind Beschwerden aufgetreten?") {
                choice("Nein", selected: noSymptoms) { noSymptoms = true; symptoms = [] }
                ForEach(SaccadeSymptom.allCases, id: \.self) { s in
                    choice(s.displayName, selected: symptoms.contains(s)) {
                        noSymptoms = false
                        if symptoms.contains(s) { symptoms.remove(s) } else { symptoms.insert(s) }
                    }
                }
            }
            if !symptoms.isEmpty {
                Section {
                    Text("Mach eine Pause und steigere das Training nicht. Bei anhaltenden oder ausgeprägten Beschwerden lass sie bitte medizinisch abklären.")
                } header: {
                    Text("Sicherheitshinweis")
                }
            }
            Section {
                if saved {
                    Label("Rückmeldung gespeichert", systemImage: "checkmark")
                } else {
                    Button("Rückmeldung speichern") {
                        controller.saveFeedback(SaccadeFeedback(
                            fixationClarity: clarity, symptoms: SaccadeSymptom.allCases.filter(symptoms.contains),
                            symptomsAnswered: noSymptoms || !symptoms.isEmpty, recordedAt: .now))
                        saved = controller.saveError == nil
                    }
                    .disabled(clarity == nil && !noSymptoms && symptoms.isEmpty)
                }
                Button("Fertig", action: onDone)
            } footer: {
                Text("Deine Antworten sind eine Selbstauskunft. " + SaccadeTexts.noMeasurement)
            }
        }
        .navigationTitle("Präzise Sakkaden")
        .navigationBarBackButtonHidden()
    }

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

// MARK: History

struct PreciseSaccadesHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            ForEach(SaccadeMode.allCases, id: \.self) { mode in
                let entries = PreciseSaccadesHistory.entries(model.sessions, mode: mode)
                Section(mode.displayName) {
                    if entries.isEmpty {
                        Text("Noch keine Sessions.").foregroundStyle(.secondary)
                    }
                    ForEach(entries) { e in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(SaccadeTexts.summary(mode: e.mode, activeSeconds: e.activeSeconds, legacyBPM: e.legacyBPM))
                            Text(e.date.formatted(.dateTime.day().month().year().hour().minute())
                                 + (e.completed ? "" : " · beendet vor Ablauf"))
                                .font(.footnote).foregroundStyle(.secondary)
                            if let clarity = e.feedback?.fixationClarity {
                                Text("Fixation laut Selbstauskunft: \(clarity.displayName)").font(.footnote).foregroundStyle(.secondary)
                            }
                            if e.feedback?.reportedSymptoms == true {
                                Text("Beschwerden angegeben").font(.footnote).foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Präzise Sakkaden – Verlauf")
    }
}
#endif
