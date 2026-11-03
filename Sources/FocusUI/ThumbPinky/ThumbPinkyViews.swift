#if canImport(UIKit)
import SwiftUI
import FocusCore

struct ThumbPinkySessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: ThumbPinkySessionController?
    let configuration: ThumbPinkyConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = ThumbPinkySessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(ThumbPinkySwitch.drillId)] }

    @ViewBuilder
    private func content(_ c: ThumbPinkySessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result { ThumbPinkyCompletionView(controller: c, session: session, onDone: back) }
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
            ZStack {
                ThumbPinkyTrainingLayout(controller: c)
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
    }
}

/// EXECUTE: drill name, the chosen level, the two positions A ⇄ B (static – no finger animation), the large countdown,
/// progress, close and pause. Same chrome as `CountdownTrainingLayout`, with the movement display in the centre.
struct ThumbPinkyTrainingLayout: View {
    let controller: ThumbPinkySessionController

    var body: some View {
        let level = controller.configuration.level
        VStack(spacing: 0) {
            ZStack {
                Text("TRAINING").focusFont(.screenLabel).foregroundStyle(TrainingChrome.textSecondary)
                HStack {
                    Button { controller.pause() } label: {
                        Image(systemName: "xmark").font(.system(size: 19, weight: .light)).foregroundStyle(TrainingChrome.textPrimary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Training unterbrechen")
                    .opacity(controller.isPaused ? 0 : 1)
                    Spacer()
                }
            }
            .padding(.horizontal, FocusSpacing.xs)
            ProgressTrack(value: controller.countdown == nil ? controller.progress : 0)
                .frame(width: 240)
                .padding(.top, FocusSpacing.l)
            VStack(spacing: FocusSpacing.xs) {
                Text(controller.countdown != nil ? ThumbPinkyTexts.preparationTitle : ThumbPinkySwitch.name)
                    .focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary).multilineTextAlignment(.center)
                Text(ThumbPinkyTexts.levelLabel(level)).focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
                Text(controller.countdown != nil ? ThumbPinkyTexts.preparationInstruction : ThumbPinkyTexts.levelInstruction(level))
                    .focusFont(.body).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.l)
            .padding(.top, FocusSpacing.l)
            NeuroIllustration(visual: .thumbPinkySwitch).frame(maxWidth: 320).frame(height: 150)
                .padding(.top, FocusSpacing.m)
                .accessibilityLabel("Position A: links kleiner Finger, rechts Daumen. Position B: links Daumen, rechts kleiner Finger.")
            Text(ThumbPinkyTexts.switchHint).focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
            Spacer(minLength: FocusSpacing.s)
            VStack(spacing: FocusSpacing.xs) {
                Label(controller.countdown != nil ? "Vorbereitung" : "Zeit", systemImage: "stopwatch")
                    .focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
                Text(timerText).font(.system(size: 64, weight: .light).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textPrimary.opacity(0.9))
                    .accessibilityLabel(controller.countdown.map { "Start in \($0) Sekunden" } ?? "Noch \(remaining) Sekunden")
            }
            Spacer(minLength: FocusSpacing.s)
            RoundPauseButton(action: { controller.pause() })
                .opacity(controller.isPaused ? 0 : 1)
                .disabled(controller.isPaused)
                .padding(.bottom, FocusSpacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .transaction { $0.animation = nil }
    }

    private var remaining: Int { controller.remainingSeconds ?? controller.configuration.durationSeconds }

    private var timerText: String {
        if let n = controller.countdown { return "\(n)" }
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }
}

// MARK: Completion and optional self-report

struct ThumbPinkyCompletionView: View {
    let controller: ThumbPinkySessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var control: ThumbPinkyControlAnswer?

    private var completed: Bool { session.phase == .completed }

    var body: some View {
        let record = session.thumbPinkySwitch
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: completed,
                             title: completed ? ThumbPinkyTexts.completedTitle : ThumbPinkyTexts.endedTitle,
                             subtitle: ThumbPinkySwitch.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: completed))
                Text(ThumbPinkyTexts.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                if completed {
                    ChoiceSection(question: ThumbPinkyTexts.controlQuestion) {
                        ForEach(ThumbPinkyControlAnswer.allCases, id: \.self) { a in
                            ChoiceChip(title: ThumbPinkyTexts.name(a), selected: control == a) { control = control == a ? nil : a }
                        }
                    }
                    Text(ThumbPinkyTexts.selfReportNote)
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if completed, let control {
                        controller.saveFeedback(ThumbPinkyFeedback(control: control, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(ThumbPinkySwitch.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: ThumbPinkyRecord?) -> [(String, String)] {
        [("Übung", ThumbPinkySwitch.name),
         ("Trainingslevel", r.map { ThumbPinkyTexts.levelLabel($0.level) } ?? "–"),
         ("Trainingsdauer", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
         ("Datum", session.createdAt.formatted(date: .abbreviated, time: .shortened)),
         ("Status", completed ? "Abgeschlossen" : "Vorzeitig beendet")]
    }
}

// MARK: History (one timeline per level)

struct ThumbPinkyHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(ThumbPinkyLevel.allCases, id: \.self) { level in
                    let entries = ThumbPinkyHistory.entries(model.sessions, level: level)
                    SessionTimeline(title: ThumbPinkyHistory.title(level), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: ThumbPinkyHistory.summary(e), detail: nil, completed: e.completed,
                                     note: ThumbPinkyHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar" : ThumbPinkyHistory.feedbackNote(e),
                                     flagged: false)
                    })
                }
                Text("Die drei Level werden getrennt geführt und nicht miteinander verglichen. Selbsteinschätzungen sind keine Messung.")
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
