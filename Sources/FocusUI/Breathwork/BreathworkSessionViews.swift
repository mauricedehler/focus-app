#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-001 – ready screen, guided session, result and history. Built from the shared drill components. The session
// shows the golden breath curve (C2) on the controller and time base of C1.

/// Ready: mode, short safety notice, Quick Reset 1–3 cycles (default 1), optional haptics and end sound (both off).
struct BreathReadyView: View {
    @Environment(AppRouter.self) private var router
    let mode: BreathMode
    @State private var cycles = BreathQuickResetConfiguration.defaultCycles
    @State private var haptics = false
    @State private var sound = false
    /// V9: app preference (not part of the configuration or the stored session).
    @AppStorage(BreathworkLandscapePreference.key) private var landscape = true

    private var configuration: BreathModeConfiguration {
        switch mode {
        case .quickReset: .quickReset(BreathQuickResetConfiguration(cycles: cycles, hapticCues: haptics, completionSound: sound))
        case .dailyRegulation: .dailyRegulation(BreathDailyConfiguration(hapticCues: haptics, completionSound: sound))
        // BREATH-002 has no ready screen before C1 (`BreathModeSelectionView` lists the sigh modes only).
        case .classicBox: .classicBox(.classic(hapticCues: haptics, completionSound: sound))
        case .customBox: .customBox(.custom(hapticCues: haptics, completionSound: sound))
        // BREATH-004 has its own ready screen (B4.3); not reachable from this BREATH-001 screen.
        case .fourSevenEight: .fourSevenEight(FourSevenEightConfiguration(hapticCues: haptics, completionSound: sound))
        }
    }

    var body: some View {
        DrillReadyLayout(
            navigationTitle: PhysiologicalSigh.name,
            subtitle: BreathTexts.readySubtitle(mode),
            instructionsRoute: InstructionGate.instructionsRoute(.breath(mode)),
            facts: facts,
            points: BreathTexts.readyPoints,
            safety: BreathTexts.readySafety,
            flowNote: BreathTexts.flowNote(configuration)
        ) {
            FocusCard {
                if mode == .quickReset {
                    SectionLabel(text: BreathTexts.cyclesChoiceTitle)
                    FocusSegmentedChoice(options: BreathQuickResetConfiguration.allowedCycles.map { ($0, "\($0)") }, selection: $cycles)
                        .padding(.top, FocusSpacing.s)
                        .accessibilityLabel(BreathTexts.cyclesChoiceTitle)
                    Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                }
                option(BreathTexts.hapticsTitle, note: BreathTexts.hapticsNote, isOn: $haptics)
                Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                option(BreathTexts.soundTitle, note: BreathTexts.soundNote, isOn: $sound)
                Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                option(BreathworkLandscapePreference.title, note: BreathworkLandscapePreference.note, isOn: $landscape)
            }
        } onStart: {
            router.show(.breathSession(configuration))
        }
    }

    private var facts: [(String, String)] {
        let c = configuration
        let pattern = "Einatmen, Nachatmen, Ausatmen · " + BreathTexts.timing(c)
        switch mode {
        case .quickReset:
            return [("Ablauf", BreathTexts.cycles(cycles)), ("Dauer", BreathTexts.duration(c.plannedTrainingMs / 1000)), ("Atemmuster", pattern)]
        case .dailyRegulation:
            return [("Zielzeit", "5 Minuten"), ("Ende", "Nach \(BreathTexts.cycles(c.plannedCycles)) · \(BreathTexts.duration(c.plannedTrainingMs / 1000))"),
                    ("Atemmuster", pattern)]
        case .classicBox, .customBox, .fourSevenEight:
            return [("Atemmuster", BreathTexts.timing(c))]
        }
    }

    private func option(_ title: String, note: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(FocusColor.accentPrimary)
        .frame(minHeight: 44)
    }
}

/// The guided session. Shown full screen; pause, resume and early end via the shared controls and overlay.
struct BreathSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: BreathworkSessionController?
    /// V9: chosen once when the session starts and kept until it ends (pause, resume and a new time of day change nothing).
    @State private var landscape: BreathworkLandscape?
    let configuration: BreathModeConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            guard controller == nil else { return }
            landscape = BreathworkLandscapePreference.landscapeForNewSession()
            let c = BreathworkSessionController(configuration: configuration, model: model, figure: Self.figure(configuration))
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(configuration.drillId)] }

    /// The drill's guide (V9 premium figures, same engine presentation as before): BREATH-001 the breathing wave on the
    /// existing curve, BREATH-002 the breathing square.
    static func figure(_ c: BreathModeConfiguration) -> BreathFigureView {
        if case .classicBox(let b) = c { return PremiumBoxSquareView(pattern: b.pattern) }
        if case .customBox(let b) = c { return PremiumBoxSquareView(pattern: b.pattern) }
        return PremiumBreathWaveView(pattern: c.pattern ?? .designDefault)
    }

    @ViewBuilder
    private func content(_ c: BreathworkSessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result { BreathCompletionView(session: session, saveError: c.saveError, onDone: back) }
        case .failed(let message):
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: FocusSpacing.m) {
                    Text("Start nicht möglich").focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    Text(message).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).multilineTextAlignment(.center)
                    Button("Zurück", action: back).foregroundStyle(FocusColor.accentText).frame(minHeight: 44)
                }
                .padding(FocusSpacing.xl)
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        default:
            breathing(c)
        }
    }

    @ViewBuilder
    private func layout(_ c: BreathworkSessionController) -> some View {
        if c.configuration.drillId == BoxBreathing.drillId { BoxSessionLayout(controller: c) } else { BreathSessionLayout(controller: c) }
    }

    private func breathing(_ c: BreathworkSessionController) -> some View {
        ZStack {
            BreathworkLandscapeBackground(landscape: landscape)
            // No credit line on the session screen: the full notice is under Profil › Über & Sicherheit › Bildnachweise
            // (docs/IMAGE_CREDITS.md).
            layout(c)
            if c.isPaused {
                ZStack {
                    Color.black.opacity(0.88).ignoresSafeArea()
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

/// The session screen: the golden curve in the centre, the phase word below it, Quick Reset cycle or Daily target with
/// a quiet progress line, the pause button. Header and controls follow `CountdownTrainingLayout`. All values come from
/// the controller, which derives them from the engine frame by frame.
struct BreathSessionLayout: View {
    let controller: BreathworkSessionController
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let c = controller
        let l = c.labels
        VStack(spacing: 0) {
            ZStack {
                Text("TRAINING").focusFont(.screenLabel).foregroundStyle(FocusColor.textSecondary)
                HStack {
                    Button { c.pause() } label: {
                        Image(systemName: "xmark").font(.system(size: 19, weight: .light)).foregroundStyle(FocusColor.textPrimary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Training unterbrechen")
                    .opacity(c.isPaused ? 0 : 1)
                    Spacer()
                }
            }
            .padding(.horizontal, FocusSpacing.xs)
            Spacer(minLength: FocusSpacing.m)
            BreathFigureRepresentable(view: c.figure)
                .frame(height: dynamicTypeSize.isAccessibilitySize ? 190 : 260)
                .padding(.horizontal, FocusSpacing.s)
            VStack(spacing: FocusSpacing.xs) {
                if let n = c.countdown {
                    Text(BreathTexts.preparationTitle).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    Text("\(n)").font(.system(size: 44, weight: .light).monospacedDigit()).foregroundStyle(FocusColor.textPrimary.opacity(0.9))
                        .accessibilityLabel("Vorbereitung, noch \(n) Sekunden")
                } else {
                    Text(l.phaseWord ?? "").tracking(4)
                        .focusFont(.trainingTitle)
                        .foregroundStyle(BreathSessionLayout.gold)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .accessibilityLabel(l.phase.map(BreathTexts.phaseName) ?? "")
                        .accessibilityAddTraits(.updatesFrequently)
                    if let phase = l.phase {
                        Text(BreathTexts.phaseInstruction(phase)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.horizontal, FocusSpacing.l)
            .padding(.top, FocusSpacing.l)
            Spacer(minLength: FocusSpacing.m)
            VStack(spacing: FocusSpacing.s) {
                if let cycle = l.cycleText {
                    Text(cycle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).monospacedDigit()
                }
                if let target = l.targetText {
                    Text(target).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).monospacedDigit()
                    ProgressTrack(value: c.targetProgress, height: 3).frame(width: 200).accessibilityHidden(true)
                    if let note = l.finishingNote {
                        Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).multilineTextAlignment(.center)
                    }
                }
            }
            .padding(.horizontal, FocusSpacing.l)
            RoundPauseButton(action: { c.pause() })
                .opacity(c.isPaused ? 0 : 1)
                .disabled(c.isPaused)
                .padding(.top, FocusSpacing.l)
                .padding(.bottom, FocusSpacing.xl)
        }
    }

    static let gold = FocusColor.warmGold
}

/// Result: mode, full cycles, actual duration – no score, no rating.
struct BreathCompletionView: View {
    let session: SessionRecord
    let saveError: String?
    let onDone: () -> Void

    var body: some View {
        let record = session.breathwork
        let completed = session.phase == .completed
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: completed,
                             title: completed ? BreathTexts.completedTitle : BreathTexts.abortedTitle,
                             subtitle: record.map { BreathTexts.modeTitle($0.modeId) } ?? PhysiologicalSigh.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: BreathResultFacts.facts(record, completed: completed))
                Text(BreathTexts.noMeasurement + " " + (record.map { BreathTexts.figureNote($0.modeId) } ?? BreathTexts.curveNote))
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let saveError {
                    FocusCard { Text(saveError).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Fertig", action: onDone).buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(record?.modeId.drillName ?? PhysiologicalSigh.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}

/// The facts of one BREATH-001 session (result screen and session detail use the same wording).
enum BreathResultFacts {
    static func facts(_ r: BreathRecord?, completed: Bool) -> [(String, String)] {
        guard let r else { return [] }
        // BREATH-004: tempo, full vs. interrupted cycles, planned vs. guided time (first entry: the mode, as below).
        if case .fourSevenEight = r.configuration {
            return [("Trainingsmodus", BreathTexts.modeTitle(r.modeId))]
                + FourSevenEightSummary.recordFacts(r, completed: completed).map { ($0.title, $0.value) }
        }
        var f = [("Trainingsmodus", BreathTexts.modeTitle(r.modeId)),
                 ("Vollständige Atemzyklen", completed ? "\(r.completedCycles)" : "\(r.completedCycles) von \(r.plannedCycles)"),
                 ("Tatsächliche Dauer", BreathTexts.duration(r.activeTrainingMs / 1000))]
        if !r.pauses.isEmpty, let total = r.sessionDurationMs {
            f.append(("Mit Pausen", BreathTexts.duration(total / 1000)))
        }
        return f
    }
}

/// History of a breathwork drill (BREATH-001 by default), separated by mode. A row opens the session detail.
struct BreathHistoryView: View {
    @Environment(AppModel.self) private var model
    var drillId = PhysiologicalSigh.drillId

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(BreathMode.modes(forDrill: drillId), id: \.self) { mode in
                    let entries = BreathHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: BreathTexts.modeTitle(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: BreathHistory.summary(e), detail: nil, completed: e.completed,
                                     note: BreathHistory.differsFromLatest(e, in: entries) ? "Andere Konfiguration – nicht direkt vergleichbar" : nil,
                                     flagged: false)
                    })
                }
                Text(drillId == BoxBreathing.drillId ? BoxBreathingTexts.modesNote
                     : drillId == FourSevenEight.drillId ? FourSevenEightTexts.historyNote : BreathTexts.modesNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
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
