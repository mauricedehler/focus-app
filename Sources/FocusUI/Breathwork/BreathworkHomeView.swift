#if canImport(UIKit)
import SwiftUI
import FocusCore

/// FOCUS Breathwork Premium (design reference 03.11.2026): photographic header with the lungs and BREATHWORK, the
/// "Atem-Protokolle" as wide photo cards and "Dein Verlauf" from the stored breathwork sessions.
///
/// Product data: the reference's four cards are the four real modes of the two implemented exercises – Quick Reset and
/// Daily Regulation (BREATH-001 Physiologischer Seufzer), Classic Box and Custom Box (BREATH-002 Box Breathing). Every
/// play button starts its mode through the existing flow (instructions on first use, otherwise the ready screen); no
/// protocol, duration or effect is invented. The previous exercise list stays reachable through "Alle anzeigen".
struct BreathworkHomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var now = Date()

    enum Metrics {
        static let margin: CGFloat = 19.5
        /// Page tone: the header photo's own lower edge (#0A2F29), deepening into the app's green-black.
        static let pageTop = Color(hex: 0x0A2F29)
        static let pageBottom = Color(hex: 0x010C0B)
        static let cardHeight: CGFloat = 76
        static let cardGap: CGFloat = 10
        static let cardRadius: CGFloat = 18
        /// The header photo: 1290 × 1096 px; its gold line sits at 59 % of the height.
        static let headerAspect: CGFloat = 1096 / 1290
        static let headerContentStart: CGFloat = 0.66
        /// The whole page sits a little lower (04.11.2026): the photo starts this far down; above it, behind the status bar,
        /// a soft blurred continuation of the same photo – no edge, no upscaling of the photo itself.
        static let headerDrop: CGFloat = 24
    }

    @MainActor static let header: UIImage? = Bundle.module.path(forResource: "bwk-header", ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }

    var body: some View {
        GeometryReader { page in
            let width = page.size.width
            let headerHeight = width * Metrics.headerAspect
            // The page's photograph (06.11.2026), fixed behind the content; the header (lungs) scrolls over it, and the glass
            // of "Dein Verlauf" shows the same view.
            let nature = NaturePhoto.breathwork.resolved.forTextSize(dynamicTypeSize)
            ZStack(alignment: .top) {
                NaturePageBackground(photo: nature, size: NaturePhoto.screen(page))
                    .ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header(width: width, height: headerHeight)
                        VStack(alignment: .leading, spacing: 0) {
                            sectionTitle("Atem-Protokolle", link: "Alle anzeigen", hint: "Öffnet die Breathwork-Bibliothek mit allen Bereichen") {
                                router.show(.breathworkLibrary)
                            }
                            VStack(spacing: Metrics.cardGap) {
                                // Each card opens its area – the folder with its exercises (04.11.2026), never a session directly.
                                ForEach(BreathProtocolCard.all) { card in
                                    Button { router.show(.breathworkCategory(card.category.rawValue)) } label: { BreathProtocolCardView(card: card) }
                                        .buttonStyle(PressableCardStyle())
                                }
                            }
                            .padding(.top, 14)
                            sectionTitle("Dein Verlauf", link: "Alle Sessions", hint: "Öffnet alle gespeicherten Sessions") {
                                router.show(.history)
                            }
                            .padding(.top, 24)
                            BreathHistoryCard(summary: historySummary).padding(.top, 14)
                        }
                        .padding(.horizontal, Metrics.margin)
                        // The section starts just below the header's gold line (the photo's own composition).
                        .padding(.top, -headerHeight * (1 - Metrics.headerContentStart))
                        .padding(.bottom, 24)
                    }
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            // The page's origin is the safe area; the rendered gradient starts at the screen top above it.
            .environment(\.liquidGlassBackdrop, nature.glass(page))
            .environment(\.liquidGlassPageWidth, NaturePhoto.screen(page).width)
        }
        .referenceTimeRefresh($now)
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var historySummary: BreathworkHistorySummary {
        #if DEBUG
        // QC only: `FOCUS_QC_BREATH_HISTORY=sample` shows the filled card with sample values (layout check); release
        // builds always use the stored sessions.
        if ProcessInfo.processInfo.environment["FOCUS_QC_BREATH_HISTORY"] == "sample" {
            return BreathworkHistorySummary(completedSessions: 8, totalMinutes: 37, days: [180, 0, 300, 240, 0, 420, 360])
        }
        #endif
        return BreathworkHistorySummary(sessions: model.sessions, now: now)
    }

    /// The page title on the full-screen photograph (06.11.2026, user's decision): the waterfall shows from the top, so the
    /// former header photo (lungs and BREATHWORK baked in) gives way to the word in the app's type – same place and height,
    /// the content below keeps its position. The header photo stays for the library and area pages.
    /// The lungs of the approved header photo (`bwk-header.jpg`, 08.11.2026): only cut out, not altered. A soft elliptical
    /// edge lets the photo's dark forest around them fade out into the waterfall like a quiet halo.
    @MainActor static let lungs: UIImage? = header?.cgImage?.cropping(to: CGRect(x: 470, y: 238, width: 350, height: 316)).map { UIImage(cgImage: $0) }

    @ViewBuilder private func header(width: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 10) {
            if let lungs = Self.lungs {
                Image(uiImage: lungs).resizable().interpolation(.high)
                    .frame(width: 136, height: 136 * 316 / 350)
                    .mask(EllipticalGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.5),
                                                     .init(color: .clear, location: 1)]))
                    .padding(.bottom, 4)
            }
            Text("BREATHWORK").ref(26, .light, .title2, tracking: 9)
                .foregroundStyle(Ref.text)
                .shadow(color: .black.opacity(0.55), radius: 8, y: 1)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 20)
            Capsule().fill(LinearGradient(colors: [Ref.gold.opacity(0), Ref.gold, Ref.gold.opacity(0)], startPoint: .leading, endPoint: .trailing))
                .frame(width: 120, height: 1.5)
        }
        .frame(width: width)
        // The word sits where it stood in the header photo (≈ 55 % of its height), the lungs above it as there.
        .padding(.top, Metrics.headerDrop + height * 0.5 - (Self.lungs == nil ? 0 : 136 * 316 / 350 + 14))
        .frame(width: width, height: height + Metrics.headerDrop, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breathwork")
        .accessibilityAddTraits(.isHeader)
    }

    private func sectionTitle(_ title: String, link: String, hint: String, action: @escaping () -> Void) -> some View {
        // At accessibility sizes the link sits below the title instead of squeezing it.
        let stacked = dynamicTypeSize.isAccessibilitySize
        return (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))) {
            Text(title).ref(20, .semibold, .title3, tracking: -0.3).foregroundStyle(Ref.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if !stacked { Spacer(minLength: 8) }
            Button(action: action) {
                HStack(spacing: 5) {
                    Text(link).ref(14.5, .medium, .subheadline)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Ref.mint)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(hint)
        }
    }
}

/// Start of a breathing mode – exactly the existing paths of the mode selections: BREATH-001 through the instruction
/// gate, Classic Box with its instructions until they were completed once, Custom Box to its ready screen.
@MainActor
enum BreathworkStart {
    static func route(_ mode: BreathMode) -> AppRoute {
        switch mode {
        case .quickReset, .dailyRegulation:
            return InstructionGate.entryRoute(.breath(mode))
        case .classicBox:
            let c = BreathModeConfiguration.classicBox(.classic())
            return BoxIntro.isCompleted(c) ? .boxReady(c) : .boxInstructions(c)
        case .customBox:
            return .boxReady(.customBox(.custom()))
        case .fourSevenEight:
            // BREATH-004: one self-contained flow (introduction → mandatory instructions → ready → session).
            return .neuroDrill(FourSevenEight.drillId)
        }
    }
}

/// One card of "Atem-Protokolle": a real mode, its real duration and exercise, and the approved photo motif.
struct BreathProtocolCard: Identifiable {
    /// The area this card opens (`BreathworkCategory`); its exercises are chosen on the area page.
    let category: BreathworkCategory
    let image: String
    /// Horizontal focus of the photo (0 left … 1 right) inside the card.
    let focusX: CGFloat
    var id: String { category.rawValue }
    var title: String { category.title }
    /// The real number of exercises in the area, or "In Vorbereitung" while there is none.
    var detail: String { category.countText ?? "In Vorbereitung" }

    static let all: [BreathProtocolCard] = [
        .init(category: .quickReset, image: "bwk-quick-reset", focusX: 0.5),
        .init(category: .dailyRegulation, image: "bwk-daily-regulation", focusX: 0.62),
        .init(category: .sleepRecovery, image: "bwk-sleep-recovery", focusX: 0.5),     // the moon stays in view
        .init(category: .performanceActivation, image: "bwk-performance-activation", focusX: 0.38),
    ]
}

/// The look of the photo cards over their photo (07.11.2026: "Refined Nature Glass", approved): a light even veil, a gradient
/// from the leading edge that stays clear of the sunlit right side, and a Liquid Glass light rim (bright top, quieter sides,
/// light at the bottom edge) – the photos keep their colours and framing. 08.11.2026, "Subtle Separation" (approved): a
/// slightly brighter, finer rim and a softer, deeper shadow set the cards off the waterfall.
struct BreathCardStyle {
    /// Gradient from the leading edge behind the type (opacity at 0, 0.5 and 0.85 of the width).
    var lead: (Double, Double, Double)
    /// An even veil over the whole photo (0 = none).
    var calm: Double = 0
    /// Contour (top → bottom opacity, width) and drop shadow.
    var rim: [Gradient.Stop]
    var rimWidth: CGFloat
    var shadow: Double
    var shadowRadius: CGFloat
    var textShadow: Double

    static let standard = BreathCardStyle(lead: (0.46, 0.26, 0.04), calm: 0.06,
                                          rim: [.init(color: .white.opacity(0.34), location: 0), .init(color: .white.opacity(0.14), location: 0.5),
                                                .init(color: .white.opacity(0.24), location: 1)],
                                          rimWidth: 0.75, shadow: 0.4, shadowRadius: 18, textShadow: 0.4)

    static var current: BreathCardStyle {
        #if DEBUG
        // QC only: `FOCUS_QC_BWCARD=A` shows the look until 06.11.2026 for comparisons.
        if ProcessInfo.processInfo.environment["FOCUS_QC_BWCARD"] == "A" {
            return BreathCardStyle(lead: (0.5, 0.16, 0), rim: [.init(color: .white.opacity(0.3), location: 0),
                                                              .init(color: .white.opacity(0.08), location: 1)],
                                   rimWidth: 0.8, shadow: 0.35, shadowRadius: 10, textShadow: 0.45)
        }
        #endif
        return .standard
    }
}

private struct BreathProtocolCardView: View {
    let card: BreathProtocolCard
    private let style = BreathCardStyle.current
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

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
                    .fixedSize(horizontal: false, vertical: true)
                Text(card.detail).ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // A soft shadow under the type keeps it readable over the brighter photos (no glow, no box).
            .shadow(color: .black.opacity(style.textShadow), radius: 6, y: 1)
            #if DEBUG
            // QC only (`FOCUS_QC_BWCARD_NOTEXT=1`): the photo without the type, the reference for the contrast check.
            .opacity(ProcessInfo.processInfo.environment["FOCUS_QC_BWCARD_NOTEXT"] == "1" ? 0 : 1)
            #endif
            Spacer(minLength: 8)
            openDisc
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: BreathworkHomeView.Metrics.cardHeight, alignment: .leading)
        .background { photo }
        .clipShape(shape)
        // The photo is drawn larger than the card and only clipped visually; without this its invisible overhang would
        // catch taps meant for "Alle anzeigen" or the neighbouring card.
        .contentShape(shape)
        // Subtle Liquid Glass contour: lighter along the top edge, fading towards the bottom.
        .overlay(shape.strokeBorder(contrast == .increased
                                    ? AnyShapeStyle(Color.white.opacity(0.4))
                                    : AnyShapeStyle(LinearGradient(stops: style.rim, startPoint: .top, endPoint: .bottom)),
                                    lineWidth: contrast == .increased ? 1 : style.rimWidth))
        .shadow(color: .black.opacity(style.shadow), radius: style.shadowRadius, y: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.category.isAvailable ? "\(card.title), \(card.detail)" : "\(card.title), in Vorbereitung, noch keine Übung")
        .accessibilityHint("Öffnet den Bereich mit seinen Übungen")
        .accessibilityAddTraits(.isButton)
    }

    /// The approved photo, with a dark gradient from the left for the text (denser with Reduce Transparency or Increase
    /// Contrast); no added glow.
    private var photo: some View {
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
                let strong = contrast == .increased || reduceTransparency
                if style.calm > 0 && !strong { Color.black.opacity(style.calm) }
                LinearGradient(stops: [.init(color: .black.opacity(strong ? 0.85 : style.lead.0), location: 0),
                                       .init(color: .black.opacity(strong ? 0.6 : style.lead.1), location: 0.5),
                                       .init(color: .black.opacity(strong ? 0.35 : style.lead.2), location: 0.85)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .clipped()
        }
        .accessibilityHidden(true)
    }

    /// The mint disc of Home and Neuro Training with an arrow – the card opens a folder, it does not start a session
    /// (decorative: the whole card is the button).
    private var openDisc: some View {
        Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
            .offset(x: 1)
            .frame(width: 38, height: 38)
            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
            .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
            .accessibilityHidden(true)
    }
}

/// "Dein Verlauf" from the stored sessions: completed breathwork sessions, total breathing time (active time, pauses
/// excluded – the existing activity rule), and the breathing time of the last 7 days as bars.
struct BreathworkHistorySummary: Equatable {
    let completedSessions: Int
    let totalMinutes: Int
    /// Active breathing time per day of the last 7 days (oldest first).
    let days: [Double]
    var isEmpty: Bool { completedSessions == 0 && totalMinutes == 0 }

    init(completedSessions: Int, totalMinutes: Int, days: [Double]) {
        self.completedSessions = completedSessions; self.totalMinutes = totalMinutes; self.days = days
    }

    init(sessions: [SessionRecord], now: Date) {
        let breath = sessions.filter { BreathworkActivity.isBreathwork($0) && TrainingActivity.activeSeconds($0) > 0 }
        let seconds = breath.reduce(0) { $0 + TrainingActivity.activeSeconds($1) }
        self.init(completedSessions: breath.filter { $0.phase == .completed }.count,
                  totalMinutes: Int((seconds / 60).rounded()),
                  days: BreathworkActivity.buckets(sessions, range: .week, now: now).map(\.activeSeconds))
    }
}

private struct BreathHistoryCard: View {
    let summary: BreathworkHistorySummary
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if summary.isEmpty {
                // Premium empty state: a quiet breath mark beside calm type, vertically centred – compact enough to stay in
                // view above the tab bar; no statistics until there are sessions. Stacks at accessibility sizes.
                let stacked = dynamicTypeSize.isAccessibilitySize
                (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 16))) {
                    Image(systemName: "wind").font(.system(size: 18, weight: .light)).foregroundStyle(Ref.mint)
                        .frame(width: 46, height: 46)
                        .liquidGlass(.control, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Noch keine Atem-Sessions").ref(16, .semibold, .headline).foregroundStyle(Ref.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Nach deiner ersten Übung erscheinen hier deine Sessions und deine Atemzeit.")
                            .ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.68))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !stacked { Spacer(minLength: 0) }
                }
                .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                .padding(.horizontal, 18).padding(.vertical, 16)
                .background(alignment: .topLeading) {
                    // Gentle depth: a faint mint light behind the mark.
                    EllipticalGradient(colors: [Ref.mint.opacity(0.1), .clear], center: UnitPoint(x: 0.12, y: 0.5),
                                       startRadiusFraction: 0, endRadiusFraction: 0.45)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
            } else {
                let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                                                                 : AnyLayout(HStackLayout(spacing: 0))
                layout {
                    stat(value: "\(summary.completedSessions)", unit: nil, label: summary.completedSessions == 1 ? "Session" : "Sessions")
                    divider
                    stat(value: "\(summary.totalMinutes)", unit: "Min", label: "Gesamtzeit")
                    divider
                    BreathDayBars(days: summary.days).frame(maxWidth: .infinity).frame(height: 40)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Atemzeit der letzten 7 Tage")
                        .accessibilityValue(BreathDayBars.spoken(summary.days))
                }
                .padding(.vertical, 16).padding(.horizontal, 8)
            }
        }
        .frame(maxWidth: .infinity)
        // The glass of the Home area cards (05.11.2026), with Breathwork's faint blue from the lower edge.
        .liquidGlass(.tile, cornerRadius: BreathworkHomeView.Metrics.cardRadius, accent: Ref.blue)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 44)
            .opacity(dynamicTypeSize.isAccessibilitySize ? 0 : 1).accessibilityHidden(true)
    }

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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value)\(unit == nil ? "" : " Minuten") \(label)")
    }
}

/// Seven quiet mint bars: breathing time per day relative to the longest day; a day without breathing shows a short stub.
private struct BreathDayBars: View {
    let days: [Double]

    static func spoken(_ days: [Double]) -> String {
        let active = days.filter { $0 > 0 }.count
        return active == 0 ? "keine Atemzeit" : (active == 1 ? "an 1 Tag geatmet" : "an \(active) Tagen geatmet")
    }

    var body: some View {
        let top = max(days.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, value in
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x2FA477)], startPoint: .top, endPoint: .bottom))
                    .opacity(value > 0 ? 1 : 0.25)
                    .frame(width: 7, height: value > 0 ? max(8, 40 * value / top) : 5)
            }
        }
    }
}
#endif
