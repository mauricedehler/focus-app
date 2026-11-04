#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-003 Interoceptive Focus – functional screens (B3.3): introduction, mandatory instructions (repeatable), ready
// screen with the duration choice, the calm session, completion with the optional reflection, history. Built from the
// shared components; the visual design follows with the design workshop (docs/BREATH_003_DESIGN_HANDOFF.md). Texts come
// from FocusCore (`BreathFocusTexts`). No breathing animation, no rhythm, no score.

enum BreathFocusIntro {
    static let store = InstructionCompletionStore()
    static var isCompleted: Bool { store.isCompleted(BreathFocusTexts.instructionProtocol) }
    static func markCompleted() { store.markCompleted(BreathFocusTexts.instructionProtocol) }
}

// MARK: Introduction

struct BreathFocusIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                VStack(alignment: .leading, spacing: FocusSpacing.xs) {
                    SectionLabel(text: BreathFocusFamily.title, color: FocusColor.sageGreen)
                    Text(InteroceptiveFocus.name).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(BreathFocusTexts.subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                InfoTileRow(tiles: [("Trainingsziel", BreathFocusTexts.goal), ("Dauer", BreathFocusTexts.durationTile),
                                    ("Du brauchst", BreathFocusTexts.equipment)])
                Text(BreathFocusTexts.coreStatement).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                section(BreathFocusTexts.whatTitle, BreathFocusTexts.what)
                section(BreathFocusTexts.whyBreathTitle, BreathFocusTexts.whyBreath)
                section(BreathFocusTexts.wanderingTitle, BreathFocusTexts.wandering)
                section(BreathFocusTexts.evidenceTitle, BreathFocusTexts.evidence)
                Text(BreathFocusTexts.durationNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(BreathFocusTexts.noScoreNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                SafetyStepCard(paragraphs: BreathFocusTexts.safetyItems)
                Button(BreathFocusTexts.instructionsAgain) { router.show(.breathFocusInstructions(.standard)) }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText).frame(minHeight: 44)
                    .accessibilityHint("Öffnet die Anleitung mit Sicherheitshinweisen")
                Button(BreathFocusTexts.history) { router.show(.neuroDrillHistory(InteroceptiveFocus.drillId)) }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText).frame(minHeight: 44)
                    .accessibilityHint("Öffnet die bisherigen Sessions")
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button(BreathFocusTexts.prepareButton) { router.show(.breathFocusReady(.standard)) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(InteroceptiveFocus.name)
        .navigationBarTitleDisplayMode(.inline)
        .steadySideways()
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xxs) {
            Text(title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).accessibilityAddTraits(.isHeader)
            Text(text).focusFont(.body).foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: Instructions (mandatory before the first session; repeatable)

struct BreathFocusInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let configuration: BreathFocusConfiguration
    @State private var index = 0

    private var steps: [BreathFocusTexts.Step] { BreathFocusTexts.steps }

    var body: some View {
        let step = steps[index]
        let last = index == steps.count - 1
        VStack(alignment: .leading, spacing: FocusSpacing.m) {
            StepProgressHeader(count: steps.count, current: index).padding(.top, FocusSpacing.s)
            ScrollView {
                VStack(alignment: .leading, spacing: FocusSpacing.s) {
                    Text(step.title).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary).accessibilityAddTraits(.isHeader)
                    if step.isSafety {
                        SafetyStepCard(paragraphs: step.paragraphs)
                    } else {
                        ForEach(Array(step.paragraphs.enumerated()), id: \.offset) { i, p in
                            Text(p).focusFont(i == 0 ? .body : .secondary)
                                .foregroundStyle(i == 0 ? FocusColor.textPrimary : FocusColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .id(index)
            }
            HStack(spacing: FocusSpacing.s) {
                if index > 0 {
                    Button("Zurück") { index -= 1 }.buttonStyle(SecondaryButtonStyle())
                }
                Button(last ? "Zur Vorbereitung" : "Weiter") {
                    if last {
                        BreathFocusIntro.markCompleted()
                        // Back to a ready screen rebuilt from this configuration: the chosen options survive.
                        router.show(.breathFocusReady(configuration))
                    } else {
                        index += 1
                    }
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: !last))
            }
            .padding(.bottom, FocusSpacing.s)
        }
        .padding(.horizontal, FocusSpacing.screen)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(InteroceptiveFocus.name)
        .navigationBarTitleDisplayMode(.inline)
        .transaction { $0.animation = nil }                                      // no motion between the steps
        .steadySideways()
    }
}

// MARK: Ready (duration, end signal, lock notice)

struct BreathFocusReadyView: View {
    @Environment(AppRouter.self) private var router
    @State private var minutes: Int
    @State private var sound: Bool
    @State private var haptic: Bool

    init(configuration: BreathFocusConfiguration) {
        // The options come from the configuration, so they survive the detour through the mandatory instructions.
        _minutes = State(initialValue: configuration.durationMinutes)
        _sound = State(initialValue: configuration.completionSound)
        _haptic = State(initialValue: configuration.completionHaptic)
    }

    private var configuration: BreathFocusConfiguration {
        BreathFocusConfiguration(durationMinutes: minutes, completionSound: sound, completionHaptic: haptic) ?? .standard
    }

    var body: some View {
        let c = configuration
        DrillReadyLayout(
            navigationTitle: InteroceptiveFocus.name,
            subtitle: "\(InteroceptiveFocus.name) · \(minutes) Minuten",
            instructionsRoute: .breathFocusInstructions(c),
            facts: [("Dauer", "\(minutes) Minuten"), ("Vorbereitung", "10 Sekunden"), ("Atmung", "Natürlich – nicht gesteuert")],
            points: BreathFocusTexts.readyPoints,
            safety: [BreathFocusTexts.safetyItems[1], BreathFocusTexts.safetyItems[2], BreathFocusTexts.safetyItems[3]],
            flowNote: BreathFocusTexts.flowNote,
            options: {
                FocusCard {
                    SectionLabel(text: BreathFocusTexts.durationTitle)
                    ChoiceSection(question: "Wie lange möchtest du üben?") {
                        ForEach(BreathFocusConfiguration.durationMinutes, id: \.self) { m in
                            ChoiceChip(title: BreathFocusTexts.durationLabel(m), selected: minutes == m) { minutes = m }
                                .accessibilityLabel(BreathFocusTexts.spokenDuration(m))
                        }
                    }
                    Text(BreathFocusTexts.durationNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                FocusCard {
                    Toggle(isOn: $sound) { optionLabel(BreathFocusTexts.soundTitle, BreathFocusTexts.soundNote) }
                    Toggle(isOn: $haptic) { optionLabel(BreathFocusTexts.hapticTitle, BreathFocusTexts.hapticNote) }
                        .padding(.top, FocusSpacing.s)
                    Text(BreathFocusTexts.endSignalNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.xs)
                }
                .tint(FocusColor.sageGreen)
                FocusCard {
                    Label(BreathFocusTexts.lockNotice, systemImage: "lock.open")
                        .focusFont(.secondary).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
                }
            },
            onStart: {
                router.show(BreathFocusIntro.isCompleted ? .breathFocusSession(c) : .breathFocusInstructions(c))
            })
            .steadySideways()
    }

    private func optionLabel(_ title: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
            Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: Session

struct BreathFocusSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: BreathFocusSessionController?
    let configuration: BreathFocusConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = BreathFocusSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(InteroceptiveFocus.drillId)] }

    @ViewBuilder
    private func content(_ c: BreathFocusSessionController) -> some View {
        switch c.stage {
        case .completed, .cancelled:
            if let session = c.result { BreathFocusCompletionView(controller: c, session: session, onDone: back) }
        case .failed(let message):
            VStack(spacing: FocusSpacing.m) {
                Text("Start nicht möglich").focusFont(.cardTitle).foregroundStyle(TrainingChrome.textPrimary)
                Text(message).focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
                Button("Zurück", action: back).foregroundStyle(TrainingChrome.textSecondary).frame(minHeight: 44)
            }
            .padding(FocusSpacing.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        default:
            ZStack {
                BreathFocusTrainingLayout(controller: c)
                if c.isPaused {
                    TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.cancel() })
                }
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
        }
    }
}

/// The calm session: name, a short hint, the remaining time, pause. No breath figure, no rhythm, no motion – the screen
/// is almost black and changes only once per second (the minutes for VoiceOver).
struct BreathFocusTrainingLayout: View {
    let controller: BreathFocusSessionController

    var body: some View {
        let preparing = controller.preparationSecondsLeft != nil
        VStack(spacing: 0) {
            ZStack {
                Text("TRAINING").focusFont(.screenLabel).foregroundStyle(TrainingChrome.textSecondary)
                    .accessibilityHidden(true)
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
            Spacer(minLength: FocusSpacing.l)
            ScrollView {
                VStack(spacing: FocusSpacing.m) {
                    Text(preparing ? BreathFocusTexts.preparationTitle : InteroceptiveFocus.name)
                        .focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary).multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text(preparing ? BreathFocusTexts.preparationInstruction : BreathFocusTexts.sessionHint)
                        .focusFont(.body).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(timerText)
                        .font(.system(size: 56, weight: .ultraLight).monospacedDigit())
                        .minimumScaleFactor(0.5).lineLimit(1)
                        .foregroundStyle(TrainingChrome.textPrimary.opacity(0.85))
                        .padding(.top, FocusSpacing.l)
                        // Whole minutes only: a focused timer is not re-read every second.
                        .accessibilityLabel(preparing ? "Vorbereitung" : "Verbleibende Zeit")
                        .accessibilityValue(preparing ? "Die Übungszeit beginnt gleich"
                                            : BreathFocusTexts.spokenRemaining(seconds: controller.remainingSeconds))
                }
                .padding(.horizontal, FocusSpacing.l)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            Spacer(minLength: FocusSpacing.s)
            RoundPauseButton(action: { controller.pause() })
                .opacity(controller.isPaused ? 0 : 1)
                .disabled(controller.isPaused)
                .padding(.bottom, FocusSpacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .transaction { $0.animation = nil }
        // VoiceOver: two-finger double tap pauses or continues; the escape gesture pauses.
        .accessibilityAction(.magicTap) { controller.togglePause() }
        .accessibilityAction(.escape) { controller.pause() }
    }

    private var timerText: String {
        if let n = controller.preparationSecondsLeft { return "\(n)" }
        return BreathFocusTexts.clock(seconds: controller.remainingSeconds)
    }
}

// MARK: Completion and optional reflection

struct BreathFocusCompletionView: View {
    let controller: BreathFocusSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var returnEase: BreathFocusReflection.ReturnEase?
    @State private var feeling: BreathFocusReflection.Feeling?

    private var completed: Bool { session.phase == .completed }

    var body: some View {
        let record = session.breathFocus
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                // Compact header (no arrival haptic): the end haptic was already played once by the session.
                ResultHeader(completed: completed, title: completed ? BreathFocusTexts.completedTitle : BreathFocusTexts.cancelledTitle,
                             subtitle: InteroceptiveFocus.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: [(BreathFocusTexts.activeTimeLabel, BreathFocusTexts.activeTime((record?.activeTrainingMs ?? 0) / 1000)),
                                  ("Gewählte Dauer", "\(record?.configuration.durationMinutes ?? 0) Minuten"),
                                  ("Status", completed ? "Abgeschlossen" : "Vorzeitig beendet")])
                if completed {
                    Text(BreathFocusTexts.completedNote).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                SectionLabel(text: BreathFocusTexts.reflectionTitle)
                ChoiceSection(question: BreathFocusTexts.returnQuestion) {
                    ForEach(BreathFocusReflection.ReturnEase.allCases, id: \.self) { a in
                        ChoiceChip(title: BreathFocusTexts.label(a), selected: returnEase == a) { returnEase = returnEase == a ? nil : a }
                    }
                }
                ChoiceSection(question: BreathFocusTexts.feelingQuestion) {
                    ForEach(BreathFocusReflection.Feeling.allCases, id: \.self) { f in
                        ChoiceChip(title: BreathFocusTexts.label(f), selected: feeling == f) { feeling = feeling == f ? nil : f }
                    }
                }
                if feeling == .unpleasant {
                    FocusCard {
                        Label(BreathFocusTexts.unpleasantNotice, systemImage: "heart")
                            .focusFont(.secondary).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(BreathFocusTexts.reflectionNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button(BreathFocusTexts.done) {
                    controller.saveReflection(returnEase: returnEase, feeling: feeling)
                    if controller.saveError == nil { onDone() }
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(InteroceptiveFocus.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}

// MARK: History

struct BreathFocusHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let entries = BreathFocusHistory.entries(model.sessions, exercise: .interoceptiveFocus)
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                SessionTimeline(title: InteroceptiveFocus.name, items: entries.map { e in
                    TimelineItem(id: e.id, date: e.date, title: "\(BreathFocusTexts.activeTime(e.activeSeconds)) · \(e.durationMinutes) Min gewählt",
                                 detail: nil, completed: e.completed,
                                 note: e.recovered ? "Nach App-Neustart beendet" : (e.completed ? nil : "Vorzeitig beendet"),
                                 flagged: false)
                })
                Text("Die Reflexion ist eine Selbsteinschätzung und wird nicht ausgewertet. Die App misst deine Aufmerksamkeit nicht.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
        .steadySideways()
    }
}
#endif
