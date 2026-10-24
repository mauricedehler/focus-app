import SwiftUI

// Design tokens of the "Dark Performance × Neuro Future" look, measured from Drafts/design-reference.png
// (1 pt ≈ 1.15 px of the mockup). Values marked ≈ are approximations of the rendered mockup.
// Drill stimuli (target dots, fixation cross) keep their own task colours and never use these tokens.

enum FocusColor {
    static let backgroundPrimary = Color(hex: 0x070C0A)
    static let backgroundSecondary = Color(hex: 0x0A120F)
    static let surfacePrimary = Color(hex: 0x0D1412)
    static let surfaceElevated = Color(hex: 0x202C28)
    static let surfaceSelected = Color(hex: 0x23392F)
    static let tabBar = Color(hex: 0x060C0A)

    static let borderDefault = Color(hex: 0x1B221F)
    static let borderSubtle = Color(hex: 0x111916)
    /// Radar web lines (greenish) ≈.
    static let radarLine = Color(hex: 0x2B3A33)

    /// Primary green (button gradient top → bottom).
    static let accentPrimary = Color(hex: 0x6AB98D)
    static let accentPrimaryDark = Color(hex: 0x49956B)
    /// Brighter green for fills (progress, highlighted bars) ≈.
    static let accentBright = Color(hex: 0x7FD3A8)
    /// Lightest green (data point, active tab, positive text).
    static let accentHighlight = Color(hex: 0xADF7D7)
    static let accentText = Color(hex: 0xB3EED8)
    static let accentMuted = Color(hex: 0x5D9B7B)

    /// Inactive bar gradient top → bottom ≈.
    static let barInactive = Color(hex: 0x2B3B34)
    static let barInactiveBottom = Color(hex: 0x17211D)
    static let track = Color(hex: 0x19231F)

    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0xC9D1D5)
    static let textMuted = Color(hex: 0x959BA0)
    /// Text on the green primary button ≈.
    static let textOnAccent = Color(hex: 0x0E2318)
    static let decoration = Color(hex: 0x3C4441)

    // Accent palette (Neuro Design V2). Used sparingly, at most one besides green per screen, for lines, labels and
    // small surfaces only. Sage Green = training and actions (accentPrimary).
    static let sageGreen = accentPrimary
    /// Assessments, measurement data, analysis.
    static let neuralBlue = Color(hex: 0x78A9D1)
    /// Cognitive skills, neuro visualisations.
    static let deepViolet = Color(hex: 0x9988C2)
    /// Milestones, special progress.
    static let warmGold = Color(hex: 0xC9A66B)

    static let success = Color(hex: 0x7FD3A8)
    /// Not in the reference; muted to fit the palette ≈.
    static let warning = Color(hex: 0xD9B36B)
    static let error = Color(hex: 0xD97B6B)

    static let primaryGradient = LinearGradient(colors: [accentPrimary, accentPrimaryDark], startPoint: .top, endPoint: .bottom)
}

/// Semantic colour rules (Neuro Design V3). At most one accent besides Sage Green per screen; lines, labels and small
/// surfaces only; never inside the active training (EXECUTE) screens, which keep their task stimuli.
/// Single exception: Progress, which separates training activity, assessments and cognitive development – each area is
/// marked in its own accent (small dot, icon, label/lines), never with large coloured surfaces.
/// - Sage Green: training, actions, "active", training activity, drill line art.
/// - Neural Blue: measurement, assessments, analysis (task metrics such as hits/timeouts, future measurement charts).
/// - Deep Violet: cognitive skills and the neuro model (skill web, skill tags, anatomical brain hero).
/// - Warm Gold: real milestones only (none exist yet).
enum FocusAccentRole {
    case training, measurement, cognitiveModel, milestone

    var color: Color {
        switch self {
        case .training: FocusColor.sageGreen
        case .measurement: FocusColor.neuralBlue
        case .cognitiveModel: FocusColor.deepViolet
        case .milestone: FocusColor.warmGold
        }
    }
}

/// Motion language. Short, functional, one-off; never used on EXECUTE screens. With Reduce Motion everything becomes a
/// 150 ms cross-fade (`FocusMotion.resolved`).
enum FocusMotion {
    /// Cards and buttons.
    static let press = Animation.easeOut(duration: 0.12)
    /// Instruction steps, mode selection.
    static let step = Animation.easeOut(duration: 0.25)
    /// Chart bars on first appearance.
    static let reveal = Animation.easeOut(duration: 0.35)
    /// Completion check mark.
    static let confirm = Animation.easeOut(duration: 0.4)
    static let reducedFade = Animation.easeInOut(duration: 0.15)

    static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation { reduceMotion ? reducedFade : animation }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

enum FocusSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    /// Screen side margin and gap between cards ≈ 14 pt.
    static let screen: CGFloat = 14
    static let m: CGFloat = 16
    /// Card inner padding.
    static let card: CGFloat = 18
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    static let cardRadius: CGFloat = 18
    static let buttonHeight: CGFloat = 44
}

extension View {
    /// Dark-green styling for the List-based screens (preparation, results, history, about): page background,
    /// card-coloured rows, green tint.
    func focusListStyle() -> some View {
        scrollContentBackground(.hidden)
            .background(FocusColor.backgroundPrimary.ignoresSafeArea())
            .listRowBackground(FocusColor.surfacePrimary)
            .tint(FocusColor.accentText)
    }
}

#if canImport(UIKit)
import UIKit

/// Text styles. Sizes follow the reference and scale with Dynamic Type relative to the given system style.
enum FocusFont {
    case greeting, screenLabel, cardLabel, cardTitle, trainingTitle, body, secondary, metric, metricUnit,
         statValue, statLabel, axis, button, tab

    var spec: (size: CGFloat, weight: Font.Weight, relativeTo: UIFont.TextStyle, tracking: CGFloat, monospaced: Bool) {
        switch self {
        case .greeting: (30, .semibold, .largeTitle, 0, false)
        case .screenLabel: (13, .medium, .footnote, 3, false)
        case .cardLabel: (12, .medium, .caption1, 2.5, false)
        case .cardTitle: (19, .semibold, .title3, 0, false)
        case .trainingTitle: (26, .semibold, .title1, 0, false)
        case .body: (16, .regular, .callout, 0, false)
        case .secondary: (14, .regular, .subheadline, 0, false)
        case .metric: (40, .regular, .largeTitle, 0, true)
        case .metricUnit: (22, .light, .title2, 0, false)
        case .statValue: (21, .medium, .title3, 0, true)
        case .statLabel: (12, .regular, .caption1, 0, false)
        case .axis: (12, .regular, .caption1, 0, false)
        case .button: (13, .semibold, .footnote, 1.3, false)
        case .tab: (11, .medium, .caption2, 0, false)
        }
    }
}

extension FocusFont {
    /// Point size of the style at the given Dynamic Type size.
    func pointSize(for dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        let s = spec
        return UIFontMetrics(forTextStyle: s.relativeTo).scaledValue(
            for: s.size, compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize)))
    }

    /// Rendered width of the longest word of `text` in this style (words never have to be split if this fits).
    func longestWordWidth(_ text: String, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        let font = UIFont.systemFont(ofSize: pointSize(for: dynamicTypeSize), weight: UIFont.Weight(spec.weight))
        return text.split(whereSeparator: \.isWhitespace)
            .map { ceil((String($0) as NSString).size(withAttributes: [.font: font]).width) }
            .max() ?? 0
    }
}

private extension UIFont.Weight {
    init(_ weight: Font.Weight) {
        switch weight {
        case .ultraLight: self = .ultraLight
        case .thin: self = .thin
        case .light: self = .light
        case .medium: self = .medium
        case .semibold: self = .semibold
        case .bold: self = .bold
        case .heavy: self = .heavy
        case .black: self = .black
        default: self = .regular
        }
    }
}

private struct FocusFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let style: FocusFont

    func body(content: Content) -> some View {
        let s = style.spec
        let size = style.pointSize(for: dynamicTypeSize)
        content
            .font(.system(size: size, weight: s.weight).monospacedDigit())
            .tracking(s.tracking)
    }
}

extension View {
    func focusFont(_ style: FocusFont) -> some View { modifier(FocusFontModifier(style: style)) }
}

private extension UIContentSizeCategory {
    init(_ size: DynamicTypeSize) {
        switch size {
        case .xSmall: self = .extraSmall
        case .small: self = .small
        case .medium: self = .medium
        case .large: self = .large
        case .xLarge: self = .extraLarge
        case .xxLarge: self = .extraExtraLarge
        case .xxxLarge: self = .extraExtraExtraLarge
        case .accessibility1: self = .accessibilityMedium
        case .accessibility2: self = .accessibilityLarge
        case .accessibility3: self = .accessibilityExtraLarge
        case .accessibility4: self = .accessibilityExtraExtraLarge
        case .accessibility5: self = .accessibilityExtraExtraExtraLarge
        @unknown default: self = .large
        }
    }
}

/// App-wide UIKit appearance for system containers (navigation bars, lists, alerts) in the dark-green palette.
@MainActor
public enum FocusAppearance {
    public static func apply() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(FocusColor.backgroundPrimary)
        nav.shadowColor = UIColor(FocusColor.borderSubtle)
        nav.titleTextAttributes = [.foregroundColor: UIColor.white, .kern: 1.5,
                                   .font: UIFont.systemFont(ofSize: 15, weight: .semibold)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(FocusColor.accentText)
    }
}
#endif
