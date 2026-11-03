#if canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Home Final (approved 02.11.2026, reference DesignReferences/FOCUS_HOME_FINAL_V2.png): the Home page rebuilt from
// the binding reference on the approved photograph. Every value is the reference's, measured at 402 pt; type scaled
// minimally for reading (≥ 10 pt). `HomeFinalPage` is the page with real data (HomeView); `HomeReferencePreview` (DEBUG,
// `FOCUS_QC_PATH=glass:final`) shows the same page with labelled sample data. `HomeTabBar` is the floating tab bar of
// RootView. Deviations: docs/design/HOME_ROUTINEN_FINAL_SPEC.md §9–14.

/// Reference type, scaled with Dynamic Type relative to a system text style.
struct RefFont: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    let style: UIFont.TextStyle
    var tracking: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .font(.system(size: RefFont.scaled(size, style, dynamicTypeSize), weight: weight))
            .tracking(tracking)
    }

    static func scaled(_ size: CGFloat, _ style: UIFont.TextStyle, _ dts: DynamicTypeSize) -> CGFloat {
        let category: UIContentSizeCategory = switch dts {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
        return UIFontMetrics(forTextStyle: style).scaledValue(for: size, compatibleWith: UITraitCollection(preferredContentSizeCategory: category))
    }
}

extension RefFont {
    /// Rendered width of the widest word (or whole string with `words: false`) at the reference style and current size.
    static func width(_ text: String, _ size: CGFloat, _ weight: UIFont.Weight, _ style: UIFont.TextStyle, _ dts: DynamicTypeSize,
                      words: Bool = true) -> CGFloat {
        let font = UIFont.systemFont(ofSize: scaled(size, style, dts), weight: weight)
        let parts = words ? text.split(whereSeparator: { $0.isWhitespace }).map(String.init) : [text]
        return parts.map { ceil(($0 as NSString).size(withAttributes: [.font: font]).width) }.max() ?? 0
    }
}

extension View {
    func ref(_ size: CGFloat, _ weight: Font.Weight = .regular, _ style: UIFont.TextStyle = .body, tracking: CGFloat = 0) -> some View {
        modifier(RefFont(size: size, weight: weight, style: style, tracking: tracking))
    }
}

/// Measured reference geometry (pt at 402 pt width) and the scaled type.
enum Ref {
    static let margin: CGFloat = 17
    static let cardGap: CGFloat = 8
    static let heroRadius: CGFloat = 18
    static let cardRadius: CGFloat = 15
    static let mint = Color(hex: 0x7FE0B4)
    static let mintDeep = Color(hex: 0x3FBF8C)
    static let blue = Color(hex: 0x6FB6E8)
    static let gold = Color(hex: 0xE2BF78)
    static let text = Color.white
    static let secondary = Color.white.opacity(0.72)
}

/// What the Home page shows: real data in production (HomeView), labelled sample data in the DEBUG preview.
struct HomeFinalData {
    struct Focus {
        let title: String
        let spokenName: String
        let durationSeconds: Int
    }

    /// This week's activity from completed sessions only (`CompletedWeek`).
    struct Week {
        /// Minutes per weekday, Monday … Sunday.
        var minutes: [Double]
        var neuroSeconds: Double
        var breathworkSeconds: Double
        var sessions: Int
        var trainingDays: Int

        init(minutes: [Double], neuroSeconds: Double, breathworkSeconds: Double, sessions: Int, trainingDays: Int) {
            self.minutes = minutes; self.neuroSeconds = neuroSeconds; self.breathworkSeconds = breathworkSeconds
            self.sessions = sessions; self.trainingDays = trainingDays
        }

        init(_ week: CompletedWeek) {
            self.init(minutes: week.daySeconds.map { $0 / 60 }, neuroSeconds: week.neuroSeconds, breathworkSeconds: week.breathworkSeconds,
                      sessions: week.sessions, trainingDays: week.trainingDays)
        }
    }

    enum Routine {
        /// No routine feature yet: a quiet note, nothing tappable.
        case empty
        /// DEBUG preview only (sample data).
        case steps(name: String, done: Int, total: Int)
    }

    var greeting: [String]
    var focus: Focus?
    var routine: Routine
    var week: Week
}

struct HomeFinalActions {
    var profile: () -> Void = {}
    var startFocus: () -> Void = {}
    var neuro: () -> Void = {}
    var breathwork: () -> Void = {}
    /// Opens the Routinen page (routine card).
    var routines: () -> Void = {}
}

/// The Home page: photograph, header, Today's Focus, the three areas, routine, "Deine Woche". The tab bar is not part of
/// it (RootView's `HomeTabBar`); `notices` (unfinished sessions, load errors) sit below the greeting.
struct HomeFinalPage<Notices: View>: View {
    let data: HomeFinalData
    let actions: HomeFinalActions
    /// Space below the content (the floating tab bar is an inset in production; the preview draws it over the page).
    var bottomInset: CGFloat = 24
    var footnote: String? = nil
    @ViewBuilder var notices: Notices
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The approved Home photograph (`home-background.jpg`), graded once; DEBUG: `FOCUS_QC_HOME_IMAGE` overrides it.
    /// Zoom 1.12: the landscape moves down ≈ 25 pt, as much as the device's status bar is taller than the reference's.
    @MainActor static var backdrop: LiquidGlassBackdrop? {
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["FOCUS_QC_HOME_IMAGE"] { return LiquidGlassBackdrop.load(path: path, zoom: 1.12) }
        #endif
        return Bundle.module.path(forResource: "home-background", ofType: "jpg").flatMap { LiquidGlassBackdrop.load(path: $0, zoom: 1.12) }
    }

    var body: some View {
        GeometryReader { page in
            let width = page.size.width
            let backdrop = Self.backdrop
            ZStack(alignment: .bottom) {
                if let backdrop { LiquidGlassPageBackground(backdrop: backdrop, width: width) } else { FocusColor.homePageTop.ignoresSafeArea() }
                ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                        notices
                        if let focus = data.focus {
                            // Lower on the page so more of the mountain landscape shows above (03.11.2026). The date line
                            // (and the saying, once there are sayings) fill part of that space – the card keeps its place.
                            RefHeroCard(focus: focus, start: actions.startFocus)
                                .padding(.top, Self.saying(for: Date()) == nil ? 72 : 30)
                        }
                        RefAreaRow(neuro: actions.neuro, breathwork: actions.breathwork).padding(.top, 10)
                        Button(action: actions.routines) { RefRoutineCard(routine: data.routine) }
                            .buttonStyle(PressableCardStyle())
                            .accessibilityHint("Öffnet die Routinen-Seite")
                            .padding(.top, 14)
                        RefWeekSection(week: data.week).padding(.top, 24).id("week")
                        if let footnote {
                            Text(footnote).ref(10, .regular, .caption2).foregroundStyle(Color.white.opacity(0.35))
                                .frame(maxWidth: .infinity).padding(.top, 14)
                        }
                    }
                    .padding(.horizontal, Ref.margin)
                    .padding(.top, max(page.safeAreaInsets.top - 14, 8))
                    .padding(.bottom, bottomInset)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
                #if DEBUG
                // QC: `FOCUS_QC_GLASS_SCROLL=week` opens scrolled to the week card (screenshots at large text sizes).
                .onAppear { if ProcessInfo.processInfo.environment["FOCUS_QC_GLASS_SCROLL"] == "week" { proxy.scrollTo("week", anchor: .top) } }
                #endif
                }
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, backdrop)
            .environment(\.liquidGlassPageWidth, width)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center) {
                HStack(spacing: 13) {
                    Text("FOCUS").ref(12.5, .regular, .footnote, tracking: 7.5).foregroundStyle(Ref.text)
                    Capsule().fill(LinearGradient(colors: [Ref.mint, Ref.mint.opacity(0)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 74, height: 2)
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Focus")
                Spacer()
                Button(action: actions.profile) {
                    Image(systemName: "person").font(.system(size: 15, weight: .light)).foregroundStyle(Ref.text)
                        .frame(width: 36, height: 36)
                        .liquidGlass(.control, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Profil")
            }
            .padding(.leading, 9)
            VStack(alignment: .leading, spacing: -0.27 * RefFont.scaled(26, .largeTitle, dynamicTypeSize)) {
                ForEach(Array(data.greeting.enumerated()), id: \.offset) { _, line in
                    Text(line).ref(26, .regular, .largeTitle, tracking: -0.3).fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(Ref.text)
            .padding(.leading, 9)
            .accessibilityElement(children: .ignore).accessibilityLabel(data.greeting.joined(separator: " ")).accessibilityAddTraits(.isHeader)
            dayLine.padding(.leading, 9).padding(.top, 4)
        }
    }

    /// Today's date under the greeting and, once Maurice's collection is filled, the saying of the day (`HomeSayings`).
    private var dayLine: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: 8) {
                Text(HomeDateLine.text(for: context.date)).ref(13.5, .regular, .subheadline, tracking: 0.2)
                    .foregroundStyle(Ref.text.opacity(0.78))
                if let saying = Self.saying(for: context.date) {
                    Text(saying).ref(15, .regular, .callout).foregroundStyle(Ref.text.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 300, alignment: .leading)
                }
            }
        }
    }

    private static func saying(for date: Date) -> String? {
        #if DEBUG
        // QC only: `FOCUS_QC_SAYING` shows a placeholder line to judge the layout before the collection exists.
        if let sample = ProcessInfo.processInfo.environment["FOCUS_QC_SAYING"], !sample.isEmpty { return sample }
        #endif
        return HomeSayings.saying(for: date)
    }
}

#if DEBUG
/// DEBUG preview of the approved Home with labelled sample data (Today's Focus: a real drill and its real duration).
struct HomeReferencePreview: View {
    var body: some View {
        let drill = PreciseSaccades.drill
        let data = HomeFinalData(
            greeting: HomeGreeting.lines(.morning, name: ProcessInfo.processInfo.environment["FOCUS_QC_NAME"] ?? "Maurice"),
            focus: .init(title: drill.homeTitle, spokenName: drill.name, durationSeconds: drill.nominalDurationSeconds),
            routine: .steps(name: "Morning Routine", done: 2, total: 4),
            week: .init(minutes: [6, 0, 9, 5, 0, 10, 0], neuroSeconds: 18 * 60, breathworkSeconds: 12 * 60, sessions: 6, trainingDays: 4))
        ZStack(alignment: .bottom) {
            HomeFinalPage(data: data, actions: HomeFinalActions(), bottomInset: 110, footnote: "Vorschau · Beispieldaten") { EmptyView() }
            GeometryReader { g in
                HomeTabBar(selection: .constant(.home))
                    .padding(.horizontal, 6)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, max(g.safeAreaInsets.bottom - 26, 6))
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
    }
}
#endif

// MARK: Today's Focus

private struct RefHeroCard: View {
    let focus: HomeFinalData.Focus
    let start: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            // Brain A2 is wider than tall (≈ 1.19 : 1): the slot follows its proportions at the card's content height.
            RefBrain()
                .frame(width: 96, height: 80)
                .accessibilityHidden(true)
            if !stacked {
                Rectangle().fill(Color.white.opacity(0.13)).frame(width: 0.5, height: 66).padding(.leading, 12).padding(.trailing, 16)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("DEIN TAGESFOKUS").ref(10, .regular, .caption2, tracking: 2.6).foregroundStyle(Ref.mint.opacity(0.85))
                Text(focus.title).ref(18, .semibold, .title3, tracking: -0.3).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Image(systemName: "clock").font(.system(size: 13, weight: .light))
                    Text(FocusDurationLabel.short(seconds: focus.durationSeconds))
                    Text("·")
                    Text("Neuro Training")
                }
                .ref(13, .regular, .subheadline).foregroundStyle(Ref.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Dein Tagesfokus: \(focus.spokenName), \(FocusDurationLabel.spoken(seconds: focus.durationSeconds)), Neuro Training")
            Spacer(minLength: 8)
            RefPlayButton(diameter: 38, label: "\(focus.spokenName) starten", action: start)
        }
        .padding(.leading, 8).padding(.trailing, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.hero, cornerRadius: Ref.heroRadius)
    }
}

/// The brain of Today's Focus: Brain A2 (approved 02.11.2026, `focus-brain-a2.png` = DesignReferences/FOCUS_BRAIN_A2.png,
/// transparent – complete side view, network structure, gold cluster at the back; DEBUG: `FOCUS_QC_BRAIN_IMAGE`
/// overrides it); the approved A1 rendering as fallback. Either way the transparent margins are cropped away (alpha bounding box) and the brain is fitted
/// completely into its slot, centred – no overflow towards the divider. Only A1 needs the short fade on its right edge
/// (that file ends abruptly; it was made for the V6 hero, where the card edge cut it). The files themselves are unchanged.
private struct RefBrain: View {
    @MainActor static let a2: UIImage? = {
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["FOCUS_QC_BRAIN_IMAGE"], let image = UIImage(contentsOfFile: path) {
            return cropToContent(image)
        }
        #endif
        return UIImage(named: "focus-brain-a2", in: .module, with: nil).flatMap { cropToContent($0) }
    }()
    @MainActor static let a1: UIImage? = NeuroAsset.homeHero.flatMap { cropToContent($0) }

    /// The image cropped to its pixels with alpha > 8 (any 32-bit layout; drawn once into RGBA).
    nonisolated static func cropToContent(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return image }
        let w = cg.width, h = cg.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = 0, maxY = 0
        for y in 0..<h {
            for x in 0..<w where pixels[(y * w + x) * 4 + 3] > 8 {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        // The bitmap context's rows run bottom-up relative to the CGImage: flip the y range back.
        guard maxX > minX, maxY > minY,
              let crop = cg.cropping(to: CGRect(x: minX, y: h - 1 - maxY, width: maxX - minX + 1, height: maxY - minY + 1)) else { return image }
        return UIImage(cgImage: crop, scale: image.scale, orientation: .up)
    }

    var body: some View {
        if let image = Self.a2 {
            Image(uiImage: image).resizable().interpolation(.high).antialiased(true).scaledToFit()
        } else if let image = Self.a1 {
            Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.86),
                                             .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
        } else {
            Color.clear
        }
    }
}

struct RefPlayButton: View {
    let diameter: CGFloat
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "play.fill").font(.system(size: diameter * 0.36, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
                .offset(x: diameter * 0.04)
                .frame(width: diameter, height: diameter)
                .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
                .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHint("Öffnet die Übung mit Anleitung oder Startbildschirm")
    }
}

// MARK: Three areas

/// The three area widgets, rebuilt on the reference's grid (measured, pt from the card top at 402 pt): icon 8–30, title
/// from 37 (two-line title from 32, tight leading), caption below, the bar bottom-aligned at 80–84, card 93. Text, icon and
/// bar share one left inset (15); the chevron sits beside the title, 9 pt from the edge. Type is the reference's scaled
/// minimally for reading (title 10.8 → 11, caption 8.9 → 10); the cards grow only by what that needs. Glass: `.tile`.
/// Protocols is not available: the chevron is dimmed, a quiet "Vorschau" sits in the icon row, no button trait. The bars
/// are decorative – the same segment on every card (no goals exist, so no progress); hidden from VoiceOver.
private struct RefAreaRow: View {
    let neuro: () -> Void
    let breathwork: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var rowWidth: CGFloat = 0

    struct Area {
        let icon: RefLineIcon.Kind
        let title: [String]
        let detail: [String]
        let accent: Color
        let available: Bool
    }

    static let areas = [
        Area(icon: .brain, title: ["Neuro Training"], detail: ["Fokus\u{00A0}·", "Konzentration"], accent: Ref.mint, available: true),
        Area(icon: .lungs, title: ["Breathwork"], detail: ["Nervensystem", "Stress Control"], accent: Ref.blue, available: true),
        Area(icon: .layers, title: ["Performance", "Protocols"], detail: ["Schlaf\u{00A0}· Energie", "Ernährung\u{00A0}· mehr"],
             accent: Ref.gold, available: false),
    ]
    static let leading: CGFloat = 16, trailing: CGFloat = 12
    static let titleSize: CGFloat = 14, detailSize: CGFloat = 12

    /// Neuro Training and Breathwork as two large tiles side by side, Performance Protocols (preview) as a wide, flatter
    /// tile below (03.11.2026: the three small tiles were too small).
    private var inner: CGFloat { (rowWidth - Ref.cardGap) / 2 - Self.leading - Self.trailing }

    /// Side by side only while every line fits its tile; otherwise (large text) the tiles stack – nothing is split.
    private var fitsSideBySide: Bool {
        guard rowWidth > 0 else { return dynamicTypeSize < .xxLarge }
        var widest: CGFloat = 0
        for area in Self.areas where area.available {
            for line in area.title { widest = max(widest, titleWidth(line)) }
            for line in area.detail { widest = max(widest, RefFont.width(line, Self.detailSize, .regular, .caption2, dynamicTypeSize, words: false)) }
        }
        return widest <= inner
    }

    /// A title line with the chevron beside it (≈ 8 pt + 4 pt gap + rounding), minus the tight tracking.
    private func titleWidth(_ line: String) -> CGFloat {
        let text = RefFont.width(line, Self.titleSize, .semibold, .caption1, dynamicTypeSize, words: false)
        return text - 0.2 * CGFloat(line.count) + 14
    }

    var body: some View {
        let stacked = !fitsSideBySide
        let available = Self.areas.filter(\.available), preview = Self.areas.filter { !$0.available }
        VStack(spacing: Ref.cardGap) {
            (stacked ? AnyLayout(VStackLayout(spacing: Ref.cardGap)) : AnyLayout(HStackLayout(alignment: .top, spacing: Ref.cardGap))) {
                ForEach(available, id: \.title) { area in
                    Button { area.icon == .brain ? neuro() : breathwork() } label: { card(area) }
                        .buttonStyle(PressableCardStyle())
                }
            }
            .fixedSize(horizontal: false, vertical: !stacked)             // equal heights in the row
            ForEach(preview, id: \.title) { area in wideCard(area) }      // Protocols: not available, not a button
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { rowWidth = $0 }
    }

    private func card(_ area: Area) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            RefLineIcon(kind: area.icon).frame(width: 34, height: 29)
            HStack(alignment: .center, spacing: 4) {
                lines(area.title, size: Self.titleSize, weight: .semibold, style: .caption1, color: Ref.text, tracking: -0.2)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 12.5, weight: .light))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .accessibilityHidden(true)
            }
            .padding(.top, 12)
            lines(area.detail, size: Self.detailSize, weight: .regular, style: .caption2, color: Color.white.opacity(0.68), tracking: 0)
                .padding(.top, 4)
            Spacer(minLength: 12)
            AccentTrack(color: area.accent).padding(.trailing, 10)
        }
        .padding(.leading, Self.leading).padding(.trailing, Self.trailing).padding(.top, 14).padding(.bottom, 13)
        .frame(maxWidth: .infinity, minHeight: 138, maxHeight: .infinity, alignment: .topLeading)
        .liquidGlass(.tile, cornerRadius: 15, accent: area.accent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(area.title.joined(separator: " ")), \(area.detail.joined(separator: " "))")
        .accessibilityHint("Öffnet den Bereich")
    }

    /// The wide preview tile: icon, title and details in one row, "Vorschau" on the right, the bar below.
    private func wideCard(_ area: Area) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                RefLineIcon(kind: area.icon).frame(width: 34, height: 29)
                VStack(alignment: .leading, spacing: 3) {
                    Text(area.title.joined(separator: " ")).ref(Self.titleSize, .semibold, .caption1, tracking: -0.2).foregroundStyle(Ref.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(area.detail.joined(separator: "\u{00A0}· ")).ref(Self.detailSize, .regular, .caption2).foregroundStyle(Color.white.opacity(0.68))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                Text("Vorschau").ref(10.5, .medium, .caption2).foregroundStyle(area.accent.opacity(0.75))
            }
            AccentTrack(color: area.accent).frame(maxWidth: 150, alignment: .leading)
        }
        .padding(.leading, Self.leading).padding(.trailing, 14).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .liquidGlass(.tile, cornerRadius: 15, accent: area.accent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(area.title.joined(separator: " ")), Vorschau, noch nicht verfügbar. \(area.detail.joined(separator: " "))")
    }

    /// Lines with the reference's tight leading (≈ 1.0 × the font size instead of the system's ≈ 1.2 ×).
    private func lines(_ texts: [String], size: CGFloat, weight: Font.Weight, style: UIFont.TextStyle, color: Color, tracking: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: -0.2 * RefFont.scaled(size, style, dynamicTypeSize)) {
            ForEach(texts, id: \.self) { line in
                Text(line).ref(size, weight, style, tracking: tracking).foregroundStyle(color)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The reference's bar: a long, slightly lighter track and a glowing coloured segment with round ends, at the same
/// height on every card. Decorative only (no goals exist) – the same segment everywhere; hidden from VoiceOver.
struct AccentTrack: View {
    let color: Color
    static let share: CGFloat = 0.4

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.13))
                Capsule().fill(LinearGradient(colors: [color, color.opacity(0.85)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: g.size.width * Self.share)
                    .shadow(color: color.opacity(0.55), radius: 2.5)
            }
        }
        .frame(height: 3.5)
        .accessibilityHidden(true)
    }
}

/// Fine line icons drawn after the reference (24 × 24 design grid, one stroke weight for all three): the brain from the
/// front with two symmetric hemispheres, lungs with trachea and bronchi, three stacked layers.
struct RefLineIcon: View {
    enum Kind { case brain, lungs, layers, apple }
    let kind: Kind
    var lineWidth: CGFloat = 1.15

    var body: some View {
        IconShape(kind: kind)
            .stroke(Color.white.opacity(0.92), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            .accessibilityHidden(true)
    }

    private struct IconShape: Shape {
        let kind: Kind

        func path(in rect: CGRect) -> Path {
            let s = min(rect.width, rect.height) / 24
            let ox = rect.minX + (rect.width - 24 * s) / 2, oy = rect.minY + (rect.height - 24 * s) / 2
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
            var path = Path()
            switch kind {
            case .brain:
                for side in [-1.0, 1.0] as [CGFloat] {
                    func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { p(12 + side * x, y) }
                    // Hemisphere outline: scalloped lobes from the top centre round to the bottom centre.
                    path.move(to: q(0.6, 3.6))
                    path.addQuadCurve(to: q(4.4, 3.0), control: q(2.2, 1.9))
                    path.addQuadCurve(to: q(7.9, 5.6), control: q(7.2, 2.6))
                    path.addQuadCurve(to: q(9.6, 10.0), control: q(10.6, 7.2))
                    path.addQuadCurve(to: q(9.0, 14.9), control: q(11.0, 12.8))
                    path.addQuadCurve(to: q(5.6, 18.8), control: q(9.4, 18.2))
                    path.addQuadCurve(to: q(0.6, 18.4), control: q(2.8, 20.6))
                    // Gyri: short inner curves.
                    path.move(to: q(3.4, 6.2)); path.addQuadCurve(to: q(6.2, 7.6), control: q(4.4, 8.0))
                    path.move(to: q(2.4, 10.6)); path.addQuadCurve(to: q(7.0, 11.0), control: q(4.6, 9.4))
                    path.move(to: q(3.0, 14.6)); path.addQuadCurve(to: q(6.6, 15.6), control: q(4.0, 16.4))
                }
                // Longitudinal fissure.
                path.move(to: p(12, 4.2)); path.addLine(to: p(12, 18.0))
            case .lungs:
                // Trachea and the two main bronchi.
                path.move(to: p(12, 2.5)); path.addLine(to: p(12, 9.5))
                path.move(to: p(12, 9.5)); path.addQuadCurve(to: p(9.0, 12.5), control: p(10.0, 10.0))
                path.move(to: p(12, 9.5)); path.addQuadCurve(to: p(15.0, 12.5), control: p(14.0, 10.0))
                for side in [-1.0, 1.0] as [CGFloat] {
                    func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { p(12 + side * x, y) }
                    path.move(to: q(2.0, 7.5))
                    path.addQuadCurve(to: q(5.4, 4.8), control: q(3.0, 4.4))
                    path.addQuadCurve(to: q(9.6, 16.0), control: q(9.4, 9.0))
                    path.addQuadCurve(to: q(5.8, 20.2), control: q(10.2, 20.0))
                    path.addQuadCurve(to: q(1.8, 17.6), control: q(2.6, 20.6))
                    path.addQuadCurve(to: q(2.0, 7.5), control: q(1.4, 12.0))
                }
            case .apple:
                // Ernährung (Routinen): an apple – round body with the top notch, stem and one leaf.
                path.move(to: p(12, 7.6))
                path.addCurve(to: p(4.4, 12.4), control1: p(9.0, 5.6), control2: p(4.4, 7.4))
                path.addCurve(to: p(9.2, 21.2), control1: p(4.4, 16.8), control2: p(6.6, 21.2))
                path.addQuadCurve(to: p(14.8, 21.2), control: p(12, 20.0))
                path.addCurve(to: p(19.6, 12.4), control1: p(17.4, 21.2), control2: p(19.6, 16.8))
                path.addCurve(to: p(12, 7.6), control1: p(19.6, 7.4), control2: p(15.0, 5.6))
                path.move(to: p(12, 7.6)); path.addQuadCurve(to: p(12.8, 3.0), control: p(11.8, 4.6))
                path.move(to: p(13.2, 5.4)); path.addQuadCurve(to: p(17.6, 3.6), control: p(15.0, 3.0))
                path.addQuadCurve(to: p(13.2, 5.4), control: p(16.6, 6.2))
            case .layers:
                path.move(to: p(12, 3.2)); path.addLine(to: p(21, 7.8)); path.addLine(to: p(12, 12.4)); path.addLine(to: p(3, 7.8))
                path.closeSubpath()
                path.move(to: p(3, 11.9)); path.addLine(to: p(12, 16.5)); path.addLine(to: p(21, 11.9))
                path.move(to: p(3, 16.0)); path.addLine(to: p(12, 20.6)); path.addLine(to: p(21, 16.0))
            }
            return path
        }
    }
}

// MARK: Routine

private struct RefRoutineCard: View {
    let routine: HomeFinalData.Routine

    var body: some View {
        switch routine {
        case .empty: empty
        case .steps(let name, let done, let total): steps(name: name, done: done, total: total)
        }
    }

    /// No routine feature yet: the same calm card, a short note, nothing tappable (no button into nothing).
    private var empty: some View {
        HStack(spacing: 12) {
            Image(systemName: "sunrise").font(.system(size: 13, weight: .light)).foregroundStyle(Ref.mint.opacity(0.8))
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(Ref.mint.opacity(0.45), lineWidth: 1.25))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Deine Routine").ref(14.5, .medium, .callout).foregroundStyle(Ref.text)
                Text("Eigene Routinen folgen in einer späteren Version.").ref(12, .regular, .footnote).foregroundStyle(Ref.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .frame(minHeight: 46)
        .liquidGlass(.card, cornerRadius: Ref.heroRadius)
        .accessibilityElement(children: .combine)
    }

    private func steps(name: String, done: Int, total: Int) -> some View {
        let check = Image(systemName: "checkmark").font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.mint)
            .frame(width: 28, height: 28)
            .overlay(Circle().strokeBorder(Ref.mint.opacity(0.9), lineWidth: 1.25))
        let titles = VStack(alignment: .leading, spacing: 1) {
            Text("Deine Routine").ref(14.5, .medium, .callout).foregroundStyle(Ref.text)
            Text(name).ref(12, .regular, .footnote).foregroundStyle(Ref.secondary)
        }
        func progress(_ connector: CGFloat) -> some View {
            VStack(alignment: .trailing, spacing: 5) {
                Text("\(done) von \(total) erledigt").ref(11, .regular, .caption1).foregroundStyle(Ref.secondary).lineLimit(1).fixedSize()
                RefSteps(done: done, total: total, connector: connector)
            }
        }
        // One line like the reference; narrower phones shorten the connectors first, only then the steps move below.
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { check; titles.fixedSize(); Spacer(minLength: 6); progress(30); chevron }
            HStack(spacing: 10) { check; titles.fixedSize(); Spacer(minLength: 4); progress(16); chevron }
            VStack(alignment: .leading, spacing: 8) { HStack(spacing: 12) { check; titles; Spacer(minLength: 0); chevron }; progress(30) }
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .liquidGlass(.card, cornerRadius: Ref.heroRadius)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Deine Routine, \(name), \(done) von \(total) Schritten erledigt")
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.secondary)
    }
}

/// Connected step circles; at most four visible (the card never grows).
private struct RefSteps: View {
    let done: Int
    let total: Int
    var connector: CGFloat = 30

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<min(total, 4), id: \.self) { i in
                if i > 0 {
                    Rectangle().fill(i < done ? Ref.mint.opacity(0.8) : Color.white.opacity(0.18)).frame(width: connector, height: 1.25)
                }
                ZStack {
                    if i < done {
                        Circle().fill(Ref.mint)
                        Image(systemName: "checkmark").font(.system(size: 7.5, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
                    } else {
                        Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 1.1)
                    }
                }
                .frame(width: 14, height: 14)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Week

/// "Deine Woche" (design direction approved 02.11.2026): section title with the period on the right; one glass card with
/// the week wheel on the left, a divider, four activity values on the right. Activity only – no performance, health or
/// ability values. Definitions for the production data (current calendar week, completed sessions only):
/// - wheel: completed training minutes per weekday (Neuro + Breathwork), relative to the week's longest day;
/// - Neuro / Breathwork: completed minutes of the area; bar = share of the week's completed minutes (reference: total);
/// - Sessions: number of completed sessions; no bar (no defined reference value);
/// - Trainingstage: days with at least one completed session; bar = of 7 days.
private struct RefWeekSection: View {
    let week: HomeFinalData.Week
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var cardWidth: CGFloat = 0
    static let labels = ["Neuro", "Breathwork", "Sessions", "Trainingstage"]
    static let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "chart.bar").font(.system(size: 15, weight: .regular)).foregroundStyle(Ref.mint)
                Text("Deine Woche").ref(16.5, .medium, .headline).foregroundStyle(Ref.text)
                Spacer()
                Text("Diese Woche").ref(13, .regular, .subheadline).foregroundStyle(Ref.secondary)
            }
            .padding(.horizontal, 6)
            .accessibilityAddTraits(.isHeader)
            let labelWidth = Self.labels.map { RefFont.width($0, 11.5, .regular, .footnote, dynamicTypeSize, words: false) }.max() ?? 66
            let valueWidth = RefFont.width("12 min", 11.5, .regular, .footnote, dynamicTypeSize, words: false)
            // Side by side while label, a usable bar (≥ 28 pt) and value fit the half card; otherwise the wheel moves
            // above the values – no label is ever truncated.
            let sideBySide = cardWidth == 0 || labelWidth + valueWidth + 28 + 16 + 24 <= cardWidth / 2
            (sideBySide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 4))) {
                RefWeekWeb(days: Self.days, minutes: week.minutes).frame(maxWidth: .infinity).frame(height: 146)
                if sideBySide { Rectangle().fill(Color.white.opacity(0.12)).frame(width: 0.75).padding(.vertical, 10) }
                VStack(alignment: .leading, spacing: 15) {
                    let total = week.neuroSeconds + week.breathworkSeconds
                    let neuro = CompletedWeek.minutes(week.neuroSeconds), breath = CompletedWeek.minutes(week.breathworkSeconds)
                    row("Neuro", "\(neuro) min", total > 0 ? week.neuroSeconds / total : 0,
                        spoken: "Neuro: \(neuro) Minuten abgeschlossen, Anteil an der Trainingszeit dieser Woche")
                    row("Breathwork", "\(breath) min", total > 0 ? week.breathworkSeconds / total : 0,
                        spoken: "Breathwork: \(breath) Minuten abgeschlossen, Anteil an der Trainingszeit dieser Woche")
                    row("Sessions", "\(week.sessions)", nil, spoken: "\(week.sessions) abgeschlossene Sessions")
                    row("Trainingstage", "\(week.trainingDays)/7", Double(week.trainingDays) / 7,
                        spoken: "\(week.trainingDays) von 7 Tagen mit abgeschlossenem Training")
                }
                .padding(.leading, 12).padding(.trailing, 12)
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 10)
            .liquidGlass(.hero, cornerRadius: Ref.heroRadius)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { cardWidth = $0 }
        }
    }

    /// Label, a bar only where a defined reference exists (`fraction`), the value.
    private func row(_ label: String, _ value: String, _ fraction: Double?, spoken: String) -> some View {
        // Accessibility sizes: the label above, bar and value below – the bar keeps a readable length.
        let ax = dynamicTypeSize.isAccessibilitySize
        return (ax ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))) {
            if ax {
                Text(label).ref(11.5, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.85))
                HStack(spacing: 8) { bar(fraction); valueText(value) }
            } else {
                labelText(label); bar(fraction); valueText(value)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private func labelText(_ label: String) -> some View {
        Text(label).ref(11.5, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.85))
            .frame(width: max(66, Self.labels.map { RefFont.width($0, 11.5, .regular, .footnote, dynamicTypeSize, words: false) }.max() ?? 66),
                   alignment: .leading)
            .lineLimit(1)
    }

    private func valueText(_ value: String) -> some View {
        Text(value).ref(11.5, .regular, .footnote).monospacedDigit().foregroundStyle(Ref.text)
            .lineLimit(1).fixedSize().frame(minWidth: 30, alignment: .trailing)
    }

    @ViewBuilder private func bar(_ fraction: Double?) -> some View {
        if let fraction {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule().fill(LinearGradient(colors: [Ref.mint, Ref.mintDeep], startPoint: .leading, endPoint: .trailing))
                        .frame(width: g.size.width * min(max(fraction, 0), 1))
                }
            }
            .frame(height: 5)
        } else {
            Spacer(minLength: 0)
        }
    }
}

/// The web of the reference, filled and lit the same way – but its axes are the weekdays and its values training
/// minutes (relative to the longest day). An inner ring marks zero, so empty days do not collapse the shape.
private struct RefWeekWeb: View {
    let days: [String]
    let minutes: [Double]

    var body: some View {
        GeometryReader { g in
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2 + 2)
            let r = min(g.size.width, g.size.height) / 2 - 13
            let maxDay = max(minutes.max() ?? 1, 1)
            let floor = 0.22
            ZStack {
                Canvas { context, _ in
                    for ring in [0.33, 0.66, 1.0] { context.stroke(polygon(c, r) { _ in ring }, with: .color(.white.opacity(0.09)), lineWidth: 0.5) }
                    var spokes = Path()
                    for i in 0..<7 { spokes.move(to: c); spokes.addLine(to: point(i, 1, c, r)) }
                    context.stroke(spokes, with: .color(.white.opacity(0.06)), lineWidth: 0.5)
                    let shape = polygon(c, r) { floor + (1 - floor) * minutes[$0] / maxDay }
                    context.fill(shape, with: .radialGradient(Gradient(colors: [Ref.mint.opacity(0.30), Ref.mintDeep.opacity(0.12)]),
                                                              center: c, startRadius: 0, endRadius: r))
                    context.stroke(shape, with: .color(Ref.mint.opacity(0.85)), lineWidth: 1.1)
                    for i in 0..<7 {
                        let q = point(i, floor + (1 - floor) * minutes[i] / maxDay, c, r)
                        context.fill(Path(ellipseIn: CGRect(x: q.x - 1.8, y: q.y - 1.8, width: 3.6, height: 3.6)), with: .color(Ref.mint))
                    }
                }
                ForEach(0..<7, id: \.self) { i in
                    Text(days[i]).ref(9.5, .regular, .caption2).foregroundStyle(Ref.secondary).position(point(i, 1.24, c, r))
                }
            }
        }
        // Decorative labels stop growing at xxLarge (they would cover the chart); VoiceOver reads every day's minutes.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Abgeschlossene Trainingsminuten pro Wochentag: "
            + days.indices.map { "\(days[$0]) \(Int(minutes[$0].rounded())) Minuten" }.joined(separator: ", "))
    }

    private func point(_ i: Int, _ f: Double, _ c: CGPoint, _ r: CGFloat) -> CGPoint {
        let a = -Double.pi / 2 + Double(i) * 2 * .pi / 7
        return CGPoint(x: c.x + CGFloat(cos(a) * f) * r, y: c.y + CGFloat(sin(a) * f) * r)
    }

    private func polygon(_ c: CGPoint, _ r: CGFloat, _ f: (Int) -> Double) -> Path {
        var p = Path()
        for i in 0..<7 { let q = point(i, f(i), c, r); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
        p.closeSubpath()
        return p
    }
}

// MARK: Tab bar

/// The floating Liquid Glass tab bar (approved 02.11.2026): Home · Neuro · Breathwork · Protocols · Fortschritt.
/// Protocols is not available yet: dimmed, not a button. Profil is reached through the profile button of the Home header
/// (selection `.profile` highlights no item). Labels stop growing at xLarge (no truncation); larger sizes use the Large
/// Content Viewer. Over pages without a photograph the glass shows its tint only.
struct HomeTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            item(.home, "house", "house.fill", "Home")
            item(.training, "brain", "brain", "Neuro")
            item(.breathwork, "lungs", "lungs", "Breathwork")
            unavailable("square.3.layers.3d", "Protocols")
            item(.progress, "chart.bar", "chart.bar.fill", "Fortschritt")
        }
        .padding(.horizontal, 6)
        .frame(height: 58)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .liquidGlass(.bar, in: Capsule())
    }

    private func item(_ tab: AppTab, _ symbol: String, _ activeSymbol: String, _ title: String) -> some View {
        let active = selection == tab
        return Button { selection = tab } label: {
            label(active ? activeSymbol : symbol, title, active: active, available: true)
        }
        .buttonStyle(.plain)
        .accessibilityShowsLargeContentViewer { Label(title, systemImage: activeSymbol) }
        .accessibilityLabel(title)
        .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
    }

    private func unavailable(_ symbol: String, _ title: String) -> some View {
        label(symbol, title, active: false, available: false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title), Vorschau, noch nicht verfügbar")
    }

    private func label(_ symbol: String, _ title: String, active: Bool, available: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 19, weight: active ? .regular : .light))
            Text(title).ref(10, active ? .medium : .regular, .caption2).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(active ? Ref.mint : Ref.text.opacity(available ? 0.85 : 0.4))
        .frame(maxWidth: .infinity).frame(height: 46)
        .background {
            if active {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x2A6A54).opacity(0.55), Color(hex: 0x17423A).opacity(0.45)], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .strokeBorder(LinearGradient(colors: [Ref.mint.opacity(0.45), Ref.mint.opacity(0.06)], startPoint: .top, endPoint: .bottom), lineWidth: 0.6))
                    .padding(.horizontal, 2)
            }
        }
        .contentShape(Rectangle())
    }
}
#endif
