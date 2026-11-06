#if canImport(UIKit)
import SwiftUI
import FocusCore

/// FOCUS Breathwork Library ("Alle anzeigen", 03.11.2026): the four areas as photo cards in the Breathwork design.
/// Quick Reset and Daily Regulation open their exercise selection; Sleep & Recovery and Performance & Activation have no
/// implemented protocol yet and show a quiet, non-interactive empty state – no start, no invented exercise or duration.
struct BreathworkLibraryView: View {
    @Environment(AppRouter.self) private var router

    /// The library starts a little higher in the header photo than the main page, so the four areas have room.
    static let contentStart: CGFloat = 0.6

    var body: some View {
        GeometryReader { page in
            let width = page.size.width
            let headerHeight = width * BreathworkHomeView.Metrics.headerAspect
            ZStack(alignment: .top) {
                BreathworkPageBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        BreathworkHeaderPhoto(width: width, height: headerHeight)
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Alle Bereiche").ref(20, .semibold, .title3, tracking: -0.3).foregroundStyle(Ref.text)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.bottom, 2)
                            // Every area opens its page (04.11.2026); areas without exercises show their empty state there – the
                            // arrow never starts a session.
                            ForEach(BreathworkCategory.allCases) { category in
                                Button { router.show(.breathworkCategory(category.rawValue)) } label: { BreathCategoryCard(category: category) }
                                    .buttonStyle(PressableCardStyle())
                                    .accessibilityHint(category.isAvailable ? "Öffnet die Übungsauswahl" : "Öffnet den Bereich – noch keine Übungen")
                            }
                        }
                        .padding(.horizontal, BreathworkHomeView.Metrics.margin)
                        .padding(.top, -headerHeight * (1 - Self.contentStart))
                        .padding(.bottom, 32)
                    }
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }
        }
        .preferredColorScheme(.dark)
        // The system back button floats over the photo (as on the Neuro area pages) – swipe back keeps working.
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The page tone of Breathwork: the header photo's lower edge deepening into the app's green-black.
struct BreathworkPageBackground: View {
    var body: some View {
        LinearGradient(stops: [.init(color: BreathworkHomeView.Metrics.pageTop, location: 0),
                               .init(color: BreathworkHomeView.Metrics.pageTop, location: 0.36),
                               .init(color: BreathworkHomeView.Metrics.pageBottom, location: 0.85)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

/// The approved Breathwork header photo (lungs and BREATHWORK are part of it), fading softly into the page.
struct BreathworkHeaderPhoto: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Group {
            if let image = BreathworkHomeView.header {
                Image(uiImage: image).resizable().interpolation(.high).frame(width: width, height: height)
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.7),
                                                 .init(color: .white.opacity(0.45), location: 0.86), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
            } else {
                Color.clear.frame(width: width, height: height)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breathwork")
        .accessibilityAddTraits(.isHeader)
    }
}

/// Photo motif of an area and the photo framing inside its card.
struct BreathCategoryArt {
    let image: String
    /// Framing (0 … 1) when the photo is wider / taller than the card.
    let focusX: CGFloat
    let focusY: CGFloat

    static func of(_ category: BreathworkCategory) -> BreathCategoryArt {
        switch category {
        case .quickReset: .init(image: "bwk-quick-reset", focusX: 0.5, focusY: 0.42)
        case .dailyRegulation: .init(image: "bwk-daily-regulation", focusX: 0.6, focusY: 0.45)
        case .sleepRecovery: .init(image: "bwk-sleep-recovery", focusX: 0.62, focusY: 0.5)
        case .performanceActivation: .init(image: "bwk-performance-activation", focusX: 0.5, focusY: 0.5)
        }
    }

    @MainActor private static var cache: [String: UIImage] = [:]
    @MainActor static func load(_ name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        let image = Bundle.module.path(forResource: name, ofType: "jpg").flatMap { UIImage(contentsOfFile: $0) }
        cache[name] = image
        return image
    }
}

/// The natural photo filling a card (aspect fill with framing), with a dark gradient from the left for the type –
/// denser with Reduce Transparency or Increase Contrast; no added glow.
struct BreathPhotoFill: View {
    let art: BreathCategoryArt
    var dim: Double = 0
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Color(hex: 0x0B1A17)
                if let image = BreathCategoryArt.load(art.image) {
                    let scale = max(g.size.width / image.size.width, g.size.height / image.size.height)
                    let w = image.size.width * scale, h = image.size.height * scale
                    Image(uiImage: image).resizable().interpolation(.high)
                        .frame(width: w, height: h)
                        .offset(x: -(w - g.size.width) * art.focusX, y: -(h - g.size.height) * art.focusY)
                        .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                }
                let strong = contrast == .increased || reduceTransparency
                LinearGradient(stops: [.init(color: .black.opacity(strong ? 0.85 : 0.55 + dim), location: 0),
                                       .init(color: .black.opacity(strong ? 0.6 : 0.2 + dim), location: 0.55),
                                       .init(color: .black.opacity(strong ? 0.35 : dim), location: 0.9)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .clipped()
        }
        .accessibilityHidden(true)
    }
}

/// One area of the library: number, title, purpose and the number of exercises on the photo; a mint arrow to the
/// exercise selection, or – without an implemented protocol – a quiet "In Vorbereitung" label (not interactive).
private struct BreathCategoryCard: View {
    let category: BreathworkCategory
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))) {
            VStack(alignment: .leading, spacing: 3) {
                Text(category.number).ref(11, .semibold, .caption1, tracking: 1).foregroundStyle(Ref.text.opacity(0.75))
                Text(category.title).ref(19, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(category.goal).ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                Text(category.countText ?? "In Vorbereitung · noch keine Übung").ref(12, .medium, .footnote)
                    .foregroundStyle(category.isAvailable ? Ref.mint : Ref.text.opacity(0.6))
                    .padding(.top, 3)
            }
            .shadow(color: .black.opacity(0.45), radius: 6, y: 1)
            if !stacked { Spacer(minLength: 8) }
            trailing
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
        .background { BreathPhotoFill(art: .of(category), dim: category.isAvailable ? 0 : 0.18) }
        .clipShape(shape)
        // The photo is drawn larger than the card; the tap area is the visible card only.
        .contentShape(shape)
        .overlay(shape.strokeBorder(contrast == .increased
                                    ? AnyShapeStyle(Color.white.opacity(0.4))
                                    : AnyShapeStyle(LinearGradient(colors: [Color.white.opacity(0.3), Color.white.opacity(0.08)],
                                                                   startPoint: .top, endPoint: .bottom)),
                                    lineWidth: contrast == .increased ? 1 : 0.8))
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.isAvailable
                            ? "\(category.number). \(category.title): \(category.goal), \(category.countText ?? "")"
                            : "\(category.number). \(category.title): \(category.goal). Noch keine Übung, in Vorbereitung")
        .accessibilityAddTraits(.isButton)
    }

    /// The mint arrow to the area page (the same on all four areas).
    private var trailing: some View {
        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Ref.mint)
            .frame(width: 38, height: 38)
            .liquidGlass(.control, in: Circle())
            .accessibilityHidden(true)
    }
}

/// The exercise selection of an area: its photo with title and purpose, the startable modes (each through the existing
/// flow: instructions on first use, otherwise READY), and per exercise its introduction and its history.
/// Premium polish (04.11.2026): a calmer photo header, dark glass exercise cards with fine contours and a mint duration
/// accent, and one "Über die Übungen" card in the same style.
struct BreathworkCategoryView: View {
    let category: BreathworkCategory
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast

    enum Metrics {
        /// Header height including the status bar, relative to the screen width (≈ 315 pt on a 402 pt iPhone).
        static let heroAspect: CGFloat = 0.78
        static let cardHeight: CGFloat = 84
        static let cardGap: CGFloat = 12
    }

    var body: some View {
        GeometryReader { page in
            ZStack(alignment: .top) {
                BreathworkPageBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        hero(height: max(290, page.size.width * Metrics.heroAspect), top: page.safeAreaInsets.top)
                        VStack(alignment: .leading, spacing: Metrics.cardGap) {
                            sectionTitle("Übungen")
                            if let upcoming = category.upcoming {
                                upcomingCard(upcoming)                       // no exercise yet: no start, no history
                            } else {
                                ForEach(category.modes, id: \.self) { mode in
                                    Button { router.show(BreathworkStart.route(mode)) } label: { modeRow(mode) }
                                        .buttonStyle(PressableCardStyle())
                                }
                                sectionTitle("Über die Übungen").padding(.top, 20)
                                aboutCard
                            }
                        }
                        .padding(.horizontal, BreathworkHomeView.Metrics.margin)
                        .padding(.top, 22)
                        .padding(.bottom, 36)
                    }
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }
        }
        .preferredColorScheme(.dark)
        // The system back button floats over the photo; back by edge swipe or button. The page itself stays steady sideways.
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .steadySideways()
    }

    /// The area's photo across the top with a long, soft fade into the page tone; number, title and purpose sit on the
    /// darkened lower part of the photo.
    private func hero(height: CGFloat, top: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            // The photo keeps the sharpness of the approved headers (≈ 1.8 px per point): a flatter motif (the wide
            // evening and activation strips) covers the upper part of the header and fades into the page.
            GeometryReader { g in
                BreathPhotoFill(art: heroArt)
                    .frame(height: min(g.size.height, Self.photoHeight(category)))
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.55),
                                                 .init(color: .white.opacity(0.5), location: 0.8), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
            }
            // Quiet shade under the type – the same page tone, no added light.
            LinearGradient(colors: [.clear, BreathworkHomeView.Metrics.pageTop.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text(category.number).ref(12, .semibold, .caption1, tracking: 2.5).foregroundStyle(Ref.mint)
                    Capsule().fill(LinearGradient(colors: [Ref.mint.opacity(0.8), Ref.mint.opacity(0)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 44, height: 1.5)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Bereich \(category.number)")
                Text(category.title).ref(32, .semibold, .title1, tracking: -0.6).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(category.goal).ref(15.5, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .shadow(color: .black.opacity(0.45), radius: 8, y: 1)
            .padding(.horizontal, BreathworkHomeView.Metrics.margin)
            .padding(.bottom, 4)
            // Large text grows the header downwards – never up under the status bar and the back button.
            .padding(.top, top + 64)
        }
        .frame(maxWidth: .infinity, minHeight: height, alignment: .bottomLeading)
    }

    /// The area's motif framed for the taller header: the sunrise stays in view on Quick Reset (the library cards keep
    /// their approved framing).
    private var heroArt: BreathCategoryArt {
        let art = BreathCategoryArt.of(category)
        switch category {
        case .quickReset: return BreathCategoryArt(image: art.image, focusX: 0.8, focusY: art.focusY)
        case .sleepRecovery: return BreathCategoryArt(image: art.image, focusX: 0.663, focusY: art.focusY)       // the moon in view, clear of the status bar
        case .performanceActivation: return BreathCategoryArt(image: art.image, focusX: 0.57, focusY: art.focusY) // the sun in the clouds
        case .dailyRegulation: return art
        }
    }

    /// Height of the photo in the header: the motif's pixel height at ≈ 1.8 px/pt (no visible upscaling).
    @MainActor static func photoHeight(_ category: BreathworkCategory) -> CGFloat {
        guard let image = BreathCategoryArt.load(BreathCategoryArt.of(category).image) else { return .infinity }
        return image.size.height * image.scale / 1.8
    }

    /// The empty state of an area without exercises: the same glass, contour and depth as the exercise cards, a quiet
    /// mint mark, calm type – read as one element by VoiceOver. Not a control: nothing starts here.
    private func upcomingCard(_ upcoming: (title: String, text: String)) -> some View {
        let shape = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
        let stacked = dynamicTypeSize.isAccessibilitySize
        return (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(alignment: .top, spacing: 16))) {
            Image(systemName: category == .sleepRecovery ? "moon.stars" : "sunrise").font(.system(size: 17, weight: .light))
                .foregroundStyle(Ref.mint)
                .frame(width: 46, height: 46)
                .liquidGlass(.control, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(upcoming.title).ref(17, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(upcoming.text).ref(14, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.72))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !stacked { Spacer(minLength: 0) }
        }
        .padding(.horizontal, 20).padding(.vertical, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topLeading) {
            // Gentle depth: a faint mint light behind the mark.
            EllipticalGradient(colors: [Ref.mint.opacity(0.1), .clear], center: UnitPoint(x: 0.1, y: 0.3),
                               startRadiusFraction: 0, endRadiusFraction: 0.5)
                .accessibilityHidden(true)
        }
        .liquidGlass(.panel, cornerRadius: BreathworkHomeView.Metrics.cardRadius)
        .overlay(shape.strokeBorder(contour, lineWidth: contrast == .increased ? 1 : 0.7))
        .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(upcoming.title). \(upcoming.text)")
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).ref(19, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)
            .accessibilityAddTraits(.isHeader)
    }

    /// Fine glass contour, lighter along the top edge (stronger with Increase Contrast).
    private var contour: AnyShapeStyle {
        contrast == .increased ? AnyShapeStyle(Color.white.opacity(0.4))
            : AnyShapeStyle(LinearGradient(colors: [Color.white.opacity(0.22), Ref.mint.opacity(0.06)], startPoint: .top, endPoint: .bottom))
    }

    private func modeRow(_ mode: BreathMode) -> some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
        return (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 14))) {
            VStack(alignment: .leading, spacing: 6) {
                Text(BreathworkCategory.modeTitle(mode)).ref(17, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 5) {
                    Image(systemName: "clock").font(.system(size: 11, weight: .medium)).accessibilityHidden(true)
                    Text(BreathworkCategory.durationText(mode)).ref(13, .medium, .subheadline)
                }
                .foregroundStyle(Ref.mint.opacity(0.9))
            }
            if !stacked { Spacer(minLength: 8) }
            BreathPlayDisc(diameter: 44)
        }
        .padding(.leading, 20).padding(.trailing, 16).padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: Metrics.cardHeight, alignment: .leading)
        .liquidGlass(.panel, cornerRadius: BreathworkHomeView.Metrics.cardRadius)
        .overlay(shape.strokeBorder(contour, lineWidth: contrast == .increased ? 1 : 0.7))
        .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(BreathworkCategory.modeTitle(mode)), \(BreathworkCategory.durationText(mode))")
        .accessibilityHint("Startet die Übung – beim ersten Mal mit Anleitung")
        .accessibilityAddTraits(.isButton)
    }

    /// One card for all exercises of the area: per exercise its name with "Einführung" (information, preparation, safety
    /// notes) and "Verlauf" (saved sessions) – the existing screens.
    private var aboutCard: some View {
        let shape = RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(category.drillIds.enumerated()), id: \.element) { index, drillId in
                if index > 0 {
                    Rectangle().fill(Color.white.opacity(0.1)).frame(height: 0.6).padding(.vertical, 14).accessibilityHidden(true)
                }
                aboutRow(drillId)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.panel, cornerRadius: BreathworkHomeView.Metrics.cardRadius)
        .overlay(shape.strokeBorder(contour, lineWidth: contrast == .increased ? 1 : 0.7))
        .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
    }

    private func aboutRow(_ drillId: String) -> some View {
        let name = BreathMode.allCases.first { $0.drillId == drillId }?.drillName ?? PhysiologicalSigh.name
        let stacked = dynamicTypeSize > .xxLarge
        return VStack(alignment: .leading, spacing: 10) {
            Text(name).ref(16, .semibold, .headline).foregroundStyle(Ref.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))) {
                linkButton("Einführung", icon: "book", hint: "Öffnet die Einführung mit Sicherheitshinweisen") { router.show(.neuroDrill(drillId)) }
                linkButton("Verlauf", icon: "clock.arrow.circlepath", hint: "Öffnet die gespeicherten Sessions dieser Übung") {
                    router.show(.neuroDrillHistory(drillId))
                }
            }
        }
    }

    /// A quiet mint outline button (at least 44 pt tall).
    private func linkButton(_ title: String, icon: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 13, weight: .regular)).accessibilityHidden(true)
                Text(title).ref(14, .medium, .subheadline)
            }
            .foregroundStyle(Ref.mint)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Capsule().fill(Ref.mint.opacity(0.07)))
            .overlay(Capsule().strokeBorder(Ref.mint.opacity(contrast == .increased ? 0.7 : 0.35), lineWidth: 0.8))
            .contentShape(Capsule())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityHint(hint)
    }
}

/// The mint start disc of Breathwork (decorative inside a card that is itself the button).
struct BreathPlayDisc: View {
    var diameter: CGFloat = 38

    var body: some View {
        Image(systemName: "play.fill").font(.system(size: diameter * 0.34, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
            .offset(x: diameter * 0.037)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
            .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
            .accessibilityHidden(true)
    }
}
#endif
