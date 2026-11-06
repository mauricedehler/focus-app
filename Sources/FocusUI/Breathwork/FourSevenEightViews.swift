#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

// BREATH-004 4-7-8 Breathing – B4.3: the functional screens as one self-contained flow (introduction → mandatory
// instructions → ready → session → completion). The flow is a value type in FocusCore (`FourSevenEightFlow`); texts,
// presentation and summary come from FocusCore (FourSevenEightContent.swift) and are tested there. The session runs on
// the shared `BreathworkSessionController` / engine (no own clock). Functional look only – the final figure and the
// visual design follow from the design workshop (docs/BREATH_004_DESIGN_HANDOFF.md).
//
// Reached from Breathwork → Sleep & Recovery (B4.4): `BreathworkStart.route(.fourSevenEight)` and the area's
// "Einführung" open `.neuroDrill(FourSevenEight.drillId)` → this flow; "Verlauf" opens the shared `BreathHistoryView`.

/// Entry point of BREATH-004 (B4.4: the route shows exactly this view).
struct FourSevenEightFlowView: View {
    @State private var flow = FourSevenEightFlowView.initialFlow()

    static func initialFlow() -> FourSevenEightFlow {
        let r = FourSevenEightInstructions.requirement
        return FourSevenEightFlow(completedInstructionVersion: InstructionGate.statusStore.completedVersion(drillId: r.drillId, mode: r.mode))
    }

    var body: some View {
        Group {
            switch flow.step {
            case .introduction: FourSevenEightIntroductionView(flow: $flow)
            case .instructions: FourSevenEightInstructionsView(flow: $flow)
            case .ready: FourSevenEightReadyView(flow: $flow)
            // The completion is shown by the session view: it owns the stored result of exactly this session.
            case .session, .completion: FourSevenEightSessionView(flow: $flow, configuration: flow.configuration).id(flow.sessionNumber)
            }
        }
        .transaction { $0.animation = nil }                                    // no motion between the screens
    }
}

// MARK: Introduction

private struct FourSevenEightIntroductionView: View {
    @Environment(AppRouter.self) private var router
    @Binding var flow: FourSevenEightFlow

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                VStack(alignment: .leading, spacing: FocusSpacing.xs) {
                    SectionLabel(text: FourSevenEightTexts.category, color: FocusColor.sageGreen)
                    Text(FourSevenEight.name).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(FourSevenEightTexts.subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                FourSevenEightPhaseStrip(highlight: nil).frame(height: 40).accessibilityHidden(true)
                InfoTileRow(tiles: [("Trainingsziel", FourSevenEightTexts.goal), ("Dauer", FourSevenEightTexts.durationText),
                                    ("Du brauchst", FourSevenEightTexts.equipment)])
                Text(FourSevenEightTexts.coreStatement).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                section(FourSevenEightTexts.whatTitle, FourSevenEightTexts.what)
                section(FourSevenEightTexts.ratioTitle, FourSevenEightTexts.ratio)
                section(FourSevenEightTexts.optionalTitle, FourSevenEightTexts.optional)
                section(FourSevenEightTexts.expectationTitle, FourSevenEightTexts.expectation)
                section(FourSevenEightTexts.evidenceTitle, FourSevenEightTexts.evidence)
                Text(FourSevenEightTexts.noScoreNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                SafetyStepCard(paragraphs: FourSevenEightTexts.safetyItems)
                Button("Anleitung ansehen") { flow.openInstructions() }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText).frame(minHeight: 44)
                    .accessibilityHint("Öffnet die Anleitung mit Sicherheitshinweisen")
                Button("Verlauf") { router.show(.neuroDrillHistory(FourSevenEight.drillId)) }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText).frame(minHeight: 44)
                    .accessibilityHint("Öffnet die gespeicherten Sessions dieser Übung")
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training vorbereiten") { flow.prepare() }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(FourSevenEight.name)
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

// MARK: Mandatory instructions (explicit version; repeatable)

private struct FourSevenEightInstructionsView: View {
    @Binding var flow: FourSevenEightFlow
    @State private var index = 0

    private var steps: [FourSevenEightInstructions.Step] { FourSevenEightInstructions.steps }

    var body: some View {
        let step = steps[index]
        let last = index == steps.count - 1
        VStack(alignment: .leading, spacing: FocusSpacing.m) {
            StepProgressHeader(count: steps.count, current: index).padding(.top, FocusSpacing.s)
            ScrollView {
                VStack(alignment: .leading, spacing: FocusSpacing.s) {
                    Text(step.title).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if step.isSafety {
                        SafetyStepCard(paragraphs: step.paragraphs)
                    } else {
                        if let phase = step.phase {
                            FourSevenEightPhaseStrip(highlight: phase).frame(height: 40).padding(.vertical, FocusSpacing.s)
                                .accessibilityHidden(true)
                        }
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
                Button("Zurück") { if index > 0 { index -= 1 } else { flow.back() } }.buttonStyle(SecondaryButtonStyle())
                Button(last ? "Zur Vorbereitung" : "Weiter") {
                    if last {
                        // Only the end of the last step counts – never "Überspringen".
                        if let requirement = flow.finishInstructions() { InstructionGate.statusStore.markCompleted(requirement) }
                    } else {
                        index += 1
                    }
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: !last))
            }
            if flow.canSkipInstructions {
                Button("Überspringen") { flow.skipInstructions() }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .padding(.horizontal, FocusSpacing.screen)
        .padding(.bottom, FocusSpacing.s)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(FourSevenEight.name)
        .navigationBarTitleDisplayMode(.inline)
        .transaction { $0.animation = nil }
        .steadySideways()
    }
}

// MARK: Ready (tempo, haptics, end sound)

private struct FourSevenEightReadyView: View {
    @Binding var flow: FourSevenEightFlow

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionLabel(text: "Bereit", color: FocusColor.sageGreen)
                    Text(FourSevenEightTexts.readyTitle).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(FourSevenEightTexts.variantTitle(flow.variant)) · \(FourSevenEightTexts.durationFact(flow.variant))")
                        .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                .padding(.horizontal, 4)
                SafetyStepCard(paragraphs: FourSevenEightTexts.safetyItems)
                ReadyChecklist(items: FourSevenEightTexts.readyPoints)
                FocusCard {
                    SectionLabel(text: FourSevenEightTexts.variantChoiceTitle)
                    VStack(spacing: FocusSpacing.s) {
                        ForEach(FourSevenEightVariant.allCases, id: \.self) { v in variantRow(v) }
                    }
                    .padding(.top, FocusSpacing.s)
                }
                FocusCard {
                    Toggle(isOn: Binding(get: { flow.hapticCues }, set: { flow.setHapticCues($0) })) {
                        optionLabel(FourSevenEightTexts.hapticsTitle, FourSevenEightTexts.hapticsNote)
                    }
                    .frame(minHeight: 44)
                    Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                    Toggle(isOn: Binding(get: { flow.completionSound }, set: { flow.setCompletionSound($0) })) {
                        optionLabel(FourSevenEightTexts.soundTitle, FourSevenEightTexts.soundNote)
                    }
                    .frame(minHeight: 44)
                    Text(FourSevenEightTexts.eyesClosedNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                }
                .tint(FocusColor.sageGreen)
                FocusCard {
                    fact("Atemmuster", FourSevenEightTexts.timing(flow.variant))
                    fact("Ein Zyklus", FourSevenEightTexts.cycleFact(flow.variant))
                    fact("Dauer", FourSevenEightTexts.durationFact(flow.variant))
                    Text(FourSevenEightTexts.flowNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                }
                .focusFont(.secondary)
                Button("Anleitung erneut ansehen") { flow.openInstructions() }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button(FourSevenEightTexts.startButton) { flow.start() }.buttonStyle(PrimaryButtonStyle())
                    .accessibilityHint("Startet \(FourSevenEightTexts.variantTitle(flow.variant)), vier Zyklen")
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(FourSevenEight.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { flow.back() } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Zurück zur Einführung")
            }
        }
        .navigationBarBackButtonHidden()
        .steadySideways()
    }

    private func variantRow(_ v: FourSevenEightVariant) -> some View {
        let selected = flow.variant == v
        return Button { flow.select(v) } label: {
            HStack(alignment: .top, spacing: FocusSpacing.s) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? FocusColor.accentText : FocusColor.textMuted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(FourSevenEightTexts.variantTitle(v)).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    Text(FourSevenEightTexts.timing(v)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).monospacedDigit()
                    Text(FourSevenEightTexts.variantDescription(v)).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(FocusSpacing.s)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(selected ? FocusColor.surfaceSelected : .clear, in: RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous)
                .strokeBorder(selected ? FocusColor.sageGreen.opacity(0.6) : FocusColor.borderDefault, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(FourSevenEightTexts.variantTitle(v)), \(FourSevenEightTexts.spokenTiming(v)), vier Zyklen")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private func optionLabel(_ title: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
            Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func fact(_ title: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            LabeledContent(title, value: value)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(value).foregroundStyle(FocusColor.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, FocusSpacing.xxs)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Session

private struct FourSevenEightSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @Binding var flow: FourSevenEightFlow
    let configuration: FourSevenEightConfiguration
    @State private var controller: BreathworkSessionController?
    @State private var text = FourSevenEightSessionText()

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            guard controller == nil else { return }
            let figure = FourSevenEightFigureView(configuration: configuration)
            figure.onLabels = { [text] labels in if text.labels != labels { text.labels = labels } }
            let c = BreathworkSessionController(configuration: .fourSevenEight(configuration), model: model, figure: figure)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onChange(of: controller?.stage) { _, stage in
            if stage == .finished || stage == .aborted { flow.sessionEnded() }
        }
        .onDisappear { controller?.viewDisappeared() }
    }

    @ViewBuilder
    private func content(_ c: BreathworkSessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result {
                FourSevenEightCompletionView(session: session, saveError: c.saveError, onDone: {
                    // The end of the session is taken from the controller, not only from the stage change.
                    flow.sessionEnded()
                    flow.done()
                })
            }
        case .failed(let message):
            VStack(spacing: FocusSpacing.m) {
                Text("Start nicht möglich").focusFont(.cardTitle).foregroundStyle(TrainingChrome.textPrimary)
                Text(message).focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
            }
            .padding(FocusSpacing.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
        default:
            ZStack {
                FourSevenEightSessionLayout(controller: c, labels: text.labels)
                if c.isPaused {
                    FourSevenEightPauseOverlay(backgrounded: c.stage == .paused(.appBackgrounded),
                                               inPreparation: text.labels.pausedInPreparation,
                                               onResume: { c.resume() }, onEnd: { c.abort() })
                }
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
            // VoiceOver: two-finger double tap pauses or continues; the escape gesture pauses.
            .accessibilityAction(.magicTap) { c.isPaused ? c.resume() : c.pause() }
            .accessibilityAction(.escape) { c.pause() }
        }
    }
}

/// The session text, published by the figure from each rendered frame – only when it changed (a few times per second).
@MainActor
@Observable
final class FourSevenEightSessionText {
    var labels = FourSevenEightPresentation.Labels.initial
}

/// Dark, calm session: the figure, phase word with the small phase countdown, the hold hint, cycle and remaining time,
/// the pause button. Scrolls with large text sizes; only the countdown may shrink.
private struct FourSevenEightSessionLayout: View {
    let controller: BreathworkSessionController
    let labels: FourSevenEightPresentation.Labels
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let c = controller
        VStack(spacing: 0) {
            ZStack {
                Text("TRAINING").focusFont(.screenLabel).foregroundStyle(TrainingChrome.textSecondary).accessibilityHidden(true)
                HStack {
                    Button { c.pause() } label: {
                        Image(systemName: "xmark").font(.system(size: 19, weight: .light)).foregroundStyle(TrainingChrome.textPrimary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Übung unterbrechen")
                    .opacity(c.isPaused ? 0 : 1)
                    Spacer()
                }
            }
            .padding(.horizontal, FocusSpacing.xs)
            ScrollView(.vertical) {
                VStack(spacing: FocusSpacing.m) {
                    BreathFigureRepresentable(view: c.figure)
                        .frame(width: figureSide, height: figureSide)
                        .accessibilityHidden(true)
                        .padding(.top, FocusSpacing.m)
                    center
                    VStack(spacing: FocusSpacing.xs) {
                        if let cycle = labels.cycleText {
                            Text(cycle).focusFont(.secondary).foregroundStyle(TrainingChrome.textSecondary).monospacedDigit()
                        }
                        if let remaining = labels.remainingText {
                            Text(remaining).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).monospacedDigit()
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(labels.accessibilityProgress)
                    Text(FourSevenEightTexts.figureNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, FocusSpacing.l)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            RoundPauseButton(action: { c.pause() })
                .opacity(c.isPaused ? 0 : 1)
                .disabled(c.isPaused)
                .padding(.vertical, FocusSpacing.m)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .transaction { $0.animation = nil }
    }

    private var figureSide: CGFloat { dynamicTypeSize.isAccessibilitySize ? 180 : 250 }

    /// Phase word, small countdown and hint as one VoiceOver element ("Halten, noch 5 Sekunden"); the hint row keeps
    /// its height in every phase, so nothing moves.
    private var center: some View {
        VStack(spacing: FocusSpacing.xs) {
            if let n = labels.countdown {
                Text(FourSevenEightTexts.preparationTitle).focusFont(.cardTitle).foregroundStyle(TrainingChrome.textPrimary)
                    .multilineTextAlignment(.center)
                Text("\(n)").font(.system(size: 40, weight: .ultraLight).monospacedDigit()).foregroundStyle(TrainingChrome.textPrimary)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(FourSevenEightTexts.preparationHint).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            } else {
                Text(labels.phaseWord ?? " ").tracking(3)
                    .focusFont(.trainingTitle).foregroundStyle(FocusColor.accentText)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(labels.phaseSecondsLeft.map(String.init) ?? " ")
                    .font(.system(size: 32, weight: .ultraLight).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textPrimary.opacity(0.8))
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(labels.phaseHint ?? " ").focusFont(.secondary).foregroundStyle(TrainingChrome.textSecondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(labels.accessibilityLabel)
    }
}

/// Pause: breathe normally first; continuing starts a new, full cycle (in the preparation: continues it).
private struct FourSevenEightPauseOverlay: View {
    let backgrounded: Bool
    let inPreparation: Bool
    let onResume: () -> Void
    let onEnd: () -> Void

    var body: some View {
        GeometryReader { geo in
        ScrollView {
            VStack(spacing: FocusSpacing.m) {
                Text(FourSevenEightTexts.pauseTitle).focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(inPreparation ? "Atme zunächst ganz normal." : FourSevenEightTexts.pauseNote)
                    .focusFont(.body).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if backgrounded {
                    Text(FourSevenEightTexts.pauseBackgrounded).focusFont(.secondary).foregroundStyle(TrainingChrome.textSecondary)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                // The app's standard buttons: they grow with the text size (the capsule style of the shared overlay does not).
                Button(inPreparation ? "Fortsetzen" : FourSevenEightTexts.resumeButton, action: onResume)
                    .buttonStyle(PrimaryButtonStyle(showsArrow: false)).frame(maxWidth: 320)
                    .padding(.top, FocusSpacing.xs)
                Button(FourSevenEightTexts.endButton, action: onEnd).buttonStyle(SecondaryButtonStyle()).frame(maxWidth: 320)
            }
            .padding(FocusSpacing.xl)
            .frame(maxWidth: .infinity, minHeight: geo.size.height)            // centred; scrolls with large text sizes
        }
        .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())                              // nothing of the session shows through
    }
}

// MARK: Completion

private struct FourSevenEightCompletionView: View {
    let session: SessionRecord
    let saveError: String?
    let onDone: () -> Void

    var body: some View {
        let s = FourSevenEightSummary(session: session)
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(completed: s?.completed ?? false, title: s?.title ?? FourSevenEightTexts.abortedTitle,
                             subtitle: FourSevenEight.name)
                    .padding(.top, FocusSpacing.s)
                if let s {
                    FactsCard(facts: s.facts.map { ($0.title, $0.value) })
                    if let note = s.timeNote {
                        Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                    }
                    Text(s.note).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                Text(FourSevenEightTexts.figureNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                if let saveError {
                    FocusCard { Text(saveError).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar { Button("Fertig", action: onDone).buttonStyle(PrimaryButtonStyle(showsArrow: false)) }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(FourSevenEight.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .steadySideways()
    }
}

// MARK: Static phase strip (introduction, instructions)

/// Three quiet segments in the lengths 4 : 7 : 8 with their names; the explained phase is highlighted. Static (no
/// motion), so it is also the Reduce-Motion basis. The phase is told by text and position, not only by colour.
struct FourSevenEightPhaseStrip: View {
    let highlight: BreathPhase?

    var body: some View {
        let parts: [(BreathPhase, Double, String)] = [(.inhale, 4, "Einatmen 4"), (.holdFull, 7, "Halten 7"), (.exhale, 8, "Ausatmen 8")]
        GeometryReader { geo in
            let gap: CGFloat = 6
            // Decorative and hidden for VoiceOver: the labels stay small so all three always fit (the texts carry the content).
            let width = max(0, geo.size.width - 2 * gap)
            HStack(alignment: .top, spacing: gap) {
                ForEach(parts, id: \.0) { phase, count, title in
                    let active = highlight == nil || highlight == phase
                    VStack(alignment: .leading, spacing: 6) {
                        Capsule().fill(active ? FocusColor.accentText.opacity(highlight == nil ? 0.5 : 0.9) : FocusColor.track)
                            .frame(height: 6)
                        Text(title).focusFont(.statLabel)
                            .foregroundStyle(highlight == phase ? FocusColor.textPrimary : FocusColor.textMuted)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(width: width * count / 19)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

// MARK: Functional figure

/// Functional BREATH-004 figure (B4.3; the final one comes from the design workshop): a quiet disc that rises with the
/// inhale, rests during the hold and sinks over the long exhale – never beyond 80 % of the outer guide ring, so it never
/// suggests a maximal breath. Around it the ring of the three phases in the lengths 4 : 7 : 8; the current one is
/// highlighted (with its progress when animated). Reduce Motion: the disc stays still, only the current phase is
/// highlighted. Paused: everything stays exactly where it stopped, dimmed. Drawn only from the engine frame.
final class FourSevenEightFigureView: UIView, BreathFigureView {
    private let configuration: FourSevenEightConfiguration
    private let guide = CAShapeLayer()
    private let disc = CAShapeLayer()
    private var segmentTracks: [BreathPhase: CAShapeLayer] = [:]
    private var segmentActive: [BreathPhase: CAShapeLayer] = [:]
    private var last: FourSevenEightPresentation?
    /// Text part of each rendered frame (the session screen publishes it only when it changed).
    var onLabels: ((FourSevenEightPresentation.Labels) -> Void)?

    private static let mint = UIColor(FocusColor.accentText)

    init(configuration: FourSevenEightConfiguration) {
        self.configuration = configuration
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true                                    // phase and countdown text carry the information
        guide.fillColor = nil
        guide.strokeColor = UIColor.white.withAlphaComponent(0.10).cgColor
        guide.lineWidth = 1
        disc.fillColor = Self.mint.withAlphaComponent(0.14).cgColor
        disc.strokeColor = Self.mint.withAlphaComponent(0.55).cgColor
        disc.lineWidth = 1.5
        layer.addSublayer(guide)
        layer.addSublayer(disc)
        for (phase, _, _) in FourSevenEightPresentation.segments() {
            let track = CAShapeLayer(), active = CAShapeLayer()
            for l in [track, active] {
                l.fillColor = nil
                l.lineCap = .round
                l.lineWidth = 4
                layer.addSublayer(l)
            }
            track.strokeColor = UIColor.white.withAlphaComponent(0.14).cgColor
            active.strokeColor = Self.mint.withAlphaComponent(0.9).cgColor
            segmentTracks[phase] = track
            segmentActive[phase] = active
        }
        for l in [guide, disc] + Array(segmentTracks.values) + Array(segmentActive.values) {
            l.actions = ["path": NSNull(), "strokeEnd": NSNull(), "opacity": NSNull(), "hidden": NSNull(), "bounds": NSNull(), "position": NSNull()]
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let frameRect = bounds
        for l in [guide, disc] + Array(segmentTracks.values) + Array(segmentActive.values) { l.frame = frameRect }
        let ring = ringRadius
        guide.path = UIBezierPath(arcCenter: center(in: frameRect), radius: ring - 10, startAngle: 0, endAngle: 2 * .pi, clockwise: true).cgPath
        for (phase, start, length) in FourSevenEightPresentation.segments() {
            let path = UIBezierPath(arcCenter: center(in: frameRect), radius: ring, startAngle: CGFloat(start - .pi / 2),
                                    endAngle: CGFloat(start + length - .pi / 2), clockwise: true).cgPath
            segmentTracks[phase]?.path = path
            segmentActive[phase]?.path = path
        }
        if let last { draw(last) }
    }

    func render(_ frame: BreathFrame, style: BreathCurvePresentation.Style) {
        let p = FourSevenEightPresentation(frame: frame, configuration: configuration, reduceMotion: style == .reducedMotion)
        guard p != last else { return }
        last = p
        draw(p)
        onLabels?(p.labels)
    }

    private var ringRadius: CGFloat { max(0, min(bounds.width, bounds.height) / 2 - 4) }
    private func center(in r: CGRect) -> CGPoint { CGPoint(x: r.midX, y: r.midY) }

    private func draw(_ p: FourSevenEightPresentation) {
        let inner = max(0, ringRadius - 10)
        disc.path = UIBezierPath(arcCenter: center(in: bounds), radius: inner * CGFloat(p.fill), startAngle: 0, endAngle: 2 * .pi,
                                 clockwise: true).cgPath
        let current: BreathPhase? = p.phase == .holdEmpty ? .holdFull : p.phase
        for (phase, layer) in segmentActive {
            let isCurrent = phase == current
            layer.isHidden = !isCurrent
            // Animated (and paused: exactly where it stopped): the travelled part of the current phase; Reduce Motion: the
            // whole phase, no moving end.
            layer.strokeEnd = isCurrent && p.style != .reducedMotion ? CGFloat(max(0.02, p.phaseProgress)) : 1
        }
        layer.opacity = p.style == .paused ? 0.4 : 1
    }
}
#endif
