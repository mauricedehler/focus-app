#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// Material study (04.11.2026), DEBUG only: the glass of the Home cards "Neuro Training" and "Breathwork"
// (`liquidGlass(.tile, …)` in RefAreaRow – the page photo pre-blurred behind the card, tint #2B4246 at 50 %, the area
// accent from the lower edge, the tile light and the fine rim) applied to one card type of each other tab, on that tab's
// real background and at the card's measured position. The production pages and cards are not changed; layouts, images,
// texts and values are copies of the production code. Start: `FOCUS_QC_MATERIAL=neuro|breathwork|progress`.
struct GlassMaterialPreview: View {
    enum Screen: String { case neuro, breathwork, progress }

    static var requested: Screen? { ProcessInfo.processInfo.environment["FOCUS_QC_MATERIAL"].flatMap(Screen.init(rawValue:)) }

    let screen: Screen

    var body: some View {
        Group {
            switch screen {
            case .neuro: MaterialNeuroPage()
            case .breathwork: MaterialBreathworkPage()
            case .progress: MaterialProgressPage()
            }
        }
        .preferredColorScheme(.dark)
        // `FOCUS_QC_GLASS=reduce-transparency|increase-contrast` forces the glass fallbacks, as on the production pages.
        .transformEnvironment(\.calmGlassOverride) { o in
            switch ProcessInfo.processInfo.environment["FOCUS_QC_GLASS"] {
            case "reduce-transparency": o.reduceTransparency = true
            case "increase-contrast": o.increaseContrast = true
            default: break
            }
        }
    }
}

/// Measuring switches for the integration check (05.11.2026), DEBUG preview only.
private enum MaterialCheck {
    private static var env: [String: String] { ProcessInfo.processInfo.environment }
    /// `FOCUS_QC_MATERIAL_CHECK=align`: the glass shows its backdrop slice unblurred, so a misplaced slice is measurable
    /// against the page around it.
    static var align: Bool { env["FOCUS_QC_MATERIAL_CHECK"] == "align" }
    /// `FOCUS_QC_MATERIAL_CHECK=bare`: the same page without the cards – the reference for that measurement.
    static var bare: Bool { env["FOCUS_QC_MATERIAL_CHECK"] == "bare" }
    /// `FOCUS_QC_MATERIAL_CHECK=glassonly`: the card content hidden, the glass drawn – exactly the surface behind the text,
    /// for the contrast measurement.
    static var glassOnly: Bool { env["FOCUS_QC_MATERIAL_CHECK"] == "glassonly" }
    /// Comparison options for Progress (existing Home values only): `FOCUS_QC_MATERIAL_LEVEL=hero|card` uses that Home
    /// level instead of `.tile`; `FOCUS_QC_MATERIAL_GRADING=calm` gives the glass copy Home's sky shade and saturation.
    static var level: LiquidGlassLevel {
        switch env["FOCUS_QC_MATERIAL_LEVEL"] { case "hero": .hero; case "card": .card; default: .tile }
    }
    /// `FOCUS_QC_MATERIAL_BLUR=<pt>`: the existing blur of the glass copy, in points (Home: ≈ 4.8 pt).
    static var blurPoints: Double { env["FOCUS_QC_MATERIAL_BLUR"].flatMap(Double.init) ?? LiquidGlassBackdrop.homeBlurPoints }
    /// `FOCUS_QC_MATERIAL_GRADING=sky:end:sat` (e.g. `0.5:0.45:0.8`) – the existing grading of the glass copy: sky shade,
    /// where it fades out (fraction of the height) and saturation. `calm` = Home's sky shade and saturation.
    static var gradingSpec: String { env["FOCUS_QC_MATERIAL_GRADING"] ?? "none" }
    static var grading: LiquidGlassBackdrop.Grading {
        let spec = gradingSpec == "calm" ? "0.55:0.26:0.72" : gradingSpec
        let v = spec.split(separator: ":").compactMap { Double($0) }
        guard v.count == 3 else { return LiquidGlassBackdrop.ungraded }
        return .init(skyShade: v[0], skyEnd: v[1], textShade: 0, saturation: v[2], fadeStrength: 0)
    }
    static var active: Bool { env["FOCUS_QC_MATERIAL_CHECK"] != nil && env["FOCUS_QC_MATERIAL_CHECK"] != "show" }

    /// Appends a card's screen frame (pt) to `tmp/glasscards.txt` in the app container.
    static func record(_ f: CGRect) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("glasscards.txt")
        let line = String(format: "GLASSCARD %.2f %.2f %.2f %.2f\n", f.minX, f.minY, f.width, f.height)
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile(); handle.write(Data(line.utf8)); try? handle.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
    }
    /// `FOCUS_QC_MATERIAL_OFFSET=<pt>`: the content moved like a scroll (negative = up), the background stays fixed.
    static var offset: CGFloat { env["FOCUS_QC_MATERIAL_OFFSET"].flatMap(Double.init).map { CGFloat($0) } ?? 0 }

    static func backdrop(_ b: LiquidGlassBackdrop?) -> LiquidGlassBackdrop? {
        guard align, let b else { return b }
        return LiquidGlassBackdrop(sharp: b.sharp, blurred: b.sharp, base: b.base, zoom: b.zoom)
    }
}

/// The material of the two Home area cards, unchanged.
private extension View {
    func homeCardGlass(cornerRadius: CGFloat, accent: Color?) -> some View {
        opacity(MaterialCheck.glassOnly ? 0 : 1)
            .liquidGlass(MaterialCheck.level, cornerRadius: cornerRadius, accent: accent)
            .opacity(MaterialCheck.bare ? 0 : 1)
            // In a check run each card reports its screen frame (pt) for the pixel measurement.
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { f in
                if MaterialCheck.active { MaterialCheck.record(f) }
            }
    }
}

/// Pages whose background is not a single photograph: the production `LiquidGlassBackdrop.rendered` (05.11.2026) – the
/// visible background drawn once and prepared like the Home photograph – with the study's variant parameters.
@MainActor private enum MaterialBackdrop {
    static func make<V: View>(_ name: String, size: CGSize, base: Color, @ViewBuilder _ view: () -> V) -> LiquidGlassBackdrop? {
        let grading = MaterialCheck.grading
        let key = "\(name)-\(MaterialCheck.gradingSpec)-b\(MaterialCheck.blurPoints)"
        let backdrop = LiquidGlassBackdrop.rendered(key, size: size, base: base, grading: grading, blurPoints: MaterialCheck.blurPoints,
                                                    background: view)
        // `FOCUS_QC_MATERIAL_DUMP=1`: the prepared copies for the offline contrast model.
        if ProcessInfo.processInfo.environment["FOCUS_QC_MATERIAL_DUMP"] == "1", let backdrop {
            let dir = FileManager.default.temporaryDirectory
            try? backdrop.sharp.pngData()?.write(to: dir.appendingPathComponent("backdrop-\(name)-sharp.png"))
            try? backdrop.blurred.pngData()?.write(to: dir.appendingPathComponent("backdrop-\(name)-blurred.png"))
        }
        return backdrop
    }
}

private struct MaterialLabel: View {
    let text: String
    var body: some View {
        // Hidden in check runs: its white type would be measured as glass where cards scroll beneath it.
        Text(text).ref(10.5, .semibold, .caption2, tracking: 1.6).foregroundStyle(Ref.text.opacity(0.85))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(Color.black.opacity(0.45)))
            .opacity(MaterialCheck.active ? 0 : 1)
    }
}

/// `ProgressGlass` of the production Progress page, copied unchanged – only for the side-by-side contrast measurement
/// (`FOCUS_QC_MATERIAL_RECIPE=current`).
private struct CurrentProgressGlass: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        content
            .opacity(MaterialCheck.glassOnly ? 0 : 1)
            .background {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(LinearGradient(colors: [Color.white.opacity(0.06), Color(hex: 0x081417).opacity(0.30)],
                                                       startPoint: .top, endPoint: .bottom)))
            }
            .overlay(shape.strokeBorder(LinearGradient(colors: [Color(hex: 0xFFE6CF).opacity(0.28), Color.white.opacity(0.035),
                                                                Color.white.opacity(0.09)], startPoint: .top, endPoint: .bottom),
                                        lineWidth: 0.6))
            .shadow(color: .black.opacity(0.28), radius: 16, y: 8)
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { f in
                if MaterialCheck.active { MaterialCheck.record(f) }
            }
    }
}

private struct MaterialTabBar: View {
    let tab: AppTab
    var body: some View {
        GeometryReader { g in
            HomeTabBar(selection: .constant(tab))
                .padding(.horizontal, 6)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, max(g.safeAreaInsets.bottom - 26, 6))
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

// MARK: - Neuro: the four training areas

private struct MaterialNeuroPage: View {
    @Environment(AppModel.self) private var model
    /// Top of the first area card on the real page (measured on iPhone 18 Pro).
    static let firstCardTop: CGFloat = 367.0

    var body: some View {
        let drills = model.drills
        GeometryReader { page in
            let width = page.size.width
            let backdrop = NeuroTrainingView.backdrop
            ZStack(alignment: .top) {
                NeuroTrainingMetrics.page.ignoresSafeArea()
                if let backdrop {
                    let h = backdrop.imageSize(for: width).height
                    Image(uiImage: backdrop.sharp).resizable().frame(width: width, height: h)
                        .offset(y: max(page.safeAreaInsets.top - 30, 0))
                        .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.62),
                                                     .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                        .ignoresSafeArea(edges: .top)
                }
                ScrollView {
                    VStack(spacing: NeuroTrainingMetrics.areaGap) {
                        ForEach(NeuroTrainingAreaRow.all.filter { !$0.area.drills(in: drills).isEmpty }) { row in
                            MaterialNeuroAreaCard(row: row, count: row.area.drills(in: drills).count)
                        }
                    }
                    .overlay(alignment: .topLeading) {
                        Text("Trainingsbereiche").ref(15.5, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                            .alignmentGuide(.top) { $0[.bottom] + 9 }
                    }
                    .padding(.horizontal, NeuroTrainingMetrics.margin)
                    .padding(.top, Self.firstCardTop + MaterialCheck.offset)
                    .padding(.bottom, 110)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
                MaterialLabel(text: "VORSCHAU · MATERIAL DER HOME-KARTEN").padding(.top, 8)
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, MaterialCheck.backdrop(backdrop))
            .environment(\.liquidGlassPageWidth, width)
        }
        .overlay { MaterialTabBar(tab: .training) }
    }
}

/// `NeuroAreaGlassCard` with the Home card glass instead of `.panel` + warm edge; image, texts and layout unchanged.
private struct MaterialNeuroAreaCard: View {
    let row: NeuroTrainingAreaRow
    let count: Int
    private var countText: String { count == 1 ? "1 Übung" : "\(count) Übungen" }

    @MainActor private static var cache: [String: UIImage] = [:]
    @MainActor private static func image(_ name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        let image = (Bundle.module.path(forResource: name, ofType: "jpg") ?? Bundle.module.path(forResource: name, ofType: "png"))
            .flatMap { UIImage(contentsOfFile: $0) }
        cache[name] = image
        return image
    }

    var body: some View {
        HStack(spacing: 0) {
            art.frame(width: NeuroTrainingMetrics.areaArt)
            Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 54)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.number).ref(10, .semibold, .caption1).foregroundStyle(Ref.text.opacity(0.9))
                Text(row.area.title).ref(14.5, .semibold, .callout, tracking: -0.2).foregroundStyle(Ref.text)
                    .lineLimit(1).minimumScaleFactor(0.85)
                Text(row.subtitle).ref(11.5, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.78))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Text(countText).ref(11, .medium, .footnote).foregroundStyle(Ref.mint)
                    .padding(.top, 2)
            }
            .padding(.leading, 16).padding(.vertical, 5)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.text.opacity(0.85))
                .padding(.trailing, 16)
        }
        .frame(maxWidth: .infinity, minHeight: NeuroTrainingMetrics.areaHeight, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .homeCardGlass(cornerRadius: 16, accent: Ref.mint)
    }

    private var art: some View {
        GeometryReader { g in
            if let name = row.image, let image = Self.image(name) {
                let aspect = image.size.height / max(image.size.width, 1)
                let w = max(row.artWidth, g.size.height / max(aspect, 0.01))
                let h = w * aspect
                Image(uiImage: image).resizable()
                    .frame(width: w, height: h)
                    .offset(x: -max(w - g.size.width, 0) * row.focusX, y: g.size.height / 2 - h * row.focusY)
                    .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                    .clipped()
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.72),
                                                 .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            }
        }
    }
}

// MARK: - Breathwork: "Dein Verlauf"

private struct MaterialBreathworkPage: View {
    @Environment(AppModel.self) private var model
    @State private var backdrop: LiquidGlassBackdrop?
    private typealias Metrics = BreathworkHomeView.Metrics
    /// The real page scrolled to its end (measured: the content moves up by 33 pt).
    static let scrolled: CGFloat = 33

    private var summary: BreathworkHistorySummary {
        if ProcessInfo.processInfo.environment["FOCUS_QC_BREATH_HISTORY"] == "sample" {
            return BreathworkHistorySummary(completedSessions: 8, totalMinutes: 37, days: [180, 0, 300, 240, 0, 420, 360])
        }
        return BreathworkHistorySummary(sessions: model.sessions, now: Date())
    }

    private static var pageGradient: some View {
        LinearGradient(stops: [.init(color: Metrics.pageTop, location: 0), .init(color: Metrics.pageTop, location: 0.36),
                               .init(color: Metrics.pageBottom, location: 0.85)], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        GeometryReader { g in
            let width = g.size.width
            let headerHeight = width * Metrics.headerAspect
            ZStack(alignment: .top) {
                Self.pageGradient
                VStack(alignment: .leading, spacing: 0) {
                    header(width: width, height: headerHeight)
                    VStack(alignment: .leading, spacing: 0) {
                        sectionTitle("Atem-Protokolle", link: "Alle anzeigen")
                        VStack(spacing: Metrics.cardGap) {
                            ForEach(BreathProtocolCard.all) { MaterialBreathPhotoCard(card: $0) }
                        }
                        .padding(.top, 14)
                        sectionTitle("Dein Verlauf", link: "Alle Sessions").padding(.top, 24)
                        MaterialBreathHistoryCard(summary: summary).padding(.top, 14)
                    }
                    .padding(.horizontal, Metrics.margin)
                    .padding(.top, -headerHeight * (1 - Metrics.headerContentStart))
                }
                .padding(.top, -Self.scrolled + MaterialCheck.offset)
                MaterialLabel(text: "VORSCHAU · MATERIAL DER HOME-KARTEN").padding(.top, 54)
            }
            .frame(width: width, height: g.size.height, alignment: .top)
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, MaterialCheck.backdrop(backdrop))
            .environment(\.liquidGlassPageWidth, width)
            .onAppear {
                backdrop = MaterialBackdrop.make("breathwork", size: g.size, base: Metrics.pageBottom) { Self.pageGradient }
            }
        }
        .ignoresSafeArea()
        .overlay { MaterialTabBar(tab: .breathwork) }
    }

    private func header(width: CGFloat, height: CGFloat) -> some View {
        let drop = Metrics.headerDrop
        return Group {
            if let image = BreathworkHomeView.header {
                ZStack(alignment: .top) {
                    Image(uiImage: image).resizable().interpolation(.high).frame(width: width, height: height)
                        .blur(radius: 18, opaque: true)
                        .frame(width: width, height: drop + 40, alignment: .top)
                        .clipped()
                    Image(uiImage: image).resizable().interpolation(.high).frame(width: width, height: height)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white, location: 32 / height),
                                                     .init(color: .white, location: 0.7), .init(color: .white.opacity(0.45), location: 0.86),
                                                     .init(color: .clear, location: 1)],
                                             startPoint: .top, endPoint: .bottom))
                        .padding(.top, drop)
                }
                .frame(width: width, height: height + drop, alignment: .top)
            } else {
                Color.clear.frame(width: width, height: height + drop)
            }
        }
    }

    private func sectionTitle(_ title: String, link: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).ref(20, .semibold, .title3, tracking: -0.3).foregroundStyle(Ref.text)
            Spacer(minLength: 8)
            HStack(spacing: 5) {
                Text(link).ref(14.5, .medium, .subheadline)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Ref.mint)
            .frame(minHeight: 44)
        }
    }
}

/// `BreathProtocolCardView`, unchanged (stays as it is – only drawn here so the page around the history card is complete).
private struct MaterialBreathPhotoCard: View {
    let card: BreathProtocolCard

    @MainActor private static var cache: [String: UIImage] = [:]
    @MainActor private static func image(_ name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        let image = Bundle.module.path(forResource: name, ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }
        cache[name] = image
        return image
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(card.title).ref(19, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)
                Text(card.detail).ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
            }
            .shadow(color: .black.opacity(0.45), radius: 6, y: 1)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
                .offset(x: 1)
                .frame(width: 38, height: 38)
                .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
                .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: BreathworkHomeView.Metrics.cardHeight, alignment: .leading)
        .background {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Color(hex: 0x0B1A17)
                    if let image = Self.image(card.image) {
                        let scale = max(g.size.width / image.size.width, g.size.height / image.size.height)
                        let w = image.size.width * scale, h = image.size.height * scale
                        Image(uiImage: image).resizable().interpolation(.high)
                            .frame(width: w, height: h)
                            .offset(x: -(w - g.size.width) * card.focusX, y: -(h - g.size.height) / 2)
                            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                    }
                    LinearGradient(stops: [.init(color: .black.opacity(0.5), location: 0), .init(color: .black.opacity(0.16), location: 0.5),
                                           .init(color: .black.opacity(0), location: 0.85)], startPoint: .leading, endPoint: .trailing)
                }
                .clipped()
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.3), Color.white.opacity(0.08)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 0.8))
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }
}

/// `BreathHistoryCard` (filled state) with the Home card glass instead of `.hero`; content and layout unchanged.
private struct MaterialBreathHistoryCard: View {
    let summary: BreathworkHistorySummary

    var body: some View {
        HStack(spacing: 0) {
            stat(value: "\(summary.completedSessions)", unit: nil, label: summary.completedSessions == 1 ? "Session" : "Sessions")
            divider
            stat(value: "\(summary.totalMinutes)", unit: "Min", label: "Gesamtzeit")
            divider
            bars.frame(maxWidth: .infinity).frame(height: 40)
        }
        .padding(.vertical, 16).padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .homeCardGlass(cornerRadius: BreathworkHomeView.Metrics.cardRadius, accent: Ref.blue)
    }

    private var divider: some View { Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 44) }

    private func stat(value: String, unit: String?, label: String) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).ref(30, .semibold, .title1, tracking: -0.5)
                if let unit { Text(unit).ref(16, .medium, .callout) }
            }
            .foregroundStyle(Ref.text)
            Text(label).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
    }

    private var bars: some View {
        let top = max(summary.days.max() ?? 0, 1)
        return HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(summary.days.enumerated()), id: \.offset) { _, value in
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x2FA477)], startPoint: .top, endPoint: .bottom))
                    .opacity(value > 0 ? 1 : 0.25)
                    .frame(width: 7, height: value > 0 ? max(8, 40 * value / top) : 5)
            }
        }
    }
}

// MARK: - Progress: the activity tiles

private struct MaterialProgressPage: View {
    @Environment(AppModel.self) private var model
    @State private var backdrop: LiquidGlassBackdrop?
    /// Top of the activity tiles on the real page (measured on iPhone 18 Pro).
    static let tilesTop: CGFloat = 291.0
    static let page = Color(hex: 0x061113)
    static let lift: CGFloat = 0.08
    @MainActor static let photo: UIImage? = Bundle.module.path(forResource: "progress-beach", ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }

    /// `ProgressBackdrop`, unchanged, at a fixed size (it is drawn on the page and rendered once for the glass).
    static func background(_ size: CGSize) -> some View {
        ZStack(alignment: .top) {
            page
            if let photo {
                let height = size.width * photo.size.height / max(photo.size.width, 1)
                Image(uiImage: photo).resizable().interpolation(.high)
                    .frame(width: size.width, height: height)
                    .offset(y: -height * lift)
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.5),
                                                 .init(color: .white.opacity(0.55), location: 0.75), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
                LinearGradient(stops: [.init(color: .black.opacity(0.42), location: 0), .init(color: .black.opacity(0.08), location: 0.22),
                                       .init(color: .black.opacity(0.18), location: 0.6), .init(color: page.opacity(0.0), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: height)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }

    var body: some View {
        let now = Date()
        let window = ProgressWindow.make(.days7, now: now)
        let activity = ProgressAnalytics.activity(model.sessions, window: window)
        let comparison = ProgressAnalytics.activityComparison(model.sessions, window: window, now: now)
        GeometryReader { g in
            ZStack(alignment: .top) {
                Self.background(g.size)
                // As on the real page: the background stays, the content scrolls over it.
                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            tile("brain.head.profile", "Neuro-Training", activity.neuroSessions)
                            tile("lungs", "Breathwork", activity.breathworkSessions)
                            tile("square.stack.3d.up", "Gesamt", activity.trainingSessions)
                        }
                        if let comparison {
                            Text(ProgressFormat.activityChange(comparison, windowTitle: ProgressWindowKind.days7.title))
                                .ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.75))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 18)
                    .containerRelativeFrame(.horizontal)
                    .padding(.top, Self.tilesTop + MaterialCheck.offset)
                    .padding(.bottom, g.size.height)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea()
                MaterialLabel(text: "VORSCHAU · MATERIAL DER HOME-KARTEN").padding(.top, 54)
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .top)
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, MaterialCheck.backdrop(backdrop))
            .environment(\.liquidGlassPageWidth, g.size.width)
            .onAppear { backdrop = MaterialBackdrop.make("progress", size: g.size, base: Self.page) { Self.background(g.size) } }
        }
        .ignoresSafeArea()
        .overlay { MaterialTabBar(tab: .progress) }
    }

    /// `ProgressActivityTiles.tile` with the Home card glass instead of `progressGlass(radius: 20)`; content unchanged.
    private func tile(_ symbol: String, _ title: String, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 36 * 0.42, weight: .regular)).foregroundStyle(Ref.text.opacity(0.92))
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.white.opacity(0.07)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 0.7))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).ref(12.5, .semibold, .footnote).foregroundStyle(Ref.text.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.78)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(count)").ref(27, .semibold, .title1, tracking: -0.4).foregroundStyle(Ref.text)
                    Text(count == 1 ? "Session" : "Sessions").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.7))
                        .lineLimit(1).fixedSize()
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(TileGlass())
    }

    /// The Home card glass, or – for the comparison measurement only – today's Progress glass.
    private struct TileGlass: ViewModifier {
        func body(content: Content) -> some View {
            if ProcessInfo.processInfo.environment["FOCUS_QC_MATERIAL_RECIPE"] == "current" {
                content.modifier(CurrentProgressGlass())
            } else {
                content.homeCardGlass(cornerRadius: 20, accent: nil)
            }
        }
    }
}
#endif
