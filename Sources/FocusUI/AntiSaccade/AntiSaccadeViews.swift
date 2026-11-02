#if canImport(UIKit)
import SwiftUI
import FocusCore

struct AntiSaccadeStageRepresentable: UIViewRepresentable {
    let view: AntiSaccadeStageView
    func makeUIView(context: Context) -> AntiSaccadeStageView { view }
    func updateUIView(_ uiView: AntiSaccadeStageView, context: Context) {}
}

struct AntiSaccadeSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: AntiSaccadeSessionController?
    let configuration: AntiSaccadeConfiguration

    private var requiresLandscape: Bool { configuration.display?.orientation == .landscape }

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let c = controller { content(c) } else if requiresLandscape { rotateHint } else { Color.black.ignoresSafeArea() }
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

    /// Display mode starts only in landscape (the targets are laid out in the final geometry; no time is lost rotating).
    private func startIfReady(size: CGSize) {
        guard controller == nil, size.width > 0, !requiresLandscape || size.width > size.height else { return }
        let c = AntiSaccadeSessionController(configuration: configuration, model: model)
        controller = c
        c.start()
    }

    private func back() { router.path = [.neuroDrill(AntiSaccades.drillId)] }

    private var rotateHint: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "rotate.right").font(.largeTitle).foregroundStyle(.white.opacity(0.7)).accessibilityHidden(true)
                Text("Halte dein Gerät waagerecht").font(.headline).foregroundStyle(.white)
                Text("Das Training startet im Querformat.").font(.footnote).foregroundStyle(.white.opacity(0.6))
                Button("Zurück") { if !router.path.isEmpty { router.path.removeLast() } }
                    .font(.footnote).foregroundStyle(.white.opacity(0.6)).frame(minWidth: 88, minHeight: 44)
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func content(_ c: AntiSaccadeSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            AntiSaccadeCoolDownView(controller: c)
        case .finished:
            if let session = c.result { AntiSaccadeCompletionView(controller: c, session: session, onDone: back) }
        case .aborted:
            if let session = c.result { AntiSaccadeCompletionView(controller: c, session: session, onDone: back) }
            else { Color.black.ignoresSafeArea().onAppear(perform: back) }                 // ended in the practice: nothing stored
        case .practiceDone:
            AntiSaccadePracticeDoneView(controller: c)
        case .failed(let message):
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Start nicht möglich").font(.headline).foregroundStyle(.white)
                    Text(message).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                    Button("Zurück", action: back).foregroundStyle(.white.opacity(0.7)).frame(minHeight: 44)
                }
                .padding(32)
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        default:
            training(c)
        }
    }

    private func training(_ c: AntiSaccadeSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let v = c.stageView {
                AntiSaccadeStageRepresentable(view: v)
                displayChrome(c)
            } else {
                CountdownTrainingLayout(
                    title: AntiSaccades.name, instruction: AntiSaccadeTexts.realWorldInstruction,
                    timerText: timerText(c), isPreparation: c.countdown != nil,
                    progress: c.countdown == nil ? c.progress : nil,
                    showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
            }
            if c.isPaused {
                ZStack {
                    Color.black.ignoresSafeArea()
                    TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
                }
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    /// Display chrome: status at the top (practice / countdown / time), the practice hint below it, pause and end at the
    /// bottom corners – away from the three targets. No motion of its own.
    private func displayChrome(_ c: AntiSaccadeSessionController) -> some View {
        VStack(spacing: 6) {
            Text(statusText(c))
                .font(.system(size: 15, weight: .medium).monospacedDigit())
                .foregroundStyle(TrainingChrome.textSecondary.opacity(0.7))
            Text(c.practiceHint.map(AntiSaccadeTexts.practiceHint) ?? " ")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(TrainingChrome.textPrimary.opacity(0.85))
                .accessibilityHidden(c.practiceHint == nil)
            Spacer()
            if !c.isPaused {
                HStack {
                    Button("Pause") { c.pause() }.buttonStyle(TrainingControlLabelStyle())
                        .frame(minWidth: 64, minHeight: 44).contentShape(Rectangle())
                        .accessibilityLabel("Training pausieren")
                    Spacer()
                    Button("Beenden") { c.abort() }.buttonStyle(TrainingControlLabelStyle())
                        .frame(minWidth: 64, minHeight: 44).contentShape(Rectangle())
                        .accessibilityLabel("Training beenden")
                }
                .padding(.horizontal, 24)
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .transaction { $0.animation = nil }
    }

    private func statusText(_ c: AntiSaccadeSessionController) -> String {
        if c.isPracticing { return AntiSaccadeTexts.practiceTitle }
        if let n = c.countdown { return "Vorbereitung · \(n)" }
        return "Training · " + timerText(c)
    }

    private func timerText(_ c: AntiSaccadeSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? configuration.protocolConfiguration.trainingDurationSeconds
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Between practice and training (frozen training chrome, like the pause overlay)

struct AntiSaccadePracticeDoneView: View {
    let controller: AntiSaccadeSessionController

    var body: some View {
        let c = controller
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Text(AntiSaccadeTexts.practiceDoneTitle).font(.title3.weight(.semibold)).foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(AntiSaccadeTexts.practiceDoneText).font(.callout).foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center).frame(maxWidth: 460).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    Button("Übung wiederholen") { c.repeatPractice() }.buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 220)
                    Button("Training starten") { c.startTraining() }.buttonStyle(TrainingPrimaryButtonStyle()).frame(maxWidth: 220)
                }
                .padding(.top, 6)
                Button("Beenden") { c.abort() }.font(.footnote).foregroundStyle(.white.opacity(0.55)).frame(minWidth: 88, minHeight: 44)
            }
            .padding(24)
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
    }
}

// MARK: Cool-down (optional, 10 s, not part of the training time, no sound)

struct AntiSaccadeCoolDownView: View {
    let controller: AntiSaccadeSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(AntiSaccadeTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    .accessibilityAddTraits(.isHeader)
                Text(AntiSaccadeTexts.coolDownText).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
                    .padding(.horizontal, 32).fixedSize(horizontal: false, vertical: true)
                Text("\(controller.relaxationRemainingSeconds ?? 0)").font(.title2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4)).padding(.top, 8)
                    .accessibilityLabel("Noch \(controller.relaxationRemainingSeconds ?? 0) Sekunden")
                Spacer()
                Button("Überspringen") { controller.skipRelaxation() }
                    .font(.footnote).foregroundStyle(.white.opacity(0.55))
                    .frame(minWidth: 120, minHeight: 44).contentShape(Rectangle())
                    .padding(.bottom, 8)
            }
            .transaction { $0.animation = nil }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

// MARK: Result and optional self-estimate

struct AntiSaccadeCompletionView: View {
    let controller: AntiSaccadeSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var mistakes: AntiSaccadeMistakeEstimate?

    var body: some View {
        let record = session.antiSaccades
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: record.map { AntiSaccadeHistory.title($0.modeId) } ?? AntiSaccades.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: session.phase == .completed))
                Text(record?.modeId == .display ? AntiSaccadeTexts.displayNoMeasurement : AntiSaccadeTexts.realWorldNoRating)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if (record?.display?.flaggedCues ?? 0) > 0 {
                    Text(AntiSaccadeTexts.lateNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: AntiSaccadeTexts.mistakesQuestion) {
                    ForEach(AntiSaccadeMistakeEstimate.allCases, id: \.self) { e in
                        ChoiceChip(title: AntiSaccadeTexts.name(e), selected: mistakes == e) { mistakes = mistakes == e ? nil : e }
                    }
                }
                Text(AntiSaccadeTexts.selfReportNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if mistakes != nil {
                        controller.saveFeedback(AntiSaccadeFeedback(mistakes: mistakes, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(AntiSaccades.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: AntiSaccadeRecord?) -> [(String, String)] {
        var f = [("Trainingsmodus", r?.modeId.displayName ?? "–"),
                 ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden")]
        if let d = r?.display { f.append(("Reize gezeigt", "\(d.shownCues) von \(d.presentations.count)")) }
        else { f.append(("Ausführung", "Mit Partner, ohne Bewertung")) }
        return f
    }
}

// MARK: History (separated by mode)

struct AntiSaccadeHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(AntiSaccadeMode.allCases, id: \.self) { mode in
                    let entries = AntiSaccadeHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: AntiSaccadeHistory.title(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: AntiSaccadeHistory.summary(e), detail: nil, completed: e.completed,
                                     note: AntiSaccadeHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.mistakes.map { "Selbsteinschätzung: \(AntiSaccadeTexts.name($0)) zum bewegten Ziel" },
                                     flagged: false)
                    })
                }
                Text("Display- und Realitätsmodus werden getrennt geführt und nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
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
