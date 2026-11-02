import SwiftUI

// Design tokens. FOCUS V5 (Drafts/design-reference-v5.webp, docs/design/FOCUS_V5_PHASE_A.md): Premium Neuroscience ×
// Dark Luxury – quiet type in sentence case, compact cards with a fine hairline and soft top light, no glow.
// Drill stimuli (target dots, fixation cross) keep their own task colours and never use these tokens; the chrome of the
// running training (EXECUTE) uses the frozen `TrainingChrome` values, so V5 changes never reach it.

enum FocusColor {
    static let backgroundPrimary = Color(hex: 0x070C0A)
    static let backgroundSecondary = Color(hex: 0x0A120F)
    static let surfacePrimary = Color(hex: 0x0D1412)
    /// V5 card light: top of the card gradient (`focusCardSurface`) above `surfacePrimary`.
    static let surfaceTop = Color(hex: 0x111A17)
    static let surfaceElevated = Color(hex: 0x14201B)
    static let surfaceSelected = Color(hex: 0x23392F)
    static let tabBar = Color(hex: 0x060C0A)

    /// Card borders. Increased Contrast: clearly visible edge (D-006).
    static let borderDefault = Color(hex: 0x1B221F, increasedContrast: 0x3A4741)
    static let borderSubtle = Color(hex: 0x111916, increasedContrast: 0x2B3532)
    /// V5 hairline: white 8 % (Increased Contrast 24 %) – card and bar edges.
    static let hairline = Color(white: 1, opacity: 0.08, increasedContrastOpacity: 0.24)
    /// Inner top edge of a card: light catching the rim.
    static let rimLight = Color.white.opacity(0.05)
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

    /// Resting chart bar (D-002): 3.5 : 1 on `surfacePrimary`, meets WCAG 1.4.11 for graphical objects.
    static let chartBarRest = Color(hex: 0x5B7065, increasedContrast: 0x7A8580)
    /// Chart grid lines: recessive, only to read the scale.
    static let chartGrid = Color(hex: 0x111916)
    static let track = Color(hex: 0x19231F)

    /// V5 warm off-white (16.6 : 1 on `surfacePrimary`).
    static let textPrimary = Color(hex: 0xF1F3EF)
    /// 8.4 : 1 on `surfacePrimary`, 7.6 : 1 on `surfaceElevated`.
    static let textSecondary = Color(hex: 0xA6B1AA)
    /// Tertiary text. Brief value #76847C lifted to #86928B so small text stays ≥ 4.5 : 1 on every surface
    /// (5.7 : 1 on `surfacePrimary`, 5.2 : 1 on `surfaceElevated`); Increased Contrast lifts it further.
    static let textMuted = Color(hex: 0x86928B, increasedContrast: 0xC3CCC6)
    static let textTertiary = textMuted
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

    // Hero surfaces (Today's Focus card, illustration stage, trash header) – formerly literal hex values in views.
    /// Today's Focus surface: top → middle → base (base = vignette colour under the text).
    static let heroTop = Color(hex: 0x13221B)
    static let heroMiddle = Color(hex: 0x0E1814)
    static let heroBase = Color(hex: 0x0C1311)
    /// V7.1 hero: deep turquoise card body (diagonal) and the light colour of the space behind the brain.
    static let heroDeepTop = Color(hex: 0x123128)
    static let heroDeepMiddle = Color(hex: 0x0B1B17)
    static let heroDeepBase = Color(hex: 0x08130F)
    static let heroLight = Color(hex: 0x2FB58A)
    /// V7.1b: very faint warm reflection in the hero light (echoes the brain's golden points; decorative only).
    static let heroWarm = Color(hex: 0xE8A24A)
    /// V7.1 start button: luminous mint with dark text (contrast ≥ 7 : 1 at the top, ≥ 4.5 : 1 at the bottom, tested).
    static let ctaTop = Color(hex: 0x78F2CC)
    static let ctaBottom = Color(hex: 0x2FB58A)
    static let ctaText = Color(hex: 0x04241A)
    /// V7.2 week strip: weekday initials (quiet, tracked) and future days.
    static let weekdayLabel = Color(hex: 0x7E918A)
    /// V7.3 training list: card body and the icon tile (same turquoise family as the hero, quieter).
    static let listTop = Color(hex: 0x0F1C18)
    static let listBase = Color(hex: 0x0B1512)
    static let tileTop = Color(hex: 0x1F4A3D)
    static let tileBase = Color(hex: 0x10261F)
    /// Illustration stage (`NeuroHeroBackdrop`) top-leading → bottom-trailing.
    static let stageTop = Color(hex: 0x0F1A16)
    static let stageBottom = Color(hex: 0x0A110E)
    /// Translucent chip on the hero surface.
    static let heroChip = Color(hex: 0x0B1310)
    /// Disc behind a round drill icon.
    static let iconDisc = Color(hex: 0x0F1614)
    /// Faint green top of a highlighted card (trash item).
    static let cardGlowTop = Color(hex: 0x12201A)

    // Calm Glass (Home & Routinen redesign, Phase 1/1b) – see CalmGlass.swift. Light, contour and veil are white at the
    // opacities of `CalmGlassMaterial`; only the tints have their own colours.
    /// Petrol tint of the reference glass (balanced: 12 %).
    static let glassTint = Color(hex: 0x123236)
    /// Dense dark tint with Increase Contrast.
    static let glassTintDeep = Color(hex: 0x071715)
    /// Opaque fallback (Reduce Transparency): the measured mean tone of the reference cards, no blur.
    static let glassOpaqueTop = Color(hex: 0x1B3538)
    static let glassOpaqueBase = Color(hex: 0x142B2E)
    /// Solid contour with Increase Contrast.
    static let glassStrokeHighContrast = Color.white.opacity(0.40)
    /// Selected segment / active item: a deep sage-green glass.
    static let glassActiveTop = Color(hex: 0x2C634D)
    static let glassActiveBase = Color(hex: 0x1A4034)
    /// Page tone of the new Home and Routinen screens only (A9, measured in the references: L 26–32 petrol). Every other
    /// screen keeps `backgroundPrimary`.
    static let homePageTop = Color(hex: 0x042226)
    static let homePageBottom = Color(hex: 0x06262C)
    /// Empty part of a glass progress track.
    static let glassTrack = Color(white: 1, opacity: 0.10, increasedContrastOpacity: 0.24)
}

/// Accents of the three Home areas (Home & Routinen redesign, approved 01.11.2026): icon, a thin line or track only –
/// never a large coloured surface. Warm Gold for Performance Protocols is an approved exception to the milestone rule of
/// `FocusAccentRole` (the only use outside the breath curve); Neural Blue marks the Breathwork area here, not a measurement.
enum FocusAreaAccent: CaseIterable {
    case neuro, breathwork, protocols

    var color: Color {
        switch self {
        case .neuro: FocusColor.sageGreen
        case .breathwork: FocusColor.neuralBlue
        case .protocols: FocusColor.warmGold
        }
    }
}

/// Frozen chrome of the running training (EXECUTE: countdown layout, session top bars, pause overlay). These are the
/// pre-V5 values and must not follow design changes – the training stays visually comparable across versions.
enum TrainingChrome {
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0xC9D1D5)
    static let buttonHeight: CGFloat = 44
}

/// Corner radii (continuous corners everywhere). D-006: one scale instead of literal 24/18/14/12/10 in views.
/// V5: slightly larger, concentric (inner = outer − padding).
enum FocusRadius {
    /// Hero card (Today's Focus), large panels.
    static let hero: CGFloat = 26
    /// Standard card.
    static let card: CGFloat = FocusSpacing.cardRadius
    /// Compact row cards (insight, recovery, trash rows).
    static let row: CGFloat = 16
    /// Fact tiles.
    static let tile: CGFloat = 14
    /// Inset blocks inside a card.
    static let inset: CGFloat = 12
}

/// SF Symbol point sizes used next to text (D-006).
enum FocusIconSize {
    static let caption: CGFloat = 11
    static let small: CGFloat = 13
    static let regular: CGFloat = 15
    static let medium: CGFloat = 17
    static let large: CGFloat = 19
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
    /// Result arrival (D-007): the ring closes without overshoot, then the check mark draws.
    static let arrivalRing = Animation.spring(duration: 0.6, bounce: 0)
    static let arrivalCheck = Animation.easeOut(duration: 0.36)

    static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation { reduceMotion ? reducedFade : animation }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }

    /// Colour that switches to `increasedContrast` when the system setting "Increase Contrast" is on (D-006).
    init(hex: UInt32, increasedContrast: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.accessibilityContrast == .high ? increasedContrast : hex))
        })
        #else
        self.init(hex: hex)
        #endif
    }

    /// Translucent white (hairlines) that becomes more opaque with "Increase Contrast".
    init(white: Double, opacity: Double, increasedContrastOpacity: Double) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            UIColor(white: white, alpha: traits.accessibilityContrast == .high ? increasedContrastOpacity : opacity)
        })
        #else
        self.init(white: white, opacity: opacity)
        #endif
    }
}

enum FocusSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    /// Screen side margin and gap between cards (V5: 16 pt, the iOS standard margin).
    static let screen: CGFloat = 16
    static let m: CGFloat = 16
    /// Card inner padding.
    static let card: CGFloat = 18
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    static let cardRadius: CGFloat = 22
    /// V5 primary button height (touch target ≥ 44 pt).
    static let buttonHeight: CGFloat = 50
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

/// Text styles. Sizes scale with Dynamic Type relative to the given system style.
/// V5 scale: display 28–30 · screen title 28 · card title 18 · body 16 · secondary 14 · micro 12 / eyebrow 13 / tab 10.
/// Sentence case everywhere; letter-spaced capitals only for the wordmark (`screenLabel`).
enum FocusFont {
    case greeting, screenTitle, screenLabel, eyebrow, cardLabel, cardTitle, trainingTitle, body, secondary, metric,
         metricUnit, statValue, statLabel, axis, button, tab, arrivalMetric, homeGreeting, heroTitle, heroButton, heroDescription, sectionTitle, rowTitle, rowDetail,
         libraryTitle, glassWordmark, glassGreeting, glassEyebrow, glassHeroTitle, glassSectionTitle, glassCardTitle, glassRowTitle,
         glassMeta, glassCaption, glassScreenTitle, glassRoutineTitle
    /// Frozen pre-V5 styles of the running training (EXECUTE) – see `TrainingChrome`.
    case trainingScreenTitle, trainingButton

    var spec: (size: CGFloat, weight: Font.Weight, relativeTo: UIFont.TextStyle, tracking: CGFloat, monospaced: Bool) {
        switch self {
        case .greeting: (30, .semibold, .largeTitle, -0.5, false)
        /// Home V6: large line of the header (the time-of-day greeting).
        case .homeGreeting: (30, .bold, .largeTitle, -0.6, false)
        /// Neuro Library 2.0: the large two-line title of the Training tab ("Neuro / Library") and of an area.
        case .libraryTitle: (40, .bold, .largeTitle, -1.0, false)
        /// Calm Glass hierarchy (Phase 1b), measured from the two references against SF Pro: their type is drawn smaller
        /// than a 402 pt iPhone can read, so every size is scaled by one factor (≈ 1.2) – the reference proportions of
        /// type to cards stay – with an 11.5 pt minimum: wide-tracked wordmark "FOCUS", the greeting (regular), the
        /// letter-spaced eyebrow ("DEIN TAGESFOKUS"), hero title, section titles, the titles of the narrow area cards,
        /// timeline rows, metadata and the captions of the area cards.
        case .glassWordmark: (13, .regular, .footnote, 7, false)
        case .glassGreeting: (31, .regular, .largeTitle, -0.6, false)
        case .glassEyebrow: (11.5, .regular, .caption1, 2.2, false)
        case .glassHeroTitle: (20, .semibold, .title3, -0.3, false)
        case .glassSectionTitle: (18, .medium, .headline, -0.2, false)
        case .glassCardTitle: (13, .semibold, .footnote, -0.1, false)
        case .glassRowTitle: (16, .regular, .callout, -0.2, false)
        case .glassMeta: (14, .regular, .subheadline, 0, false)
        case .glassCaption: (11.5, .regular, .caption1, 0, false)
        /// Phase 2: the centred screen title ("Routinen") and the large title of the active routine card.
        case .glassScreenTitle: (19, .medium, .headline, -0.2, false)
        case .glassRoutineTitle: (24, .semibold, .title2, -0.5, false)
        /// Home V6 hero: drill title and its one-sentence description.
        case .heroTitle: (27, .bold, .title1, -0.6, false)
        /// V7.1 start button label.
        case .heroButton: (17, .bold, .headline, -0.2, false)
        case .heroDescription: (15, .regular, .subheadline, 0, false)
        /// Home V6 section heading ("Dein Training").
        case .sectionTitle: (20, .semibold, .title3, -0.2, false)
        /// V7.3 training list rows: title and detail line (duration · category).
        case .rowTitle: (16.5, .semibold, .callout, -0.2, false)
        case .rowDetail: (13, .regular, .footnote, 0, false)
        /// Left-aligned title of a tab root ("Training", "Fortschritt").
        case .screenTitle: (28, .semibold, .title1, -0.4, false)
        /// Letter-spaced capitals: wordmark and the frozen training header only.
        case .screenLabel: (13, .medium, .footnote, 3, false)
        /// Card / section label in sentence case ("Heute im Fokus").
        case .eyebrow: (13, .semibold, .footnote, 0, false)
        case .cardLabel: (12, .medium, .caption1, 2.5, false)
        case .cardTitle: (18, .semibold, .headline, -0.2, false)
        case .trainingTitle: (24, .semibold, .title2, -0.4, false)
        case .body: (16, .regular, .callout, 0, false)
        case .secondary: (14, .regular, .subheadline, 0, false)
        case .metric: (40, .light, .largeTitle, -0.8, true)
        case .metricUnit: (20, .light, .title3, 0, false)
        case .statValue: (21, .medium, .title3, 0, true)
        case .statLabel: (12, .regular, .caption1, 0, false)
        case .axis: (12, .regular, .caption1, 0, false)
        case .button: (16, .semibold, .callout, -0.1, false)
        case .tab: (10.5, .medium, .caption2, 0.1, false)
        /// The one number of the result arrival (D-007), SF Rounded.
        case .arrivalMetric: (44, .semibold, .largeTitle, -0.5, true)
        case .trainingScreenTitle: (26, .semibold, .title1, 0, false)
        case .trainingButton: (13, .semibold, .footnote, 1.3, false)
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
            .font(.system(size: size, weight: s.weight, design: style == .arrivalMetric ? .rounded : .default).monospacedDigit())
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
        nav.titleTextAttributes = [.foregroundColor: UIColor(FocusColor.textPrimary),
                                   .font: UIFont.systemFont(ofSize: 17, weight: .semibold)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(FocusColor.textPrimary)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(FocusColor.accentText)
    }
}
#endif
