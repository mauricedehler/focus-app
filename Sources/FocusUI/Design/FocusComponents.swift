#if canImport(UIKit)
import SwiftUI
import FocusCore

// Reusable components of the design system. Styling lives here once; screens only compose them.

// MARK: Cards and labels

/// V5 card material: a very dark green-black surface with a soft light from the top, a 1 pt hairline and a faint inner
/// rim at the top edge. No drop shadow on black, no glass behind text.
struct FocusCardSurface: ViewModifier {
    var cornerRadius: CGFloat = FocusRadius.card

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(LinearGradient(stops: [.init(color: FocusColor.surfaceTop, location: 0),
                                               .init(color: FocusColor.surfacePrimary, location: 0.6)],
                                       startPoint: .top, endPoint: .bottom), in: shape)
            .overlay(shape.strokeBorder(FocusColor.hairline, lineWidth: 1))
            .overlay(shape.inset(by: 1).strokeBorder(
                LinearGradient(colors: [FocusColor.rimLight, .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
    }
}

extension View {
    func focusCardSurface(cornerRadius: CGFloat = FocusRadius.card) -> some View {
        modifier(FocusCardSurface(cornerRadius: cornerRadius))
    }
}

/// Standard card (Performance / Training / Chart card base) in the V5 material.
struct FocusCard<Content: View>: View {
    var padding: CGFloat = FocusSpacing.card
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusCardSurface()
    }
}

/// Card or section label in sentence case ("Heute im Fokus"). V5: no capitals, no letter spacing.
struct SectionLabel: View {
    let text: String
    var color: Color = FocusColor.textSecondary
    var body: some View {
        Text(text).focusFont(.eyebrow).foregroundStyle(color)
            // Long single words ("Trainingsaktivität") shrink slightly at the largest sizes instead of being truncated (D-020).
            .lineLimit(2).minimumScaleFactor(0.75).allowsTightening(true)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Left-aligned title of a tab root ("Fortschritt"), like the V5 reference.
struct ScreenHeader: View {
    let title: String
    var body: some View {
        Text(title).focusFont(.screenTitle).foregroundStyle(FocusColor.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.top, FocusSpacing.s)
            .padding(.bottom, FocusSpacing.xs)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Quiet empty state inside a card.
struct EmptyStateNote: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xxs) {
            Text(title).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
            Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: Buttons

/// Whole-card button: a very short, subtle press feedback (none with Reduce Motion).
struct PressableCardStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Primary action (V5): green gradient capsule, sentence case, a faint inner top highlight, 120 ms press.
struct PrimaryButtonStyle: ButtonStyle {
    var showsArrow = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: FocusSpacing.xs) {
            configuration.label
            if showsArrow { Image(systemName: "arrow.right").font(.system(size: FocusIconSize.regular, weight: .semibold)) }
        }
        .focusFont(.button)
        .foregroundStyle(FocusColor.textOnAccent)
        .frame(maxWidth: .infinity, minHeight: FocusSpacing.buttonHeight)
        .background(FocusColor.primaryGradient, in: Capsule())
        .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.3), .clear], startPoint: .top, endPoint: .center),
                                        lineWidth: 1))
        .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
        .opacity(configuration.isPressed ? 0.88 : 1)
        .animation(FocusMotion.resolved(FocusMotion.press, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Secondary action (V5): dark capsule with a hairline, sentence case.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .focusFont(.button)
            .foregroundStyle(FocusColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: FocusSpacing.buttonHeight)
            .background(FocusColor.surfaceElevated.opacity(0.6), in: Capsule())
            .overlay(Capsule().strokeBorder(FocusColor.hairline, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Round pause button of the training screens: dark fill, thin green ring, white icon. Static, no animation.
/// EXECUTE chrome – frozen values (`TrainingChrome`).
struct RoundPauseButton: View {
    var size: CGFloat = 86
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "pause.fill")
                .font(.system(size: size * 0.3, weight: .regular))
                .foregroundStyle(TrainingChrome.textPrimary)
                .frame(width: size, height: size)
                .background(FocusColor.backgroundPrimary, in: Circle())
                .overlay(Circle().strokeBorder(FocusColor.accentPrimary.opacity(0.85), lineWidth: 1.5))
                .shadow(color: FocusColor.accentPrimary.opacity(0.25), radius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Pause")
    }
}

// MARK: Progress and selection

/// Thin horizontal progress bar (capsule track + fill). `value` nil = empty track (no value available).
struct ProgressTrack: View {
    let value: Double?
    var height: CGFloat = 5
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(FocusColor.track)
                if let value {
                    Capsule().fill(FocusColor.accentBright).frame(width: g.size.width * min(1, max(0, value)))
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

extension ActivityRange {
    var displayName: String {
        switch self {
        case .week: String(localized: "Woche")
        case .month: String(localized: "Monat")
        case .threeMonths: String(localized: "3 Monate")
        case .year: String(localized: "Jahr")
        }
    }
}

/// Segmented capsule (Woche / Monat / 3 Monate / Jahr).
struct TimeRangeSelector: View {
    @Binding var selection: ActivityRange
    var ranges: [ActivityRange] = ActivityRange.allCases
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize { compactMenu } else { segments }
    }

    /// Accessibility text sizes: four segments no longer fit without splitting words, so the range becomes a menu (D-001).
    private var compactMenu: some View {
        Menu {
            Picker("Zeitraum", selection: $selection) {
                ForEach(ranges, id: \.self) { Text($0.displayName).tag($0) }
            }
        } label: {
            HStack(spacing: FocusSpacing.xs) {
                Text(selection.displayName).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                Spacer(minLength: FocusSpacing.xs)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: FocusIconSize.small, weight: .semibold))
                    .foregroundStyle(FocusColor.textSecondary)
            }
            .padding(.horizontal, FocusSpacing.m)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(FocusColor.surfacePrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        }
        .accessibilityLabel("Zeitraum: \(selection.displayName)")
    }

    private var segments: some View {
        HStack(spacing: 0) {
            ForEach(ranges, id: \.self) { range in
                Button { selection = range } label: {
                    Text(range.displayName)
                        .focusFont(.secondary)
                        .foregroundStyle(selection == range ? FocusColor.textPrimary : FocusColor.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 35)
                        .background(selection == range ? FocusColor.surfaceSelected : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == range ? .isSelected : [])
            }
        }
        .padding(3)
        .background(FocusColor.surfacePrimary, in: Capsule())
        .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: Charts

/// Empty radar web for the seven skills of the attention model: rings, spokes and labels only.
/// Deliberately no values, no data points, no filled area and no numeric scale until validated measures exist.
struct SkillRadarWeb: View {
    let labels: [String]

    var body: some View {
        GeometryReader { g in
            let size = min(g.size.width, g.size.height)
            let center = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let radius = size * 0.34
            ZStack {
                ForEach(1...4, id: \.self) { ring in
                    polygon(center: center, radius: radius * CGFloat(ring) / 4)
                        .stroke(FocusAccentRole.cognitiveModel.color.opacity(ring == 4 ? 0.35 : 0.18), lineWidth: 1)
                }
                Path { p in
                    for i in labels.indices { p.move(to: center); p.addLine(to: point(i, center, radius)) }
                }
                .stroke(FocusAccentRole.cognitiveModel.color.opacity(0.18), lineWidth: 1)
                ForEach(labels.indices, id: \.self) { i in
                    Text(labels[i])
                        .focusFont(.statLabel)
                        .foregroundStyle(FocusColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(width: 104)
                        .position(point(i, center, radius + size * 0.12))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fähigkeitsmodell: " + labels.joined(separator: ", ") + ". Noch keine Werte.")
    }

    private func angle(_ i: Int) -> Double {
        let count = Double(max(labels.count, 1))
        let step: Double = 2 * Double.pi / count
        return Double(i) * step - Double.pi / 2
    }

    private func point(_ i: Int, _ c: CGPoint, _ r: CGFloat) -> CGPoint {
        let a = angle(i)
        let dx: CGFloat = r * CGFloat(cos(a))
        let dy: CGFloat = r * CGFloat(sin(a))
        return CGPoint(x: c.x + dx, y: c.y + dy)
    }

    private func polygon(center: CGPoint, radius: CGFloat) -> Path {
        Path { p in
            for i in labels.indices {
                let pt = point(i, center, radius)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
        }
    }
}

// MARK: Brand and decoration

/// The fixation mark (D-010): a small Sage Green dot inside a fine ring – the one recurring brand element (logo, active
/// tab, newest session, today in the chart, status chip). Never used on training (EXECUTE) screens, so it can never be
/// mistaken for a drill target.
struct FixationMark: View {
    enum Size { case regular, small, logo }
    var size: Size = .regular
    var color: Color = FocusColor.sageGreen

    private var metrics: (ring: CGFloat, dot: CGFloat) {
        switch size {
        case .regular: (14, 6)
        case .small: (10, 4)
        case .logo: (11, 4.5)
        }
    }

    var body: some View {
        ZStack {
            Circle().strokeBorder(color.opacity(0.45), lineWidth: 1)
            Circle().fill(color).frame(width: metrics.dot, height: metrics.dot)
        }
        .frame(width: metrics.ring, height: metrics.ring)
        .accessibilityHidden(true)
    }
}

/// "‹◉›" brand mark next to the FOCUS wordmark: the open circle of the reference now holds the fixation dot (D-010).
struct FocusLogo: View {
    var body: some View {
        HStack(spacing: FocusSpacing.s) {
            HStack(spacing: 2) {
                Image(systemName: "chevron.left")
                FixationMark(size: .logo, color: FocusColor.accentText)
                Image(systemName: "chevron.right")
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(FocusColor.accentText)
            Text("FOCUS").focusFont(.screenLabel).foregroundStyle(FocusColor.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus")
    }
}

/// Home background (D-010, variant A "Blickfeld"): five static isopter-like ellipses (0.5 pt hairlines, Sage Green
/// 22 % → 8 %) around a fixation point, fading out to the left and to the bottom so the greeting stays calm. Replaces
/// the photographic mountain backdrop. No motion, no glow.
struct GazeFieldBackdrop: View {
    /// Fixation point relative to the view.
    var focus = UnitPoint(x: 0.72, y: 0.52)

    var body: some View {
        GeometryReader { g in
            let c = CGPoint(x: g.size.width * focus.x, y: g.size.height * focus.y)
            ZStack {
                Canvas { ctx, _ in
                    for (i, r) in [16.0, 34, 56, 82, 112].enumerated() {
                        let rect = CGRect(x: c.x - r * 1.25 - r * 0.08, y: c.y - r + r * 0.04, width: r * 2.5, height: r * 2)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(FocusColor.sageGreen.opacity(0.22 - Double(i) * 0.035)),
                                   lineWidth: 0.5)
                    }
                    var axes = Path()
                    axes.move(to: CGPoint(x: c.x - 160, y: c.y)); axes.addLine(to: CGPoint(x: g.size.width, y: c.y))
                    axes.move(to: CGPoint(x: c.x, y: 0)); axes.addLine(to: CGPoint(x: c.x, y: g.size.height))
                    ctx.stroke(axes, with: .color(FocusColor.sageGreen.opacity(0.08)), lineWidth: 0.5)
                }
                .mask(LinearGradient(stops: [.init(color: .clear, location: 0.15), .init(color: .white, location: 0.65)],
                                     startPoint: .leading, endPoint: .trailing))
                .mask(LinearGradient(stops: [.init(color: .white, location: 0.55), .init(color: .clear, location: 1)],
                                     startPoint: .top, endPoint: .bottom))
                FixationMark().position(c)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: Tab bar

/// Bottom navigation (V5, five areas): a light, translucent dark bar with a hairline on top, small line icons with
/// 10 pt labels; active item in light green with the fixation dot.
struct FocusTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            item(.home, "Home", "house", "house.fill")
            item(.training, "Training", NeuroTabGlyph.name, NeuroTabGlyph.name)
            item(.breathwork, "Breathwork", "wind", "wind")
            item(.progress, "Fortschritt", "chart.bar", "chart.bar.fill")
            item(.profile, "Profil", "person", "person.fill")
        }
        .padding(.horizontal, FocusSpacing.xxs)
        .padding(.top, 6)
        .background {
            // Content scrolls softly underneath; Reduce Transparency makes the material opaque automatically.
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                FocusColor.tabBar.opacity(0.82)
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) { Rectangle().fill(FocusColor.hairline).frame(height: 0.5) }
    }

    private func item(_ tab: AppTab, _ title: String, _ icon: String, _ activeIcon: String) -> some View {
        let active = selection == tab
        return Button { selection = tab } label: {
            VStack(spacing: 3) {
                // V7.2: icons 21 pt regular (active semibold and filled where SF Symbols has a fill), labels 10.5 pt.
                if icon == NeuroTabGlyph.name {
                    NeuroTabGlyph(lineWidth: active ? 1.8 : 1.45).frame(width: 25, height: 23)
                } else {
                    Image(systemName: active ? activeIcon : icon).font(.system(size: 21, weight: active ? .semibold : .regular))
                        .frame(height: 23)
                }
                // Five labels: the longest ("Breathwork") may shrink slightly instead of being truncated. Active state:
                // dot (shape), colour and a semibold label (D4) – never colour alone.
                Text(title).focusFont(.tab).fontWeight(active ? .semibold : .medium).lineLimit(1).minimumScaleFactor(0.75)
                    .padding(.horizontal, 3)                     // keeps a gap between neighbouring labels at xLarge
            }
            .foregroundStyle(active ? FocusColor.accentText : FocusColor.textMuted)
            .frame(maxWidth: .infinity, minHeight: 44)
            // Active tab: the fixation dot above the icon – state is shown by shape, not by colour alone (D-010).
            .overlay(alignment: .top) {
                if active { Circle().fill(FocusColor.sageGreen).frame(width: 4, height: 4).offset(y: -6) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Like the system tab bar: labels stop growing at xLarge; larger sizes use the Large Content Viewer (D-001).
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityShowsLargeContentViewer { Label(title, systemImage: activeIcon == NeuroTabGlyph.name ? "eye" : activeIcon) }
        .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
    }
}

#endif
