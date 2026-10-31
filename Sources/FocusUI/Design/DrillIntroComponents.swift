#if canImport(UIKit)
import SwiftUI
import FocusCore

// Building blocks of the premium drill introduction (introduction → instructions → ready). Presentation only:
// texts come from the drills' protocol texts; nothing here touches sessions, timing or stimuli. Used outside the
// training screens only.

/// Kennenlernen → Verstehen → Trainieren: where the user is in the drill flow (current phase in Sage Green; D-004).
enum DrillPhase: Int, CaseIterable {
    case discover, understand, execute
    var title: String { ["Kennenlernen", "Verstehen", "Trainieren"][rawValue] }
}

struct DrillPhaseBar: View {
    let current: DrillPhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var body: some View {
        if dynamicTypeSize >= .xxLarge {
            // Large text: only the current phase, nothing truncated.
            Text("Phase \(current.rawValue + 1) von 3 · \(current.title)".uppercased())
                .focusFont(.cardLabel).foregroundStyle(FocusColor.sageGreen)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Phase \(current.rawValue + 1) von 3: \(current.title)")
        } else {
            fullBar
        }
    }

    private var fullBar: some View {
        HStack(spacing: FocusSpacing.xs) {
            ForEach(DrillPhase.allCases, id: \.self) { phase in
                Text(phase.title.uppercased())
                    .focusFont(.cardLabel)
                    // Other phases in full textMuted (7.0 : 1); position is carried by the order, not by fading (D-004).
                    .foregroundStyle(phase == current ? FocusColor.sageGreen : FocusColor.textMuted)
                    .lineLimit(1).minimumScaleFactor(0.7)
                if phase != .execute {
                    Rectangle().fill(FocusColor.borderDefault).frame(width: 14, height: 1)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Phase \(current.rawValue + 1) von 3: \(current.title)")
    }
}

/// Compact fact tile (Dauer / Ziel / Equipment).
struct InfoTile: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
            Text(value).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(FocusSpacing.s)
        .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.tile, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusRadius.tile, style: .continuous).strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// The fact tiles of an introduction: side by side while every word fits into a tile, otherwise stacked as label/value
/// rows (`FactsCard`). Words are never split (D-001).
struct InfoTileRow: View {
    let tiles: [(String, String)]
    @State private var width: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if fitsSideBySide {
                HStack(alignment: .top, spacing: FocusSpacing.xs) {
                    ForEach(tiles, id: \.0) { tile in InfoTile(label: tile.0, value: tile.1) }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                FactsCard(facts: tiles)
            }
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
    }

    /// Side by side only if the longest word of every label and value fits the inner width of one tile.
    private var fitsSideBySide: Bool {
        if dynamicTypeSize.isAccessibilitySize { return false }
        guard width > 0 else { return true }
        let count = CGFloat(max(tiles.count, 1))
        let inner = (width - FocusSpacing.xs * (count - 1)) / count - 2 * FocusSpacing.s
        return tiles.allSatisfy { tile in
            FocusFont.statLabel.longestWordWidth(tile.0, dynamicTypeSize: dynamicTypeSize) <= inner
                && FocusFont.secondary.longestWordWidth(tile.1, dynamicTypeSize: dynamicTypeSize) <= inner
        }
    }
}

/// One step of an instruction sequence. `paragraphs` are protocol texts, unchanged.
struct InstructionStep: Identifiable {
    enum Visual {
        case illustration(NeuroVisual)
        /// Two stationary targets; the fixated one is highlighted and switches discretely (saccade demonstration).
        case saccadeDemo
        /// A visual stepping through a few discrete states (convergence near-point stages, peripheral target positions).
        case stagedDemo(NeuroVisual, stages: Int, reverse: Bool = false)
        /// Safety step: no illustration – the paragraphs are shown as a compact safety card.
        case safety
        /// BREATH-002: the breathing square with one side highlighted and the skipped (0-s) holds drawn faint.
        case boxSquare(highlight: BreathPhase?, skipped: Set<BreathPhase>)
    }

    let id: Int
    let title: String
    let paragraphs: [String]
    let visual: Visual
}

/// Segmented progress of the instruction steps (visual part of `StepProgressHeader`).
struct StepSegments: View {
    let count: Int
    let current: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i <= current ? FocusColor.accentBright : FocusColor.track).frame(height: 3)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: current)
        .accessibilityHidden(true)
    }
}

/// The one progress indicator of the instructions: "Schritt x von y" with its segments underneath.
struct StepProgressHeader: View {
    let count: Int
    let current: Int

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            Text("Schritt \(current + 1) von \(count)".uppercased())
                .focusFont(.cardLabel).foregroundStyle(FocusColor.sageGreen)
                .lineLimit(1).minimumScaleFactor(0.8)
                .accessibilityLabel("Anleitung, Schritt \(current + 1) von \(count)")
            StepSegments(count: count, current: current)
        }
    }
}

/// Safety notice of the instructions and the ready screen: one compact card, every protocol sentence complete and
/// unchanged (only split at blank lines). The sentences are grouped by what they ask the user to do – basic rules,
/// stopping, getting checked, emergency – so the hierarchy is clear without reading everything twice.
struct SafetyStepCard: View {
    let paragraphs: [String]

    enum Kind: Int, CaseIterable {
        case rule, stop, clarify, urgent

        var title: String {
            switch self {
            case .rule: "Grundregeln"
            case .stop: "Übung beenden"
            case .clarify: "Abklären lassen"
            case .urgent: "Notfall"
            }
        }

        var icon: String {
            switch self {
            case .rule: "circle.fill"
            case .stop: "hand.raised"
            case .clarify: "stethoscope"
            case .urgent: "cross.case"
            }
        }

        var tint: Color {
            switch self {
            case .rule: FocusColor.textMuted
            case .stop, .clarify: FocusColor.warning
            case .urgent: FocusColor.error
            }
        }
    }

    /// Classification by the action the sentence asks for (urgent wins over stop, stop over clarify).
    static func kind(of text: String) -> Kind {
        let t = text.lowercased()
        if t.hasPrefix("suche sofort") { return .urgent }
        if t.contains("beende") { return .stop }
        if t.contains("abklären") || t.contains("kläre ") { return .clarify }
        return .rule
    }

    static func isStopCriterion(_ text: String) -> Bool { kind(of: text) == .stop }

    static func items(_ paragraphs: [String]) -> [String] {
        paragraphs.flatMap { $0.components(separatedBy: "\n\n") }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private var groups: [(Kind, [String])] {
        let all = Self.items(paragraphs)
        return Kind.allCases.compactMap { kind in
            let texts = all.filter { Self.kind(of: $0) == kind }
            return texts.isEmpty ? nil : (kind, texts)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.m) {
            HStack(spacing: FocusSpacing.s) {
                Image(systemName: "exclamationmark.shield").font(.system(size: FocusIconSize.medium, weight: .light))
                    .foregroundStyle(FocusColor.warning)
                    .frame(width: 36, height: 36)
                    .background(FocusColor.warning.opacity(0.12), in: Circle())
                    .accessibilityHidden(true)
                SectionLabel(text: "Sicherheit", color: FocusColor.warning)
            }
            ForEach(groups, id: \.0) { kind, texts in
                VStack(alignment: .leading, spacing: 0) {
                    Text(kind.title.uppercased()).focusFont(.cardLabel).foregroundStyle(FocusColor.textMuted)
                        .padding(.horizontal, FocusSpacing.s).padding(.bottom, 2)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(texts.enumerated()), id: \.offset) { i, text in
                        if i > 0 && kind == .rule { Rectangle().fill(FocusColor.borderDefault).frame(height: 1) }
                        row(text, kind)
                        if i < texts.count - 1 && kind != .rule { Spacer().frame(height: 6) }
                    }
                }
            }
        }
        .padding(FocusSpacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
            .strokeBorder(FocusColor.warning.opacity(0.35), lineWidth: 1))
    }

    private func row(_ text: String, _ kind: Kind) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.s) {
            Image(systemName: kind.icon)
                .font(.system(size: kind == .rule ? 5 : 14, weight: kind == .rule ? .bold : .regular))
                .foregroundStyle(kind.tint)
                .frame(width: 18)
                .accessibilityHidden(true)
            Text(text).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, FocusSpacing.s)
        .padding(.horizontal, FocusSpacing.s)       // same inset for every row, so the text column stays aligned
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(kind == .rule ? .clear : kind.tint.opacity(kind == .urgent ? 0.10 : 0.07),
                    in: RoundedRectangle(cornerRadius: FocusRadius.inset, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Step-by-step instructions: segments, skip, back/next, swipe. Step changes slide (fade with Reduce Motion).
struct DrillInstructionsView: View {
    let steps: [InstructionStep]
    /// Reached the end of the last step ("Zur Vorbereitung"): the instruction counts as worked through.
    let onFinish: () -> Void
    /// "Überspringen": continue to the ready screen without recording completion.
    var onSkip: (() -> Void)? = nil
    /// false: no "Überspringen" – the steps must be worked through (a drill whose instructions are mandatory once).
    var allowsSkip = true
    @State private var index = 0
    @State private var forward = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.m) {
            // One progress indicator: step label + segments; "Überspringen" beside it.
            HStack(alignment: .center, spacing: FocusSpacing.m) {
                StepProgressHeader(count: steps.count, current: index)
                if allowsSkip {
                    Button("Überspringen") { (onSkip ?? onFinish)() }
                        .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                        .accessibilityHint("Direkt zur Vorbereitung")
                }
            }
            .padding(.top, FocusSpacing.s)
            ScrollView {
                stepView(steps[index])
                    .id(index)
                    .transition(transition)
            }
            .scrollIndicators(.hidden)
            .gesture(DragGesture(minimumDistance: 24).onEnded { value in
                if value.translation.width < -40 { go(index + 1) } else if value.translation.width > 40 { go(index - 1) }
            })
            HStack(spacing: FocusSpacing.s) {
                if index > 0 {
                    Button("Zurück") { go(index - 1) }.buttonStyle(SecondaryButtonStyle())
                }
                Button(index == steps.count - 1 ? "Zur Vorbereitung" : "Weiter") {
                    index == steps.count - 1 ? onFinish() : go(index + 1)
                }
                // Half-width next to "Zurück": no arrow and one line, so the label never wraps.
                .buttonStyle(PrimaryButtonStyle(showsArrow: index == steps.count - 1 && index == 0))
                .lineLimit(1).minimumScaleFactor(0.75)
            }
        }
        .padding(.horizontal, FocusSpacing.screen)
        .padding(.bottom, FocusSpacing.m)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .onAppear {
            index = 0
            #if DEBUG
            // QC only: FOCUS_QC_STEP opens a given step (0-based) for reproducible screenshots.
            if let step = ProcessInfo.processInfo.environment["FOCUS_QC_STEP"].flatMap(Int.init), steps.indices.contains(step) { index = step }
            #endif
        }
    }

    private var transition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                           removal: .opacity)
    }

    private func go(_ i: Int) {
        guard i >= 0, i < steps.count, i != index else { return }
        forward = i > index
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .easeOut(duration: 0.25)) { index = i }
    }

    private func stepView(_ step: InstructionStep) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.m) {
            if case .safety = step.visual {
                Text(step.title).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                SafetyStepCard(paragraphs: step.paragraphs)
            } else {
                FocusCard {
                    Group {
                        switch step.visual {
                        case .illustration(let v): NeuroIllustration(visual: v)
                        case .saccadeDemo: SaccadeDemo()
                        case .boxSquare(let highlight, let skipped): BoxSquareFigure(highlight: highlight, skipped: skipped)
                        case .stagedDemo(let visual, let stages, let reverse): StagedDemo(visual: visual, stages: stages, reverse: reverse)
                        case .safety: EmptyView()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 190)
                }
                Text(step.title).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(step.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Saccade demonstration: two stationary targets; the fixated one is highlighted and the highlight jumps discretely
/// (no gliding motion, so it shows a saccade, not smooth pursuit). Runs a few switches when shown, then rests; can be
/// replayed. With Reduce Motion it stays static. Explanation only – unrelated to the real training stimuli.
struct SaccadeDemo: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fixated = 0
    @State private var run = 0

    static let switches = 4
    static let interval: Duration = .milliseconds(1400)

    var body: some View {
        VStack(spacing: FocusSpacing.xs) {
            if let clip = NeuroAsset.motionURL(.saccades), !reduceMotion {
                NeuroMotionClip(url: clip, replay: run)
            } else {
                NeuroIllustration(visual: .saccades, fixatedTarget: fixated)
                    .transaction { $0.animation = nil }
            }
            if !reduceMotion {
                Button("Erneut zeigen") { run += 1 }
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .task(id: run) {
            guard !reduceMotion else { return }
            fixated = 0
            for _ in 0..<Self.switches {
                try? await Task.sleep(for: Self.interval)
                if Task.isCancelled { return }
                fixated = 1 - fixated
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Demonstration: Der Blick springt direkt vom einen Zielpunkt zum anderen.")
    }
}

/// Discrete demonstration for the other drills: the visual jumps through a few states (no gliding), runs once when
/// shown, can be replayed, static with Reduce Motion. Uses a rendered motion clip instead if one is bundled.
struct StagedDemo: View {
    let visual: NeuroVisual
    let stages: Int
    /// Runs the stages backwards (e.g. the finger moving away again).
    var reverse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = 0
    @State private var run = 0

    static let interval: Duration = .milliseconds(1400)

    var body: some View {
        VStack(spacing: FocusSpacing.xs) {
            if let clip = NeuroAsset.motionURL(visual), !reduceMotion {
                NeuroMotionClip(url: clip, replay: run)
            } else {
                NeuroIllustration(visual: visual, demoStep: reverse ? stages - 1 - stage : stage).transaction { $0.animation = nil }
            }
            if !reduceMotion {
                Button("Erneut zeigen") { run += 1 }
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .task(id: run) {
            guard !reduceMotion else { return }
            stage = 0
            for next in 1..<max(stages, 1) {
                try? await Task.sleep(for: Self.interval)
                if Task.isCancelled { return }
                stage = next
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Demonstration in \(stages) Schritten")
    }
}

/// Short checklist of the ready screen.
struct ReadyChecklist: View {
    let items: [String]
    var body: some View {
        FocusCard {
            VStack(alignment: .leading, spacing: FocusSpacing.s) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.s) {
                        Image(systemName: "checkmark").font(.system(size: FocusIconSize.small, weight: .semibold)).foregroundStyle(FocusColor.accentPrimary)
                        Text(item).focusFont(.body).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
/// Generic DISCOVER screen: phase bar, label, title, category, hero visual, fact tiles, description, prepare button,
/// history link. Each drill fills in its own (unchanged) texts.
struct DrillDiscoverView: View {
    let number: String
    let title: String
    let category: String
    let visual: NeuroVisual
    let tiles: [(String, String)]
    let description: String
    let note: String
    let onPrepare: () -> Void
    let onHistory: () -> Void
    /// Drill of this introduction (Science Layer preview entry in DEBUG builds).
    var drillId: String? = nil
    /// Optional line under the title (e.g. "Atmen im Quadrat"); nil for every drill without one.
    var subtitle: String? = nil
    /// Optional drill-specific content between the description and the note (e.g. the phases of a breathing pattern).
    var details: AnyView? = nil
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                DrillPhaseBar(current: .discover).padding(.horizontal, 4).padding(.top, FocusSpacing.xs)
                VStack(alignment: .leading, spacing: 4) {
                    // Category as eyebrow instead of "Neuro Training 0X" (D-004); the number stays in the data only.
                    SectionLabel(text: category, color: FocusColor.sageGreen)
                    Text(title).focusFont(.greeting).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 4)
                NeuroHero(visual: visual, height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
                        .strokeBorder(FocusColor.sageGreen.opacity(0.25), lineWidth: 1))
                InfoTileRow(tiles: tiles)
                Text(description).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                if let details { details }
                Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                Button("Training vorbereiten", action: onPrepare)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, FocusSpacing.xs)
                Button(action: onHistory) {
                    Label("Verlauf", systemImage: "list.bullet").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                #if DEBUG
                // Science Layer: optional, after the training actions, so the flow is not longer. Preview only until
                // every statement is verified.
                if let drillId {
                    Button { router.show(.scienceLayerPreview(drillId)) } label: {
                        Label("Die Wissenschaft hinter der Übung · Vorschau", systemImage: "book.closed")
                            .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                #endif
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Bottom action area that stays visible above the home indicator (used with `safeAreaInset(edge: .bottom)`).
struct StickyActionBar<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: FocusSpacing.xs) { content }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.top, FocusSpacing.s)
            .padding(.bottom, FocusSpacing.xs)
            .frame(maxWidth: .infinity)
            .background(FocusColor.backgroundPrimary.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(FocusColor.borderSubtle).frame(height: 1) }
    }
}

/// Brand-styled segmented choice (replaces the grey system segmented control).
struct FocusSegmentedChoice<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { option in
                Button { selection = option.0 } label: {
                    Text(option.1)
                        .focusFont(.secondary)
                        .foregroundStyle(selection == option.0 ? FocusColor.textPrimary : FocusColor.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selection == option.0 ? FocusColor.surfaceSelected : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option.0 ? .isSelected : [])
            }
        }
        .padding(3)
        .background(FocusColor.backgroundPrimary, in: Capsule())
        .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// Generic ready screen (last step before EXECUTE): key points, complete safety notice, options, time frame,
/// replay instructions, start.
struct DrillReadyLayout<Options: View>: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let navigationTitle: String
    let subtitle: String
    /// Instructions of this drill/mode; "Anleitung erneut ansehen" replaces the ready screen with them.
    let instructionsRoute: AppRoute
    /// Time frame of the drill, e.g. ("Rhythmus", "Selbstgesteuert"), ("Dauer", "30 Sekunden").
    let facts: [(String, String)]
    let points: [String]
    let safety: [String]
    let flowNote: String
    @ViewBuilder var options: Options
    let onStart: () -> Void
    /// Set while the session of a drill does not exist yet (BREATH-002 B2): the start button is disabled and the note
    /// says why. Nil for every released drill.
    var startUnavailableNote: String? = nil
    /// Neuro Library 2.0 (E5): "Modus ändern" – the drill's mode selection, which checks the stage of the newly chosen
    /// mode again. Nil (default) = no such action: every drill without it keeps its ready screen exactly as before.
    var changeModeRoute: AppRoute? = nil

    /// Offers "Modus ändern" (opens `route`, the drill's mode selection).
    func changingMode(to route: AppRoute) -> Self {
        var copy = self
        copy.changeModeRoute = route
        return copy
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                DrillPhaseBar(current: .execute).padding(.horizontal, 4).padding(.top, FocusSpacing.xs)
                VStack(alignment: .leading, spacing: 4) {
                    SectionLabel(text: "Bereit", color: FocusColor.sageGreen)
                    Text("Bereit für dein Training").focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let changeModeRoute {
                        // E5: the mode with "Modus ändern" right beside it (stacked at large text sizes); the safety
                        // card below stays the first content block.
                        let layout = dynamicTypeSize >= .xxLarge
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.xs))
                            : AnyLayout(HStackLayout(alignment: .center, spacing: FocusSpacing.s))
                        layout {
                            Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if dynamicTypeSize < .xxLarge { Spacer(minLength: 0) }
                            Button { AdaptiveNavigation.replaceTop(with: changeModeRoute, router: router) } label: {
                                Label("Modus ändern", systemImage: "arrow.left.arrow.right")
                                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.horizontal, FocusSpacing.s)
                                    .frame(minHeight: 44)
                                    .background(FocusColor.surfaceElevated.opacity(0.6), in: Capsule())
                                    .overlay(Capsule().strokeBorder(FocusColor.hairline, lineWidth: 1))
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Modus ändern, aktuell \(subtitle)")
                            .accessibilityHint("Öffnet die Modusauswahl")
                        }
                    } else {
                        Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    }
                }
                .padding(.horizontal, 4)
                // Safety first: visible before anything else and before the start button.
                SafetyStepCard(paragraphs: safety)
                ReadyChecklist(items: points)
                options
                FocusCard {
                    ForEach(facts, id: \.0) { fact in LabeledContent(fact.0, value: fact.1).padding(.top, FocusSpacing.xxs) }
                    Text(flowNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                }
                .focusFont(.secondary)
                Button("Anleitung erneut ansehen") {
                    if !router.path.isEmpty { router.path.removeLast() }
                    router.show(instructionsRoute)
                }
                .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                if let startUnavailableNote {
                    Text(startUnavailableNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                }
                Button("Training starten", action: onStart).buttonStyle(PrimaryButtonStyle())
                    .disabled(startUnavailableNote != nil)
                    // The primary style does not dim itself: an unavailable start must look unavailable.
                    .opacity(startUnavailableNote != nil ? 0.38 : 1)
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
