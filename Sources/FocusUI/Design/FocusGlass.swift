#if canImport(UIKit)
import SwiftUI

// MARK: - FOCUS Glass Design System
//
// Transparent, neutral Liquid Glass (09.11.2026, provided by Maurice and integrated here): the system glass on iOS 26
// (the thin material before), a fine white light edge and one soft shadow – no colour fill, no glow. The one glass of the
// new Home and of the pages that follow it. Type uses the reference sizes and scales with Dynamic Type (`.ref`).

enum FocusGlassLevel {
    case standard
    case prominent
    case analysis

    var cornerRadius: CGFloat {
        switch self {
        case .standard: return 22
        case .prominent: return 26
        case .analysis: return 26
        }
    }

    var borderOpacity: Double {
        switch self {
        case .standard: return 0.32
        case .prominent: return 0.48
        case .analysis: return 0.35
        }
    }

    /// A neutral, colourless dim inside the glass (approved 10.11.2026, variant B): enough that white 15 pt type keeps
    /// 4.5 : 1 over the brightest snow (measured ≥ 4.91 : 1), light enough that landscape and mist clearly show through.
    var veil: Double {
        switch self {
        case .standard: return 0.18
        case .prominent: return 0.18
        case .analysis: return 0.2
        }
    }

    var shadowOpacity: Double {
        switch self {
        case .standard: return 0.15
        case .prominent: return 0.20
        case .analysis: return 0.16
        }
    }
}

// MARK: - Type

/// The reference sizes (scaled with Dynamic Type like `.ref`); from xxLarge on the matching system text style, so long
/// German words are hyphenated by the system instead of being cut without a hyphen ("Blickstabilisatio|n" at xxLarge).
struct FocusType: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    let style: UIFont.TextStyle
    var tracking: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        if dynamicTypeSize >= .xxLarge {
            content.font(.system(Self.textStyle(style), weight: weight)).tracking(tracking)
        } else {
            content.modifier(RefFont(size: size, weight: weight, style: style, tracking: tracking))
        }
    }

    static func textStyle(_ style: UIFont.TextStyle) -> Font.TextStyle {
        switch style {
        case .largeTitle: .largeTitle
        case .title1: .title
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption1: .caption
        case .caption2: .caption2
        default: .body
        }
    }
}

extension View {
    func focusType(_ size: CGFloat, _ weight: Font.Weight = .regular, _ style: UIFont.TextStyle = .body, tracking: CGFloat = 0) -> some View {
        modifier(FocusType(size: size, weight: weight, style: style, tracking: tracking))
    }
}

// MARK: - Neutral Glass Material

/// Reduce Transparency: an opaque surface – a calm dark grey, not near-black (iOS asks for no transparency there).
/// Increase Contrast (11.11.2026): the glass stays see-through – only slightly denser, with a clearer, wider edge; the
/// type carries its own fine shadow where it sits over the photograph.
struct FocusGlassSurface<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency

    @Environment(\.colorSchemeContrast)
    private var contrast

    let level: FocusGlassLevel
    let shape: S

    static var accessibleBackground: Color {
        Color(red: 0.17, green: 0.2, blue: 0.23)
    }

    /// The neutral dim inside the glass: the level's own, a little more with Increase Contrast – never a dark slab.
    private var veil: Double { level.veil + (contrast == .increased ? 0.08 : 0) }

    func body(content: Content) -> some View {
        content
            .background {
                if reduceTransparency {
                    shape.fill(Self.accessibleBackground)
                } else if #available(iOS 26.0, *), contrast != .increased {
                    // With Increase Contrast iOS renders `glassEffect` as an opaque dark surface; the thin material
                    // below keeps the glass see-through there.
                    ZStack {
                        shape
                            .fill(Color.clear)
                            .glassEffect(.regular, in: shape)
                        shape.fill(Color.black.opacity(veil))
                    }
                } else {
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(Color.black.opacity(veil))
                    }
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(
                                contrast == .increased
                                    ? 0.72
                                    : level.borderOpacity
                            ),
                            .white.opacity(0.12),
                            .white.opacity(0.04),
                            .white.opacity(0.24)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: contrast == .increased ? 1.2 : 0.8
                )
                .allowsHitTesting(false)
            }
            .shadow(
                color: .black.opacity(level.shadowOpacity),
                radius: 18,
                x: 0,
                y: 8
            )
    }
}

extension View {
    func focusLiquidGlass(
        _ level: FocusGlassLevel = .standard
    ) -> some View {
        modifier(FocusGlassSurface(level: level, shape: RoundedRectangle(cornerRadius: level.cornerRadius, style: .continuous)))
    }

    /// The same glass in another shape (round buttons, small icon tiles).
    func focusLiquidGlass<S: InsettableShape>(
        _ level: FocusGlassLevel = .standard,
        in shape: S
    ) -> some View {
        modifier(FocusGlassSurface(level: level, shape: shape))
    }
}

// MARK: - Training Focus Card

struct FocusDailyCard: View {
    let title: String
    let subtitle: String
    /// Full drill name for VoiceOver.
    var spokenName: String? = nil
    /// The quieter card of the spacious layout shows label and title only; VoiceOver still reads the subtitle.
    var showsSubtitle = true
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility sizes symbol and chevron sit above the text, which then has the card's full width.
        let large = dynamicTypeSize.isAccessibilitySize
        Button(action: action) {
            Group {
                if large {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack { symbol; Spacer(minLength: 6); chevron }
                        text
                    }
                } else {
                    HStack(spacing: 16) {
                        symbol
                        Rectangle()
                            .fill(.white.opacity(0.22))
                            .frame(width: 1, height: showsSubtitle ? 66 : 48)
                            .accessibilityHidden(true)
                        text
                        Spacer(minLength: 0)
                        chevron
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusLiquidGlass(.prominent)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trainingsfokus: \(spokenName ?? title). \(subtitle)")
        .accessibilityHint("Öffnet die Übung")
        .accessibilityAddTraits(.isButton)
    }

    private var symbol: some View {
        Image(systemName: "scope")
            .font(.system(size: 27, weight: .light))
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        .white.opacity(0.22),
                        lineWidth: 0.75
                    )
            }
            .accessibilityHidden(true)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 5) {
            // 90 % (provided 78 %): the 10 pt label measured 4.46 : 1 over bright snow at 78 % – below AA.
            Text("TRAININGSFOKUS")
                .focusType(10, .semibold, .caption2, tracking: 1.5)
                .foregroundStyle(.white.opacity(0.9))

            Text(title)
                .focusType(21, .semibold, .title3)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            if showsSubtitle {
                Text(subtitle)
                    .focusType(15, .regular, .subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .accessibilityHidden(true)
    }
}

// MARK: - Small Training Card

/// An area of "Dein heutiges Training". An area that is not available yet is not a button: it says "Vorschau" and is
/// disabled. `detail` only for real values (none exist per area today – nil).
struct FocusTrainingTile: View {
    let title: String
    let symbol: String
    let detail: String?
    let isAvailable: Bool
    var hint: String = "Öffnet den Bereich"
    /// Title size and minimum height (reference: 15 pt, 148 pt; the spacious layout uses larger values).
    var titleSize: CGFloat = 15
    var minHeight: CGFloat = 148
    var padding: CGFloat = 14
    /// A low, quiet row (icon, title, "Vorschau") instead of a tall tile – used for the unavailable preview under the
    /// two active areas, so it never looks more important than them.
    var row = false
    let action: () -> Void

    var body: some View {
        if row { rowBody } else { tileBody }
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var rowBody: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        return Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(.white.opacity(isAvailable ? 0.95 : 0.6))
                    .frame(width: 26)
                    .accessibilityHidden(true)
                (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 8))) {
                    Text(title)
                        .focusType(15, .semibold, .subheadline)
                        .foregroundStyle(.white.opacity(isAvailable ? 1 : 0.94))
                        .fixedSize(horizontal: false, vertical: true)
                    if !stacked { Spacer(minLength: 0) }
                    Text("Vorschau")
                        .focusType(10, .medium, .caption2)
                        .foregroundStyle(.white.opacity(0.96))
                        .lineLimit(1).fixedSize()
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.75))
                }
                if stacked { Spacer(minLength: 0) }
            }
            .padding(.horizontal, padding).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .focusLiquidGlass(.standard)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .disabled(!isAvailable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isAvailable ? title : "\(title), Vorschau, noch nicht verfügbar")
        .accessibilityAddTraits(isAvailable ? .isButton : [])
    }

    private var tileBody: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(
                        .white.opacity(isAvailable ? 0.95 : 0.6)
                    )
                    .frame(height: 34)
                    .accessibilityHidden(true)

                Spacer(minLength: 6)

                Text(title)
                    .focusType(titleSize, .semibold, .subheadline)
                    .foregroundStyle(
                        .white.opacity(isAvailable ? 1 : 0.94)
                    )
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            
                HStack(alignment: .bottom, spacing: 4) {
                    if let detail {
                        Text(detail)
                            .focusType(12, .regular, .caption1)
                            .foregroundStyle(.white.opacity(0.74))
                    }

                    Spacer(minLength: 0)

                    if isAvailable {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 28, height: 28)
                            .background(
                                .white.opacity(0.12),
                                in: Circle()
                            )
                            .accessibilityHidden(true)
                    } else {
                        // The preview stays obvious without faint type: no chevron, a dimmed symbol and this outlined mark.
                        Text("Vorschau")
                            .focusType(10, .medium, .caption2)
                            .foregroundStyle(.white.opacity(0.96))
                            .lineLimit(1).fixedSize()
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.75))
                                        }
                }
            }
            .foregroundStyle(.white)
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: minHeight)
            .focusLiquidGlass(.standard)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .disabled(!isAvailable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isAvailable ? [title, detail].compactMap { $0 }.joined(separator: ", ") : "\(title), Vorschau, noch nicht verfügbar")
        .accessibilityHint(isAvailable ? hint : "")
        .accessibilityAddTraits(isAvailable ? .isButton : [])
    }
}

// MARK: - Focus Skills Card

struct FocusSkillsGlassCard<ChartContent: View>: View {
    @ViewBuilder let chartContent: () -> ChartContent

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            chartContent()
                .frame(maxWidth: .infinity)
        }
        .padding(18)
        .focusLiquidGlass(.analysis)
    }
}

// MARK: - Reusable Section Header

/// Over the fixed photograph the headings scroll across bright snow: a soft full-width band and a fine shadow on the
/// letters go with them. The link drops below the title at accessibility sizes.
struct FocusSectionHeader: View {
    let title: String
    let trailingTitle: String?
    let trailingAction: (() -> Void)?
    var trailingHint: String = ""
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    static let mint = Color(
        red: 0.60,
        green: 0.88,
        blue: 0.78
    )

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))) {
            HStack(spacing: 10) {
                Capsule()
                    .fill(Self.mint)
                    .frame(width: 3, height: 20)
                    .accessibilityHidden(true)

                Text(title)
                    .focusType(21, .semibold, .title3)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }

            if !stacked { Spacer(minLength: 4) }

            if let trailingTitle, let trailingAction {
                Button(action: trailingAction) {
                    HStack(spacing: 5) {
                        Text(trailingTitle)
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }
                    .focusType(12, .medium, .footnote)
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(trailingHint)
            }
        }
        .modifier(SummitGlyphShadow())
        .background { SummitTextBand(risesToTheRight: true) }
    }
}

#endif
