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
    @Environment(AppModel.self) var model
    @Environment(AppRouter.self) var router
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @State var now = Date()
    /// Counts the card and shortcut taps that opened a page – the trigger of the soft haptic (never while scrolling).
    @State var opened = 0
    /// Holds pushes back while the pop to this page is still animating (a push into that transition left a black page).
    @State private var gate = RootNavigationGate()
    /// Reports the real end of the pop back to this page (UIKit's transition coordinator).
    @State private var transitions = NavigationTransitionObserver()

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
        /// B3 (08.11.2026, approved): lungs, word and line sit 24 pt lower, the content from "Atem-Protokolle" 32 pt; on
        /// 09.11.2026 the whole block 8 pt further (approved after the device test): 32 / 40 pt – in the layout flow (the
        /// header's own height), never as an offset.
        static let headerLower: CGFloat = 32
        static let contentLower: CGFloat = 40
    }

    @MainActor static let header: UIImage? = Bundle.module.path(forResource: "bwk-header", ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }

    var body: some View {
        page
            // Only a real back navigation on the Breathwork stack itself (not the selected tab's) arms the gate, so opening
            // a page stays immediate and switching tabs never holds a tap back. On `body`, so it guards both pages.
            .onChange(of: router.paths[.breathwork]?.isEmpty ?? true) { wasEmpty, isEmpty in
                guard let pop = gate.stackChanged(wasEmpty: wasEmpty, isEmpty: isEmpty, at: RootNavigationGate.monotonicNow()) else { return }
                // Released on the confirmed end of this pop; without a running transition the gate's own fallback applies.
                transitions.observeRunningTransition(found: { if $0 { gate.confirmationExpected(for: pop) } },
                                                     finished: { gate.transitionFinished(id: pop) })
            }
            .background { NavigationTransitionAnchor(observer: transitions).frame(width: 0, height: 0).accessibilityHidden(true) }
    }

    @ViewBuilder private var page: some View {
        #if DEBUG
        // QC only (`FOCUS_QC_BW_LEGACY=1`): the photo-card page until 11.11.2026, for the side-by-side comparison.
        if ProcessInfo.processInfo.environment["FOCUS_QC_BW_LEGACY"] == "1" { legacyPage } else { alpinePage }
        #else
        alpinePage
        #endif
    }

    /// The photo-card page with the waterfall (03.–10.11.2026); replaced by `alpinePage` (11.11.2026), kept for comparison.
    private var legacyPage: some View {
        GeometryReader { page in
            let width = page.size.width
            let headerHeight = width * Metrics.headerAspect
            // The page's photograph (06.11.2026), fixed behind the content; the header (lungs) scrolls over it, and the glass
            // of "Dein Verlauf" shows the same view.
            let nature = NaturePhoto.breathwork.resolved.forTextSize(dynamicTypeSize)
            ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header(width: width, height: headerHeight)
                        VStack(alignment: .leading, spacing: 0) {
                            sectionTitle("Atem-Protokolle", link: "Alle anzeigen", hint: "Öffnet die Breathwork-Bibliothek mit allen Bereichen") {
                                navigate(haptic: false) { router.show(.breathworkLibrary) }
                            }
                            VStack(spacing: Metrics.cardGap) {
                                // Each card opens its area – the folder with its exercises (04.11.2026), never a session directly.
                                // The area without exercises opens its existing preview page (the "In Vorbereitung" state).
                                ForEach(BreathProtocolCard.all) { card in
                                    Button { navigate { router.show(.breathworkCategory(card.category.rawValue)) } } label: { BreathProtocolCardView(card: card) }
                                        .buttonStyle(BreathCardPressStyle())
                                }
                            }
                            .padding(.top, 14)
                            sectionTitle("Dein Verlauf", link: "Alle Sessions", hint: "Öffnet alle gespeicherten Sessions") {
                                navigate(haptic: false) { router.show(.history) }
                            }
                            .padding(.top, 24)
                            BreathHistoryCard(summary: historySummary, recent: recent, now: now) { mode in
                                // The existing safe entry of the mode (instructions or ready screen) – never a session start.
                                navigate { router.show(BreathworkStart.route(mode)) }
                            }
                            .padding(.top, 14)
                        }
                        .padding(.horizontal, Metrics.margin)
                        // The section starts just below the header's gold line (the photo's own composition).
                        .padding(.top, -headerHeight * (1 - Metrics.headerContentStart))
                        // The tab bar is a bottom safe-area inset: this is the room below the last card, above the bar.
                        .padding(.bottom, 28)
                    }
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(Self.qcScrollAnchor)
                .ignoresSafeArea(edges: .top)
                // The photograph (screen size) behind the scroll view, not beside it: as a sibling in a stack it made the
                // page a full screen tall from the safe-area top, the scroll view reached 62 pt below the screen and took
                // no inset for the tab bar – the end of "Dein Verlauf" stayed beneath the bar (fixed 08.11.2026).
                .background(alignment: .top) {
                    NaturePageBackground(photo: nature, size: NaturePhoto.screen(page))
                        .ignoresSafeArea()
                }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            // The page's origin is the safe area; the rendered gradient starts at the screen top above it.
            .environment(\.liquidGlassBackdrop, nature.glass(page))
            .environment(\.liquidGlassPageWidth, NaturePhoto.screen(page).width)
        }
        .referenceTimeRefresh($now)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: opened)
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    var historySummary: BreathworkHistorySummary {
        #if DEBUG
        // QC only: `FOCUS_QC_BREATH_HISTORY=sample` shows the filled card with sample values (layout check); release
        // builds always use the stored sessions.
        if ProcessInfo.processInfo.environment["FOCUS_QC_BREATH_HISTORY"] == "sample" {
            return BreathworkHistorySummary(completedSessions: 8, totalMinutes: 37, days: [180, 0, 300, 240, 0, 420, 360])
        }
        if ProcessInfo.processInfo.environment["FOCUS_QC_BREATH_HISTORY"] == "empty" {
            return BreathworkHistorySummary(sessions: [], now: now)
        }
        #endif
        return BreathworkHistorySummary(sessions: model.sessions, now: now)
    }

    var recent: BreathworkRecent.Entry? {
        #if DEBUG
        // QC only, with the sample history above: a sample entry (layout check); release builds read the stored sessions.
        switch ProcessInfo.processInfo.environment["FOCUS_QC_BREATH_HISTORY"] {
        case "sample": return BreathworkRecent.Entry(mode: .quickReset, date: now.addingTimeInterval(-86_400), completed: true)
        case "empty": return nil
        default: break
        }
        #endif
        return BreathworkRecent.lastUsed(model.sessions)
    }

    /// QC only (`FOCUS_QC_BW_SCROLL=0…1`): opens the page at that fraction of its scroll range (0 top, 1 end) for the
    /// readability checks over the falls; nil (the normal top position) otherwise and in release builds.
    static var qcScrollAnchor: UnitPoint? {
        #if DEBUG
        if let v = ProcessInfo.processInfo.environment["FOCUS_QC_BW_SCROLL"].flatMap(Double.init) { return UnitPoint(x: 0.5, y: v) }
        #endif
        return nil
    }

    /// Opens a page from the Breathwork root only: a second tap while the first page is being pushed (double tap) finds
    /// the stack no longer empty and does nothing – one tap, one page. A tap while the pop back to this page is still
    /// running is ignored as well (`RootNavigationGate`, released on the pop's confirmed end): the stack is already empty
    /// then, but a push into the running pop broke the navigation (black page, dead back button).
    func navigate(haptic: Bool = true, _ show: () -> Void) {
        guard gate.allowsPush(stackIsEmpty: router.path.isEmpty, now: RootNavigationGate.monotonicNow()) else { return }
        show()
        if haptic { opened += 1 }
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
                BreathLungsMark(image: lungs).padding(.bottom, 4)
            }
            Text("BREATHWORK").ref(26, .light, .title2, tracking: 9)
                .foregroundStyle(Ref.text)
                .shadow(color: .black.opacity(0.55), radius: 8, y: 1)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 20)
                .background { TextShade(strength: 0.3) }
            // The gold line: brightest in the middle, fading to both ends, with a faint warm light – no glow band.
            Capsule().fill(LinearGradient(stops: [.init(color: Ref.gold.opacity(0), location: 0), .init(color: Ref.gold.opacity(0.85), location: 0.3),
                                                  .init(color: Color(hex: 0xF3D9A0), location: 0.5), .init(color: Ref.gold.opacity(0.85), location: 0.7),
                                                  .init(color: Ref.gold.opacity(0), location: 1)],
                                           startPoint: .leading, endPoint: .trailing))
                .frame(width: 132, height: 1.25)
                .shadow(color: Ref.gold.opacity(0.35), radius: 3)
        }
        .frame(width: width)
        // The word sits where it stood in the header photo (≈ 55 % of its height), the lungs above it as there.
        .padding(.top, Metrics.headerDrop + Metrics.headerLower + height * 0.5 - (Self.lungs == nil ? 0 : 136 * 316 / 350 + 14))
        // The header's own height carries the content below: it starts `contentLower` further down, in the layout flow.
        .frame(width: width, height: height + Metrics.headerDrop + Metrics.contentLower, alignment: .top)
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
                .modifier(GlyphShadow())
                .accessibilityAddTraits(.isHeader)
            if !stacked { Spacer(minLength: 8) }
            Button(action: action) {
                HStack(spacing: 5) {
                    Text(link).ref(14.5, .medium, .subheadline)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Ref.mint)
                .modifier(GlyphShadow())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(hint)
        }
        // The heading row carries its own soft band (no shape behind single words): it scrolls with the row over the
        // brighter falls.
        .background { SectionShade() }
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
    /// "Framed Nature" (08.11.2026, approved with B3): a narrow petrol frame inside the card's own size and its opacity.
    var frame: CGFloat = 0
    var frameOpacity: Double = 0

    /// Framed Nature 3 pt: the photo inset by a 3 pt petrol frame, the rim reduced to a fine top light, one soft shadow.
    static let standard = BreathCardStyle(lead: (0.48, 0.32, 0.05), calm: 0.06,
                                          rim: [.init(color: .white.opacity(0.22), location: 0), .init(color: .white.opacity(0.05), location: 0.35),
                                                .init(color: .white.opacity(0.03), location: 1)],
                                          rimWidth: 0.5, shadow: 0.34, shadowRadius: 14, textShadow: 0.4, frame: 3, frameOpacity: 0.78)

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
                // Capped at AX2 so the longest name ("Performance & Activation") still breaks between words, never inside one.
                Text(card.title).ref(19, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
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
            if card.category.isAvailable { openDisc } else { previewMark }
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: BreathworkHomeView.Metrics.cardHeight, alignment: .leading)
        .background { framedPhoto(shape) }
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
        .accessibilityHint(card.category.isAvailable ? "Öffnet den Bereich mit seinen Übungen" : "Öffnet die Vorschau des Bereichs")
        .accessibilityAddTraits(.isButton)
    }

    /// The photo, or – with a frame – the photo inset by the frame on a petrol surface of the same overall size.
    @ViewBuilder private func framedPhoto(_ shape: RoundedRectangle) -> some View {
        if style.frame > 0 {
            let inner = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius - style.frame, style: .continuous)
            ZStack {
                shape.fill(Color(hex: 0x102B2E).opacity(reduceTransparency || contrast == .increased ? 1 : style.frameOpacity))
                photo.clipShape(inner)
                    .overlay(inner.strokeBorder(Color.black.opacity(0.3), lineWidth: 0.5))
                    .padding(style.frame)
            }
        } else {
            photo
        }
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
        // Optically centred (measured 08.11.2026): the symbol's ink already sits right of its box; without the former
        // 1 pt offset its centre of mass lies about 0.7 pt right of the disc centre – the point of the arrow, balanced.
        Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
            .frame(width: 38, height: 38)
            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
            .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
            .accessibilityHidden(true)
    }

    /// The area without exercises (08.11.2026): no mint start disc – a quiet neutral disc of the same size with an
    /// hourglass, since the card opens the area's preview page ("Neue Inhalte in Vorbereitung"), never an exercise. Same
    /// footprint as the disc, so the long name keeps its line and the card its height.
    private var previewMark: some View {
        let strong = reduceTransparency || contrast == .increased
        return Image(systemName: "hourglass").font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Ref.text.opacity(strong ? 1 : 0.85))
            .frame(width: 38, height: 38)
            .background(Circle().fill(Color.black.opacity(strong ? 0.7 : 0.36)))
            .overlay(Circle().strokeBorder(Color.white.opacity(strong ? 0.6 : 0.32), lineWidth: 0.75))
            .accessibilityHidden(true)
    }
}

/// Press feedback of the Breathwork cards: 0.98 over 120 ms; with Reduce Motion no scaling, only a slight dimming.
struct BreathCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A soft dark shade bound to one line of type over the photograph (08.11.2026): it scrolls with its text, so the text
/// keeps its contrast wherever the falls behind it are bright – the photo around it stays untouched. Stronger with Reduce
/// Transparency and Increase Contrast.
struct TextShade: View {
    let strength: Double
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Capsule()
            .fill(Color.black.opacity(min(0.85, strength * (contrast == .increased || reduceTransparency ? 1.35 : 1))))
            .padding(.horizontal, -16).padding(.vertical, -6)
            .blur(radius: 12)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The band behind a heading row on the photograph (09.11.2026, approved; replaces the band with a blurred capsule behind
/// each heading and link of 08.11.2026): tall, with an eased fall-off above and below, full width, so no edge or oval can
/// be seen; it scrolls with its row. Stronger with Reduce Transparency / Increase Contrast.
struct SectionShade: View {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let o = contrast == .increased || reduceTransparency ? 0.72 : 0.6
        LinearGradient(stops: [.init(color: .black.opacity(0), location: 0), .init(color: .black.opacity(o * 0.25), location: 0.14),
                               .init(color: .black.opacity(o * 0.7), location: 0.3), .init(color: .black.opacity(o), location: 0.42),
                               .init(color: .black.opacity(o), location: 0.58), .init(color: .black.opacity(o * 0.7), location: 0.7),
                               .init(color: .black.opacity(o * 0.25), location: 0.86), .init(color: .black.opacity(0), location: 1)],
                       startPoint: .top, endPoint: .bottom)
            // Across the width a slow rise towards the links on the right (75 % → 100 %) – one gradient, no spot. Masked on
            // the band itself (before the outward padding), so the band keeps its soft ends.
            .mask { LinearGradient(stops: [.init(color: .white.opacity(0.75), location: 0), .init(color: .white, location: 0.6)],
                                   startPoint: .leading, endPoint: .trailing) }
            .padding(.vertical, -40)
            .padding(.horizontal, -BreathworkHomeView.Metrics.margin)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A fine shadow that follows the letters of the headings and links themselves (09.11.2026, approved) – no shape of its
/// own behind the text.
struct GlyphShadow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(0.75), radius: 1.5, y: 0.5)
            .shadow(color: .black.opacity(0.4), radius: 5, y: 1)
    }
}

/// The approved lungs (cut out of the header photo, not altered) with a very soft warm light behind them and a finer light
/// along the bronchi: the same lungs, softly blurred and added in their centre only. Static – no breathing or pulse.
private struct BreathLungsMark: View {
    let image: UIImage
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let size = CGSize(width: 136, height: 136 * 316 / 350)
        lungs(size)
            .mask(EllipticalGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.5),
                                             .init(color: .clear, location: 1)]))
            .background {
                Ellipse()
                    .fill(RadialGradient(colors: [Ref.gold.opacity(0.13), Ref.gold.opacity(0.05), Ref.gold.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 82))
                    .frame(width: 200, height: 150)
                    .offset(y: 6)
                    .accessibilityHidden(true)
            }
            .overlay {
                if !reduceTransparency {
                    lungs(size)
                        .blur(radius: 2.5)
                        .blendMode(.plusLighter)
                        .opacity(0.22)
                        .mask(EllipticalGradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0.5), location: 0.28),
                                                         .init(color: .clear, location: 0.55)],
                                                 center: UnitPoint(x: 0.5, y: 0.42)))
                }
            }
            .accessibilityHidden(true)
    }

    private func lungs(_ size: CGSize) -> some View {
        Image(uiImage: image).resizable().interpolation(.high).frame(width: size.width, height: size.height)
    }
}

/// "Dein Verlauf" from the stored sessions: regularly completed breathwork sessions, total breathing time (active time,
/// pauses excluded – the existing activity rule; ended-early sessions add their real time but never count as completed),
/// and the breathing time of the last 7 calendar days (today last, the device's calendar and time zone) as bars.
struct BreathworkHistorySummary: Equatable {
    let completedSessions: Int
    let totalMinutes: Int
    /// Active breathing time per day of the last 7 days (oldest first).
    let days: [Double]
    /// Breathwork sessions with breathing time, completed or not – the card is empty only without any of them.
    let recordedSessions: Int
    var isEmpty: Bool { recordedSessions == 0 }

    init(completedSessions: Int, totalMinutes: Int, days: [Double], recordedSessions: Int? = nil) {
        self.completedSessions = completedSessions; self.totalMinutes = totalMinutes; self.days = days
        self.recordedSessions = recordedSessions ?? completedSessions
    }

    init(sessions: [SessionRecord], now: Date, calendar: Calendar = .current) {
        let breath = sessions.filter { BreathworkActivity.isBreathwork($0) && TrainingActivity.activeSeconds($0) > 0 }
        let seconds = breath.reduce(0) { $0 + TrainingActivity.activeSeconds($1) }
        self.init(completedSessions: breath.filter { $0.phase == .completed }.count,
                  totalMinutes: Int((seconds / 60).rounded()),
                  days: BreathworkActivity.buckets(sessions, range: .week, now: now, calendar: calendar).map(\.activeSeconds),
                  recordedSessions: breath.count)
    }
}

struct BreathHistoryCard: View {
    let summary: BreathworkHistorySummary
    /// The exercise last used (stored sessions only); nil hides the shortcut.
    let recent: BreathworkRecent.Entry?
    let now: Date
    /// The FOCUS glass of the Alpine page (11.11.2026) instead of the photo-page tile glass.
    var focusGlass = false
    let openRecent: (BreathMode) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(spacing: 0) {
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
                            .ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.72))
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
                let stacked = dynamicTypeSize.isAccessibilitySize
                let layout = stacked ? AnyLayout(VStackLayout(alignment: .center, spacing: 14)) : AnyLayout(HStackLayout(spacing: 0))
                layout {
                    stat(value: "\(summary.completedSessions)", unit: nil, label: "Abgeschlossen",
                         spoken: summary.completedSessions == 1 ? "1 abgeschlossene Session" : "\(summary.completedSessions) abgeschlossene Sessions")
                    divider
                    stat(value: "\(summary.totalMinutes)", unit: "Min", label: "Gesamtzeit",
                         spoken: "\(summary.totalMinutes) Minuten Atemzeit insgesamt")
                    divider
                    VStack(spacing: 6) {
                        BreathDayBars(days: summary.days).frame(height: 34)
                        // What the bars show, said plainly: the last seven calendar days, today on the right.
                        Text("Letzte 7 Tage").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.75))
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Atemzeit der letzten 7 Tage")
                    .accessibilityValue(BreathDayBars.spoken(summary.days))
                }
                .padding(.vertical, 16).padding(.horizontal, 8)
            }
            if let recent {
                Rectangle().fill(Color.white.opacity(0.12)).frame(height: 0.6).padding(.horizontal, 16)
                    .accessibilityHidden(true)
                recentRow(recent)
            }
        }
        .frame(maxWidth: .infinity)
        .modifier(HistoryGlass(focusGlass: focusGlass))
    }

    private struct HistoryGlass: ViewModifier {
        let focusGlass: Bool
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        func body(content: Content) -> some View {
            if focusGlass {
                content.focusLiquidGlass(.standard)
            } else {
                content
                    // A quiet dark layer between the glass and the type: the glass shows the bright falls when the card scrolls
                    // over them, the numbers and labels keep their contrast (stronger with Reduce Transparency / Increase Contrast).
                    .background(RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
                        .fill(Color.black.opacity(reduceTransparency || contrast == .increased ? 0.45 : 0.3)))
                    // The glass of the Home area cards (05.11.2026), with Breathwork's faint blue from the lower edge.
                    .liquidGlass(.tile, cornerRadius: BreathworkHomeView.Metrics.cardRadius, accent: Ref.blue)
            }
        }
    }

    /// "Zuletzt genutzt": one quiet line inside the card – it opens the exercise's existing entry, never starts it.
    private func recentRow(_ entry: BreathworkRecent.Entry) -> some View {
        let title = BreathworkRecent.title(entry.mode)
        let day = NeuroLibraryActivity.dayLabel(entry.date, now: now)
        return Button { openRecent(entry.mode) } label: {
            HStack(spacing: 12) {
                // At accessibility sizes the decorative mark gives its width to the name, which is capped at AX1 so the
                // long exercise names break between words, never inside one.
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: "arrow.counterclockwise").font(.system(size: 13, weight: .semibold)).foregroundStyle(Ref.mint)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Ref.mint.opacity(0.12)))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Zuletzt genutzt · \(day)").ref(12, .regular, .caption1).foregroundStyle(Ref.text.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(title).ref(15, .semibold, .subheadline).foregroundStyle(Ref.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ref.mint)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(BreathCardPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Zuletzt genutzt: \(title), \(day)")
        .accessibilityHint("Öffnet den Einstieg der Übung. Die Übung startet noch nicht.")
        .accessibilityAddTraits(.isButton)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 44)
            .opacity(dynamicTypeSize.isAccessibilitySize ? 0 : 1).accessibilityHidden(true)
    }

    private func stat(value: String, unit: String?, label: String, spoken: String) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).ref(30, .semibold, .title1, tracking: -0.5)
                if let unit { Text(unit).ref(16, .medium, .callout) }
            }
            .foregroundStyle(Ref.text)
            Text(label).ref(13, .regular, .footnote).foregroundStyle(Ref.text.opacity(0.75))
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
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
