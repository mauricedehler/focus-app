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
                            ForEach(BreathworkCategory.allCases) { category in
                                if category.isAvailable {
                                    Button { router.show(.breathworkCategory(category.rawValue)) } label: { BreathCategoryCard(category: category) }
                                        .buttonStyle(PressableCardStyle())
                                        .accessibilityHint("Öffnet die Übungsauswahl")
                                } else {
                                    BreathCategoryCard(category: category)
                                }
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
        .accessibilityAddTraits(category.isAvailable ? .isButton : [])
    }

    @ViewBuilder private var trailing: some View {
        if category.isAvailable {
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Ref.mint)
                .frame(width: 38, height: 38)
                .liquidGlass(.control, in: Circle())
                .accessibilityHidden(true)
        } else {
            // Not a control: a dimmed outline with an hourglass – clearly different from the mint arrow.
            Image(systemName: "hourglass").font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.text.opacity(0.55))
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 0.8, dash: [2.5, 2.5])))
                .accessibilityHidden(true)
        }
    }
}

/// The exercise selection of an area: its photo with title and purpose, the startable modes (each through the existing
/// flow: instructions on first use, otherwise READY), and per exercise its introduction and its history.
struct BreathworkCategoryView: View {
    let category: BreathworkCategory
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ZStack(alignment: .top) {
            BreathworkPageBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    hero
                    VStack(alignment: .leading, spacing: 10) {
                        sectionTitle("Übungen")
                        ForEach(category.modes, id: \.self) { mode in
                            Button { router.show(BreathworkStart.route(mode)) } label: { modeRow(mode) }
                                .buttonStyle(PressableCardStyle())
                        }
                        sectionTitle("Über die Übungen").padding(.top, 18)
                        ForEach(category.drillIds, id: \.self) { drillId in aboutRow(drillId) }
                    }
                    .padding(.horizontal, BreathworkHomeView.Metrics.margin)
                    .padding(.top, 18)
                    .padding(.bottom, 32)
                }
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
        }
        .preferredColorScheme(.dark)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The area's photo across the top, fading into the page, with title and purpose on it.
    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            BreathPhotoFill(art: .of(category))
                .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.6),
                                             .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
            VStack(alignment: .leading, spacing: 4) {
                Text(category.number).ref(12, .semibold, .caption1, tracking: 1).foregroundStyle(Ref.mint)
                Text(category.title).ref(30, .semibold, .title1, tracking: -0.5).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(category.goal).ref(15, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .shadow(color: .black.opacity(0.5), radius: 8, y: 1)
            .padding(.horizontal, BreathworkHomeView.Metrics.margin)
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, minHeight: 300, alignment: .bottomLeading)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).ref(18, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
            .accessibilityAddTraits(.isHeader)
    }

    private func modeRow(_ mode: BreathMode) -> some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        return (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 12))) {
            VStack(alignment: .leading, spacing: 3) {
                Text(BreathworkCategory.modeTitle(mode)).ref(17, .semibold, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(BreathworkCategory.durationText(mode)).ref(13, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.75))
            }
            if !stacked { Spacer(minLength: 8) }
            BreathPlayDisc()
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .liquidGlass(.panel, cornerRadius: BreathworkHomeView.Metrics.cardRadius)
        .contentShape(RoundedRectangle(cornerRadius: BreathworkHomeView.Metrics.cardRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(BreathworkCategory.modeTitle(mode)), \(BreathworkCategory.durationText(mode))")
        .accessibilityHint("Startet die Übung – beim ersten Mal mit Anleitung")
        .accessibilityAddTraits(.isButton)
    }

    /// Introduction (information, preparation, safety notes) and the history of one exercise – the existing screens.
    private func aboutRow(_ drillId: String) -> some View {
        let name = drillId == BoxBreathing.drillId ? BoxBreathing.name : PhysiologicalSigh.name
        let stacked = dynamicTypeSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 10) {
            Text(name).ref(16, .semibold, .headline).foregroundStyle(Ref.text)
            (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))) {
                linkButton("Einführung", icon: "book", hint: "Öffnet die Einführung mit Sicherheitshinweisen") { router.show(.neuroDrill(drillId)) }
                linkButton("Verlauf", icon: "clock.arrow.circlepath", hint: "Öffnet die gespeicherten Sessions dieser Übung") {
                    router.show(.neuroDrillHistory(drillId))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.panel, cornerRadius: BreathworkHomeView.Metrics.cardRadius)
    }

    private func linkButton(_ title: String, icon: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .regular))
                Text(title).ref(14, .medium, .subheadline)
            }
            .foregroundStyle(Ref.mint)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .liquidGlass(.control, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint(hint)
    }
}

/// The mint start disc of Breathwork (decorative inside a card that is itself the button).
struct BreathPlayDisc: View {
    var body: some View {
        Image(systemName: "play.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
            .offset(x: 1.4)
            .frame(width: 38, height: 38)
            .background(Circle().fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x3FC48F)], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.5))
            .shadow(color: Color(hex: 0x3FC48F).opacity(0.28), radius: 6)
            .accessibilityHidden(true)
    }
}
#endif
