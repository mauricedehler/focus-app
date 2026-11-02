#if canImport(UIKit)
import SwiftUI

// Home & Routinen redesign, Phase 1 – Design Foundation (approved 01.11.2026), material revised in Phase 1b after a
// pixel comparison with the binding references (docs/design/reference/home-routinen-*.webp, docs/design/HOME_ROUTINEN_PHASE1.md):
// there the glass is a light, neutral veil that *lifts* the backdrop (≈ +20 luminance), with a crisp light rim that
// catches more light along the bottom edge – it never darkens the backdrop into a solid slab. Little blur, almost no
// shadow, no permanent glow, no animation of its own.
//
// Accessibility fallbacks, resolved once per surface:
// - Reduce Transparency → opaque card material (no blur, no see-through), hairline contour, no shadow.
// - Increase Contrast   → a dense dark tint (≥ 82 %), a solid brighter contour, no veil, sheen, rim light or shadow.
// - Reduce Motion       → controls drop scale and slide effects; state changes become a short cross-fade.
// Production screens do not use the system yet (Phase 2 onwards); the DEBUG preview shows every part
// (`FOCUS_QC_PATH=glass:home|materials|parts`, CalmGlassPreview.swift).

/// The glass levels, from the most to the least prominent surface. They differ in shape only (the bar is denser).
enum CalmGlassLevel: CaseIterable {
    /// Today's Focus hero, the active routine card.
    case hero
    /// Standard card (area cards, routine card, week card).
    case card
    /// Large container (the routine timeline).
    case panel
    /// Small round or capsule controls (profile, menu, segmented control track).
    case control
    /// Floating bar (tab bar, Phase 4).
    case bar

    /// Continuous corner radius of the default shape, from the references (≈ 11 % of a card's width).
    var cornerRadius: CGFloat {
        switch self {
        case .hero: 18
        case .card: 14
        case .panel: 18
        case .control: 14
        case .bar: 30
        }
    }
}

/// Material parameters of a glass surface. Three presets for the visual comparison (Phase 1b); `balanced` matches the
/// measured reference glass and is the default.
struct CalmGlassMaterial: Equatable {
    /// Share of the system blur layer (0 = none, 1 = the full `.ultraThinMaterial`, which also darkens a little).
    var blur: Double
    /// Neutral white veil that lifts the backdrop.
    var veil: Double
    /// Tint over the veil (`glassTint` petrol, or the dark `glassTintDeep` for a denser glass); 0 = none.
    var tint: Double
    var tintColor: Color = FocusColor.glassTint
    /// Light contour, top and bottom edge (a vertical gradient between them).
    var strokeTop: Double
    var strokeBottom: Double
    /// Light caught inside along the bottom edge, fading out upwards.
    var rimLight: Double
    /// Faint highlight at the top.
    var sheen: Double
    /// Soft depth below the surface.
    var shadow: Double

    // Calibrated on the simulator against the reference (pixel luminance, page ≈ L 37): the system blur alone already
    // lifts a dark backdrop by ≈ +25, so the veil stays small. Reference: cards ≈ +20 over the page.
    /// A — the lightest (≈ +14): veil and rim only, the backdrop stays clearly visible.
    static let subtle = CalmGlassMaterial(blur: 0.2, veil: 0.035, tint: 0, strokeTop: 0.22, strokeBottom: 0.30,
                                          rimLight: 0.08, sheen: 0.025, shadow: 0)
    /// B — the reference glass (≈ +20): a little blur, veil and petrol tint, a crisp rim, a trace of depth.
    static let balanced = CalmGlassMaterial(blur: 0.35, veil: 0.045, tint: 0.08, strokeTop: 0.24, strokeBottom: 0.36,
                                            rimLight: 0.12, sheen: 0.04, shadow: 0.14)
    /// C — denser (≈ +5): full blur under a dark tint, the backdrop recedes; closest to the first Phase 1 material.
    static let deep = CalmGlassMaterial(blur: 1, veil: 0, tint: 0.45, tintColor: FocusColor.glassTintDeep, strokeTop: 0.20,
                                        strokeBottom: 0.22, rimLight: 0.06, sheen: 0.03, shadow: 0.26)

    /// The floating bar must hold its labels over any content: a denser tint.
    func adjusted(for level: CalmGlassLevel) -> CalmGlassMaterial {
        guard level == .bar else { return self }
        var m = self
        m.blur = 1
        m.tint = max(tint, 0.55)
        return m
    }
}

/// The resolved rendering of a glass surface – one place that turns the accessibility settings into a look.
struct CalmGlassRendering: Equatable {
    var opaque: Bool
    var highContrast: Bool

    /// Increase Contrast: a dense dark tint, so text never depends on what lies behind the glass.
    static let highContrastTint = 0.82
    var showsLightEffects: Bool { !opaque && !highContrast }

    static func resolve(reduceTransparency: Bool, increaseContrast: Bool) -> CalmGlassRendering {
        CalmGlassRendering(opaque: reduceTransparency, highContrast: increaseContrast)
    }
}

/// DEBUG preview only: forces a fallback or a material so they can be compared without changing the simulator's
/// settings. Production never sets it (nil = the system setting, `balanced`).
struct CalmGlassAccessibilityOverride: Equatable {
    var reduceTransparency: Bool?
    var increaseContrast: Bool?
    var reduceMotion: Bool?
}

private struct CalmGlassOverrideKey: EnvironmentKey {
    static let defaultValue = CalmGlassAccessibilityOverride()
}

private struct CalmGlassMaterialKey: EnvironmentKey {
    static let defaultValue = CalmGlassMaterial.balanced
}

extension EnvironmentValues {
    var calmGlassOverride: CalmGlassAccessibilityOverride {
        get { self[CalmGlassOverrideKey.self] }
        set { self[CalmGlassOverrideKey.self] = newValue }
    }

    /// The material of all glass surfaces below (default `balanced`).
    var calmGlassMaterial: CalmGlassMaterial {
        get { self[CalmGlassMaterialKey.self] }
        set { self[CalmGlassMaterialKey.self] = newValue }
    }
}

// MARK: Surface

/// The glass material behind a view, in any insettable shape. Decorative: invisible to VoiceOver, never takes touches.
struct CalmGlassSurface<S: InsettableShape>: ViewModifier {
    let level: CalmGlassLevel
    let shape: S
    /// A faint wash of the area accent from the lower leading corner (area cards); nil = none.
    var accent: Color? = nil
    /// Phase 2: a soft light caught along the bottom edge (active routine, floating bar) – a thin inner glow plus a
    /// faint coloured halo below the surface. Only in the translucent rendering; nil = none.
    var glow: Color? = nil
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.calmGlassOverride) private var override
    @Environment(\.calmGlassMaterial) private var material

    func body(content: Content) -> some View {
        let r = CalmGlassRendering.resolve(reduceTransparency: override.reduceTransparency ?? reduceTransparency,
                                           increaseContrast: override.increaseContrast ?? (contrast == .increased))
        let m = material.adjusted(for: level)
        content
            .background {
                ZStack {
                    if r.opaque {
                        shape.fill(LinearGradient(colors: [FocusColor.glassOpaqueTop, FocusColor.glassOpaqueBase],
                                                  startPoint: .top, endPoint: .bottom))
                    } else if r.highContrast {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(FocusColor.glassTintDeep.opacity(CalmGlassRendering.highContrastTint))
                    } else {
                        if m.blur > 0 { shape.fill(.ultraThinMaterial).opacity(m.blur) }
                        shape.fill(Color.white.opacity(m.veil))
                        if m.tint > 0 { shape.fill(m.tintColor.opacity(m.tint)) }
                        if let accent { shape.fill(RadialGradient(colors: [accent.opacity(0.08), .clear], center: .bottomLeading,
                                                                  startRadius: 0, endRadius: 220)) }
                        shape.fill(LinearGradient(colors: [Color.white.opacity(m.sheen), .clear],
                                                  startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.4)))
                        shape.fill(LinearGradient(colors: [.clear, Color.white.opacity(m.rimLight)],
                                                  startPoint: UnitPoint(x: 0.5, y: 0.7), endPoint: .bottom))
                        if let glow {
                            // Light pooling along the bottom edge, strongest in the middle.
                            shape.fill(RadialGradient(colors: [glow.opacity(0.14), glow.opacity(0.04), .clear],
                                                      center: UnitPoint(x: 0.5, y: 1.05), startRadius: 0, endRadius: 260))
                                .blendMode(.screen)
                        }
                    }
                }
                .overlay {
                    if r.highContrast {
                        shape.strokeBorder(FocusColor.glassStrokeHighContrast, lineWidth: 1)
                    } else if r.opaque {
                        shape.strokeBorder(FocusColor.hairline, lineWidth: 1)
                    } else {
                        // A crisp 0.75 pt rim, nearly as bright on the sides as at the top (measured: sides +40, top +15…26
                        // over the card) and brightest along the bottom edge, where the references catch the light – on
                        // the hero most of all.
                        let bottom = level == .hero ? min(m.strokeBottom * 1.5, 0.6) : m.strokeBottom
                        shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(m.strokeTop), Color.white.opacity(m.strokeTop * 0.9),
                                                                   Color.white.opacity(bottom)],
                                                          startPoint: .top, endPoint: .bottom), lineWidth: 0.75)
                    }
                }
                .shadow(color: r.showsLightEffects ? Color.black.opacity(m.shadow) : .clear, radius: 16, y: 6)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

extension View {
    /// Calm Glass behind the view in the level's rounded rectangle.
    func calmGlass(_ level: CalmGlassLevel = .card, accent: Color? = nil, glow: Color? = nil) -> some View {
        modifier(CalmGlassSurface(level: level, shape: RoundedRectangle(cornerRadius: level.cornerRadius, style: .continuous),
                                  accent: accent, glow: glow))
    }

    /// Calm Glass behind the view in a custom shape (circle, capsule).
    func calmGlass<S: InsettableShape>(_ level: CalmGlassLevel, in shape: S, accent: Color? = nil, glow: Color? = nil) -> some View {
        modifier(CalmGlassSurface(level: level, shape: shape, accent: accent, glow: glow))
    }
}

/// A glass card: content clipped to the level's shape (covers and artwork stay inside), the glass behind it.
struct CalmGlassCard<Content: View>: View {
    var level: CalmGlassLevel = .card
    var accent: Color? = nil
    var glow: Color? = nil
    var padding: CGFloat = FocusSpacing.card
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipShape(RoundedRectangle(cornerRadius: level.cornerRadius, style: .continuous))
            .calmGlass(level, accent: accent, glow: glow)
    }
}

// MARK: Controls

/// Press feedback of the glass controls: a slight scale and dim (120 ms); with Reduce Motion only the dim.
struct CalmGlassPressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.calmGlassOverride) private var override

    func makeBody(configuration: Configuration) -> some View {
        let reduced = override.reduceMotion ?? reduceMotion
        configuration.label
            .scaleEffect(configuration.isPressed && !reduced ? pressedScale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(FocusMotion.resolved(FocusMotion.press, reduceMotion: reduced), value: configuration.isPressed)
    }
}

/// The mint start button of the references as a native control: a flat accent disc with the system `play.fill` symbol
/// (as in Music and Fitness) – no highlight, no halo. Touch target ≥ 44 pt; the label names what starts.
struct CalmGlassPlayButton: View {
    let accessibilityLabel: String
    /// 46 pt: the reference proportion (≈ 8 % of the card width), above the 44 pt touch target.
    var diameter: CGFloat = 46
    var accessibilityHint: String? = nil
    let action: () -> Void
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.calmGlassOverride) private var override

    var body: some View {
        let high = override.increaseContrast ?? (contrast == .increased)
        Button(action: action) {
            Image(systemName: "play.fill")
                .font(.system(size: diameter * 0.36, weight: .semibold))
                .foregroundStyle(FocusColor.ctaText)
                .offset(x: diameter * 0.04)                               // optical centre of the triangle
                .frame(width: diameter, height: diameter)
                .background(Circle().fill(high ? FocusColor.accentHighlight : FocusColor.accentBright))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(CalmGlassPressStyle())
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(accessibilityHint ?? "")
    }
}

/// Round glass icon button (profile, "more" menu). 44 pt touch target at least.
struct CalmGlassIconButton: View {
    let systemImage: String
    let accessibilityLabel: String
    var diameter: CGFloat = 48
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: diameter * 0.38, weight: .medium))
                .foregroundStyle(FocusColor.textPrimary)
                .frame(width: diameter, height: diameter)
                .calmGlass(.control, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(CalmGlassPressStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Transparent segmented control ("Meine Routinen | Discover"): a glass capsule track, the selected segment as a deep
/// sage-green glass capsule with a fine mint contour – no glow. The selection slides (250 ms); with Reduce Motion it
/// cross-fades. Titles stay on one line and shrink slightly before they would break inside a word; at accessibility
/// text sizes the segments stack and wrap between words, so no title is ever truncated or split.
struct CalmGlassSegmentedControl<Value: Hashable>: View {
    let segments: [(value: Value, title: String)]
    @Binding var selection: Value
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.calmGlassOverride) private var override

    var body: some View {
        let reduced = override.reduceMotion ?? reduceMotion
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        layout {
            ForEach(segments, id: \.value) { segment in
                Button {
                    withAnimation(FocusMotion.resolved(FocusMotion.step, reduceMotion: reduced)) { selection = segment.value }
                } label: {
                    segmentLabel(segment.title, selected: segment.value == selection, reduced: reduced)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(segment.value == selection ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(4)
        // Concentric: track radius = segment radius + the 4 pt inset (a capsule at the default text size).
        .calmGlass(.control, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func segmentLabel(_ title: String, selected: Bool, reduced: Bool) -> some View {
        let high = override.increaseContrast ?? (contrast == .increased)
        return Text(title)
            .focusFont(.button).fontWeight(selected ? .semibold : .medium)
            .foregroundStyle(selected ? FocusColor.textPrimary : FocusColor.textSecondary)
            .multilineTextAlignment(.center)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.75)
            .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
            .padding(.horizontal, FocusSpacing.s).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                if selected {
                    let capsule = RoundedRectangle(cornerRadius: 22, style: .continuous)
                    let fill = capsule.fill(FocusColor.glassActiveTop)
                        .overlay(capsule.strokeBorder(Color.white.opacity(high ? 0.6 : 0.10), lineWidth: 0.75))
                        .shadow(color: Color.black.opacity(0.18), radius: 3, y: 1)
                    // Slides between segments; with Reduce Motion it only cross-fades in place.
                    if reduced { fill } else { fill.matchedGeometryEffect(id: "selection", in: namespace) }
                }
            }
            .contentShape(Rectangle())
    }
}

/// Thin progress track in an area accent. Shown only with real data and a clear meaning (approved 01.11.2026); the
/// caller gives the spoken value, the track itself is decorative.
struct CalmGlassProgressTrack: View {
    /// 0…1; values outside are clamped.
    let fraction: Double
    var accent: Color = FocusColor.accentPrimary
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(FocusColor.glassTrack)
                Capsule().fill(accent).frame(width: proxy.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: Floating tab bar (Phase 2)

struct CalmGlassTabItem: Hashable {
    let title: String
    let systemImage: String
    /// Filled variant for the selected state where SF Symbols has one (state is also shown by the pill and weight).
    var selectedImage: String? = nil

    /// The filled variant only if this system provides it; otherwise the outline (an unknown name would draw nothing).
    var resolvedSelectedImage: String {
        guard let selectedImage, UIImage(systemName: selectedImage) != nil else { return systemImage }
        return selectedImage
    }
}

/// The floating glass bar of the references: five items, the selected one on a mint-lit glass pill with a soft light
/// below it. Content scrolls beneath the bar. Selected state = pill shape + colour + semibold label (never colour alone).
struct CalmGlassTabBar: View {
    let items: [CalmGlassTabItem]
    @Binding var selection: Int
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.calmGlassOverride) private var override

    var body: some View {
        let reduced = override.reduceMotion ?? reduceMotion
        let high = override.increaseContrast ?? (contrast == .increased)
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                let active = index == selection
                Button {
                    withAnimation(FocusMotion.resolved(FocusMotion.step, reduceMotion: reduced)) { selection = index }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: active ? item.resolvedSelectedImage : item.systemImage)
                            .font(.system(size: 22, weight: .regular))
                            .frame(height: 24)
                        Text(item.title).focusFont(.tab).fontWeight(active ? .semibold : .medium)
                            .lineLimit(1).minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(active ? FocusColor.accentHighlight : FocusColor.textSecondary)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.vertical, 5)
                    .background {
                        if active {
                            let pill = RoundedRectangle(cornerRadius: 18, style: .continuous)
                            let fill = pill.fill(Color.white.opacity(high ? 0.26 : 0.12))
                                .overlay(pill.strokeBorder(Color.white.opacity(high ? 0.6 : 0.10), lineWidth: 0.75))
                            if reduced { fill } else { fill.matchedGeometryEffect(id: "tab", in: namespace) }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .calmGlass(.bar)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tabs")
    }
}
#endif
