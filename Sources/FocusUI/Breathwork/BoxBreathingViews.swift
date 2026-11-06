#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-002 Box Breathing – B2: DISCOVER, mode selection with the Custom configuration, the mandatory instructions and
// the ready screen, built from the shared drill-intro components; B3: the guided session (`BoxSessionLayout`) on the
// shared `BreathSessionView` / `BreathworkSessionController`. Reached from the Breathwork tab (catalog entry, B5.2A);
// the QC paths (`xmodes`, `xsteps:`, `xready:`, `xstart:`) stay debug-only in RootView. Texts, limits and instructions
// come from FocusCore (BoxBreathingContent.swift). Sage Green, no gold.

enum BoxIntro {
    /// The instructions of a pattern with their visuals: the square, then one highlighted side per shown phase (a hold
    /// of 0 s has no step and is drawn faint), the safety step last.
    static func steps(_ pattern: BoxPattern) -> [InstructionStep] {
        let phases = BoxBreathingInstructions.phases(pattern)
        let skipped = skippedPhases(pattern)
        return BoxBreathingInstructions.steps(pattern).enumerated().map { i, step in
            let visual: InstructionStep.Visual = step.isSafety ? .safety
                : .boxSquare(highlight: i == 0 ? nil : phases[i - 1], skipped: skipped)
            return InstructionStep(id: i, title: step.title, paragraphs: step.paragraphs, visual: visual)
        }
    }

    static func skippedPhases(_ p: BoxPattern) -> Set<BreathPhase> { Set(BoxBreathing.allPhases.filter { p.durationMs($0) == 0 }) }

    static func pattern(_ c: BreathModeConfiguration) -> BoxPattern {
        switch c {
        case .classicBox(let b), .customBox(let b): b.pattern
        case .quickReset, .dailyRegulation, .fourSevenEight: .classic
        }
    }

    /// Instructions of exactly this pattern (holds on/off) were worked through before.
    static func isCompleted(_ c: BreathModeConfiguration) -> Bool {
        InstructionGate.store.isCompleted(BoxBreathingInstructions.instructionProtocol(c))
    }

    static func markCompleted(_ c: BreathModeConfiguration) {
        InstructionGate.store.markCompleted(BoxBreathingInstructions.instructionProtocol(c))
    }
}

// MARK: DISCOVER

struct BoxIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "", title: BoxBreathing.name, category: BoxBreathing.drill.category.shortDisplayName, visual: .boxSquare,
            tiles: [("Dauer", BoxBreathingTexts.durationTile), ("Trainingsziel", BoxBreathingTexts.goal),
                    ("Möglicher Nutzen", BoxBreathingTexts.possibleBenefit)],
            description: BoxBreathingTexts.coreStatement,
            note: BoxBreathingTexts.introNote,
            onPrepare: { router.show(.boxModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(BoxBreathing.drillId)) },
            drillId: BoxBreathing.drillId,
            subtitle: BoxBreathingTexts.subtitle,
            details: AnyView(BoxPatternDetails()))
    }
}

/// What Box Breathing is, the four phases, why four, conscious breathing, holds never forced, what is not shown.
private struct BoxPatternDetails: View {
    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.screen) {
            Text(BoxBreathingTexts.introDescription).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            FocusCard {
                SectionLabel(text: "Das Atemmuster")
                VStack(alignment: .leading, spacing: FocusSpacing.m) {
                    ForEach(Array(BoxBreathing.allPhases.enumerated()), id: \.element) { index, phase in
                        PhaseRow(number: index + 1, title: BoxBreathingTexts.phaseTitle(phase), text: BoxBreathingTexts.phaseInstruction(phase))
                    }
                }
                .padding(.top, FocusSpacing.m)
            }
            textCard(BoxBreathingTexts.whyFourPhasesTitle, BoxBreathingTexts.whyFourPhases)
            textCard(BoxBreathingTexts.selfRegulationTitle, BoxBreathingTexts.selfRegulation)
            textCard(BoxBreathingTexts.holdsTitle, BoxBreathingTexts.holdsNote)
            Label(BoxBreathingTexts.evidenceNote, systemImage: "info.circle")
                .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
        }
    }

    private func textCard(_ title: String, _ text: String) -> some View {
        FocusCard {
            SectionLabel(text: title)
            Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Mode selection

/// Classic Box (full protocol shown) and Custom Box. Classic leads to the instructions the first time, Custom to its
/// configuration first – the instructions follow the chosen holds.
struct BoxModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: BoxBreathingTexts.modeChoiceTitle).padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(BreathMode.modes(forDrill: BoxBreathing.drillId), id: \.self) { mode in modeCard(mode) }
                ForEach([BoxBreathingTexts.noScoreNote, BoxBreathingTexts.designParameterNote, BoxBreathingTexts.modesNote], id: \.self) { note in
                    Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(BoxBreathing.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private static func configuration(_ mode: BreathMode) -> BreathModeConfiguration {
        mode == .customBox ? .customBox(.custom()) : .classicBox(.classic())
    }

    private func modeCard(_ mode: BreathMode) -> some View {
        let c = Self.configuration(mode)
        let classic = mode == .classicBox
        let done = BoxIntro.isCompleted(c)
        return Button {
            router.show(classic && !done ? .boxInstructions(c) : .boxReady(c))
        } label: {
            FocusCard {
                BoxSquareFigure().frame(maxWidth: .infinity).frame(height: 96)
                Text(BoxBreathingTexts.modeTitle(mode)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(BoxBreathingTexts.modeDescription(mode)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                if classic, case .classicBox(let b) = c {
                    BoxProtocolList(configuration: b).padding(.top, FocusSpacing.s)
                }
                Label(BoxBreathingTexts.modeEvidence, systemImage: "info.circle")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                HStack {
                    Text(classic && !done ? "Anleitung ansehen" : "\(BoxBreathingTexts.modeTitle(mode)) wählen")
                        .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityHint(classic && !done ? "Öffnet die Anleitung für Classic Box" : "Öffnet \(BoxBreathingTexts.modeTitle(mode))")
    }
}

/// The complete protocol of a configuration: the four phases (a 0-s hold "entfällt"), cycle, target and actual duration.
private struct BoxProtocolList: View {
    let configuration: BoxBreathingConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xxs) {
            ForEach(BoxBreathingTexts.protocolRows(configuration.pattern), id: \.phase) { row in
                BoxFactRow(title: row.title, value: row.value)
            }
            BoxFactRow(title: "Ein Zyklus", value: BoxBreathingTexts.cycleDuration(configuration.pattern))
            BoxFactRow(title: "Trainingsziel", value: BoxBreathingTexts.targetDuration(configuration))
            BoxFactRow(title: "Tatsächliche Dauer", value: "\(BoxBreathingTexts.actualDuration(configuration)) · \(BreathTexts.cycles(configuration.plannedCycles))")
            Text(BoxBreathingTexts.endExplanation(configuration)).foregroundStyle(FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.xxs)
        }
        .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
    }
}

/// One protocol fact: label and value side by side; stacked with accessibility text sizes, so no word is split mid-word.
private struct BoxFactRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let value: String

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(value).foregroundStyle(FocusColor.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, FocusSpacing.xxs)
            .accessibilityElement(children: .combine)
        } else {
            LabeledContent(title, value: value)
        }
    }
}

// MARK: Instructions (mandatory the first time, per pattern)

struct BoxInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let configuration: BreathModeConfiguration

    var body: some View {
        DrillInstructionsView(steps: BoxIntro.steps(BoxIntro.pattern(configuration)),
                              onFinish: { BoxIntro.markCompleted(configuration); router.show(.boxReady(configuration)) },
                              onSkip: { router.show(.boxReady(configuration)) },
                              allowsSkip: BoxIntro.isCompleted(configuration))
            .navigationTitle(BoxBreathingTexts.configurationTitle(configuration))
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Ready (configuration; the session follows in B3)

struct BoxReadyView: View {
    @Environment(AppRouter.self) private var router
    let initial: BreathModeConfiguration
    @State private var inhale: Int
    @State private var holdFull: Int
    @State private var exhale: Int
    @State private var holdEmpty: Int
    @State private var minutes: Int
    @State private var haptics: Bool
    @State private var sound: Bool
    /// V9: app preference (not part of the configuration or the stored session) – survives the detour through the
    /// mandatory instructions because it is stored outside this screen.
    @AppStorage(BreathworkLandscapePreference.key) private var landscape = true

    init(configuration: BreathModeConfiguration) {
        initial = configuration
        let p = BoxIntro.pattern(configuration)
        // The options survive the detour through the mandatory instructions (they rebuild this screen from the configuration).
        let options: BoxBreathingConfiguration? = switch configuration {
        case .classicBox(let b), .customBox(let b): b
        default: nil
        }
        _haptics = State(initialValue: options?.hapticCues ?? false)
        _sound = State(initialValue: options?.completionSound ?? false)
        _inhale = State(initialValue: Int(p.inhaleMs / 1000))
        _holdFull = State(initialValue: Int(p.holdFullMs / 1000))
        _exhale = State(initialValue: Int(p.exhaleMs / 1000))
        _holdEmpty = State(initialValue: Int(p.holdEmptyMs / 1000))
        _minutes = State(initialValue: Int((configuration.targetDurationSeconds ?? 180) / 60))
    }

    private var isCustom: Bool { initial.mode == .customBox }

    private var box: BoxBreathingConfiguration {
        isCustom
            ? .custom(inhaleSeconds: inhale, holdFullSeconds: holdFull, exhaleSeconds: exhale, holdEmptySeconds: holdEmpty,
                      durationMinutes: minutes, hapticCues: haptics, completionSound: sound)
            : .classic(hapticCues: haptics, completionSound: sound)
    }

    private var configuration: BreathModeConfiguration { isCustom ? .customBox(box) : .classicBox(box) }

    var body: some View {
        let c = configuration
        let done = BoxIntro.isCompleted(c)
        DrillReadyLayout(
            navigationTitle: BoxBreathing.name,
            subtitle: "\(BoxBreathingTexts.configurationTitle(c)) · \(BoxBreathingTexts.actualDuration(box)) · \(BreathTexts.cycles(box.plannedCycles))",
            instructionsRoute: .boxInstructions(c),
            facts: [("Atemmuster", BreathTexts.timing(c)), ("Ein Zyklus", BoxBreathingTexts.cycleDuration(box.pattern)),
                    ("Trainingsziel", BoxBreathingTexts.targetDuration(box)),
                    ("Tatsächliche Dauer", "\(BoxBreathingTexts.actualDuration(box)) · \(BreathTexts.cycles(box.plannedCycles))")],
            points: BoxBreathingTexts.readyPoints(box.pattern),
            safety: BoxBreathingTexts.readySafety,
            flowNote: BreathTexts.flowNote(c),
            options: {
                if isCustom { customCard }
                instructionsCard(done: done)
                FocusCard {
                    option(BreathTexts.hapticsTitle, note: BreathTexts.hapticsNote, isOn: $haptics)
                    Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                    option(BreathTexts.soundTitle, note: BreathTexts.soundNote, isOn: $sound)
                    Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.m)
                    option(BreathworkLandscapePreference.title, note: BreathworkLandscapePreference.note, isOn: $landscape)
                }
            },
            onStart: {
                // Mandatory instructions for exactly this pattern before its first session (holds on/off = own protocol).
                router.show(BoxIntro.isCompleted(c) ? .breathSession(c) : .boxInstructions(c))
            })
    }

    /// Custom values: whole seconds inside the limits, the resulting cycle and total, the static square.
    private var customCard: some View {
        FocusCard {
            SectionLabel(text: BoxBreathingTexts.customTitle)
            BoxSquareFigure(skipped: BoxIntro.skippedPhases(box.pattern)).frame(maxWidth: .infinity).frame(height: 96)
                .padding(.vertical, FocusSpacing.s)
                .accessibilityElement()
                .accessibilityLabel("Atemquadrat")
                .accessibilityValue(BoxBreathingTexts.spokenPattern(box.pattern))
            secondsStepper(.inhale, $inhale, BoxPattern.inhaleSeconds)
            secondsStepper(.holdFull, $holdFull, BoxPattern.holdFullSeconds)
            secondsStepper(.exhale, $exhale, BoxPattern.exhaleSeconds)
            secondsStepper(.holdEmpty, $holdEmpty, BoxPattern.holdEmptySeconds)
            Stepper(value: $minutes, in: BoxBreathingConfiguration.customDurationMinutes) {
                BoxFactRow(title: BoxBreathingTexts.durationTitle, value: "\(minutes) min")
            }
            .accessibilityValue("\(minutes) Minuten")
            .padding(.top, FocusSpacing.xs)
            Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.s)
            BoxFactRow(title: "Ein Zyklus", value: BoxBreathingTexts.cycleDuration(box.pattern))
            BoxFactRow(title: "Tatsächliche Dauer", value: "\(BoxBreathingTexts.actualDuration(box)) · \(BreathTexts.cycles(box.plannedCycles))")
            if !box.pattern.isEqualSided {
                Text(BoxBreathingTexts.unequalNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.xs)
            }
        }
        .focusFont(.secondary)
    }

    private func secondsStepper(_ phase: BreathPhase, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        let text = value.wrappedValue == 0 ? "0 s · \(BoxBreathingTexts.skipped)" : "\(value.wrappedValue) s"
        return Stepper(value: value, in: range) {
            BoxFactRow(title: BoxBreathingTexts.phaseTitle(phase), value: text)
        }
        .accessibilityValue(value.wrappedValue == 0 ? "0 Sekunden, \(BoxBreathingTexts.skipped)" : "\(value.wrappedValue) Sekunden")
        .padding(.top, FocusSpacing.xxs)
    }

    private func instructionsCard(done: Bool) -> some View {
        FocusCard {
            Label(done ? BoxBreathingTexts.instructionsDone : BoxBreathingTexts.instructionsOpen,
                  systemImage: done ? "checkmark.circle" : "book")
                .focusFont(.secondary).foregroundStyle(done ? FocusColor.textSecondary : FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if !done {
                Button("Anleitung öffnen") { router.show(.boxInstructions(configuration)) }
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .frame(minHeight: 44)
            }
        }
    }

    private func option(_ title: String, note: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(FocusColor.sageGreen)
    }
}
// MARK: Session (B3, adaptive in B5.1)

/// The session screen. Portrait: the large breathing square in the centre, the phase countdown and word inside it, the
/// phase name and – during the holds – "Locker bleiben · Nicht pressen" below, then target, progress and the pause
/// button. Landscape (compact height): a smaller square on the left, everything else on the right, so no control is cut
/// off. The square size comes from the available space; countdown and word scale with it. All values come from the
/// controller, which derives them from the engine frame (no timer, no animation clock).
struct BoxSessionLayout: View {
    let controller: BreathworkSessionController
    /// Fixed pause bar at AX text sizes (portrait): the 86 pt button plus spacing above and below.
    static let pauseBarHeight: CGFloat = 86 + 2 * FocusSpacing.s
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        GeometryReader { geo in
            let landscape = BoxSessionGeometry.isLandscape(geo.size, compactHeight: verticalSizeClass == .compact)
            VStack(spacing: 0) {
                header
                if landscape {
                    HStack(alignment: .center, spacing: FocusSpacing.l) {
                        square(side: BoxSessionGeometry.landscapeSide(geo.size))
                        ScrollView(.vertical) { details(pause: true).padding(.vertical, FocusSpacing.s) }
                            .scrollBounceBehavior(.basedOnSize)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, FocusSpacing.l)
                    .frame(maxHeight: .infinity)
                } else {
                    // AX text sizes: the pause button sits in a fixed bar below the scroll area, always reachable without
                    // scrolling; the scrolling content ends above it, so nothing is covered. Normal sizes: unchanged.
                    let pinned = dynamicTypeSize.isAccessibilitySize
                    // Centred when it fits; scrollable with large text sizes, so neither the square nor the controls are cut off.
                    ScrollView(.vertical) {
                        VStack(spacing: 0) {
                            Spacer(minLength: FocusSpacing.s)
                            square(side: BoxSessionGeometry.portraitSide(geo.size, accessibilityText: dynamicTypeSize.isAccessibilitySize))
                            details(pause: !pinned).padding(.top, FocusSpacing.s)
                            Spacer(minLength: FocusSpacing.s)
                        }
                        .frame(minHeight: max(0, geo.size.height - 56 - (pinned ? Self.pauseBarHeight : 0)))
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    if pinned {
                        pauseButton
                            .frame(maxWidth: .infinity)
                            .frame(height: Self.pauseBarHeight)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var header: some View {
        let c = controller
        return ZStack {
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
    }

    /// The square with the countdown inside; the drawing itself is the layer view (`BoxSquareView`).
    private func square(side: CGFloat) -> some View {
        ZStack {
            BoxSquareRepresentable(view: controller.figure)
            center(controller, controller.labels, side: side)
                .padding(BoxSessionGeometry.centerInset(side: side))
        }
        .frame(width: side, height: side)
        .frame(maxWidth: .infinity)
    }

    /// Phase name, the hold reminder, target and progress, and – unless it sits in the fixed bar – the pause button.
    private func details(pause: Bool) -> some View {
        let c = controller
        let l = c.labels
        return VStack(spacing: FocusSpacing.s) {
            if let phase = l.phase {
                Text(BoxBreathingTexts.phaseTitle(phase)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)                                // part of the centre element
            }
            // Always the same height, so nothing moves when a hold starts; read by VoiceOver when focused (never announced).
            Text(BoxBreathingTexts.holdHint).focusFont(.statLabel).foregroundStyle(FocusColor.accentText.opacity(0.8))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .opacity(BoxBreathingTexts.holdHint(l.phase) == nil ? 0 : 1)
                .accessibilityLabel(BoxBreathingTexts.holdHintSpoken)
                .accessibilityHidden(BoxBreathingTexts.holdHint(l.phase) == nil)
            if let target = l.targetText {
                Text(target).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).monospacedDigit()
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, FocusSpacing.xs)
                ProgressTrack(value: c.targetProgress, height: 3).frame(width: 200).accessibilityHidden(true)
                if let note = l.finishingNote {
                    Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(BoxBreathingTexts.figureNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if pause {
                pauseButton
                    .padding(.top, FocusSpacing.s)
                    .padding(.bottom, FocusSpacing.m)
            }
        }
        .padding(.horizontal, FocusSpacing.l)
    }

    /// 86 pt round button (touch area well above 44 × 44 pt); hidden and inactive while paused (the overlay takes over).
    private var pauseButton: some View {
        RoundPauseButton(action: { controller.pause() })
            .opacity(controller.isPaused ? 0 : 1)
            .disabled(controller.isPaused)
    }

    /// Inside the square: preparation countdown, or the phase countdown with the phase word below it; both scale with
    /// the square, so the countdown is never cut off.
    @ViewBuilder
    private func center(_ c: BreathworkSessionController, _ l: BreathSessionLabels, side: CGFloat) -> some View {
        VStack(spacing: FocusSpacing.xs) {
            if let n = c.countdown {
                Text(BreathTexts.preparationTitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                Text("\(n)").font(.system(size: side * 0.2, weight: .ultraLight).monospacedDigit()).foregroundStyle(FocusColor.textPrimary)
            } else if l.phase != nil {
                Text(c.phaseSeconds.map(String.init) ?? "")
                    .font(.system(size: BoxSessionGeometry.countdownPointSize(side: side), weight: .ultraLight).monospacedDigit())
                    .foregroundStyle(FocusColor.textPrimary)
                    .lineLimit(1).minimumScaleFactor(0.5)
                Text(l.phaseWord ?? "").tracking(4)
                    .focusFont(.cardTitle).foregroundStyle(FocusColor.accentText)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(c, l))
    }

    /// VoiceOver: the full phase name (both holds told apart) and the seconds left; the preparation countdown before.
    static func spoken(_ c: BreathworkSessionController, _ l: BreathSessionLabels) -> String {
        if let n = c.countdown { return "Vorbereitung, noch \(n) Sekunden" }
        guard let phase = l.phase else { return "" }
        let seconds = c.phaseSeconds.map { $0 == 1 ? ", noch 1 Sekunde" : ", noch \($0) Sekunden" } ?? ""
        return BoxBreathingTexts.phaseTitle(phase) + seconds
    }
}
#endif
