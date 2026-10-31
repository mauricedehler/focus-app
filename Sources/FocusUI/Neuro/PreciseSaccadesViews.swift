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
    /// S4 (V4): task demand of this drill is fast gaze shifts.
    static let riskGroups = "Wenn du nach einer Gehirnerschütterung noch Beschwerden hast, eine Schwindelerkrankung bekannt ist "
        + "oder schnelle Blickwechsel bei dir Schwindel oder Kopfschmerzen auslösen, kläre die Übung vorher fachlich ab."

    /// Complete safety notice per mode: existing texts unchanged, then the V4 additions (instructions and ready screen).
    static func safetyItems(_ mode: SaccadeMode) -> [String] {
        (mode == .display ? [DisplaySaccadePreparationView.steps[4]] : []) + [safety, riskGroups, NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]
    }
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

/// Two equal options; nothing is preselected. Comes after the introduction, before the mode's instructions.
struct PreciseSaccadesModeSelectionView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: "Display-Modus",
                         text: "Trainiere kontrollierte Blickwechsel zwischen zwei Punkten auf deinem Bildschirm.",
                         button: "Display-Modus starten", visual: .deviceLandscape, flow: .saccades(.display))
                modeCard(title: "Realitätsmodus",
                         text: "Trainiere mit deinen Daumen als Blickziele. Du bestimmst selbst den Rhythmus.",
                         button: "Realitätsmodus starten", visual: .thumbs, flow: .saccades(.realWorld))
                Text(SaccadeTexts.noMeasurement).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Präzise Sakkaden")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(title: String, text: String, button: String, visual: NeuroVisual, flow: InstructionGate.Flow) -> some View {
        Button { router.show(InstructionGate.entryRoute(flow, sessions: model.sessions)) } label: {
            FocusCard {
                NeuroIllustration(visual: visual).frame(maxWidth: .infinity).frame(height: 84)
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

// MARK: Preparation (ready screens: summary, safety, options, start)

/// Short ready-screen points. Condensed wording of the protocol texts below; meaning unchanged.
enum SaccadeReadyPoints {
    static let display = [
        "Querformat, ungefähr 50–60 cm Abstand",
        "Bildschirm frontal, Kopf entspannt und ruhig",
        "Erst scharf und sauber sehen, dann direkt wechseln",
        "Eigener Rhythmus – Präzision vor Geschwindigkeit",
    ]
    static let realWorld = [
        "Aufrecht und entspannt, Arme nach vorne, Fäuste mit Daumen nach oben",
        "Daumennägel auf Augenhöhe, ungefähr 20–25 cm auseinander",
        "Kopf ruhig, ohne den Nacken anzuspannen",
        "Erst klar und scharf, dann wechseln – im eigenen Tempo",
    ]
}

struct DisplaySaccadePreparationView: View {
    @Environment(AppRouter.self) private var router
    @State private var color = SaccadeTargetColor.brightGreen
    @State private var largeTargets = false
    @State private var dimmed = false

    var body: some View {
        DrillReadyLayout(
            navigationTitle: "Präzise Sakkaden",
            subtitle: "Display-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.saccades(.display)),
            facts: [("Rhythmus", "Selbstgesteuert"), ("Dauer", "30 Sekunden")],
            points: SaccadeReadyPoints.display,
            safety: SaccadeTexts.safetyItems(.display),
            flowNote: "Beide Punkte bleiben die ganze Zeit gleich hell – es gibt kein Tempo und kein Wechselsignal. Das Training läuft im Querformat, damit die Punkte weit auseinanderliegen. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong."
        ) {
            FocusCard {
                SectionLabel(text: "Darstellung")
                FocusSegmentedChoice(options: [(SaccadeTargetColor.brightGreen, "Grün"), (.brightOrange, "Orange")], selection: $color)
                    .accessibilityLabel("Zielfarbe")
                    .padding(.top, FocusSpacing.s)
                Toggle("Größere Zielpunkte", isOn: $largeTargets).padding(.top, FocusSpacing.s)
                Toggle("Gedämpfte Helligkeit", isOn: $dimmed)
            }
            .focusFont(.body)
            .tint(FocusColor.accentPrimary)
        } onStart: {
            router.show(.saccadeSession(.display(configuration)))
        }
        .changingMode(to: .saccadeModeSelection)
    }

    private var configuration: DisplaySaccadeConfiguration {
        DisplaySaccadeConfiguration(targetSizePoints: largeTargets ? 28 : 20, color: color,
                                    targetOpacity: dimmed ? 0.7 : 1)
    }

    /// Protocol text (single source for instructions and ready screen).
    nonisolated static let steps = [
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
        DrillReadyLayout(
            navigationTitle: "Präzise Sakkaden",
            subtitle: "Realitäts-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.saccades(.realWorld)),
            facts: [("Rhythmus", "Selbstgesteuert"), ("Dauer", "30 Sekunden")],
            points: SaccadeReadyPoints.realWorld,
            safety: SaccadeTexts.safetyItems(.realWorld),
            flowNote: "Dauer 30 Sekunden nach 3 Sekunden Vorbereitung. Kein Metronom, keine Signale – nur ein sanfter Gong am Ende. Lass die App während des Trainings geöffnet; beim Sperren des iPhones pausiert die Übung."
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "precise-saccades-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.saccadeSession(.realWorld(RealWorldSaccadeConfiguration())))
        }
        .changingMode(to: .saccadeModeSelection)
    }

    /// Protocol texts (single source for instructions and ready screen).
    nonisolated static let positioning = [
        "Setze oder stelle dich aufrecht und entspannt hin.",
        "Strecke beide Arme bequem nach vorne.",
        "Bilde mit beiden Händen eine Faust.",
        "Strecke beide Daumen nach oben.",
        "Positioniere beide Daumennägel ungefähr auf Augenhöhe.",
        "Halte die Daumen ungefähr 20–25 cm auseinander.",
        "Halte den Kopf möglichst ruhig, ohne den Nacken anzuspannen.",
    ]

    nonisolated static let training = """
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
                Text("Das Video ist in dieser Version noch nicht enthalten. Folge der schriftlichen Anleitung.")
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
                // Display mode: layout, dots and timing unchanged; only timer and pause text restyled.
                SaccadeTargetsRepresentable(view: targets)
                VStack {
                    Text(timerText(c))
                        .focusFont(.statLabel)
                        .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                        .padding(.top, 8)
                    Spacer()
                    if !c.isPaused {
                        Button("Pause") { c.pause() }
                            .buttonStyle(TrainingControlLabelStyle())
                            .padding(.bottom, 12)
                    }
                }
            } else {
                CountdownTrainingLayout(
                    title: "Präzise Sakkaden", instruction: "Präzision vor Geschwindigkeit.",
                    timerText: timerText(c), isPreparation: c.countdown != nil,
                    progress: c.countdown == nil ? 1 - Double(c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000))
                        / (configuration.trainingDurationMs / 1000) : nil,
                    showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
            }
            if c.isPaused { pausedOverlay(c) }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func pausedOverlay(_ c: SaccadeSessionController) -> some View {
        TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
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
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: "Präzise Sakkaden")
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([("Trainingsmodus", record?.modeId.displayName ?? "–"),
                                  ("Trainingsdauer", SaccadeTexts.durationText((record?.activeTrainingMs ?? 0) / 1000)),
                                  ("Rhythmus", "Selbstgesteuert")], completed: session.phase == .completed))
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: "Konntest du dein Blickziel nach jedem Wechsel klar und ruhig fixieren?") {
                    ForEach(FixationClarityAnswer.allCases, id: \.self) { answer in
                        ChoiceChip(title: answer.displayName, selected: clarity == answer) { clarity = answer }
                    }
                }
                ChoiceSection(question: "Sind Beschwerden aufgetreten?") {
                    ChoiceChip(title: "Nein", selected: noSymptoms) { noSymptoms = true; symptoms = [] }
                    ForEach(SaccadeSymptom.allCases, id: \.self) { s in
                        ChoiceChip(title: s.displayName, selected: symptoms.contains(s)) {
                            noSymptoms = false
                            if symptoms.contains(s) { symptoms.remove(s) } else { symptoms.insert(s) }
                        }
                    }
                }
                if !symptoms.isEmpty {
                    SafetyNoticeCard(text: "Mach eine Pause und steigere das Training nicht. Bei anhaltenden oder ausgeprägten Beschwerden lass sie bitte medizinisch abklären.")
                }
                Text("Deine Antworten sind eine Selbstauskunft. " + SaccadeTexts.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                    if saved {
                        Label("Rückmeldung gespeichert", systemImage: "checkmark")
                            .focusFont(.secondary).foregroundStyle(FocusColor.accentText).frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Button("Rückmeldung speichern") {
                            controller.saveFeedback(SaccadeFeedback(
                                fixationClarity: clarity, symptoms: SaccadeSymptom.allCases.filter(symptoms.contains),
                                symptomsAnswered: noSymptoms || !symptoms.isEmpty, recordedAt: .now))
                            saved = controller.saveError == nil
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .disabled(clarity == nil && !noSymptoms && symptoms.isEmpty)
                    }
                    Button("Fertig", action: onDone).buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Präzise Sakkaden")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}

// MARK: History

struct PreciseSaccadesHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(SaccadeMode.allCases, id: \.self) { mode in
                    SessionTimeline(title: mode.displayName, items: PreciseSaccadesHistory.entries(model.sessions, mode: mode).map { e in
                        TimelineItem(id: e.id, date: e.date,
                                     title: SaccadeTexts.summary(mode: e.mode, activeSeconds: e.activeSeconds, legacyBPM: e.legacyBPM),
                                     detail: nil, completed: e.completed,
                                     note: e.feedback?.fixationClarity.map { "Fixation laut Selbstauskunft: \($0.displayName)" },
                                     flagged: e.feedback?.reportedSymptoms == true)
                    })
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Präzise Sakkaden – Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
