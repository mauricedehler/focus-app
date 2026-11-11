#if canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Breathwork "Alpine Calm" (11.11.2026, design sketch "Atemfokus – Ruhe"): the Home mountain photograph with a calmer
// treatment, the FOCUS header, the large organic breathing orb in one glass card, the four breathing areas as glass cards
// and "Dein Verlauf" from the stored sessions. One material – the shared FOCUS glass (`focusLiquidGlass`).
//
// Real data only: the orb card shows the exercise last used (or Daily Regulation), its real duration and – only where the
// exercise fixes them – its real inhale and exhale; its button opens the exercise's existing safe entry (instructions or
// ready screen), never a session. The orb's motion is ambient: it never paces, counts or simulates a breath.

extension BreathworkHomeView {
    enum Alpine {
        static let margin: CGFloat = 18
        /// The main peak stands this far below the safe-area top: just below the subtitle, so header and title stand on
        /// the sky (over the snow they fell to 2:1) and the mountain fills the open space above the orb card, as on Home.
        static let peakOffset: CGFloat = 186
        /// The open space between the subtitle and the orb card, where the mountain shows.
        static let heroTop: CGFloat = 118
        static let ink = Color(hex: 0x091319)
        static let orb: CGFloat = 196
    }

    var alpinePage: some View {
        GeometryReader { page in
            let screen = NaturePhoto.screen(page)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    alpineHeader
                    alpineIntro.padding(.top, 16)
                    // The orb only moves while this page is on top – never under a pushed page or during its transition.
                    BreathAlpineHero(hero: BreathAlpineHero.Content(recent: recent), active: router.path.isEmpty) { mode in
                        navigate { router.show(BreathworkStart.route(mode)) }
                    }
                    .padding(.top, dynamicTypeSize.isAccessibilitySize ? 26 : Alpine.heroTop)
                    BreathAlpineHeading(title: "Atembereiche", link: "Alle anzeigen", hint: "Öffnet die Breathwork-Bibliothek mit allen Bereichen") {
                        navigate(haptic: false) { router.show(.breathworkLibrary) }
                    }
                    .padding(.top, 26)
                    categoryGrid.padding(.top, 10)
                    BreathAlpineHeading(title: "Dein Verlauf", link: "Alle Sessions", hint: "Öffnet alle gespeicherten Sessions") {
                        navigate(haptic: false) { router.show(.history) }
                    }
                    .padding(.top, 24)
                    // The exercise last used already leads the orb card – the history card shows the statistics only.
                    BreathAlpineHistoryCard(summary: historySummary, now: now)
                        .padding(.top, 10)
                }
                .padding(.horizontal, Alpine.margin)
                .padding(.top, page.safeAreaInsets.top + 4)
                .padding(.bottom, 28)
                // The photograph scrolls with the page (11.11.2026): the mountain always stays between the title and the orb
                // card, so no heading or link below ever passes over its bright snow; further down the page is its calm ink.
                .background(alignment: .top) {
                    BreathAlpineBackground(screen: screen, safeTop: page.safeAreaInsets.top)
                        .frame(width: screen.width, height: screen.height)
                }
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(Self.qcScrollAnchor)
            .ignoresSafeArea(edges: .top)
            // Behind the scrolling page: the sky's own tone above (pull-down bounce), the page's ink below.
            .background {
                LinearGradient(colors: [SummitHomeBackground.skyTop, Alpine.ink, Alpine.ink], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            }
        }
        .referenceTimeRefresh($now)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: opened)
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var alpineHeader: some View {
        HStack(alignment: .center) {
            HStack(spacing: 13) {
                Text("FOCUS").focusType(14, .regular, .footnote, tracking: 7.5).foregroundStyle(.white)
                Capsule().fill(LinearGradient(colors: [Ref.mint, Ref.mint.opacity(0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 74, height: 2)
                    .accessibilityHidden(true)
            }
            .modifier(SummitGlyphShadow())
            .accessibilityElement(children: .ignore).accessibilityLabel("Focus")
            Spacer()
            Button { router.selectedTab = .profile } label: {
                Image(systemName: "person").font(.system(size: 18, weight: .light)).foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .focusLiquidGlass(.standard, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profil")
        }
        .padding(.leading, 6)
    }

    private var alpineIntro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Breathwork").focusType(34, .semibold, .largeTitle, tracking: -0.4).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text("Atemtechniken für Fokus, Regulation und Stresskontrolle.").italic().focusType(16, .regular, .callout)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .modifier(SummitGlyphShadow())
        .padding(.leading, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var categoryGrid: some View {
        let all = BreathworkCategory.allCases
        // Two cards per row with equal heights (one per row at accessibility sizes).
        let perRow = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(Array(stride(from: 0, to: all.count, by: perRow)), id: \.self) { start in
                GridRow {
                    ForEach(all[start..<min(start + perRow, all.count)]) { category in
                        // Each card opens its area (the folder with its exercises); the area without exercises opens its
                        // preview page.
                        Button { navigate { router.show(.breathworkCategory(category.rawValue)) } } label: {
                            BreathAlpineCategoryCard(category: category).frame(maxHeight: .infinity)
                        }
                        .buttonStyle(BreathCardPressStyle())
                    }
                }
            }
        }
    }
}

// MARK: - Background

/// Breathwork's own photograph "Alpine Stillness" (12.11.2026, approved: `BreathworkBackgroundAlpine`, unchanged), placed
/// like the Home photograph – full screen width, its peak `peakOffset` below the safe-area top – under the calmer
/// treatment: a light dim at the top for the header, deepening into the page's ink below the mountain so the cards rest
/// on a quiet ground. Above the picture its own sky tone continues to the screen edge.
struct BreathAlpineBackground: View {
    let screen: CGSize
    let safeTop: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @MainActor static let image: UIImage? = UIImage(named: "BreathworkBackgroundAlpine", in: .module, compatibleWith: nil)
    /// The main peak's height in the picture (measured on the approved file: 455 of 1672 px).
    static let peak: CGFloat = 0.272
    /// At accessibility sizes the large title and subtitle reach far down: the peak stands below them (as on Home), so
    /// the subtitle never lies on the snow.
    static let accessibilityPeakOffset: CGFloat = 470
    /// The picture's top row (#184A71) and a slightly deeper tone of the same sky for the screen top.
    static let skyEdge = Color(hex: 0x184A71)
    static let skyTop = Color(hex: 0x154266)

    var body: some View {
        let strong = contrast == .increased || reduceTransparency
        photo
            .overlay {
                // The new picture's bright morning clouds sit behind the subtitle: a little more dim in that band only
                // (0.16–0.27 of the screen), lighter again over the peak, so its light stays visible.
                LinearGradient(stops: [.init(color: .black.opacity(strong ? 0.3 : 0.16), location: 0),
                                       .init(color: .black.opacity(strong ? 0.46 : 0.34), location: 0.16),
                                       .init(color: .black.opacity(strong ? 0.52 : 0.42), location: 0.25),
                                       .init(color: .black.opacity(strong ? 0.36 : 0.2), location: 0.33),
                                       .init(color: BreathworkHomeView.Alpine.ink.opacity(strong ? 0.7 : 0.5), location: 0.45),
                                       .init(color: BreathworkHomeView.Alpine.ink.opacity(0.94), location: 0.72),
                                       .init(color: BreathworkHomeView.Alpine.ink, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// The picture at full screen width in its own aspect ratio (never distorted), clipped to the screen.
    private var photo: some View {
        ZStack(alignment: .top) {
            BreathworkHomeView.Alpine.ink
            if let image = Self.image {
                let height = screen.width * image.size.height / image.size.width
                let offset = dynamicTypeSize.isAccessibilitySize ? Self.accessibilityPeakOffset : BreathworkHomeView.Alpine.peakOffset
                let top = safeTop + offset - height * Self.peak
                if top > 0 {
                    LinearGradient(colors: [Self.skyTop, Self.skyEdge], startPoint: .top, endPoint: .bottom)
                        .frame(width: screen.width, height: top + 1)
                }
                Image(uiImage: image).resizable().interpolation(.high)
                    .frame(width: screen.width, height: height)
                    .offset(y: top)
            }
        }
        .frame(width: screen.width, height: screen.height, alignment: .top)
        .clipped()
    }
}

// MARK: - Orb card

/// The glass card with the breathing orb: the exercise's name and real duration in the orb, its real inhale and exhale
/// beside it where the exercise fixes them, and the mint button of Home that opens its existing entry.
struct BreathAlpineHero: View {
    struct Content: Equatable {
        let mode: BreathMode
        /// "Zuletzt genutzt" when the exercise comes from the stored sessions.
        let eyebrow: String
        let title: String
        let duration: String
        /// Real inhale / exhale of the exercise – nil where they are not fixed (Custom Box, 4-7-8 with its two timings).
        let inhale: String?
        let exhale: String?

        init(recent: BreathworkRecent.Entry?) {
            let mode = recent?.mode ?? .dailyRegulation
            self.mode = mode
            eyebrow = recent == nil ? "Atemübung" : "Zuletzt genutzt"
            title = BreathworkCategory.modeTitle(mode)
            duration = BreathworkCategory.durationText(mode)
            switch mode {
            case .quickReset, .dailyRegulation:
                // The physiological sigh: two inhales through the nose, one long exhale (no fixed seconds – the user's pace).
                inhale = "2× Nase"; exhale = "lang"
            case .classicBox:
                let p = BoxPattern.classic
                inhale = "\(Int(p.inhaleMs / 1000)) s"; exhale = "\(Int(p.exhaleMs / 1000)) s"
            case .customBox, .fourSevenEight:
                inhale = nil; exhale = nil
            }
        }
    }

    let hero: Content
    var active = true
    let open: (BreathMode) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        VStack(spacing: 14) {
            if stacked {
                BreathAlpineOrb(diameter: 150, active: active)
                    .frame(maxWidth: .infinity)
                    .overlay { RefPlayButton(diameter: 46, label: "\(hero.title) öffnen") { open(hero.mode) } }
                text(centered: false)
                if let inhale = hero.inhale, let exhale = hero.exhale {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Einatmen: \(inhale)")
                        Text("Ausatmen: \(exhale)")
                    }
                    .focusType(15, .regular, .subheadline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ZStack {
                    HStack(spacing: 0) {
                        side("Einatmen", hero.inhale)
                        Spacer(minLength: BreathworkHomeView.Alpine.orb)
                        side("Ausatmen", hero.exhale)
                    }
                    BreathAlpineOrb(diameter: BreathworkHomeView.Alpine.orb, active: active)
                        .overlay { text(centered: true).frame(width: BreathworkHomeView.Alpine.orb * 0.6).offset(y: -2) }
                        .overlay(alignment: .bottom) {
                            RefPlayButton(diameter: 46, label: "\(hero.title) öffnen") { open(hero.mode) }.offset(y: 8)
                        }
                }
                .padding(.bottom, 8)
            }
        }
        .padding(.horizontal, 14).padding(.top, 16).padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .focusLiquidGlass(.prominent)
    }

    private func text(centered: Bool) -> some View {
        VStack(spacing: 3) {
            Text(hero.eyebrow).focusType(13, .regular, .subheadline).foregroundStyle(.white)
            Text(hero.title).focusType(19, .semibold, .title3, tracking: -0.3).foregroundStyle(.white)
                .multilineTextAlignment(centered ? .center : .leading)
                .lineLimit(centered ? 2 : nil).minimumScaleFactor(centered ? 0.8 : 1)
                .fixedSize(horizontal: false, vertical: true)
            Text(hero.duration).focusType(14, .regular, .subheadline).foregroundStyle(.white)
        }
        .frame(maxWidth: centered ? nil : .infinity, alignment: centered ? .center : .leading)
        .modifier(SummitGlyphShadow())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(hero.eyebrow): \(hero.title), \(hero.duration)"
                            + (hero.inhale.map { ", Einatmen \($0)" } ?? "") + (hero.exhale.map { ", Ausatmen \($0)" } ?? ""))
    }

    @ViewBuilder private func side(_ label: String, _ value: String?) -> some View {
        VStack(spacing: 6) {
            Image(systemName: "lungs").font(.system(size: 24, weight: .ultraLight))
            Text(label).focusType(14, .regular, .subheadline)
            if let value { Text(value).focusType(15, .semibold, .subheadline) }
        }
        .foregroundStyle(.white)
        .modifier(SummitGlyphShadow())
        .frame(width: 66)
        .opacity(value == nil ? 0 : 1)
        // Spoken with the exercise in the orb's label.
        .accessibilityHidden(true)
    }
}

/// The organic breathing orb of the sketch: a soft mint light, two fine rings and four slowly swaying organic lines.
/// Ambient only – the lines sway a few degrees over 20–30 s, the orb never grows or shrinks, so it can never be read as a
/// breathing pace. Time-driven (no repeating animation), at most 20 frames per second, paused with Reduce Motion, while
/// the page is not on screen and while another page is pushed over it.
struct BreathAlpineOrb: View {
    let diameter: CGFloat
    var active = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var visible = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || !visible || !active)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
            ZStack {
                Circle().fill(RadialGradient(colors: [Color(hex: 0x123A36).opacity(0.55), Ref.mint.opacity(0.1), .clear],
                                             center: .center, startRadius: 4, endRadius: diameter * 0.56))
                Circle().stroke(.white.opacity(0.2), lineWidth: 0.8).padding(diameter * 0.02)
                Circle().stroke(Ref.mint.opacity(0.18), lineWidth: 0.8).padding(diameter * 0.075)
                layer(phase: 0, amplitude: 0.07, color: Ref.mint, opacity: 0.7, turn: 16 * sway(t, 24))
                layer(phase: 1.3, amplitude: 0.1, color: Color(hex: 0xBDE8EB), opacity: 0.55, turn: -20 * sway(t, 29, 1))
                layer(phase: 2.4, amplitude: 0.06, color: .white, opacity: 0.4, turn: 14 * sway(t, 21, 2))
                layer(phase: 3.6, amplitude: 0.08, color: Ref.mint, opacity: 0.45, turn: -11 * sway(t, 33, 3))
                // A soft dark core: the lines fade where they cross behind the exercise's name, so the type keeps its contrast.
                Circle().fill(RadialGradient(stops: [.init(color: BreathworkHomeView.Alpine.ink.opacity(0.62), location: 0),
                                                     .init(color: BreathworkHomeView.Alpine.ink.opacity(0.55), location: 0.66),
                                                     .init(color: BreathworkHomeView.Alpine.ink.opacity(0), location: 1)],
                                             center: .center, startRadius: 0, endRadius: diameter * 0.47))
            }
            .shadow(color: reduceTransparency ? .clear : Ref.mint.opacity(0.25), radius: 14)
            .frame(width: diameter, height: diameter)
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .accessibilityHidden(true)
    }

    /// A slow sway between -1 and 1 over `period` seconds.
    private func sway(_ t: Double, _ period: Double, _ phase: Double = 0) -> Double { sin(t * 2 * .pi / period + phase) }

    /// One organic line: a faint translucent surface, the line itself and – without Reduce Transparency – its soft glow.
    private func layer(phase: Double, amplitude: CGFloat, color: Color, opacity: Double, turn: Double) -> some View {
        let shape = BreathAlpineOrbLine(phase: phase, amplitude: amplitude)
        return ZStack {
            shape.fill(color.opacity(opacity * 0.08))
            if !reduceTransparency {
                shape.stroke(color.opacity(opacity * 0.6), lineWidth: 5).blur(radius: 4)
            }
            shape.stroke(color.opacity(opacity), lineWidth: 1.3)
        }
        .rotationEffect(.degrees(turn))
    }
}

/// One closed organic line of the orb: a circle modulated by two slow waves.
struct BreathAlpineOrbLine: Shape {
    let phase: Double
    let amplitude: CGFloat

    func path(in rect: CGRect) -> Path {
        let size = min(rect.width, rect.height), center = CGPoint(x: rect.midX, y: rect.midY), base = size * 0.39
        var path = Path()
        for step in 0...180 {
            let a = CGFloat(step) / 180 * 2 * .pi
            let r = base * (1 + amplitude * sin(3 * a + phase) + amplitude * 0.45 * sin(5 * a - phase))
            let p = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
            step == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Areas

/// One breathing area as a glass tile (11.11.2026, in the language of the Home area tiles): a drawn badge top left, the
/// chevron top right, a small drawn scene of the area in the upper right (`BreathAlpineAreaArt`), name and real number of
/// exercises (or "In Vorbereitung") at the bottom. The tile opens the area, never a session.
struct BreathAlpineCategoryCard: View {
    let category: BreathworkCategory
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    static func symbol(_ category: BreathworkCategory) -> String {
        switch category {
        case .quickReset: "wind"
        case .dailyRegulation: "leaf"
        case .sleepRecovery: "moon"
        case .performanceActivation: "bolt"
        }
    }

    var body: some View {
        let detail = category.countText ?? "In Vorbereitung"
        let on = category.isAvailable
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                // The drawn badge of the Home tiles: a glass disc, a fine light ring, the symbol in white to mint.
                Image(systemName: Self.symbol(category)).font(.system(size: 18, weight: .light))
                    .foregroundStyle(LinearGradient(colors: on ? [.white, Ref.mint] : [.white.opacity(0.92), Ref.mint.opacity(0.6)],
                                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                    .shadow(color: reduceTransparency ? .clear : Ref.mint.opacity(on ? 0.5 : 0.3), radius: 5)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(LinearGradient(colors: [.white.opacity(on ? 0.15 : 0.08), .white.opacity(0.02)],
                                                             startPoint: .top, endPoint: .bottom)))
                    .overlay(Circle().strokeBorder(LinearGradient(colors: [(on ? Ref.mint : .white).opacity(0.65), .white.opacity(0.08)],
                                                                  startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.8))
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 14)
            VStack(alignment: .leading, spacing: 2) {
                // Capped at AX2 like the photo cards, so "Performance & Activation" breaks between words, never inside one.
                Text(category.title).focusType(15, .semibold, .subheadline).foregroundStyle(.white)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail).focusType(12.5, .regular, .caption1).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .modifier(SummitGlyphShadow())
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 124, maxHeight: .infinity, alignment: .topLeading)
        // The drawn scene sits in the upper right, beside the badge and above the type.
        .background(alignment: .topTrailing) {
            BreathAlpineAreaArt(category: category).frame(height: 70).padding(.top, 10).padding(.horizontal, 1)
        }
        .focusLiquidGlass(.standard)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(on ? "\(category.title), \(detail)" : "\(category.title), in Vorbereitung, noch keine Übung")
        .accessibilityHint(on ? "Öffnet den Bereich mit seinen Übungen" : "Öffnet die Vorschau des Bereichs")
        .accessibilityAddTraits(.isButton)
    }
}

/// The small drawn scene of an area (decorative, static): Quick Reset flowing wind over a ridge, Daily Regulation an even
/// breathing wave over a calm horizon, Sleep & Recovery the moon with a few stars above a dark ridge, Performance &
/// Activation light rising behind a summit. Mint and white only; it fades out towards the badge and the type.
struct BreathAlpineAreaArt: View {
    let category: BreathworkCategory

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * w, y: y * h) }
            func ridge(_ pts: [(CGFloat, CGFloat)], _ colors: [Color], top: CGFloat) {
                var p = Path(); p.move(to: pt(pts[0].0, 1)); for q in pts { p.addLine(to: pt(q.0, q.1)) }; p.addLine(to: pt(pts.last!.0, 1)); p.closeSubpath()
                ctx.fill(p, with: .linearGradient(Gradient(colors: colors), startPoint: pt(0, top), endPoint: pt(0, 1)))
                var line = Path(); line.move(to: pt(pts[0].0, pts[0].1)); for q in pts.dropFirst() { line.addLine(to: pt(q.0, q.1)) }
                ctx.stroke(line, with: .color(.white.opacity(0.22)), lineWidth: 0.6)
            }
            func glow(_ c: CGPoint, _ r: CGFloat, _ color: Color, _ o: Double) {
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                         with: .radialGradient(Gradient(colors: [color.opacity(o), color.opacity(0)]), center: c, startRadius: 0, endRadius: r))
            }
            let slate = [Color(hex: 0x8FB0C8).opacity(0.42), Color(hex: 0x2B4A62).opacity(0.12)]
            switch category {
            case .quickReset:
                ridge([(0.35, 0.95), (0.55, 0.62), (0.66, 0.72), (0.82, 0.5), (1, 0.66)], slate, top: 0.5)
                for (k, y) in [CGFloat(0.22), 0.36, 0.5].enumerated() {
                    var p = Path(); p.move(to: pt(0.4 + CGFloat(k) * 0.05, y))
                    p.addCurve(to: pt(1, y - 0.06), control1: pt(0.6, y - 0.14), control2: pt(0.8, y + 0.1))
                    ctx.stroke(p, with: .linearGradient(Gradient(colors: [Ref.mint.opacity(0), Ref.mint.opacity(0.55 - Double(k) * 0.12), .white.opacity(0.1)]),
                                                        startPoint: pt(0.4, 0), endPoint: pt(1, 0)),
                               style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
            case .dailyRegulation:
                glow(pt(0.74, 0.62), 0.3 * w, .white, 0.16)
                ridge([(0.3, 0.92), (0.5, 0.74), (0.7, 0.8), (0.9, 0.68), (1, 0.74)], slate, top: 0.66)
                // An even breathing wave: equal rise and fall, no counted rhythm.
                var wave = Path()
                for i in 0...60 {
                    let x = 0.38 + 0.62 * CGFloat(i) / 60, y = 0.36 - 0.12 * sin(CGFloat(i) / 60 * 2 * .pi * 1.5)
                    i == 0 ? wave.move(to: pt(x, y)) : wave.addLine(to: pt(x, y))
                }
                ctx.stroke(wave, with: .linearGradient(Gradient(colors: [Ref.mint.opacity(0), Ref.mint.opacity(0.65), .white.opacity(0.25)]),
                                                       startPoint: pt(0.38, 0), endPoint: pt(1, 0)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            case .sleepRecovery:
                let moon = pt(0.76, 0.44)
                glow(moon, min(0.16 * w, 0.4 * h), .white, 0.2)
                var disc = Path(ellipseIn: CGRect(x: moon.x - 9, y: moon.y - 9, width: 18, height: 18))
                disc = disc.subtracting(Path(ellipseIn: CGRect(x: moon.x - 4, y: moon.y - 12, width: 18, height: 18)))
                ctx.fill(disc, with: .color(.white.opacity(0.85)))
                for (x, y, r) in [(0.5, 0.2, 1.1), (0.6, 0.42, 0.8), (0.92, 0.16, 1.0), (0.88, 0.5, 0.7), (0.45, 0.48, 0.7)] as [(CGFloat, CGFloat, CGFloat)] {
                    ctx.fill(Path(ellipseIn: CGRect(x: x * w - r, y: y * h - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.75)))
                }
                ridge([(0.35, 0.96), (0.55, 0.76), (0.68, 0.82), (0.86, 0.66), (1, 0.76)],
                      [Color(hex: 0x1C3346).opacity(0.7), Color(hex: 0x0B1824).opacity(0.2)], top: 0.66)
            case .performanceActivation:
                let sun = pt(0.72, 0.74)
                glow(sun, 0.34 * w, Ref.mint, 0.22)
                for k in 0..<7 {
                    let a = CGFloat.pi * (1.05 + CGFloat(k) * 0.15)
                    var ray = Path(); ray.move(to: CGPoint(x: sun.x + cos(a) * 16, y: sun.y + sin(a) * 16))
                    ray.addLine(to: CGPoint(x: sun.x + cos(a) * 34, y: sun.y + sin(a) * 34))
                    ctx.stroke(ray, with: .color(.white.opacity(0.28)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
                }
                ridge([(0.34, 0.98), (0.56, 0.62), (0.64, 0.7), (0.74, 0.5), (0.86, 0.66), (1, 0.6)], slate, top: 0.5)
                var snow = Path(); snow.move(to: pt(0.7, 0.56)); snow.addLine(to: pt(0.74, 0.5)); snow.addLine(to: pt(0.78, 0.56)); snow.addLine(to: pt(0.74, 0.55)); snow.closeSubpath()
                ctx.fill(snow, with: .color(.white.opacity(0.6)))
            }
        }
        .opacity(category.isAvailable ? 1 : 0.75)
        // Fades out towards the badge on the left and the type below.
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0.18), .init(color: .white, location: 0.5)], startPoint: .leading, endPoint: .trailing)
                .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.7), .init(color: .clear, location: 1)],
                                     startPoint: .top, endPoint: .bottom))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - History

/// "Dein Verlauf" on the Alpine page (11.11.2026): the stored breathwork sessions only – completed sessions and total
/// breathing time with a small mark each, and the breathing time of the last 7 calendar days as bars with their weekday,
/// today highlighted. A quiet breathing line runs through the background (decorative). Empty: a calm invitation, no figures.
struct BreathAlpineHistoryCard: View {
    let summary: BreathworkHistorySummary
    let now: Date
    var calendar: Calendar = .current
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        Group {
            if summary.isEmpty {
                (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 16))) {
                    Image(systemName: "wind").font(.system(size: 18, weight: .light)).foregroundStyle(Ref.mint)
                        .frame(width: 46, height: 46)
                        .focusLiquidGlass(.standard, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Noch keine Atem-Sessions").focusType(16, .semibold, .headline).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Nach deiner ersten Übung erscheinen hier deine Sessions und deine Atemzeit.")
                            .focusType(13, .regular, .subheadline).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !stacked { Spacer(minLength: 0) }
                }
                .padding(.horizontal, 18).padding(.vertical, 16)
                .accessibilityElement(children: .combine)
            } else {
                (stacked ? AnyLayout(VStackLayout(alignment: .center, spacing: 14)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 0))) {
                    stat(symbol: "checkmark.circle", value: "\(summary.completedSessions)", unit: nil, label: "Abgeschlossen",
                         spoken: summary.completedSessions == 1 ? "1 abgeschlossene Session" : "\(summary.completedSessions) abgeschlossene Sessions")
                    divider
                    stat(symbol: "clock", value: "\(summary.totalMinutes)", unit: "Min", label: "Gesamtzeit",
                         spoken: "\(summary.totalMinutes) Minuten Atemzeit insgesamt")
                    divider
                    week.frame(maxWidth: .infinity)
                }
                .padding(.top, 16).padding(.bottom, 14).padding(.horizontal, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .bottom) { if !summary.isEmpty { breathLine } }
        .focusLiquidGlass(.standard)
    }

    /// A slow breathing curve across the lower edge of the card – decorative, behind the figures.
    private var breathLine: some View {
        Canvas { ctx, size in
            var p = Path()
            for i in 0...80 {
                let t = CGFloat(i) / 80, y = size.height * (0.55 - 0.3 * sin(t * 2 * .pi * 1.25) * (0.6 + 0.4 * t))
                i == 0 ? p.move(to: CGPoint(x: t * size.width, y: y)) : p.addLine(to: CGPoint(x: t * size.width, y: y))
            }
            ctx.stroke(p, with: .linearGradient(Gradient(colors: [Ref.mint.opacity(0), Ref.mint.opacity(0.3), Ref.mint.opacity(0.08)]),
                                                startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)), lineWidth: 1.2)
        }
        .frame(height: 46)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var week: some View {
        let top = max(summary.days.max() ?? 0, 1)
        let names = BreathAlpineWeekdays.labels(now: now, calendar: calendar)
        return HStack(alignment: .bottom, spacing: dynamicTypeSize.isAccessibilitySize ? 10 : 3) {
            ForEach(Array(summary.days.enumerated()), id: \.offset) { i, value in
                let today = i == summary.days.count - 1
                VStack(spacing: 5) {
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0x8CF0C4), Color(hex: 0x2FA477)], startPoint: .top, endPoint: .bottom))
                        .opacity(value > 0 ? 1 : 0.28)
                        .frame(width: 7, height: value > 0 ? max(8, 38 * value / top) : 5)
                        .shadow(color: today && value > 0 && !reduceTransparency ? Ref.mint.opacity(0.6) : .clear, radius: 5)
                    // Capped at xxLarge: seven short day labels side by side never run into each other; VoiceOver reads the
                    // whole week as one value.
                    Text(names[i]).focusType(10.5, today ? .semibold : .regular, .caption2)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .foregroundStyle(today ? Ref.mint : .white)
                        .lineLimit(1).fixedSize()
                }
                .frame(minWidth: 13)
            }
        }
        .frame(height: 62, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Atemzeit der letzten 7 Tage, heute rechts")
        .accessibilityValue(BreathAlpineHistoryCard.spoken(summary.days))
    }

    static func spoken(_ days: [Double]) -> String {
        let active = days.filter { $0 > 0 }.count
        return active == 0 ? "keine Atemzeit" : (active == 1 ? "an 1 Tag geatmet" : "an \(active) Tagen geatmet")
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.6, height: 50)
            .padding(.bottom, 6)
            .opacity(dynamicTypeSize.isAccessibilitySize ? 0 : 1).accessibilityHidden(true)
    }

    private func stat(symbol: String, value: String, unit: String?, label: String, spoken: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 13, weight: .regular)).foregroundStyle(Ref.mint)
                .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).focusType(28, .semibold, .title1, tracking: -0.5)
                if let unit { Text(unit).focusType(15, .medium, .callout) }
            }
            .foregroundStyle(.white)
            Text(label).focusType(12.5, .regular, .footnote).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .modifier(SummitGlyphShadow())
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}

/// A section heading on the page: title left, the mint link right (below the title at accessibility sizes).
struct BreathAlpineHeading: View {
    let title: String
    let link: String
    let hint: String
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))) {
            HStack(spacing: 10) {
                if !stacked { Capsule().fill(Ref.mint).frame(width: 3, height: 18).accessibilityHidden(true) }
                Text(title).focusType(19, .semibold, .title3).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            if !stacked { Spacer(minLength: 8) }
            Button(action: action) {
                HStack(spacing: 5) {
                    Text(link).focusType(14.5, .medium, .subheadline)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(hint)
        }
        .modifier(SummitGlyphShadow())
        .padding(.leading, 4)
    }
}
#endif
