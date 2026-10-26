#if canImport(UIKit)
import SwiftUI
import FocusCore

// Reusable components of the design system. Styling lives here once; screens only compose them.

// MARK: Cards and labels

/// Dark card with a 1 pt border (Performance / Training / Chart card base).
struct FocusCard<Content: View>: View {
    var padding: CGFloat = FocusSpacing.card
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
                .strokeBorder(FocusColor.borderDefault, lineWidth: 1))
    }
}

/// Uppercase, letter-spaced card or section label ("TODAY’S FOCUS").
struct SectionLabel: View {
    let text: String
    var color: Color = FocusColor.textSecondary
    var body: some View {
        Text(text.uppercased()).focusFont(.cardLabel).foregroundStyle(color)
            .lineLimit(2).minimumScaleFactor(0.9)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Centered, letter-spaced screen title ("PROGRESS").
struct ScreenHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased()).focusFont(.screenLabel).foregroundStyle(FocusColor.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.top, FocusSpacing.s)
            .padding(.bottom, FocusSpacing.l)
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

/// Green gradient capsule with dark text (e.g. "TRAINING STARTEN →").
struct PrimaryButtonStyle: ButtonStyle {
    var showsArrow = true
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: FocusSpacing.s) {
            configuration.label.textCase(.uppercase)
            if showsArrow { Image(systemName: "arrow.right").font(.system(size: 15, weight: .semibold)) }
        }
        .focusFont(.button)
        .foregroundStyle(FocusColor.textOnAccent)
        .frame(maxWidth: .infinity, minHeight: FocusSpacing.buttonHeight)
        .background(FocusColor.primaryGradient, in: Capsule())
        .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Dark capsule with a subtle green border.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textCase(.uppercase)
            .focusFont(.button)
            .foregroundStyle(FocusColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: FocusSpacing.buttonHeight)
            .background(FocusColor.surfacePrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(FocusColor.accentMuted.opacity(0.6), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Round pause button of the training screens: dark fill, thin green ring, white icon. Static, no animation.
struct RoundPauseButton: View {
    var size: CGFloat = 86
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "pause.fill")
                .font(.system(size: size * 0.3, weight: .regular))
                .foregroundStyle(FocusColor.textPrimary)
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

    var body: some View {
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

/// "‹○›" brand mark next to the FOCUS wordmark.
struct FocusLogo: View {
    var body: some View {
        HStack(spacing: FocusSpacing.s) {
            HStack(spacing: 1) {
                Image(systemName: "chevron.left")
                Circle().strokeBorder(lineWidth: 1.6).frame(width: 8, height: 8)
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

/// Dark, photographic mountain landscape behind the greeting (decorative, static). Taken from the design reference
/// (Drafts/design-reference.png), upscaled for Retina and faded to transparent on the left, top and bottom so it
/// dissolves into the app background and never competes with the greeting.
struct MountainBackdrop: View {
    var body: some View {
        Group {
            if let image = UIImage(named: "home-mountains", in: .module, with: nil) {
                Image(uiImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: Tab bar

/// Bottom navigation: very dark background, hairline on top, small icons with labels; active item green.
struct FocusTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            item(.home, "Home", "house", "house.fill")
            item(.training, "Training", NeuroTabGlyph.name, NeuroTabGlyph.name)
            item(.breathwork, "Breathwork", "wind", "wind")
            item(.progress, "Progress", "chart.bar", "chart.bar.fill")
            item(.profile, "Profil", "person", "person.fill")
        }
        .padding(.top, FocusSpacing.xs)
        .padding(.bottom, FocusSpacing.xxs)
        .background(FocusColor.tabBar.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(FocusColor.borderSubtle).frame(height: 1) }
    }

    private func item(_ tab: AppTab, _ title: String, _ icon: String, _ activeIcon: String) -> some View {
        let active = selection == tab
        return Button { selection = tab } label: {
            VStack(spacing: 4) {
                if icon == NeuroTabGlyph.name {
                    NeuroTabGlyph().frame(width: 26, height: 24)
                } else {
                    Image(systemName: active ? activeIcon : icon).font(.system(size: 19, weight: .light)).frame(height: 24)
                }
                Text(title).focusFont(.tab)
            }
            .foregroundStyle(active ? FocusColor.accentText : FocusColor.textMuted)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
    }
}

#endif
