#if canImport(UIKit)
import SwiftUI
import FocusCore

// Stroop module – variants overview (Classic / Reaction / Movement), movement choice, instructions and ready screen of
// Classic and Movement, and their session (word stage, practice done, cool-down, result). Stroop Reaction keeps the
// existing Stroop-Klatschen screens.

extension StroopNamingVariant {
    var displayName: String { self == .classic ? StroopNamingTexts.classicTitle : StroopNamingTexts.movementTitle }
}

// MARK: Variants overview

struct StroopVariantSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: StroopNamingTexts.overviewTitle).padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                card(StroopNamingTexts.classicTitle, StroopNamingTexts.classicSubtitle, StroopNamingTexts.classicCard, visual: .stroopNaming) {
                    router.show(InstructionGate.entryRoute(.stroopNaming(.classic)))
                }
                card(StroopNamingTexts.reactionTitle, StroopNamingTexts.reactionSubtitle, StroopNamingTexts.reactionCard, visual: .stroopClap) {
                    router.show(.stroopModeSelection)
                }
                card(StroopNamingTexts.movementTitle, StroopNamingTexts.movementSubtitle, StroopNamingTexts.movementCard, visual: .stroopMovement) {
                    router.show(.stroopMovementSelection)
                }
                Text(StroopNamingTexts.overviewNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopClap.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ title: String, _ subtitle: String, _ text: String, visual: NeuroVisual, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            FocusCard {
                NeuroIllustration(visual: visual).frame(maxWidth: .infinity).frame(height: 84)
                Text(title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.sageGreen)
                Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(title) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
    }
}

// MARK: Movement choice (before Stroop Movement)

struct StroopMovementSelectionView: View {
    @Environment(AppRouter.self) private var router
    @State private var movement: StroopMovement = .defaultMovement

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: StroopNamingTexts.movementChoiceTitle).padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(StroopMovement.allCases, id: \.self) { m in
                    Button { movement = m } label: {
                        FocusCard {
                            HStack(alignment: .top, spacing: FocusSpacing.m) {
                                Image(systemName: movement == m ? "checkmark.circle.fill" : "circle")
                                    .font(.title3).foregroundStyle(movement == m ? FocusColor.accentPrimary : FocusColor.textMuted)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(StroopNamingTexts.movementName(m)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                                    Text(StroopNamingTexts.movementDescription(m)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                    .buttonStyle(PressableCardStyle())
                    .accessibilityAddTraits(movement == m ? .isSelected : [])
                }
                Text(StroopNamingTexts.movementDefaultNote + " " + StroopNamingTexts.noForcedExercise)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Weiter") {
                    router.show(InstructionGate.entryRoute(.stroopNaming(StroopNamingSelection(variant: .movement, movement: movement))))
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: true))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopNamingTexts.movementTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Instructions and ready screen

enum StroopNamingIntro {
    static func steps(_ s: StroopNamingSelection) -> [InstructionStep] {
        var steps = [
            InstructionStep(id: 0, title: "Farbe benennen", paragraphs: [StroopNamingTexts.understand, StroopNamingTexts.example],
                            visual: .illustration(.stroopNaming)),
            InstructionStep(id: 1, title: "Laut oder leise", paragraphs: [StroopNamingTexts.sayItNote, StroopNamingTexts.colorNote],
                            visual: .illustration(.stroopNaming)),
        ]
        if let m = s.movement {
            var p = [StroopNamingTexts.movementUnderstand, StroopNamingTexts.movementName(m) + ": " + StroopNamingTexts.movementDescription(m)]
            if m == .standingMarching { p.append(StroopNamingTexts.standingNote) }
            steps.append(InstructionStep(id: 2, title: "Dazu bewegen", paragraphs: p, visual: .illustration(.stroopMovement)))
        }
        steps.append(InstructionStep(id: steps.count, title: "Sicher trainieren", paragraphs: StroopNamingTexts.safetyItems(s), visual: .safety))
        return steps
    }

    static func points(_ s: StroopNamingSelection) -> [String] {
        var p = ["Smartphone in bequemer Lesedistanz", "Bei jedem Wort nur die Schriftfarbe benennen",
                 "Die Bedeutung des Wortes ignorieren"]
        if let m = s.movement { p.append("Dazu: \(StroopNamingTexts.movementName(m)), langsam und ruhig") }
        return p
    }
}

struct StroopNamingInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let selection: StroopNamingSelection

    var body: some View {
        DrillInstructionsView(steps: StroopNamingIntro.steps(selection),
                              onFinish: { InstructionGate.markCompleted(.stroopNaming(selection)); router.show(.stroopNamingReady(selection)) },
                              onSkip: { router.show(.stroopNamingReady(selection)) })
            .navigationTitle(selection.variant.displayName)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct StroopNamingReadyView: View {
    @Environment(AppRouter.self) private var router
    let selection: StroopNamingSelection
    @State private var practice = true

    var body: some View {
        let c = StroopNamingConfiguration(selection: selection)
        DrillReadyLayout(
            navigationTitle: selection.variant.displayName,
            subtitle: selection.variant == .classic ? StroopNamingTexts.classicSubtitle : StroopNamingTexts.movementSubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.stroopNaming(selection)),
            facts: [("Dauer", "\(Int(c.trainingDurationSeconds)) Sekunden"),
                    ("Wörter", "\(c.trialCount), alle \(String(format: "%.1f", c.stimulusIntervalMs / 1000).replacingOccurrences(of: ".", with: ",")) Sekunden"),
                    ("Bewegung", selection.movement.map(StroopNamingTexts.movementName) ?? "Keine")],
            points: StroopNamingIntro.points(selection),
            safety: StroopNamingTexts.safetyItems(selection),
            flowNote: "Nach \(c.preparationSeconds) Sekunden Vorbereitung erscheinen \(c.trialCount) Wörter im festen Takt. "
                + "Am Ende ein sanfter Gong, danach eine optionale Entspannung (\(c.relaxationSeconds) Sekunden). " + StroopNamingTexts.noMeasurement
        ) {
            FocusCard {
                Toggle(isOn: $practice) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(StroopNamingTexts.practiceTitle).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                        Text(StroopNamingTexts.practiceIntro).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(FocusColor.accentPrimary)
                .frame(minHeight: 44)
                Label {
                    Text("Bei eingeschaltetem Stummschalter ist der Gong möglicherweise nicht zu hören.").fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "bell.slash").accessibilityHidden(true)
                }
                .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                .padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.stroopNamingSession(StroopNamingConfiguration(selection: selection, practice: practice)))
        }
    }
}

// MARK: Session

struct StroopNamingStageRepresentable: UIViewRepresentable {
    let view: StroopNamingStageView
    func makeUIView(context: Context) -> StroopNamingStageView { view }
    func updateUIView(_ uiView: StroopNamingStageView, context: Context) {}
}

struct StroopNamingSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: StroopNamingSessionController?
    let configuration: StroopNamingConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = StroopNamingSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(StroopClap.drillId)] }

    @ViewBuilder
    private func content(_ c: StroopNamingSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            StroopNamingCoolDownView(controller: c)
        case .finished:
            if let s = c.result { StroopNamingCompletionView(controller: c, session: s, onDone: back) }
        case .aborted:
            if let s = c.result { StroopNamingCompletionView(controller: c, session: s, onDone: back) }
            else { Color.black.ignoresSafeArea().onAppear(perform: back) }            // ended in the practice: nothing stored
        case .colorCheck:
            StroopColorCheckView(controller: c, onBack: { c.abort() })
        case .practiceDone:
            StroopNamingPracticeDoneView(controller: c)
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

    private func training(_ c: StroopNamingSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StroopNamingStageRepresentable(view: c.stageView).ignoresSafeArea()
            VStack(spacing: 8) {
                Text(statusText(c)).font(.system(size: 15, weight: .medium).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textSecondary.opacity(0.75))
                ProgressTrack(value: c.progress).frame(width: 200).accessibilityHidden(true)
                if let m = configuration.selection.movement {
                    Text("Dazu: \(StroopNamingTexts.movementName(m))").font(.system(size: 14))
                        .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                }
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
            .padding(.top, 12)
            .padding(.bottom, 8)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            if c.isPaused {
                ZStack {
                    Color.black.ignoresSafeArea()
                    TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
                }
            }
        }
        .transaction { $0.animation = nil }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func statusText(_ c: StroopNamingSessionController) -> String {
        let prefix = c.isPracticing ? StroopNamingTexts.practiceTitle : "Training"
        if let n = c.countdown { return "\(prefix) · Vorbereitung \(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationSeconds)
        return "\(prefix) · " + String(format: "%02d:%02d", s / 60, s % 60)
    }
}

struct StroopNamingPracticeDoneView: View {
    let controller: StroopNamingSessionController

    var body: some View {
        let c = controller
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Text(StroopNamingTexts.practiceDoneTitle).font(.title3.weight(.semibold)).foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(StroopNamingTexts.practiceDoneText).font(.callout).foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 24)
                Button("Training starten") { c.startTraining() }.buttonStyle(TrainingPrimaryButtonStyle()).frame(maxWidth: 260).padding(.top, 6)
                Button("Übung wiederholen") { c.repeatPractice() }.buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 260)
                Button("Beenden") { c.abort() }.font(.footnote).foregroundStyle(.white.opacity(0.55)).frame(minWidth: 88, minHeight: 44)
            }
            .padding(24)
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
    }
}

struct StroopNamingCoolDownView: View {
    let controller: StroopNamingSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(StroopNamingTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    .accessibilityAddTraits(.isHeader)
                Text(StroopNamingTexts.coolDownText).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
                    .padding(.horizontal, 32).fixedSize(horizontal: false, vertical: true)
                Text("\(controller.relaxationRemainingSeconds ?? 0)").font(.title2.monospacedDigit()).foregroundStyle(.white.opacity(0.4))
                    .accessibilityLabel("Noch \(controller.relaxationRemainingSeconds ?? 0) Sekunden")
                Spacer()
                Button("Überspringen") { controller.skipRelaxation() }
                    .font(.footnote).foregroundStyle(.white.opacity(0.55)).frame(minWidth: 120, minHeight: 44).contentShape(Rectangle())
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

struct StroopNamingCompletionView: View {
    let controller: StroopNamingSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var naming: StroopNamingAnswer?
    @State private var movement: StroopNamingAnswer?
    @State private var exertion: Int?
    @State private var errors: StroopNamingErrorEstimate?

    var body: some View {
        let r = session.stroopNaming
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: r.map { StroopNamingHistory.title($0.variant) } ?? StroopClap.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(r), completed: session.phase == .completed))
                Text(StroopNamingTexts.noMeasurement).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                if let t = r?.timing, t.skipped + t.frameDelayed + t.pauseInterrupted > 0 {
                    Text(StroopNamingTexts.timingNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: StroopNamingTexts.namingQuestion) {
                    ForEach(StroopNamingAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: StroopNamingTexts.name(a), selected: naming == a) { naming = naming == a ? nil : a }
                    }
                }
                if r?.variant == .movement {
                    ChoiceSection(question: StroopNamingTexts.movementQuestion) {
                        ForEach(StroopNamingAnswer.allCases, id: \.self) { a in
                            ChoiceChip(title: StroopNamingTexts.name(a), selected: movement == a) { movement = movement == a ? nil : a }
                        }
                    }
                }
                ChoiceSection(question: StroopNamingTexts.exertionQuestion + " (0 = gar nicht, 10 = sehr)") {
                    ForEach(0...10, id: \.self) { v in
                        ChoiceChip(title: "\(v)", selected: exertion == v) { exertion = exertion == v ? nil : v }
                            .accessibilityLabel("\(v) von 10")
                    }
                }
                ChoiceSection(question: StroopNamingTexts.errorsQuestion) {
                    ForEach(StroopNamingErrorEstimate.allCases, id: \.self) { e in
                        ChoiceChip(title: StroopNamingTexts.name(e), selected: errors == e) { errors = errors == e ? nil : e }
                    }
                }
                Text(StroopNamingTexts.selfReportNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if naming != nil || movement != nil || exertion != nil || errors != nil {
                        controller.saveFeedback(StroopNamingFeedback(naming: naming, movement: movement, exertion: exertion, errors: errors,
                                                                     recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopClap.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: StroopNamingRecord?) -> [(String, String)] {
        var f = [("Variante", r.map { StroopNamingHistory.title($0.variant) } ?? "–"),
                 ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                 ("Wörter vollständig gezeigt", "\(r?.timing?.regular ?? 0) von \(r?.plannedCount ?? 0)")]
        if let m = r?.movement { f.append(("Bewegung", StroopNamingTexts.movementName(m))) }
        return f
    }
}
#endif
