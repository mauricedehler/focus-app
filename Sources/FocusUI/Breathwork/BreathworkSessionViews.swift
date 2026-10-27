#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-001 – ready screen, guided session, result and history (Phase C1). Built from the shared drill components.
// C1 shows the session with the shared text layout (phase word, instruction, remaining time, progress); the animated
// golden curve replaces it in C2 on the same controller and time base.

/// Ready: mode, short safety notice, Quick Reset 1–3 cycles (default 1), optional haptics and end sound (both off).
struct BreathReadyView: View {
    @Environment(AppRouter.self) private var router
    let mode: BreathMode
    @State private var cycles = BreathQuickResetConfiguration.defaultCycles
    @State private var haptics = false
    @State private var sound = false

    private var configuration: BreathModeConfiguration {
        switch mode {
        case .quickReset: .quickReset(BreathQuickResetConfiguration(cycles: cycles, hapticCues: haptics, completionSound: sound))
        case .dailyRegulation: .dailyRegulation(BreathDailyConfiguration(hapticCues: haptics, completionSound: sound))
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
            }
        } onStart: {
            router.show(.breathSession(configuration))
        }
    }

    private var facts: [(String, String)] {
        let c = configuration
        let pattern = "Einatmen, Nachatmen, Ausatmen · " + BreathTexts.timing(c.pattern)
        switch mode {
        case .quickReset:
            return [("Ablauf", BreathTexts.cycles(cycles)), ("Dauer", BreathTexts.duration(c.plannedTrainingMs / 1000)), ("Atemmuster", pattern)]
        case .dailyRegulation:
            return [("Zielzeit", "5 Minuten"), ("Ende", "Nach \(BreathTexts.cycles(c.plannedCycles)) · \(BreathTexts.duration(c.plannedTrainingMs / 1000))"),
                    ("Atemmuster", pattern)]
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
    let configuration: BreathModeConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            guard controller == nil else { return }
            let c = BreathworkSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(PhysiologicalSigh.drillId)] }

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

    private func breathing(_ c: BreathworkSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            CountdownTrainingLayout(
                title: c.phase.map(BreathTexts.phaseName) ?? BreathTexts.preparationTitle,
                instruction: c.phase.map(BreathTexts.phaseInstruction) ?? BreathTexts.preparationInstruction,
                timerText: timerText(c), isPreparation: c.countdown != nil,
                progress: c.countdown == nil ? c.progress : nil,
                showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
                .accessibilityElement(children: .contain)
                .accessibilityValue(c.cycle.map { BreathTexts.cycleProgress($0, of: c.plannedCycles) } ?? "")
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

    private func timerText(_ c: BreathworkSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? 0
        return String(format: "%d:%02d", s / 60, s % 60)
    }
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
                Text(BreathTexts.noMeasurement + " " + BreathTexts.curveNote)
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
        .navigationTitle(PhysiologicalSigh.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}

/// The facts of one BREATH-001 session (result screen and session detail use the same wording).
enum BreathResultFacts {
    static func facts(_ r: BreathRecord?, completed: Bool) -> [(String, String)] {
        guard let r else { return [] }
        var f = [("Trainingsmodus", BreathTexts.modeTitle(r.modeId)),
                 ("Vollständige Atemzyklen", completed ? "\(r.completedCycles)" : "\(r.completedCycles) von \(r.plannedCycles)"),
                 ("Tatsächliche Dauer", BreathTexts.duration(r.activeTrainingMs / 1000))]
        if !r.pauses.isEmpty, let total = r.sessionDurationMs {
            f.append(("Mit Pausen", BreathTexts.duration(total / 1000)))
        }
        return f
    }
}

/// History of BREATH-001, separated by mode. A row opens the session detail.
struct BreathHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(BreathMode.allCases, id: \.self) { mode in
                    let entries = BreathHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: BreathTexts.modeTitle(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: BreathHistory.summary(e), detail: nil, completed: e.completed,
                                     note: BreathHistory.differsFromLatest(e, in: entries) ? "Andere Konfiguration – nicht direkt vergleichbar" : nil,
                                     flagged: false)
                    })
                }
                Text(BreathTexts.modesNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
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
