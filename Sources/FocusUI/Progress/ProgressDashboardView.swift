#if canImport(UIKit)
import SwiftUI
import Charts
import FocusCore

/// FOCUS Fortschritt (04.11.2026): the Progress tab on real data only. Four separate areas – training activity, weekly
/// goal, attention tests (F-CPT) and subjective state – each from `ProgressAnalytics`; empty states where data is missing.
/// Earlier calendar periods and the breakdown by exercise live on the detail page `ProgressPeriodDetailView`.
struct ProgressOverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var kind: ProgressWindowKind = .days7
    /// 0 = the window ending today; 1 = the window before; …
    @State private var offset = 0
    @State private var chartMetric: ProgressChartMetric = .sessions
    @State private var now = Date.now
    @State private var showGoalEditor = false
    @State private var showChartInfo = false
    @State private var showInsight = false
    @State private var showDetails = false
    @State private var showFocusDetails = false
    /// The weekly goal in completed sessions, on this device only (0 = none).
    @AppStorage(WeeklySessionGoal.storageKey) private var storedGoal = 0

    private var window: ProgressWindow { .make(kind, offset: offset, now: now) }

    var body: some View {
        let window = window
        let sessions = model.sessions
        let activity = ProgressAnalytics.activity(sessions, window: window)
        let comparison = ProgressAnalytics.activityComparison(sessions, window: window, now: now)
        let goal = ProgressAnalytics.weeklyGoal(target: WeeklySessionGoal.target(from: storedGoal), sessions: sessions, now: now)
        let focus = focusOverview(sessions)
        let conditions = focusConditions(sessions, focus)
        let earlierTest = ProgressFormat.isEarlierTest(focus, retired: model.retiredSessions)
        return GeometryReader { page in
            // The cards' glass (05.11.2026): the Home card glass over this page's own beach, prepared once at full screen size
            // with Variante D+ (see ProgressBackdrop.glassGrading) and placed at the measured screen top.
            let screen = CGSize(width: page.size.width, height: page.size.height + page.safeAreaInsets.top + page.safeAreaInsets.bottom)
            let glass = LiquidGlassBackdrop.rendered("progress\(ProgressBackdrop.qcKey)", size: screen, base: ProgressBackdrop.page,
                                                      grading: ProgressBackdrop.qcGrading ?? ProgressBackdrop.glassGrading,
                                                      blurPoints: ProgressBackdrop.qcBlur ?? ProgressBackdrop.glassBlurPoints) { ProgressBackdrop() }
            ZStack {
                ProgressBackdrop()
                // Vertical only: no horizontal bounce of the page.
                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        ProgressWindowPicker(kind: $kind) { offset = 0 }
                        windowNavigation(window)
                        ProgressActivityTiles(activity: activity, comparison: comparison, windowTitle: kind.title)
                        ProgressGoalCard(goal: goal, edit: { showGoalEditor = true })
                        ProgressChartCard(activity: activity, metric: $chartMetric, info: { showChartInfo = true })
                        ProgressMeasureCards(focus: focus, conditions: conditions, earlierTest: earlierTest,
                                             stress: ProgressAnalytics.perceivedStress(sessions)) {
                            showFocusDetails = true
                        }
                        ProgressLinkCard(symbol: "flask", title: "Wissenschaftlicher Einblick",
                                         text: "Erfahre, wie deine Trainingsaktivität und deine Aufmerksamkeitstests ausgewertet werden.") {
                            showInsight = true
                        }
                        ProgressLinkCard(symbol: "calendar", title: "Verlauf & Übungen",
                                         text: "Frühere Wochen, Monate und Jahre – aufgeschlüsselt nach Übungen.") { showDetails = true }
                    }
                    .padding(.horizontal, 18)
                    // The content is exactly as wide as the screen: every line wraps, nothing can push the scroll area wider
                    // (with Display Zoom a single long line made the whole page slide sideways).
                    .containerRelativeFrame(.horizontal)
                    .padding(.top, 12 - Self.qcShift)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, glass?.placed(at: CGPoint(x: -page.frame(in: .global).minX, y: -page.frame(in: .global).minY)))
            .environment(\.liquidGlassPageWidth, page.size.width)
        }
        .referenceTimeRefresh($now)
        .preferredColorScheme(.dark)
        #if DEBUG
        // QC only: `FOCUS_QC_GLASS=reduce-transparency|increase-contrast` forces the glass fallbacks for screenshots.
        .transformEnvironment(\.calmGlassOverride) { o in
            switch ProcessInfo.processInfo.environment["FOCUS_QC_GLASS"] {
            case "reduce-transparency": o.reduceTransparency = true
            case "increase-contrast": o.increaseContrast = true
            default: break
            }
        }
        #endif
        // The pages behind the dashboard stay steady sideways (no drag-back from anywhere on the content; the edge swipe
        // and the back button remain).
        .navigationDestination(isPresented: $showInsight) { ProgressInsightView(focus: focus).steadySideways() }
        .navigationDestination(isPresented: $showDetails) { ProgressPeriodDetailView().steadySideways() }
        .navigationDestination(isPresented: $showFocusDetails) { ProgressFocusDetailView(focus: focus, conditions: conditions, earlierTest: earlierTest).steadySideways() }
        .sheet(isPresented: $showGoalEditor) { WeeklyGoalEditor(storedGoal: $storedGoal) }
        .sheet(isPresented: $showChartInfo) { ProgressChartInfo(metric: $chartMetric, kind: kind) }
    }

    /// QC only (`FOCUS_QC_PROGRESS_SHIFT=<pt>`): the content moved up like a scroll, for the contrast check over the
    /// sunset. Release builds: 0.
    private static var qcShift: CGFloat {
        #if DEBUG
        return ProcessInfo.processInfo.environment["FOCUS_QC_PROGRESS_SHIFT"].flatMap(Double.init).map { CGFloat($0) } ?? 0
        #else
        return 0
        #endif
    }

    private func focusOverview(_ sessions: [SessionRecord]) -> FocusOverview {
        #if DEBUG
        // QC only: `FOCUS_QC_FOCUSCARD=none|stored|baseline|comparable` shows the Fokus card states with synthetic
        // values (screenshots). Release builds always use the stored tests.
        if let sample = ProgressQCSample.focus(ProcessInfo.processInfo.environment["FOCUS_QC_FOCUSCARD"], now: now) { return sample }
        #endif
        // Attention tests of retired drills count here (stored measurements are never shown as missing); they never
        // count as training activity.
        return ProgressAnalytics.focus(sessions + model.retiredSessions)
    }

    private func focusConditions(_ sessions: [SessionRecord], _ focus: FocusOverview) -> FocusTestConditions? {
        #if DEBUG
        if let name = ProcessInfo.processInfo.environment["FOCUS_QC_FOCUSCARD"] { return ProgressQCSample.conditions(name) }
        #endif
        return ProgressAnalytics.focusConditions(sessions + model.retiredSessions, overview: focus)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: "chart.bar.fill").font(.system(size: 26, weight: .semibold)).foregroundStyle(Ref.mint)
                    .accessibilityHidden(true)
                Text("Fortschritt").ref(34, .bold, .largeTitle, tracking: -0.6).foregroundStyle(Ref.text)
                    .accessibilityAddTraits(.isHeader)
            }
            Text("Deine Entwicklung im Überblick").ref(16, .regular, .body).foregroundStyle(Ref.text.opacity(0.82))
        }
        .padding(.top, 8)
    }

    /// The shown window's dates, and paging to earlier windows of the same length (back as long as there was activity).
    private func windowNavigation(_ window: ProgressWindow) -> some View {
        let back = window.canGoBack(firstActivity: model.firstActivity)
        return HStack(spacing: 4) {
            pageButton("chevron.left", label: "Früherer Zeitraum", enabled: back) { offset += 1 }
            VStack(spacing: 1) {
                Text(ProgressFormat.range(window)).ref(14, .semibold, .subheadline).foregroundStyle(Ref.text)
                Text(window.isCurrent ? "Bis heute" : "Früherer Zeitraum").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.65))
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            pageButton("chevron.right", label: "Späterer Zeitraum", enabled: offset > 0) { offset -= 1 }
        }
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .decrement: if back { offset += 1 }
            case .increment: if offset > 0 { offset -= 1 }
            @unknown default: break
            }
        }
    }

    private func pageButton(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Ref.text.opacity(enabled ? 0.9 : 0.25))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

// MARK: - Background

/// The approved beach photo (sunset over the sea, no UI) filling the width at the top and fading into the app's dark
/// petrol below; a light shade under the status bar and the title keeps the type readable. No added light or colour filter.
/// The delivered file is 941 × 1672 px – on wide iPhones it is enlarged about 1.3× (soft behind the glass; a
/// higher-resolution file replaces it 1:1 as `progress-beach.jpg`).
private struct ProgressBackdrop: View {
    @MainActor static let photo: UIImage? = Bundle.module.path(forResource: "progress-beach", ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }
    static let page = Color(hex: 0x061113)
    static let lift: CGFloat = 0.08
    /// Variante D+ (05.11.2026, approved): the glass copy of the beach is blurred 45 pt and its sky – where the sun lies –
    /// darkened (0.9 at the top, fading out at 60 % of the height), so every card text keeps WCAG AA over the sunset at any
    /// scroll position while the landscape stays visible through the Home card glass. Only the glass copy; the page itself
    /// is unchanged.
    static let glassGrading = LiquidGlassBackdrop.Grading(skyShade: 0.9, skyEnd: 0.6, textShade: 0, saturation: 1, fadeStrength: 0)
    static let glassBlurPoints = 45.0

    /// QC only (`FOCUS_QC_PROGRESS_GLASS=sky:end:blur`): other values for the contrast comparison. Release builds: none.
    static var qcKey: String {
        #if DEBUG
        return ProcessInfo.processInfo.environment["FOCUS_QC_PROGRESS_GLASS"].map { "-\($0)" } ?? ""
        #else
        return ""
        #endif
    }
    private static var qcValues: [Double]? {
        #if DEBUG
        let v = ProcessInfo.processInfo.environment["FOCUS_QC_PROGRESS_GLASS"]?.split(separator: ":").compactMap { Double($0) }
        return v?.count == 3 ? v : nil
        #else
        return nil
        #endif
    }
    static var qcGrading: LiquidGlassBackdrop.Grading? {
        qcValues.map { LiquidGlassBackdrop.Grading(skyShade: $0[0], skyEnd: $0[1], textShade: 0, saturation: 1, fadeStrength: 0) }
    }
    static var qcBlur: Double? { qcValues?[2] }

    var body: some View {
        GeometryReader { g in
            let width = g.size.width + g.safeAreaInsets.leading + g.safeAreaInsets.trailing
            ZStack(alignment: .top) {
                Self.page
                if let photo = Self.photo {
                    let height = width * photo.size.height / max(photo.size.width, 1)
                    // Lifted by 8 % of its height: the sun sits beside the title as in the reference, not behind the controls.
                    Image(uiImage: photo).resizable().interpolation(.high)
                        .frame(width: width, height: height)
                        .offset(y: -height * Self.lift)
                        .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.5),
                                                     .init(color: .white.opacity(0.55), location: 0.75), .init(color: .clear, location: 1)],
                                             startPoint: .top, endPoint: .bottom))
                    // Readability: a quiet shade from the top (status bar, title) and a general slight dimming.
                    LinearGradient(stops: [.init(color: .black.opacity(0.42), location: 0), .init(color: .black.opacity(0.08), location: 0.22),
                                           .init(color: .black.opacity(0.18), location: 0.6), .init(color: Self.page.opacity(0.0), location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: height)
                }
            }
            .frame(width: width, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom, alignment: .top)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: - Window picker

private struct ProgressWindowPicker: View {
    @Binding var kind: ProgressWindowKind
    let changed: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) {
                ForEach(ProgressWindowKind.allCases) { k in
                    Button { select(k) } label: {
                        Text(k.title).ref(15, kind == k ? .semibold : .regular, .subheadline)
                            .foregroundStyle(kind == k ? Color(hex: 0x05261B) : Ref.text.opacity(0.88))
                            .fixedSize()
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background {
                                if kind == k {
                                    Capsule().fill(LinearGradient(colors: [Color(hex: 0x9AF2CC), Color(hex: 0x52CC9A)], startPoint: .top, endPoint: .bottom))
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(kind == k ? .isSelected : [])
                }
            }
            .padding(3)
            .progressCapsuleGlass()
            Menu {
                Picker("Zeitraum", selection: Binding(get: { kind }, set: { select($0) })) {
                    ForEach(ProgressWindowKind.allCases) { Text($0.title).tag($0) }
                }
            } label: {
                HStack(spacing: 8) {
                    Text("Zeitraum: \(kind.title)").ref(16, .semibold, .body)
                    Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Ref.text)
                .padding(.horizontal, 16).frame(minHeight: 44)
                .progressCapsuleGlass()
            }
        }
    }

    private func select(_ k: ProgressWindowKind) {
        guard k != kind else { return }
        kind = k
        changed()
    }
}

// MARK: - Glass card

/// Clear Liquid Glass for the Progress cards: a thin frosted material that lets the beach through, a faint neutral tint
/// for contrast, a fine light rim brighter at the top edge and a soft shadow for depth – no coloured glow.
/// Reduce Transparency: an opaque dark surface; Increase Contrast: a clearly visible rim.
private struct ProgressGlass<S: InsettableShape>: ViewModifier {
    let shape: S
    var tint: Double = 0.30
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    /// DEBUG preview switch (`FOCUS_QC_GLASS`), as for every glass surface; production never sets it.
    @Environment(\.calmGlassOverride) private var override

    func body(content: Content) -> some View {
        let strong = override.increaseContrast ?? (contrast == .increased)
        let reduceTransparency = override.reduceTransparency ?? systemReduceTransparency
        content
            .background {
                if reduceTransparency {
                    shape.fill(Color(hex: 0x14201F))
                } else {
                    shape.fill(.ultraThinMaterial)
                        .overlay(shape.fill(LinearGradient(colors: [Color.white.opacity(0.06), Color(hex: 0x081417).opacity(tint)],
                                                           startPoint: .top, endPoint: .bottom)))
                }
            }
            // A fine rim: the top edge catches the warm sunset light faintly, the sides fade out, a hint at the bottom.
            .overlay(shape.strokeBorder(LinearGradient(colors: [strong ? Color.white.opacity(0.6) : Color(hex: 0xFFE6CF).opacity(0.28),
                                                                Color.white.opacity(strong ? 0.35 : 0.035),
                                                                Color.white.opacity(strong ? 0.35 : 0.09)],
                                                       startPoint: .top, endPoint: .bottom),
                                        lineWidth: strong ? 1.1 : 0.6)
                        .accessibilityHidden(true))
            .shadow(color: .black.opacity(0.28), radius: 16, y: 8)
    }
}

private extension View {
    func progressGlass(radius: CGFloat = 24) -> some View {
        modifier(ProgressGlass(shape: RoundedRectangle(cornerRadius: radius, style: .continuous)))
    }
    func progressCapsuleGlass() -> some View { modifier(ProgressGlass(shape: Capsule(), tint: 0.2)) }
}

private struct SymbolDisc: View {
    let symbol: String
    var size: CGFloat = 40
    var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.42, weight: .regular)).foregroundStyle(Ref.text.opacity(0.92))
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white.opacity(0.07)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 0.7))
            .accessibilityHidden(true)
    }
}

// MARK: - 1. Activity

private struct ProgressActivityTiles: View {
    let activity: ProgressActivity
    let comparison: ProgressActivityComparison?
    let windowTitle: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let stacked = dynamicTypeSize >= .xxLarge
            (stacked ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))) {
                tile("brain.head.profile", "Neuro-Training", activity.neuroSessions)
                tile("lungs", "Breathwork", activity.breathworkSessions)
                tile("square.stack.3d.up", "Gesamt", activity.trainingSessions)
            }
            let extras = activity.assessments + activity.primers > 0
            if comparison != nil || extras {
                // Readable over the sunset at any scroll position (05.11.2026): directly on the beach these lines fell below
                // WCAG AA, so they sit on the same card glass as the tiles – local, the photo and the page unchanged.
                VStack(alignment: .leading, spacing: 4) {
                    if let comparison {
                        Text(ProgressFormat.activityChange(comparison, windowTitle: windowTitle))
                            .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.75))
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if extras {
                        Text(ProgressFormat.extras(activity)).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68))
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 9)
                .liquidGlass(.tile, cornerRadius: 16)
            }
        }
    }

    private func tile(_ symbol: String, _ title: String, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SymbolDisc(symbol: symbol, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).ref(12.5, .semibold, .footnote).foregroundStyle(Ref.text.opacity(0.85))
                    .lineLimit(dynamicTypeSize >= .xxLarge ? nil : 1).minimumScaleFactor(0.78)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(count)").ref(27, .semibold, .title1, tracking: -0.4).foregroundStyle(Ref.text)
                    Text(count == 1 ? "Session" : "Sessions").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.7))
                        .lineLimit(1).fixedSize()
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.tile, cornerRadius: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(count) abgeschlossene \(count == 1 ? "Session" : "Sessions")")
    }
}

// MARK: - 4. Weekly goal

private struct ProgressGoalCard: View {
    let goal: WeeklyGoalProgress?
    let edit: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(alignment: .center, spacing: 20))) {
            ring.frame(width: 128, height: 128)
            VStack(alignment: .leading, spacing: 10) {
                Text("Diese Woche").ref(17, .semibold, .headline).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
                if let goal { details(goal) } else { emptyText }
                Button(action: edit) {
                    Label(goal == nil ? "Wochenziel festlegen" : "Ziel ändern", systemImage: goal == nil ? "plus" : "pencil")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(goal == nil ? Color(hex: 0x05261B) : Ref.mint)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background {
                            if goal == nil {
                                Capsule().fill(LinearGradient(colors: [Color(hex: 0x9AF2CC), Color(hex: 0x52CC9A)], startPoint: .top, endPoint: .bottom))
                            } else {
                                Capsule().strokeBorder(Ref.mint.opacity(0.4), lineWidth: 0.8)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            if !stacked { Spacer(minLength: 0) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.tile, cornerRadius: 24)
    }

    @ViewBuilder private var ring: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 12)
            if let goal {
                Circle().trim(from: 0, to: goal.ringFraction)
                    .stroke(AngularGradient(colors: [Color(hex: 0x3FC48F), Color(hex: 0x9AF2CC), Color(hex: 0xC9F5DF)],
                                            center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * max(goal.ringFraction, 0.01))),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(goal.percent) %").ref(30, .semibold, .title1, tracking: -0.5).foregroundStyle(Ref.text)
                        .minimumScaleFactor(0.6).lineLimit(1)
                    Text("Wochenziel").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.75))
                }
                .padding(.horizontal, 14)
            } else {
                Circle().strokeBorder(Color.white.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 4])).padding(6)
                Image(systemName: "target").font(.system(size: 30, weight: .light)).foregroundStyle(Ref.mint.opacity(0.9))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(goal.map { "Wochenziel zu \($0.percent) Prozent erreicht" } ?? "Noch kein Wochenziel")
    }

    private func details(_ g: WeeklyGoalProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            row("checkmark.circle.fill", "\(g.completed) von \(g.target) Sessions" + (g.surplus > 0 ? " (+\(g.surplus))" : ""))
            row("calendar", g.activeDays == 1 ? "1 aktiver Tag" : "\(g.activeDays) aktive Tage")
            row("clock", ProgressFormat.minutes(g.trainingMinutes) + " Training")
            row(statusSymbol(g.status), statusText(g))
        }
    }

    private var emptyText: some View {
        Text("Lege fest, wie viele Sessions du pro Woche abschließen möchtest. Der Ring zeigt dann deinen Stand von Montag bis Sonntag.")
            .ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.75))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(Ref.mint).frame(width: 18)
                .accessibilityHidden(true)
            Text(text).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func statusSymbol(_ s: WeeklyGoalProgress.Status) -> String {
        switch s {
        case .reached: "flag.checkered"
        case .onTrack: "checkmark.circle"
        case .behind: "circle.dashed"
        case .tooEarly: "hourglass"
        }
    }

    private func statusText(_ g: WeeklyGoalProgress) -> String {
        switch g.status {
        case .reached: "Ziel erreicht"
        case .onTrack: "Ziel auf Kurs"
        case .behind: g.target - g.completed == 1 ? "Noch 1 Session offen" : "Noch \(g.target - g.completed) Sessions offen"
        case .tooEarly: "Prognose ab Dienstag"
        }
    }
}

// MARK: - Development chart

enum ProgressChartMetric: String, CaseIterable, Identifiable {
    case sessions, minutes
    var id: String { rawValue }
    var title: String { self == .sessions ? "Sessions" : "Minuten" }
}

private struct ProgressChartCard: View {
    let activity: ProgressActivity
    @Binding var metric: ProgressChartMetric
    let info: () -> Void

    private func value(_ b: ProgressActivity.Bucket) -> Double { metric == .sessions ? Double(b.sessions) : b.minutes }

    var body: some View {
        let buckets = activity.buckets
        let hasData = buckets.contains { value($0) > 0 }
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TRAININGSAKTIVITÄT").ref(10.5, .semibold, .caption2, tracking: 1.6).foregroundStyle(Ref.mint.opacity(0.9))
                    Text("Deine Entwicklung").ref(19, .semibold, .title3, tracking: -0.3).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
                    Text(ProgressFormat.chartSubtitle(metric, kind: activity.window.kind)).ref(12, .regular, .caption1)
                        .foregroundStyle(Ref.text.opacity(0.7))
                }
                Spacer(minLength: 8)
                Button(action: info) {
                    Image(systemName: "info.circle").font(.system(size: 19, weight: .regular)).foregroundStyle(Ref.text.opacity(0.85))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Erklärung zum Diagramm")
            }
            // The window's real total in the shown unit – the chart's reference value.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(metric == .sessions ? "\(activity.trainingSessions)" : "\(Int(activity.trainingMinutes.rounded()))")
                    .ref(34, .semibold, .largeTitle, tracking: -0.8).foregroundStyle(Ref.text)
                Text(metric == .sessions ? (activity.trainingSessions == 1 ? "Session" : "Sessions") : "Min")
                    .ref(15, .regular, .callout).foregroundStyle(Ref.text.opacity(0.75))
                Text("im Zeitraum").ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68))
            }
            .accessibilityElement(children: .combine)
            Picker("Messgröße", selection: $metric) {
                ForEach(ProgressChartMetric.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            if hasData {
                Chart(buckets) { b in
                    BarMark(x: .value("Zeitraum", b.interval.start, unit: activity.window.kind.bucketUnit),
                            y: .value(metric.title, value(b)))
                        .foregroundStyle(LinearGradient(colors: [Ref.mint.opacity(0.95), Ref.mint.opacity(0.4)], startPoint: .top, endPoint: .bottom))
                        .cornerRadius(4)
                        .accessibilityLabel(ProgressFormat.bucketLabel(b.interval, kind: activity.window.kind))
                        .accessibilityValue(metric == .sessions ? "\(b.sessions) Sessions" : ProgressFormat.minutes(b.minutes))
                }
                .chartYAxis {
                    // Whole-number ticks (sessions are counts; minutes are shown rounded).
                    AxisMarks(position: .leading, values: ProgressFormat.yTicks(buckets.map(value).max() ?? 0)) { value in
                        AxisGridLine().foregroundStyle(Color.white.opacity(0.08))
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text("\(Int(v))")
                            }
                        }
                        .foregroundStyle(Ref.text.opacity(0.68))
                    }
                }
                .chartXAxis {
                    AxisMarks(values: ProgressFormat.axisDates(buckets.map(\.interval.start), kind: activity.window.kind)) { value in
                        AxisValueLabel {
                            if let d = value.as(Date.self) { Text(ProgressFormat.axisLabel(d, kind: activity.window.kind)) }
                        }
                        .foregroundStyle(Ref.text.opacity(0.65))
                    }
                }
                .chartYScale(domain: 0...(ProgressFormat.yTicks(buckets.map(value).max() ?? 0).last ?? 1))
                .chartYAxisLabel(position: .leading, alignment: .top) {
                    Text(metric == .sessions ? "Sessions" : "Minuten").font(.system(size: 10, weight: .medium)).foregroundStyle(Ref.text.opacity(0.68))
                }
                .chartPlotStyle { plot in
                    plot.overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.25)).frame(height: 0.7) }   // baseline
                }
                .frame(height: 190)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "chart.bar").font(.system(size: 22, weight: .light)).foregroundStyle(Ref.text.opacity(0.5))
                    Text("In diesem Zeitraum noch keine Trainingsaktivität.").ref(14, .regular, .subheadline)
                        .foregroundStyle(Ref.text.opacity(0.7)).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(20)
        .liquidGlass(.tile, cornerRadius: 24)
    }
}

// MARK: - 2. + 3. Attention tests and subjective state

private struct ProgressMeasureCards: View {
    let focus: FocusOverview
    let conditions: FocusTestConditions?
    /// The compared tests come from the earlier attention test of the app (no longer offered).
    let earlierTest: Bool
    let stress: SubjectiveStateSummary
    let showDetails: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let sideBySide = focus.storedTests == 0 && !dynamicTypeSize.isAccessibilitySize
        (sideBySide ? AnyLayout(HStackLayout(alignment: .top, spacing: 10)) : AnyLayout(VStackLayout(spacing: 16))) {
            focusCard
            stressCard
        }
    }

    private var focusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                SymbolDisc(symbol: "scope", size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Fokus").ref(16, .semibold, .headline).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
                    if focus.storedTests > 0 {
                        Text(ProgressFormat.focusCaption(focus, earlierTest: earlierTest)).ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.65))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            switch ProgressFocusState(focus) {
            case .noData:
                Text("Noch keine Messung").ref(14, .semibold, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
                Text("Hier erscheinen Messwerte aus dem Aufmerksamkeitstest, sobald ein Test vorliegt.")
                    .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68)).fixedSize(horizontal: false, vertical: true)
            case .storedNotComparable:
                Text(focus.storedTests == 1 ? "1 Test gespeichert – nicht auswertbar" : "\(focus.storedTests) Tests gespeichert – nicht vergleichbar")
                    .ref(14, .semibold, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
                Text(ProgressFormat.exclusions(focus) + " Deine Messungen bleiben gespeichert.")
                    .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68)).fixedSize(horizontal: false, vertical: true)
            case .baselineOnly, .comparable:
                ForEach(focus.series) { s in seriesRow(s) }
                // Compact: one honest line; everything else on the detail page.
                Text(ProgressFormat.focusShortNote(focus, conditions)).ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: showDetails) {
                    HStack(spacing: 6) {
                        Text("Messung & Grenzen").ref(14, .semibold, .subheadline)
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Ref.mint)
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Erklärt die Messwerte, die Testbedingungen und warum es noch keine Bewertung gibt")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .liquidGlass(.tile, cornerRadius: 24)
    }

    private func seriesRow(_ s: FocusMeasureSeries) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(s.measure.title).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(s.latest.map { ProgressFormat.value($0.value, s.measure.unit) } ?? "–").ref(16, .semibold, .callout).foregroundStyle(Ref.text)
            }
            if let d = s.difference {
                Text("Veränderung seit dem ersten Test: " + ProgressFormat.difference(d, s.measure.unit)).ref(11.5, .regular, .caption2)
                    .foregroundStyle(Ref.text.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var stressCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                SymbolDisc(symbol: "leaf", size: 36)
                Text("Stressregulation").ref(16, .semibold, .headline).foregroundStyle(Ref.text)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.85)
                    .accessibilityAddTraits(.isHeader)
            }
            switch stress {
            case .unavailable:
                Text("Noch keine Messung").ref(14, .semibold, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
                Text("Eine standardisierte Selbsteinschätzung folgt. Die Zahl der Atemübungen sagt nichts über deinen Stress aus.")
                    .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68)).fixedSize(horizontal: false, vertical: true)
            case .available(let scale, _, let latest, let ratings):
                Text("\(scale.name): \(Int(latest)) von \(scale.maximum)").ref(14, .semibold, .subheadline).foregroundStyle(Ref.text)
                if let d = stress.pointDifference {
                    Text("\(d > 0 ? "+" : "")\(Int(d)) Punkte seit der ersten von \(ratings) Einschätzungen")
                        .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.68))
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .liquidGlass(.tile, cornerRadius: 24)
    }
}

/// The four honest states of the Fokus card – stored measurements are never shown as missing.
enum ProgressFocusState: Equatable {
    /// No attention test stored.
    case noData
    /// Tests stored, but none usable for a comparison (incomplete, data quality, other test version).
    case storedNotComparable
    /// One comparable test: its values as a starting point, no change yet.
    case baselineOnly
    /// Two or more comparable tests: values and differences, described – not judged.
    case comparable

    init(_ f: FocusOverview) {
        if f.storedTests == 0 { self = .noData }
        else if f.comparableTests == 0 || f.series.isEmpty { self = .storedNotComparable }
        else if f.comparableTests == 1 { self = .baselineOnly }
        else { self = .comparable }
    }
}

// MARK: - Links

private struct ProgressLinkCard: View {
    let symbol: String
    let title: String
    let text: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                SymbolDisc(symbol: symbol, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).ref(16, .semibold, .headline).foregroundStyle(Ref.text)
                    Text(text).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.72)).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Ref.text.opacity(0.8))
                    .accessibilityHidden(true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .liquidGlass(.tile, cornerRadius: 24)
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Goal editor

private struct WeeklyGoalEditor: View {
    @Binding var storedGoal: Int
    @Environment(\.dismiss) private var dismiss
    @State private var value = 5

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("Wie viele Sessions möchtest du pro Woche abschließen?").ref(17, .semibold, .headline).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                Stepper(value: $value, in: WeeklySessionGoal.range) {
                    Text("\(value) Sessions pro Woche").ref(22, .semibold, .title3).foregroundStyle(Ref.text)
                }
                Text("Gezählt werden abgeschlossene Neuro- und Breathwork-Sessions von Montag bis Sonntag. Das Ziel wird nur auf diesem iPhone gespeichert.")
                    .ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.72)).fixedSize(horizontal: false, vertical: true)
                if WeeklySessionGoal.target(from: storedGoal) != nil {
                    Button("Ziel entfernen", role: .destructive) { storedGoal = 0; dismiss() }
                        .frame(minHeight: 44)
                }
                Spacer()
            }
            .padding(22)
            .background(Color(hex: 0x0B1A1D).ignoresSafeArea())
            .navigationTitle("Wochenziel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Speichern") { storedGoal = value; dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .onAppear { value = WeeklySessionGoal.target(from: storedGoal) ?? 5 }
    }
}

// MARK: - Chart explanation

private struct ProgressChartInfo: View {
    @Binding var metric: ProgressChartMetric
    let kind: ProgressWindowKind
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    paragraph("Messgröße", metric == .sessions
                              ? "Abgeschlossene Trainingssessions (Neuro-Training und Breathwork). Assessments und Primer zählen nicht als Training."
                              : "Aktive Trainingsminuten von Neuro-Training und Breathwork – die Zeit, in der die Übung tatsächlich lief. Vorbereitung, Anleitung und Pausen zählen nicht mit.")
                    if metric == .minutes {
                        paragraph("Warum Minuten und Sessions abweichen können", "Vorzeitig beendete Sessions zählen bei den Minuten mit ihrer tatsächlich trainierten Zeit, bei den Sessions aber nicht – dort zählen nur abgeschlossene. Kurze Übungen bringen viele Sessions, aber wenige Minuten. Übungen, die die App nicht mehr anbietet, und Aufmerksamkeitstests zählen bei beidem nicht.")
                        paragraph("Rundung", "Die Gesamtzeit wird auf ganze Minuten gerundet; jeder Balken zeigt die Minuten seines Tages, seiner Woche oder seines Monats.")
                    }
                    paragraph("Zeitachse", ProgressFormat.axisExplanation(kind))
                    paragraph("Darstellung", "Jeder Balken zeigt den tatsächlichen Wert seines Zeitabschnitts. Es wird nichts geglättet, geschätzt oder hochgerechnet; ein leerer Abschnitt bedeutet: keine Aktivität.")
                    paragraph("Was das Diagramm nicht zeigt", "Trainingsaktivität ist keine Leistungsmessung. Ob sich deine Aufmerksamkeit verändert, zeigen nur vergleichbare Tests – und auch dann nur mit Vorsicht.")
                }
                .padding(22)
            }
            .background(Color(hex: 0x0B1A1D).ignoresSafeArea())
            .navigationTitle("Deine Entwicklung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
        .preferredColorScheme(.dark)
    }

    private func paragraph(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).ref(15, .semibold, .headline).foregroundStyle(Ref.text)
            Text(text).ref(15, .regular, .body).foregroundStyle(Ref.text.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Formatting

enum ProgressFormat {
    private static func formatter(_ template: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.setLocalizedDateFormatFromTemplate(template)
        return f
    }

    static func range(_ w: ProgressWindow) -> String {
        let last = Calendar.current.date(byAdding: .day, value: -1, to: w.end) ?? w.end
        let f = formatter(w.kind == .year1 || w.kind == .months3 ? "dMMMyyyy" : "dMMM")
        return "\(f.string(from: w.start)) – \(f.string(from: last))"
    }

    static func minutes(_ m: Double) -> String {
        let rounded = Int(m.rounded())
        return rounded == 1 ? "1 Min" : "\(rounded) Min"
    }

    static func activityChange(_ c: ProgressActivityComparison, windowTitle: String) -> String {
        let d = c.sessionDifference
        let sessions = abs(d) == 1 ? "Session" : "Sessions"
        let diff = d == 0 ? "gleich viele Sessions" : "\(d > 0 ? "+" : "−")\(abs(d)) \(sessions)"
        let pct = c.sessionPercentChange.map { " (\($0 >= 0 ? "+" : "−")\(Int(abs($0).rounded()))\u{00A0}%)" } ?? ""
        return "Trainingsaktivität ggü. \(before(c.previous.window.kind)): \(diff)\(pct)"
    }

    /// "den 7 Tagen davor", "den 3 Monaten davor", "dem Jahr davor".
    static func before(_ kind: ProgressWindowKind) -> String {
        switch kind {
        case .days7: "den 7 Tagen davor"
        case .days30: "den 30 Tagen davor"
        case .months3: "den 3 Monaten davor"
        case .year1: "dem Jahr davor"
        }
    }

    static func extras(_ a: ProgressActivity) -> String {
        var parts: [String] = []
        if a.assessments > 0 { parts.append(a.assessments == 1 ? "1 Assessment" : "\(a.assessments) Assessments") }
        if a.primers > 0 { parts.append(a.primers == 1 ? "1 Primer" : "\(a.primers) Primer") }
        return "Außerdem: " + parts.joined(separator: " · ") + " – nicht als Training gezählt."
    }

    static func chartSubtitle(_ m: ProgressChartMetric, kind: ProgressWindowKind) -> String {
        let unit = switch kind.bucketUnit { case .weekOfYear: "Woche"; case .month: "Monat"; default: "Tag" }
        return m == .sessions ? "Abgeschlossene Sessions pro \(unit)" : "Aktive Trainingsminuten pro \(unit)"
    }

    /// 0, a whole-number step, … up to the first tick at or above the maximum (at most ~4 ticks).
    static func yTicks(_ maximum: Double) -> [Double] {
        let top = max(1, Int(maximum.rounded(.up)))
        let raw = Double(top) / 4
        let step = [1, 2, 5, 10, 20, 25, 50, 100, 200, 500].first { Double($0) >= raw } ?? 1000
        let last = Int((Double(top) / Double(step)).rounded(.up)) * step
        return stride(from: 0, through: last, by: step).map(Double.init)
    }

    static func axisExplanation(_ kind: ProgressWindowKind) -> String {
        switch kind {
        case .days7: "Die letzten 7 Kalendertage bis heute, ein Balken pro Tag."
        case .days30: "Die letzten 30 Kalendertage bis heute, ein Balken pro Tag."
        case .months3: "Die letzten 3 Monate bis heute, ein Balken pro Kalenderwoche (Montag bis Sonntag); die erste und letzte Woche können angeschnitten sein."
        case .year1: "Die letzten 12 Monate bis heute, ein Balken pro Kalendermonat; der erste und letzte Monat können angeschnitten sein."
        }
    }

    static func axisDates(_ starts: [Date], kind: ProgressWindowKind) -> [Date] {
        let step: Int
        switch kind {
        case .days7: step = 1
        case .days30: step = 6
        case .months3: step = 3
        case .year1: step = 2
        }
        return starts.enumerated().filter { $0.offset % step == 0 }.map(\.element)
    }

    static func axisLabel(_ d: Date, kind: ProgressWindowKind) -> String {
        switch kind {
        case .days7: formatter("EEEEEE").string(from: d)
        case .days30, .months3: formatter("dM").string(from: d)
        case .year1: formatter("MMM").string(from: d)
        }
    }

    static func bucketLabel(_ i: DateInterval, kind: ProgressWindowKind) -> String {
        switch kind.bucketUnit {
        case .weekOfYear: "Woche ab \(formatter("dMMMM").string(from: i.start))"
        case .month: formatter("MMMMyyyy").string(from: i.start)
        default: formatter("EEEEdMMMM").string(from: i.start)
        }
    }

    static func value(_ v: Double, _ unit: FocusMeasure.Unit) -> String {
        switch unit {
        case .rate: String(format: "%.1f %%", v * 100).replacingOccurrences(of: ".", with: ",")
        case .dPrime: String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",")
        case .milliseconds: "\(Int(v.rounded())) ms"
        case .coefficient: String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",")
        }
    }

    static func difference(_ d: Double, _ unit: FocusMeasure.Unit) -> String {
        let sign = d > 0 ? "+" : (d < 0 ? "−" : "±")
        switch unit {
        case .rate: return sign + String(format: "%.1f", abs(d) * 100).replacingOccurrences(of: ".", with: ",") + " Prozentpunkte"
        case .dPrime, .coefficient: return sign + String(format: "%.2f", abs(d)).replacingOccurrences(of: ".", with: ",")
        case .milliseconds: return sign + "\(Int(abs(d).rounded())) ms"
        }
    }

    static func definition(_ m: FocusMeasure) -> String {
        switch m {
        case .omissionRate: "Anteil der Zielreize, auf die nicht reagiert wurde (Testteil ohne Ablenkung)."
        case .commissionRate: "Anteil der Reize, bei denen nicht reagiert werden sollte und doch reagiert wurde."
        case .dPrime: "Wie gut Ziel- und Nicht-Zielreize unterschieden wurden (Signalentdeckung; höher = besser unterschieden)."
        case .medianReactionTime: "Mittlere Reaktionszeit (Median) der Treffer."
        case .reactionTimeVariability: "Schwankung der Reaktionszeiten (Variationskoeffizient)."
        }
    }

    static func firstAndLatest(_ s: FocusMeasureSeries) -> String {
        guard let first = s.baseline, let latest = s.latest else { return "–" }
        let f = formatter("dMMMyyyy")
        if s.points.count < 2 { return "Ausgangswert: \(value(first.value, s.measure.unit)) (\(f.string(from: first.date)))" }
        return "Erster Test: \(value(first.value, s.measure.unit)) (\(f.string(from: first.date))) · Letzter Test: \(value(latest.value, s.measure.unit)) (\(f.string(from: latest.date)))"
            + (s.difference.map { " · Veränderung seit dem ersten Test: " + difference($0, s.measure.unit) } ?? "")
    }

    /// True when every compared test is a stored session of a retired drill (the earlier attention test of the app).
    static func isEarlierTest(_ f: FocusOverview, retired: [SessionRecord]) -> Bool {
        let ids = Set(f.series.flatMap { $0.points.map(\.sessionId) })
        return !ids.isEmpty && ids.isSubset(of: Set(retired.map(\.id)))
    }

    static func focusCaption(_ f: FocusOverview, earlierTest: Bool = false) -> String {
        if earlierTest {
            return f.comparableTests == 1 ? "Aus einem früheren Test der App · 1 Test" : "Aus einem früheren Test der App · \(f.comparableTests) vergleichbare Tests"
        }
        return switch f.comparableTests {
        case 0: f.storedTests == 1 ? "Aufmerksamkeitstest · 1 Test gespeichert" : "Aufmerksamkeitstest · \(f.storedTests) Tests gespeichert"
        case 1: "Aufmerksamkeitstest · 1 Test (Ausgangswert)"
        default: "Aufmerksamkeitstest · \(f.comparableTests) vergleichbare Tests"
        }
    }

    static func exclusions(_ f: FocusOverview) -> String {
        let parts: [String] = FocusOverview.Exclusion.allCases.compactMap { e in
            guard let n = f.excluded[e], n > 0 else { return nil }
            switch e {
            case .notCompleted: return n == 1 ? "1 nicht abgeschlossen" : "\(n) nicht abgeschlossen"
            case .dataQuality: return "\(n) mit unzureichender Datenqualität"
            case .otherProtocolVersion: return "\(n) aus einer anderen Testversion"
            }
        }
        return parts.isEmpty ? "" : parts.joined(separator: ", ") + "."
    }

    /// One line under the values: what they are, how alike the tests were, and that there is no verdict.
    static func focusShortNote(_ f: FocusOverview, _ c: FocusTestConditions?) -> String {
        if f.comparableTests < 2 { return "Ausgangswerte – ein Vergleich ist ab dem zweiten Test möglich." }
        let conditions: String
        if let c, c.allSame { conditions = "Testbedingungen gleich" }
        else if let c, !c.differing.isEmpty { conditions = "Testbedingungen teils unterschiedlich" }
        else { conditions = "Testbedingungen nicht vollständig prüfbar" }
        return "Beschreibend, keine Bewertung · \(conditions)."
    }

    static func focusNote(_ f: FocusOverview) -> String {
        var note = f.comparableTests == 1
            ? "Ausgangswerte aus dem Testteil ohne Ablenkung. Ein Vergleich ist ab dem zweiten vergleichbaren Test möglich – auch dann nur beschreibend."
            : "Beschreibende Werte aus dem Testteil ohne Ablenkung – noch keine Bewertung: Für diesen Test gibt es noch keine Daten zur Wiederholungs-Zuverlässigkeit, und bei wiederholten Tests sind Übungseffekte möglich."
        if f.reactionTimesWithheld { note += " Reaktionszeiten gelten noch als vorläufig und werden deshalb nicht gezeigt." }
        return note
    }
}

// MARK: - Fokus details

/// The full explanation behind the compact Fokus card: values, definitions, test conditions, exclusions, limits.
struct ProgressFocusDetailView: View {
    let focus: FocusOverview
    let conditions: FocusTestConditions?
    var earlierTest = false

    var body: some View {
        ZStack {
            Color(hex: 0x0B1A1D).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Messung & Grenzen").ref(28, .bold, .title1, tracking: -0.4).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
                    if earlierTest {
                        card("Herkunft der Tests") {
                            Text("Diese Messungen stammen aus einem früheren Aufmerksamkeitstest der App, der derzeit nicht angeboten wird. Sie bleiben gespeichert und werden hier unverändert gezeigt; neue Tests kommen erst mit einem neuen Aufmerksamkeitstest hinzu.")
                                .ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    card("Messwerte") {
                        ForEach(focus.series) { s in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(s.measure.title).ref(15, .semibold, .headline).foregroundStyle(Ref.text)
                                Text(ProgressFormat.definition(s.measure)).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.7))
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(ProgressFormat.firstAndLatest(s)).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.88))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    card("Testbedingungen") {
                        if let conditions {
                            ForEach(FocusTestConditions.Condition.allCases, id: \.self) { c in
                                let r = conditions.results[c] ?? .unknown
                                HStack(spacing: 10) {
                                    Image(systemName: r == .same ? "checkmark.circle.fill" : (r == .different ? "xmark.circle" : "questionmark.circle"))
                                        .foregroundStyle(r == .same ? Ref.mint : Ref.text.opacity(0.55)).accessibilityHidden(true)
                                    Text(c.title).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
                                    Spacer(minLength: 4)
                                    Text(r == .same ? "gleich" : (r == .different ? "unterschiedlich" : "unbekannt"))
                                        .ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.6))
                                }
                                .accessibilityElement(children: .combine)
                            }
                            Text("Auch bei gleichen Bedingungen bleibt ein Test eine Momentaufnahme: Tagesform, Schlaf oder Übungseffekte können die Werte verändern.")
                                .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text("Ein Vergleich der Bedingungen ist ab zwei vergleichbaren Tests möglich.")
                                .ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.75))
                        }
                    }
                    if focus.storedTests > focus.comparableTests {
                        card("Nicht verglichen") {
                            Text(ProgressFormat.exclusions(focus)).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    card("Warum keine Bewertung?") {
                        Text(ProgressFormat.focusNote(focus)).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 32)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }

    private func card<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).ref(17, .semibold, .headline).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressGlass(radius: 20)
    }
}

// MARK: - Scientific insight

/// What is measured, how it is calculated, what it can say and where its limits are.
struct ProgressInsightView: View {
    let focus: FocusOverview

    var body: some View {
        ZStack {
            Color(hex: 0x0B1A1D).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Wissenschaftlicher Einblick").ref(28, .bold, .title1, tracking: -0.4).foregroundStyle(Ref.text)
                        .accessibilityAddTraits(.isHeader)
                    section("Vier getrennte Bereiche", "Trainingsaktivität, Aufmerksamkeitstests, subjektiver Zustand und dein Wochenziel werden unabhängig voneinander berechnet. Es gibt keinen Gesamtscore und keine Diagnose.")
                    section("Trainingsaktivität", "Gezählt werden abgeschlossene Neuro-Trainings und Breathwork-Sessions im gewählten Zeitraum (ganze Kalendertage bis heute, Ortszeit). Assessments und Primer werden getrennt ausgewiesen. Ein Vergleich mit dem Zeitraum davor erscheint nur, wenn du die App damals schon genutzt hast – er beschreibt Aktivität, nicht Leistung.")
                    section("Wochenziel", "Erfüllung = abgeschlossene Sessions dieser Kalenderwoche (Mo–So) ÷ dein Ziel × 100. Der Ring endet bei 100 %, zusätzliche Sessions werden extra angezeigt. „Auf Kurs“ heißt: Bis gestern ist mindestens der zeitanteilige Teil des Ziels geschafft. Am Montag gibt es noch keine Prognose.")
                    section("Aufmerksamkeitstest", "Verglichen werden nur abgeschlossene Tests derselben Testversion mit ausreichender Datenqualität, jeweils im Testteil ohne Ablenkung. Auslassungen: verpasste Zielreize. Fehlreaktionen: Reaktionen auf Reize, bei denen nicht reagiert werden soll. d′: wie gut Ziel- und Nicht-Zielreize unterschieden wurden. Fehlerquoten werden als Differenz in Prozentpunkten gezeigt, nicht in Prozent.")
                    section("Warum noch keine Bewertung?", "Für diesen Test fehlen noch Daten zur Wiederholungs-Zuverlässigkeit. Bei wiederholten Tests sind Übungseffekte möglich, und ein einzelner Test spiegelt auch die Tagesform. Reaktionszeiten gelten als vorläufig, bis die Zeitmessung auf echten Geräten geprüft ist.")
                    section("Subjektiver Zustand", "Eine standardisierte Stress-Selbsteinschätzung gibt es noch nicht. Sobald es sie gibt, wird ihre Veränderung in Skalenpunkten gezeigt – nie als Prozentwert und nie aus der Zahl der Atemübungen abgeleitet.")
                    skills
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 32)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).ref(17, .semibold, .headline).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
            Text(text).ref(15, .regular, .body).foregroundStyle(Ref.text.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressGlass(radius: 20)
    }

    private var skills: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Die sieben Fähigkeiten").ref(17, .semibold, .headline).foregroundStyle(Ref.text).accessibilityAddTraits(.isHeader)
            Text("Welche Fähigkeiten aktuell mit vergleichbaren Tests beschrieben werden – ohne Punktwert je Fähigkeit.")
                .ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.75)).fixedSize(horizontal: false, vertical: true)
            ForEach(ProgressAnalytics.skillCoverage(focus)) { c in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: c.isMeasured ? "checkmark.circle.fill" : "circle").foregroundStyle(c.isMeasured ? Ref.mint : Ref.text.opacity(0.35))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.skill.radarLabel.replacingOccurrences(of: "-\n", with: "").replacingOccurrences(of: "\n", with: " "))
                            .ref(15, .regular, .body).foregroundStyle(Ref.text)
                        Text(c.isMeasured ? c.measures.map(\.title).joined(separator: ", ") : "Noch keine Messung")
                            .ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.6))
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .progressGlass(radius: 20)
    }
}
#endif

#if DEBUG && canImport(UIKit)
/// Synthetic Fokus-card states for QC screenshots only (never in release builds).
enum ProgressQCSample {
    static func conditions(_ name: String) -> FocusTestConditions? {
        guard name == "comparable" else { return nil }
        var results: [FocusTestConditions.Condition: FocusTestConditions.Result] = [:]
        for c in FocusTestConditions.Condition.allCases { results[c] = .same }
        return FocusTestConditions(tests: 2, results: results)
    }


    static func focus(_ name: String?, now: Date) -> FocusOverview? {
        func series(_ m: FocusMeasure, _ values: [Double]) -> FocusMeasureSeries {
            FocusMeasureSeries(measure: m, points: values.enumerated().map { i, v in
                .init(sessionId: UUID(), date: now.addingTimeInterval(Double(i - values.count) * 86_400 * 7), value: v)
            })
        }
        switch name {
        case "none":
            return FocusOverview(protocolId: nil, protocolVersion: nil, comparableTests: 0, excluded: [:], series: [],
                                 reactionTimesWithheld: false, interpretation: .noData)
        case "stored":
            return FocusOverview(protocolId: nil, protocolVersion: nil, comparableTests: 0, excluded: [.dataQuality: 1, .notCompleted: 1],
                                 series: [], reactionTimesWithheld: false, interpretation: .noData)
        case "baseline":
            return FocusOverview(protocolId: "f-cpt", protocolVersion: 1, comparableTests: 1, excluded: [:],
                                 series: [series(.omissionRate, [0.04]), series(.commissionRate, [0.22]), series(.dPrime, [2.1])],
                                 reactionTimesWithheld: true, interpretation: .descriptiveOnly)
        case "comparable":
            return FocusOverview(protocolId: "f-cpt", protocolVersion: 1, comparableTests: 2, excluded: [.otherProtocolVersion: 1],
                                 series: [series(.omissionRate, [0.04, 0.03]), series(.commissionRate, [0.22, 0.18]), series(.dPrime, [2.1, 2.3])],
                                 reactionTimesWithheld: true, interpretation: .descriptiveOnly)
        default: return nil
        }
    }
}
#endif
