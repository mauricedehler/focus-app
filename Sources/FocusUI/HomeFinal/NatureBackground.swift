#if canImport(UIKit)
import SwiftUI

// Full-screen page photographs (06.11.2026, docs/NATURE_BACKGROUNDS.md) – first the Breathwork waterfall: the user's own
// photograph, only cut to the device's aspect ratio around a focus point – no filter, no retouching, no distortion, no repetition. The
// page draws `NaturePageBackground` fixed behind its scrolling content; the same view, drawn once at the page's full
// screen size, is the cards' glass copy (`LiquidGlassBackdrop.rendered`, placed at the measured screen top) – page and
// glass always show the same picture, also while scrolling.

/// One page's photograph and how it is shown.
struct NaturePhoto {
    /// Image in the asset catalog (`FocusBackgrounds.xcassets`, built by design/nature/make_nature_backgrounds.swift).
    let resource: String
    /// The point of the photograph that stays in view where the screen is narrower or taller than the photo
    /// (0 … 1 of the overhang: 0 = left/top edge, 1 = right/bottom edge).
    var focus: UnitPoint
    /// Enlargement over the screen-filling size (1 = fills exactly); with `focus` it sets which band of the photo is seen.
    var zoom: Double = 1
    /// How the photograph sits on the page: filling the screen (cut at the sides), or at its full width starting at `top`
    /// (fraction of the screen height), its upper edge fading in and its lower part (from `fade` of the photo's height)
    /// running out into the page tone – the whole picture stays, nothing is added.
    var placement: Placement = .fill

    enum Placement: Equatable {
        case fill
        case fullWidth(top: Double, fade: Double)
    }
    /// Readability shade from the top (black opacity at fractions of the screen height) – only as much as the page text
    /// on the photograph needs.
    var shade: [Gradient.Stop]
    /// Tone behind the photo (visible only if the image is missing).
    let base: Color
    /// The page's own tone behind the photo from top to bottom (nil = `base`): where the photo runs out, the page
    /// continues in it.
    var ground: [Gradient.Stop]? = nil
    /// Readability shade behind left-aligned page text, as `LiquidGlassBackdrop.Grading.textShade` does for the old Home
    /// photograph: from the leading edge (`opacity`) to clear at `width` (fraction of the width), fading out vertically
    /// towards `end` (fraction of the height) – the sun on the other side stays bright.
    var textShade: TextShade? = nil

    /// Soft elliptical shades right behind single text lines (centre and radii as fractions of the screen) – local, no
    /// edges, the photo around them unchanged.
    var spots: [Spot] = []

    struct Spot {
        let x: Double, y: Double, rx: Double, ry: Double, opacity: Double
    }

    struct TextShade {
        let opacity: Double
        let width: Double
        let end: Double
    }
    /// The cards' glass copy only (as on Progress): grading and blur of what the glass shows. The page is unchanged; the
    /// glass material itself (`.liquidGlass(.tile)` etc.) is not touched.
    var glassGrading: LiquidGlassBackdrop.Grading = LiquidGlassBackdrop.ungraded
    var glassBlurPoints: Double = LiquidGlassBackdrop.homeBlurPoints
    /// Shade for the accessibility text sizes, where the larger type reaches further into the photograph (nil = the same
    /// shade). Page and glass use the same variant.
    var largeTextShade: [Gradient.Stop]? = nil
    private(set) var largeText = false

    /// The variant for the page's text size.
    func forTextSize(_ size: DynamicTypeSize) -> NaturePhoto {
        guard size.isAccessibilitySize, let shade = largeTextShade else { return self }
        var photo = self
        photo.shade = shade
        photo.largeText = true
        return photo
    }

    @MainActor private static var images: [String: UIImage] = [:]

    @MainActor var image: UIImage? {
        if let hit = Self.images[resource] { return hit }
        let image = UIImage(named: resource, in: .module, compatibleWith: nil)
        Self.images[resource] = image
        return image
    }

    /// The page's full screen size (a page's origin is its safe area; the photograph covers the whole screen).
    static func screen(_ page: GeometryProxy) -> CGSize {
        CGSize(width: page.size.width + page.safeAreaInsets.leading + page.safeAreaInsets.trailing,
               height: page.size.height + page.safeAreaInsets.top + page.safeAreaInsets.bottom)
    }

    /// The glass copy for a page of this screen size (of this photo as resolved for the page), placed at the screen top
    /// above the page's origin.
    @MainActor func glass(_ page: GeometryProxy) -> LiquidGlassBackdrop? {
        let size = Self.screen(page)
        let photo = self
        let backdrop = LiquidGlassBackdrop.rendered("nature-\(resource)\(Self.qcKey)\(largeText ? "-ax" : "")", size: size, base: base,
                                                    grading: photo.glassGrading, blurPoints: photo.glassBlurPoints) {
            NaturePageBackground(photo: photo, size: size)
        }
        let origin = page.frame(in: .global).origin
        return backdrop?.placed(at: CGPoint(x: -origin.x, y: -origin.y))
    }

    /// The photo with DEBUG overrides applied (release: unchanged).
    var resolved: NaturePhoto {
        #if DEBUG
        var photo = self
        let env = ProcessInfo.processInfo.environment
        func values(_ key: String) -> [Double]? { env[key]?.split(separator: ":").compactMap { Double($0) } }
        // QC only: `FOCUS_QC_NATURE_FOCUS=x:y`, `FOCUS_QC_NATURE_ZOOM=z`, `FOCUS_QC_NATURE_STOPS=opacity@location,…`,
        // `FOCUS_QC_NATURE_TEXTSHADE=opacity:width:end` (0 = none), `FOCUS_QC_NATURE_GLASS=sky:end:blur[:fadeStart:fadeEnd:fade]`.
        if let v = values("FOCUS_QC_NATURE_FOCUS"), v.count == 2 { photo.focus = UnitPoint(x: v[0], y: v[1]) }
        if let v = values("FOCUS_QC_NATURE_ZOOM"), v.count == 1 { photo.zoom = v[0] }
        // `FOCUS_QC_NATURE_PLACE=top:fade` (fade 0 = fill): the whole photograph at full width from `top`.
        if let v = values("FOCUS_QC_NATURE_PLACE"), v.count == 2 { photo.placement = v[1] > 0 ? .fullWidth(top: v[0], fade: v[1]) : .fill }
        if let spec = env["FOCUS_QC_NATURE_STOPS"] {
            let stops = spec.split(separator: ",").compactMap { pair -> Gradient.Stop? in
                let v = pair.split(separator: "@").compactMap { Double($0) }
                return v.count == 2 ? .init(color: .black.opacity(v[0]), location: v[1]) : nil
            }
            if stops.count >= 2 { photo.shade = stops }
        }
        // `FOCUS_QC_NATURE_SPOTS=x:y:rx:ry:opacity;…` (empty = none).
        if let spec = env["FOCUS_QC_NATURE_SPOTS"] {
            photo.spots = spec.split(separator: ";").compactMap { item in
                let v = item.split(separator: ":").compactMap { Double($0) }
                return v.count == 5 ? Spot(x: v[0], y: v[1], rx: v[2], ry: v[3], opacity: v[4]) : nil
            }
        }
        if let v = values("FOCUS_QC_NATURE_TEXTSHADE"), v.count == 3 {
            photo.textShade = v[0] > 0 ? TextShade(opacity: v[0], width: v[1], end: v[2]) : nil
        }
        if let v = values("FOCUS_QC_NATURE_GLASS"), v.count == 3 || v.count == 6 {
            photo.glassGrading = v.count == 6
                ? .init(skyShade: v[0], skyEnd: v[1], textShade: 0, saturation: 1, fadeStart: v[3], fadeEnd: v[4], fadeStrength: v[5])
                : .init(skyShade: v[0], skyEnd: v[1], textShade: 0, saturation: 1, fadeStrength: 0)
            photo.glassBlurPoints = v[2]
        }
        return photo
        #else
        return self
        #endif
    }

    private static var qcKey: String {
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        return ["FOCUS_QC_NATURE_FOCUS", "FOCUS_QC_NATURE_ZOOM", "FOCUS_QC_NATURE_PLACE", "FOCUS_QC_NATURE_STOPS", "FOCUS_QC_NATURE_SPOTS", "FOCUS_QC_NATURE_TEXTSHADE", "FOCUS_QC_NATURE_GLASS"]
            .compactMap { env[$0] }.map { "-\($0)" }.joined()
        #else
        return ""
        #endif
    }
}

extension NaturePhoto {
    /// Breathwork – the user's own photograph (iPhone 16, 21.05.2026): multi-tier waterfall, rainforest, turquoise pool.
    /// The header (lungs) scrolls over it; values: see the measurement in docs/NATURE_BACKGROUNDS.md.
    static let breathwork = NaturePhoto(resource: "FocusBreathworkWaterfall", focus: UnitPoint(x: 0.5, y: 0.5),
                                        // Filling the screen; a local shade only under "Dein Verlauf" (the white lower cascade).
                                        // Natural Premium: a light veil from the top, the falls behind the cards only slightly calmed,
                                        // the lower part running out softly into the dark FOCUS tone.
                                        shade: [.init(color: .black.opacity(0.22), location: 0), .init(color: .black.opacity(0.28), location: 0.16),
                                                .init(color: .black.opacity(0.3), location: 0.3), .init(color: .black.opacity(0.14), location: 0.42),
                                                .init(color: .black.opacity(0.08), location: 0.55), .init(color: .black.opacity(0.12), location: 0.66),
                                                .init(color: .black.opacity(0.38), location: 0.76), .init(color: .black.opacity(0.6), location: 0.86),
                                                .init(color: .black.opacity(0.74), location: 1)],
                                        base: BreathworkHomeView.Metrics.pageBottom,
                                        // The existing Breathwork page gradient (petrol into green-black).
                                        ground: [.init(color: BreathworkHomeView.Metrics.pageTop, location: 0),
                                                 .init(color: BreathworkHomeView.Metrics.pageTop, location: 0.36),
                                                 .init(color: BreathworkHomeView.Metrics.pageBottom, location: 0.85)],
                                        // Soft local shades right behind the title, "Atem-Protokolle" with its link and "Dein Verlauf".
                                        spots: [Spot(x: 0.5, y: 0.265, rx: 0.48, ry: 0.075, opacity: 0.36),
                                                Spot(x: 0.8, y: 0.33, rx: 0.32, ry: 0.06, opacity: 0.8),
                                                Spot(x: 0.25, y: 0.33, rx: 0.32, ry: 0.05, opacity: 0.3),
                                                Spot(x: 0.8, y: 0.785, rx: 0.32, ry: 0.06, opacity: 0.68),
                                                Spot(x: 0.25, y: 0.785, rx: 0.32, ry: 0.05, opacity: 0.3)],
                                        // Accessibility sizes: the larger type reaches down over the falls – a broader, still soft shade.
                                        largeTextShade: [.init(color: .black.opacity(0.3), location: 0), .init(color: .black.opacity(0.62), location: 0.22),
                                                         .init(color: .black.opacity(0.68), location: 0.52), .init(color: .black.opacity(0.3), location: 0.62),
                                                         .init(color: .black.opacity(0.38), location: 0.76), .init(color: .black.opacity(0.6), location: 0.86),
                                                         .init(color: .black.opacity(0.74), location: 1)])
}

/// The photograph filling `size` (the screen) around the focus point, under its readability shade. Decorative.
struct NaturePageBackground: View {
    let photo: NaturePhoto
    let size: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let ground = photo.ground { LinearGradient(stops: ground, startPoint: .top, endPoint: .bottom) } else { photo.base }
            if let image = photo.image, image.size.width > 0, image.size.height > 0 {
                switch photo.placement {
                case .fill:
                    let scale = max(size.width / image.size.width, size.height / image.size.height) * max(photo.zoom, 1)
                    let w = image.size.width * scale, h = image.size.height * scale
                    Image(uiImage: image).resizable().interpolation(.high)
                        .frame(width: w, height: h)
                        .offset(x: -(w - size.width) * photo.focus.x, y: -(h - size.height) * photo.focus.y)
                case .fullWidth(let top, let fade):
                    let h = image.size.height * size.width / image.size.width
                    Image(uiImage: image).resizable().interpolation(.high)
                        .frame(width: size.width, height: h)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white, location: 0.12),
                                                     .init(color: .white, location: fade), .init(color: .clear, location: 1)],
                                             startPoint: .top, endPoint: .bottom))
                        .offset(y: size.height * top)
                }
            }
            LinearGradient(stops: photo.shade, startPoint: .top, endPoint: .bottom)
            ForEach(Array(photo.spots.enumerated()), id: \.offset) { _, spot in
                // A soft falloff (no visible edge): full at the centre, gone at the radius.
                EllipticalGradient(stops: [.init(color: .black.opacity(spot.opacity), location: 0),
                                           .init(color: .black.opacity(spot.opacity * 0.6), location: 0.45),
                                           .init(color: .clear, location: 1)])
                    .frame(width: size.width * spot.rx * 2, height: size.height * spot.ry * 2)
                    .position(x: size.width * spot.x, y: size.height * spot.y)
            }
            if let t = photo.textShade {
                LinearGradient(colors: [.black.opacity(t.opacity), .clear], startPoint: .leading, endPoint: UnitPoint(x: t.width, y: 0))
                    .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: t.end * 0.62),
                                                 .init(color: .clear, location: t.end)], startPoint: .top, endPoint: .bottom))
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .accessibilityHidden(true)
    }
}
#endif
