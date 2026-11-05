#if canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Neuro Training (reference DesignReferences/FOCUS_NEURO_TRAINING_FINAL.png, 03.11.2026): the new Neuro tab page,
// rebuilt on the Home system (Calm Liquid Glass, reference type). Real data only: the area and exercise counts come from
// the catalog, "Weitertrainieren" is the existing last-completed logic and opens the existing entry (LEARN / REMEMBER /
// TRAIN and all safety notices unchanged), the four area cards open the existing areas. The reference's percentages are
// design placeholders and are not shown. Not wired into the tab yet – DEBUG preview `FOCUS_QC_PATH=glass:neuro`.
// Reference measured at 402 pt (it is drawn for a 602 pt high screen): widths and positions 1 : 1, type × ≈ 1.15 like Home
// (the reference's small text is 8–11 pt), smallest size 10 pt.

/// Layout values of the page (reference px / 2.547 = pt).
enum NeuroTrainingMetrics {
    static let margin: CGFloat = 19.5
    /// Page tone of the reference (#000E0B), darker than Home's petrol.
    static let page = Color(hex: 0x010F0D)
    static let continueHeight: CGFloat = 72
    static let areaHeight: CGFloat = 82
    static let areaGap: CGFloat = 6
    /// Image column of the cards (reference: 19 → 131 / 137 pt) and the divider position inside the card.
    static let continueArt: CGFloat = 112
    static let areaArt: CGFloat = 118
}

/// One training area as the page shows it: number, title, the reference's subtitle and its motif.
struct NeuroTrainingAreaRow: Identifiable {
    let area: NeuroTrainingArea
    let number: String
    let subtitle: String
    let image: String?
    /// Motif width in pt (the image is drawn at this width, left-aligned, and fades out to the right).
    let artWidth: CGFloat
    /// Vertical focus of the motif (0 top … 1 bottom).
    let focusY: CGFloat
    /// Horizontal focus (0 = left-aligned as in 01–03 … 1 = right-aligned) when the motif is wider than the art column.
    var focusX: CGFloat = 0
    var id: String { area.rawValue }

    static let all: [NeuroTrainingAreaRow] = [
        .init(area: .visual, number: "01", subtitle: "Blick, Fokus und visuelle Präzision", image: "ntr-visual", artWidth: 198, focusY: 0.46),
        .init(area: .vestibular, number: "02", subtitle: "Stabiler Blick bei Kopfbewegung", image: "ntr-vestibular", artWidth: 188, focusY: 0.52),
        .init(area: .cognitive, number: "03", subtitle: "Aufmerksamkeit und Reaktionsfähigkeit", image: "ntr-cognitive", artWidth: 168, focusY: 0.55),
        // Approved dot-wave motif (03.11.2026), original pixels: right-aligned so the golden crest sits in the visible
        // column before the edge fade.
        .init(area: .sensorimotor, number: "04", subtitle: "Wahrnehmung und Bewegung", image: "ntr-sensorimotor", artWidth: 200, focusY: 0.5,
              focusX: 1),
    ]
}

struct NeuroTrainingView: View {
    /// The DEBUG preview draws the app's floating tab bar itself, with "Neuro" selected (in the app the tab root gets it
    /// from RootView).
    var showsTabBar = false
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var now = Date()

    /// The header photograph, lightly graded (no fade baked in – the page fades it with its own gradient).
    @MainActor static var backdrop: LiquidGlassBackdrop? {
        guard let path = Bundle.module.path(forResource: "ntr-header", ofType: "jpg"),
              let loaded = LiquidGlassBackdrop.load(path: path, zoom: 1,
                                                    grading: .init(skyShade: 0.1, skyEnd: 0.2, textShade: 0.35, textShadeWidth: 0.5,
                                                                   textShadeEnd: 0.4, saturation: 0.95, fadeStart: 0.9, fadeEnd: 1.0,
                                                                   fadeStrength: 0.01)) else { return nil }
        return LiquidGlassBackdrop(sharp: loaded.sharp, blurred: loaded.blurred, base: NeuroTrainingMetrics.page, zoom: 1)
    }

    var body: some View {
        let drills = model.drills
        let last = NeuroLibraryActivity.lastCompleted(drillIds: Set(drills.map(\.id)), sessions: model.sessions)
        return GeometryReader { page in
            let width = page.size.width
            let photo = Self.backdrop?.sharp
            let statusTop = page.safeAreaInsets.top
            // The glass of the cards shows this same background, drawn once at full screen size (05.11.2026: before, it
            // showed the unfaded photograph about 30 pt lower than the page).
            let screen = CGSize(width: width, height: page.size.height + statusTop + page.safeAreaInsets.bottom)
            let glass = LiquidGlassBackdrop.rendered("neuro-\(Int(statusTop))", size: screen, base: NeuroTrainingMetrics.page) {
                NeuroPageBackground(photo: photo, width: width, statusTop: statusTop)
            }
            ZStack(alignment: .top) {
                NeuroPageBackground(photo: photo, width: width, statusTop: statusTop)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header(drillCount: drills.count)
                        // First use keeps the library's "Dein Einstieg" (no completed neuro session yet).
                        Text(last.map { l in drills.contains { $0.id == l.drill?.drillId } } == true ? "Weitertrainieren" : "Dein Einstieg").ref(15.5, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 18)
                        continueCard(last: last, drills: drills).padding(.top, 9)
                        Text("Trainingsbereiche").ref(15.5, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 22)
                        VStack(spacing: NeuroTrainingMetrics.areaGap) {
                            // As in the library before: an area without exercises is not listed.
                            ForEach(NeuroTrainingAreaRow.all.filter { !$0.area.drills(in: drills).isEmpty }) { row in
                                Button { router.show(.neuroArea(row.area.rawValue)) } label: { NeuroAreaGlassCard(row: row, count: row.area.drills(in: drills).count) }
                                    .buttonStyle(PressableCardStyle())
                                    .accessibilityHint("Öffnet den Bereich mit \(row.area.drills(in: drills).count) Übungen")
                            }
                        }
                        .padding(.top, 9)
                    }
                    .padding(.horizontal, NeuroTrainingMetrics.margin)
                    .padding(.top, max(page.safeAreaInsets.top + 18, 30))
                    // In the app the floating bar is RootView's bottom inset; the preview draws it as an overlay.
                    .padding(.bottom, showsTabBar ? 110 : 24)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            // The page's origin is the safe area; the rendered background starts at the screen top above it.
            .environment(\.liquidGlassBackdrop, glass?.placed(at: CGPoint(x: -page.frame(in: .global).minX, y: -page.frame(in: .global).minY)))
            .environment(\.liquidGlassPageWidth, width)
        }
        .overlay {
            if showsTabBar {
                GeometryReader { g in
                    HomeTabBar(selection: .constant(.training))
                        .padding(.horizontal, 6)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, max(g.safeAreaInsets.bottom - 26, 6))
                        .ignoresSafeArea(edges: .bottom)
                }
            }
        }
        .referenceTimeRefresh($now)
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Header

    private func header(drillCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("NEURO").ref(9.5, .regular, .caption2, tracking: 6).foregroundStyle(Ref.text.opacity(0.92))
                .accessibilityHidden(true)
            Text("Training").ref(31, .bold, .largeTitle, tracking: -0.5).foregroundStyle(Ref.text)
                .padding(.top, 2)
                .accessibilityLabel("Neuro Training")
                .accessibilityAddTraits(.isHeader)
            Text("Gezieltes Training für Wahrnehmung,\nKontrolle und Fokus.").ref(12.5, .regular, .subheadline)
                .foregroundStyle(Ref.text.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            let stacked = dynamicTypeSize.isAccessibilitySize
            (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))) {
                capsule(icon: "square.3.layers.3d", text: "\(NeuroTrainingArea.allCases.count) Bereiche")
                if !stacked { Rectangle().fill(Color.white.opacity(0.22)).frame(width: 0.75, height: 18).accessibilityHidden(true) }
                capsule(icon: "dumbbell", text: "\(drillCount) Übungen")
            }
            .padding(.top, 11)
        }
    }

    private func capsule(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 10.5, weight: .light)).accessibilityHidden(true)
            Text(text).ref(10, .regular, .footnote)
        }
        .foregroundStyle(Ref.text)
        .padding(.horizontal, 11).frame(minHeight: 23)
        .liquidGlass(.control, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    // MARK: Weitertrainieren

    @ViewBuilder
    private func continueCard(last: SessionRecord?, drills: [DrillDefinition]) -> some View {
        if let last, let drill = drills.first(where: { $0.id == last.drill?.drillId }) {
            NeuroContinueCard(title: drill.name, detail: "Zuletzt trainiert: \(NeuroLibraryActivity.dayLabel(last.createdAt, now: now))",
                              hint: "Öffnet die Vorbereitung im zuletzt trainierten Modus") {
                router.show(NeuroQuickStart.route(for: last, sessions: model.sessions))
            }
        } else if let first = drills.first {
            // First use: no completed neuro session yet – the first drill, through its introduction (as before).
            NeuroContinueCard(title: first.name, detail: "Noch nicht trainiert · mit Einführung", hint: "Öffnet die Einführung",
                              wrapsDetail: true) {
                router.show(.neuroDrill(first.id))
            }
        }
    }
}

/// "Weitertrainieren": the neutral network brain on the left, a fine divider, label, exercise, last date, the mint start.
private struct NeuroContinueCard: View {
    let title: String
    let detail: String
    let hint: String
    var wrapsDetail = false
    let start: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 0))) {
            NeuroBrainArt()
            if !stacked { Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 56).accessibilityHidden(true) }
            // One line as in the reference; the longer first-use detail and large text sizes wrap, with a little air to
            // the card edges, instead of being cut off.
            let wraps = wrapsDetail || dynamicTypeSize > .xLarge
            texts(oneLine: !wraps)
                .padding(.vertical, wraps && !stacked ? 8 : 0)
                .padding(.leading, stacked ? 0 : 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Weitertrainieren: \(title), \(detail)")
            Spacer(minLength: 8)
            RefPlayButton(diameter: 32, label: "\(title) starten", action: start)
                .accessibilityHint(hint)
        }
        .padding(.trailing, 14).padding(.vertical, stacked ? 12 : 0).padding(.leading, stacked ? 14 : 0)
        .frame(maxWidth: .infinity, minHeight: NeuroTrainingMetrics.continueHeight, alignment: .leading)
        .liquidGlass(.hero, cornerRadius: 18)
        .overlay { NeuroWarmEdge(cornerRadius: 18) }
    }

    private func texts(oneLine: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("NEURO TRAINING").ref(9.5, .semibold, .caption2, tracking: 2.2).foregroundStyle(Ref.text.opacity(0.9))
            Text(title).ref(16, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Image(systemName: "clock").font(.system(size: 12, weight: .light)).accessibilityHidden(true)
                Text(detail).lineLimit(oneLine ? 1 : nil).minimumScaleFactor(oneLine ? 0.9 : 1)
                    .fixedSize(horizontal: false, vertical: !oneLine)
            }
            .ref(12, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.8))
        }
    }
}

/// The reference's restrained warm light on the top edge of each card (right of centre): a soft glow under the rim and a
/// brighter stretch of the rim itself. Decorative; off with Increase Contrast and Reduce Transparency.
/// The page background: the page tone and the header photograph, shifted down by the device's taller status bar, its lower
/// third fading into the page. Drawn behind the page and – identically – once for the glass of the cards.
private struct NeuroPageBackground: View {
    let photo: UIImage?
    let width: CGFloat
    let statusTop: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            NeuroTrainingMetrics.page
            if let photo {
                Image(uiImage: photo).resizable().frame(width: width, height: photo.size.height / max(photo.size.width, 1) * width)
                    .offset(y: max(statusTop - 30, 0))
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.62),
                                                 .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private struct NeuroWarmEdge: View {
    let cornerRadius: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if contrast != .increased && !reduceTransparency {
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            ZStack {
                shape.fill(EllipticalGradient(colors: [Color(hex: 0xE8B26A).opacity(0.16), .clear], center: UnitPoint(x: 0.6, y: 0),
                                              startRadiusFraction: 0, endRadiusFraction: 0.5))
                shape.strokeBorder(LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: Color(hex: 0xF2C886).opacity(0.55), location: 0.6),
                                                          .init(color: .clear, location: 0.9)], startPoint: .leading, endPoint: .trailing),
                                   lineWidth: 0.8)
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .clear, location: 0.25)],
                                         startPoint: .top, endPoint: .bottom))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// The neutral network brain, exactly as delivered (`FOCUS_NEURO_BRAIN.png`, bundled unchanged with its transparent
/// surround): no crop, mask, blend mode or glow. Size and position follow the reference card: brain 79 pt wide, 18 pt from
/// the card edge, vertically centred, the stem running out at the card's lower edge (clipped by the card's left corners).
private struct NeuroBrainArt: View {
    @MainActor static let image: UIImage? = Bundle.module.path(forResource: "ntr-brain", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
    /// Source: 1774 × 887 px, the brain itself spans x 404–1403, y 72–803 (999 px wide = 79 pt in the reference).
    static let pointsPerSourcePixel: CGFloat = 79 / 999
    static let size = CGSize(width: 1774 * pointsPerSourcePixel, height: 887 * pointsPerSourcePixel)
    static let origin = CGPoint(x: 18 - 404 * pointsPerSourcePixel, y: (NeuroTrainingMetrics.continueHeight - 64) / 2)

    var body: some View {
        Group {
            if let image = Self.image {
                Image(uiImage: image).resizable().interpolation(.high)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .offset(x: Self.origin.x, y: Self.origin.y)
            } else {
                Color.clear
            }
        }
        .frame(width: NeuroTrainingMetrics.continueArt, height: NeuroTrainingMetrics.continueHeight, alignment: .topLeading)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// One training area: motif left (fading into the card), a fine divider, number, title, subtitle, chevron.
private struct NeuroAreaGlassCard: View {
    let row: NeuroTrainingAreaRow
    /// Number of exercises in the area – from the app's drill catalogue, never a fixed value.
    let count: Int
    private var countText: String { count == 1 ? "1 Übung" : "\(count) Übungen" }
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @MainActor private static var cache: [String: UIImage] = [:]
    @MainActor private static func image(_ name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        let image = (Bundle.module.path(forResource: name, ofType: "jpg") ?? Bundle.module.path(forResource: name, ofType: "png"))
            .flatMap { UIImage(contentsOfFile: $0) }
        cache[name] = image
        return image
    }

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        HStack(spacing: 0) {
            if !stacked {
                art.frame(width: NeuroTrainingMetrics.areaArt)
                Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 54).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(row.number).ref(10, .semibold, .caption1).foregroundStyle(Ref.text.opacity(0.9))
                Text(row.area.title).ref(14.5, .semibold, .callout, tracking: -0.2).foregroundStyle(Ref.text)
                    .lineLimit(dynamicTypeSize > .xLarge ? nil : 1).minimumScaleFactor(stacked ? 1 : 0.85)
                    .fixedSize(horizontal: false, vertical: true)
                Text(row.subtitle).ref(11.5, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.78))
                    .lineLimit(dynamicTypeSize > .xLarge ? nil : 1).minimumScaleFactor(stacked ? 1 : 0.8)
                    .fixedSize(horizontal: false, vertical: stacked)
                Text(countText).ref(11, .medium, .footnote).foregroundStyle(Ref.mint)
                    .padding(.top, 2)
            }
            .padding(.leading, stacked ? 16 : 16).padding(.vertical, stacked ? 12 : 5)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.text.opacity(0.85))
                .padding(.trailing, 16)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: NeuroTrainingMetrics.areaHeight, alignment: .leading)
        .background(alignment: .leading) { if stacked { art.opacity(0.35) } }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        // The glass of the Home area cards (05.11.2026): same material, a faint mint from the lower edge; no green panel
        // tint and no warm edge any more.
        .liquidGlass(.tile, cornerRadius: 16, accent: Ref.mint)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.number). \(row.area.title): \(row.subtitle), \(countText)")
    }

    @ViewBuilder private var art: some View {
        GeometryReader { g in
            if let name = row.image, let image = Self.image(name) {
                // At least the motif width, and always tall enough to fill the card (no empty band above or below).
                let aspect = image.size.height / max(image.size.width, 1)
                let w = max(row.artWidth, g.size.height / max(aspect, 0.01))
                let h = w * aspect
                Image(uiImage: image).resizable()
                    .frame(width: w, height: h)
                    .offset(x: -max(w - g.size.width, 0) * row.focusX, y: g.size.height / 2 - h * row.focusY)
                    .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                    .clipped()
                    // No hard image edge: the motif fades into the card towards the divider.
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.72),
                                                 .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            }
        }
        .accessibilityHidden(true)
    }
}
#endif
