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

/// DISCOVER: introduction of Neuro 02 (entry of the drill). Instructions and ready screen in ConvergenceIntroViews.swift.
struct ConvergencePreparationView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "02", title: Convergence.name,
            category: "\(Convergence.drill.category.shortDisplayName) · \(Convergence.alternativeTitle)", visual: .convergence,
            tiles: ConvergenceIntro.tiles,
            description: ConvergenceInstructions.subtitle,
            note: ConvergenceInstructions.noMeasurement,
            onPrepare: { router.show(.convergenceVariantSelection) },
            onHistory: { router.show(.neuroDrillHistory(Convergence.drillId)) }, drillId: Convergence.drillId)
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

    /// Black screen, countdown in the centre, title above, round pause button at the bottom. Nothing moves.
    private func training(_ c: ConvergenceSessionController) -> some View {
        ZStack {
            CountdownTrainingLayout(
                title: Convergence.name, instruction: ConvergenceInstructions.trainingHint,
                timerText: timerText(c), isPreparation: c.countdown != nil,
                progress: c.countdown == nil ? 1 - Double(c.remainingSeconds ?? Int(configuration.trainingDurationSeconds))
                    / configuration.trainingDurationSeconds : nil,
                showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
            if c.isPaused { pausedOverlay(c) }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func pausedOverlay(_ c: ConvergenceSessionController) -> some View {
        TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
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
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: Convergence.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([("Trainingsdauer", "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                                  ("Trainingsmodus", "Realitätsmodus"), ("Rhythmus", "Selbstgesteuert")], completed: session.phase == .completed))
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: "Wie gut konntest du die Fingerkuppe während der Bewegung fixieren?") {
                    ForEach(ConvergenceFixationAnswer.allCases, id: \.self) { answer in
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
                    SafetyNoticeCard(title: "Sicherheitshinweis",
                                     text: "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden bitte fachlich abklären.")
                }
                Text("Deine Antworten sind eine Selbstauskunft. " + ConvergenceInstructions.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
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
                    .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(Convergence.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private var hasAnswers: Bool { fixation != nil || noSymptoms || !symptoms.isEmpty }
}

// MARK: History (separate from all other drills)

struct ConvergenceHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                SessionTimeline(title: "01 " + Convergence.name, items: ConvergenceHistory.entries(model.sessions).map { e in
                    TimelineItem(id: e.id, date: e.date, title: ConvergenceHistory.summary(activeSeconds: e.activeSeconds), detail: nil,
                                 completed: e.completed,
                                 note: e.feedback?.fixation.map { "Fixation laut Selbstauskunft: \($0.displayName)" },
                                 flagged: e.feedback?.reportedSymptoms == true)
                })
                SessionTimeline(title: "02 " + NearFarTexts.name, items: NearFarHistory.entries(model.sessions).map { e in
                    TimelineItem(id: e.id, date: e.date, title: NearFarHistory.summary(e), detail: nil, completed: e.completed,
                                 note: e.feedback?.comfort.map { "Wechsel laut Selbstauskunft: \(NearFarTexts.name($0))" },
                                 flagged: e.feedback?.reportedSymptoms == true)
                })
                Text(NearFarTexts.overviewNote)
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
