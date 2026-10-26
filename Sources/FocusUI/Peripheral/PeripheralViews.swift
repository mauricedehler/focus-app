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

/// Result and detail texts. The footnote under the self-report must not repeat the task-only sentence, which is shown
/// once under the task metrics. Both parts are taken from the protocol texts unchanged.
enum PeripheralTexts {
    /// First sentence of `PeripheralInstructions.noMeasurement` (display mode).
    static let noGazeCheck = "Ohne Eye-Tracking kann die App nicht prüfen, ob du zentral fixierst."
    static let taskOnly = "Berührungen und Timeouts beschreiben nur die Aufgabe – keine Aussage über deine Aufmerksamkeitsfähigkeit."

    static func resultFootnote(_ mode: PeripheralMode) -> String {
        mode == .display ? noGazeCheck : PeripheralInstructions.realWorldNoMeasurement
    }
}

/// The one, clearly visible note under the display-mode task metrics.
struct TaskOnlyNote: View {
    /// Drill-specific wording (Neurodrill 03 default unchanged).
    var text: String = PeripheralTexts.taskOnly
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.xs) {
            Image(systemName: "info.circle").font(.system(size: 13, weight: .regular))
                .foregroundStyle(FocusAccentRole.measurement.color).accessibilityHidden(true)
            Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Mode selection (two equal options, nothing preselected; after the introduction)

struct PeripheralModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: "Display-Modus", text: PeripheralInstructions.displayOptionText,
                         button: "Display-Modus wählen", visual: .peripheralDevice, flow: .peripheral(.display))
                modeCard(title: "Realitätsmodus", text: PeripheralInstructions.realWorldOptionText,
                         button: "Realitätsmodus wählen", visual: .handsField, flow: .peripheral(.realWorld))
                Text(PeripheralInstructions.noMeasurement).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Peripheres Sehen & Tippen")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(title: String, text: String, button: String, visual: NeuroVisual, flow: InstructionGate.Flow) -> some View {
        Button { router.show(InstructionGate.entryRoute(flow)) } label: {
            FocusCard {
                NeuroIllustration(visual: visual).frame(maxWidth: .infinity).frame(height: 96)
                Text(title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text(button).focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
    }
}

// MARK: Preparation (ready screens before EXECUTE)

struct PeripheralDisplayPreparationView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PeripheralDisplayConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: "Peripheres Sehen",
            subtitle: "Display-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.peripheral(.display)),
            facts: [("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden"),
                    ("Zeit pro Ziel", "\(Int(configuration.targetTimeoutSeconds)) Sekunden")],
            points: PeripheralIntro.displayPoints,
            safety: PeripheralInstructions.displaySafetyItems,
            flowNote: "Das Training läuft im Querformat. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong. "
                + PeripheralInstructions.noMeasurement
        ) {
            EmptyView()
        } onStart: {
            router.show(.peripheralSession(.display(configuration)))
        }
    }
}

struct PeripheralRealWorldPreparationView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PeripheralRealWorldConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: "Peripheres Tippen",
            subtitle: "Realitäts-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.peripheral(.realWorld)),
            facts: [("Rhythmus", "Selbstgesteuert"), ("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden")],
            points: PeripheralIntro.realWorldPoints,
            safety: PeripheralInstructions.realWorldSafetyItems,
            flowNote: "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Kein Metronom, keine Signale – nur ein sanfter Gong am Ende. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. "
                + PeripheralInstructions.realWorldNoMeasurement
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "peripheral-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.peripheralSession(.realWorld(configuration)))
        }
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

    /// Timer and controls sit exactly in the areas `PeripheralLayout` keeps free of targets (sizes unchanged).
    private func displayOverlay(_ c: PeripheralSessionController) -> some View {
        VStack(spacing: 0) {
            Text(timerText(c))
                .focusFont(.statLabel)
                .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                .frame(width: PeripheralLayout.timerArea.width, height: PeripheralLayout.timerArea.height)
            Spacer()
            if !c.isPaused {
                HStack(spacing: 32) {
                    Button("Pause") { c.pause() }
                    Button("Beenden") { c.abort() }
                }
                .buttonStyle(TrainingControlLabelStyle())
                .frame(width: PeripheralLayout.controlArea.width, height: PeripheralLayout.controlArea.height)
            }
        }
    }

    private func realWorldOverlay(_ c: PeripheralSessionController) -> some View {
        CountdownTrainingLayout(
            title: "Peripheres Tippen", instruction: "Fixiere deinen Punkt an der Wand.",
            timerText: timerText(c), isPreparation: c.countdown != nil,
            progress: c.countdown == nil ? 1 - Double(c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000))
                / (configuration.trainingDurationMs / 1000) : nil,
            showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
    }

    private func pausedOverlay(_ c: PeripheralSessionController) -> some View {
        TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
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
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: PeripheralAttention.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([("Trainingsmodus", record?.modeId.displayName ?? "–"),
                                  ("Aktive Trainingszeit", "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                                  ("Ausführung", "Selbstgesteuert")], completed: session.phase == .completed))
                if let display = record?.display {
                    // Task metrics (measurement role: Neural Blue) – describe the task only.
                    FactsCard(facts: [("Gültige Berührungen", "\(display.hitCount)"), ("Timeouts", "\(display.timeoutCount)")],
                              valueColor: FocusAccentRole.measurement.color)
                    TaskOnlyNote()
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: "Wie gut konntest du den zentralen Fixationspunkt im Blick behalten?") {
                    ForEach(PeripheralFixationAnswer.allCases, id: \.self) { answer in
                        ChoiceChip(title: answer.displayName, selected: fixation == answer) { fixation = answer }
                    }
                }
                ChoiceSection(question: "Sind Beschwerden aufgetreten?") {
                    ChoiceChip(title: "Keine", selected: noSymptoms) { noSymptoms = true; symptoms = [] }
                    ForEach(ConvergenceSymptom.allCases, id: \.self) { s in
                        ChoiceChip(title: s.displayName, selected: symptoms.contains(s)) {
                            noSymptoms = false
                            if symptoms.contains(s) { symptoms.remove(s) } else { symptoms.insert(s) }
                        }
                    }
                }
                if !symptoms.isEmpty {
                    SafetyNoticeCard(text: "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden bitte fachlich abklären.")
                }
                // The task-only sentence is shown once, directly under the task metrics (TaskOnlyNote).
                Text("Deine Antworten sind eine Selbstauskunft. " + PeripheralTexts.resultFootnote(record?.modeId ?? .display))
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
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
                    .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Peripheres Sehen & Tippen")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private var hasAnswers: Bool { fixation != nil || noSymptoms || !symptoms.isEmpty }
}

// MARK: History (separated by mode; no comparison between the modes)

struct PeripheralHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(PeripheralMode.allCases, id: \.self) { mode in
                    SessionTimeline(title: PeripheralHistory.title(mode), items: PeripheralHistory.entries(model.sessions, mode: mode).map { e in
                        TimelineItem(id: e.id, date: e.date, title: PeripheralHistory.summary(e), detail: nil, completed: e.completed,
                                     note: e.feedback?.fixation.map { "Fixation laut Selbstauskunft: \($0.displayName)" },
                                     flagged: e.feedback?.reportedSymptoms == true)
                    })
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
