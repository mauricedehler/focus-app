#if canImport(UIKit)
import SwiftUI
import CoreImage

// FOCUS Home Final – Calm Liquid Glass (01.11.2026). The cards of the binding Home reference are dark-green tinted glass
// through which the photograph shows faintly: lifted over dark areas, calmed over bright ones, a fine light rim that
// catches more light at the edges, almost no visible blur, no grey system material.
//
// How: the page photograph is drawn once sharp (the page) and once pre-blurred (computed once, cached). Every glass
// surface shows the blurred copy at exactly its own position on the page (named coordinate space), then the tint and the
// edge light. No live blur per card, no animation. Fallbacks: Reduce Transparency → opaque tint; Increase Contrast →
// denser tint, solid brighter rim, no light effects. Not used by production screens yet (DEBUG preview: glass:final).

/// The photograph behind a glass page: sharp, pre-blurred, and the tone that continues below the image.
struct LiquidGlassBackdrop {
    static let coordinateSpace = "liquidGlassPage"

    let sharp: UIImage
    let blurred: UIImage
    /// Mean colour of the image's bottom rows – the page continues in it where the device is taller than the image.
    let base: Color
    /// Enlargement of the photograph over the width fit, anchored at the top centre (crops a little at the sides): moves
    /// the landscape down by the device's taller status bar, so greeting and horizon keep the reference relation.
    var zoom: CGFloat = 1
    /// Where the image's top left corner lies in the page's glass coordinate space (05.11.2026). A photograph drawn from the
    /// page origin keeps 0; a background rendered for the whole screen starts at the screen top, which lies above a page
    /// whose origin is the safe area – the page measures that and places the backdrop there.
    var origin: CGPoint = .zero

    /// The same backdrop, its image placed at `origin` in the page's coordinate space.
    func placed(at origin: CGPoint) -> LiquidGlassBackdrop {
        var placed = self
        placed.origin = origin
        return placed
    }

    /// Size of the drawn image for a page `width`.
    func imageSize(for width: CGFloat) -> CGSize {
        CGSize(width: width * zoom, height: sharp.size.height / max(sharp.size.width, 1) * width * zoom)
    }

    /// Horizontal offset that centres the enlarged image.
    func imageOffsetX(for width: CGFloat) -> CGFloat { -(width * zoom - width) / 2 }

    @MainActor private static var cache: [String: LiquidGlassBackdrop] = [:]

    /// Tonal grading of the page photograph, as fractions of the image height (top = 0). The reference keeps the sky
    /// behind the header dark, the landscape calm and lets it sink softly into the deep petrol page, so it never
    /// competes with the cards.
    struct Grading {
        /// Darkening of the sky at the very top (status bar, wordmark), fading out at `skyEnd`.
        var skyShade: Double = 0.55
        var skyEnd: Double = 0.26
        /// Extra shade on the left behind the greeting (the reference's sky is darkest top left), fading out to the right
        /// at `textShadeWidth` of the width and below `textShadeEnd` – the sun and the peak on the right keep their light.
        var textShade: Double = 0.62
        var textShadeWidth: Double = 0.62
        var textShadeEnd: Double = 0.30
        /// Saturation of the whole photograph (< 1 calms the orange).
        var saturation: Double = 0.72
        /// The landscape fades into `page` from `fadeStart` to `fadeEnd`.
        var fadeStart: Double = 0.19
        var fadeEnd: Double = 0.40
        /// Strength of the fade at `fadeEnd` and below.
        var fadeStrength: Double = 0.94
    }

    /// The page tone below the landscape (reference: deep petrol, L 26–32).
    static let pageTone = (r: 0.016, g: 0.133, b: 0.153)

    /// Loads, grades and prepares a photograph once (blur radius in image pixels).
    @MainActor static func load(path: String, zoom: CGFloat = 1, grading: Grading = Grading(), blurRadius: Double = 10) -> LiquidGlassBackdrop? {
        if var cached = cache[path] { cached.zoom = zoom; return cached }
        guard let image = UIImage(contentsOfFile: path), let cg = image.cgImage,
              let backdrop = prepare(cg, grading: grading, blurRadius: blurRadius) else { return nil }
        cache[path] = backdrop
        var zoomed = backdrop
        zoomed.zoom = zoom
        return zoomed
    }

    /// No grading: the glass shows the background exactly as the page draws it.
    static let ungraded = Grading(skyShade: 0, textShade: 0, saturation: 1, fadeStrength: 0)
    /// The Home cards' blur in points: 10 px on the 941 px Home photograph, drawn 450 pt wide (402 pt × zoom 1.12).
    static let homeBlurPoints = 10.0 * (402 * 1.12) / 941

    /// A page background that is not a single photograph – a photograph with its own offset and fade, or a gradient
    /// (05.11.2026): drawn once at the page's full screen size (top left = screen top left) and prepared like a photograph,
    /// so every glass surface in the page's coordinate space shows exactly the part of the background that lies behind it,
    /// also while the content scrolls. The background must not scroll itself. Blur as on the Home cards.
    @MainActor static func rendered<V: View>(_ key: String, size: CGSize, base: Color, grading: Grading = ungraded,
                                             blurPoints: Double = homeBlurPoints, @ViewBuilder background: () -> V) -> LiquidGlassBackdrop? {
        guard size.width > 0, size.height > 0 else { return nil }
        let cacheKey = "rendered:\(key):\(Int(size.width))x\(Int(size.height))"
        if let cached = cache[cacheKey] { return cached }
        // 1 px per pt is enough for a copy that is only ever seen blurred (a full-screen copy at 3× would cost ~25 MB).
        let scale: CGFloat = 1
        let renderer = ImageRenderer(content: background().frame(width: size.width, height: size.height))
        renderer.scale = scale
        guard let cg = renderer.cgImage, let prepared = prepare(cg, grading: grading, blurRadius: blurPoints * scale) else { return nil }
        let backdrop = LiquidGlassBackdrop(sharp: prepared.sharp, blurred: prepared.blurred, base: base)
        cache[cacheKey] = backdrop
        #if DEBUG
        // Alignment check: the rendered background as reference for the measurement.
        if LiquidGlassQC.align {
            try? backdrop.sharp.pngData()?.write(to: FileManager.default.temporaryDirectory.appendingPathComponent("backdrop-\(key).png"))
        }
        #endif
        return backdrop
    }

    /// Grades an image and makes its blurred glass copy (blur radius in image pixels).
    @MainActor private static func prepare(_ cg: CGImage, grading: Grading, blurRadius: Double) -> LiquidGlassBackdrop? {
        let source = CIImage(cgImage: cg)
        let e = source.extent
        let context = CIContext()
        // A grading value of exactly 0 (05.11.2026): Core Image returns no image for a gradient between two fully clear
        // colours, and the old force unwrap crashed. Such a layer draws nothing anyway, so it is skipped; every other value
        // is graded exactly as before.
        func gradient(_ y0: Double, _ a0: Double, _ y1: Double, _ a1: Double, _ rgb: (Double, Double, Double)) -> CIImage? {
            guard a0 > 0 || a1 > 0 else { return nil }
            // CI origin is bottom left: image fraction f from the top is y = (1 − f) · height.
            return CIFilter(name: "CILinearGradient", parameters: [
                "inputPoint0": CIVector(x: 0, y: (1 - y0) * e.height), "inputColor0": CIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: a0),
                "inputPoint1": CIVector(x: 0, y: (1 - y1) * e.height), "inputColor1": CIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: a1)])?
                .outputImage?.cropped(to: e)
        }
        var graded = source.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: grading.saturation])
        if let sky = gradient(0, grading.skyShade, grading.skyEnd, 0, (0, 0.03, 0.04)) { graded = sky.composited(over: graded) }
        if let fade = gradient(grading.fadeStart, 0, grading.fadeEnd, grading.fadeStrength, pageTone) { graded = fade.composited(over: graded) }
        // Text shade: a horizontal fade (left → right), limited to the header band by a vertical alpha mask.
        if grading.textShade > 0,
           let shadeH = CIFilter(name: "CILinearGradient", parameters: [
               "inputPoint0": CIVector(x: 0, y: 0), "inputColor0": CIColor(red: 0, green: 0.03, blue: 0.04, alpha: grading.textShade),
               "inputPoint1": CIVector(x: grading.textShadeWidth * e.width, y: 0), "inputColor1": CIColor(red: 0, green: 0.03, blue: 0.04, alpha: 0)])?
               .outputImage?.cropped(to: e),
           let maskV = gradient(grading.textShadeEnd * 0.62, 1, grading.textShadeEnd, 0, (1, 1, 1)) {
            let textShade = shadeH.applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: CIImage.empty(), kCIInputMaskImageKey: maskV])
            graded = textShade.composited(over: graded)
        }
        guard let gradedCG = context.createCGImage(graded, from: e) else { return nil }
        // The glass copy: softly blurred and a little calmer still (no milky, brownish haze behind the cards).
        let blurredCI = graded.clampedToExtent().applyingGaussianBlur(sigma: blurRadius).cropped(to: e)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0.7, kCIInputBrightnessKey: -0.03])
        guard let blurredCG = context.createCGImage(blurredCI, from: e) else { return nil }
        return LiquidGlassBackdrop(sharp: UIImage(cgImage: gradedCG), blurred: UIImage(cgImage: blurredCG),
                                   base: Color(.sRGB, red: pageTone.r, green: pageTone.g, blue: pageTone.b))
    }
}

private struct LiquidGlassBackdropKey: EnvironmentKey {
    static let defaultValue: LiquidGlassBackdrop? = nil
}

private struct LiquidGlassPageWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var liquidGlassBackdrop: LiquidGlassBackdrop? {
        get { self[LiquidGlassBackdropKey.self] }
        set { self[LiquidGlassBackdropKey.self] = newValue }
    }

    var liquidGlassPageWidth: CGFloat {
        get { self[LiquidGlassPageWidthKey.self] }
        set { self[LiquidGlassPageWidthKey.self] = newValue }
    }
}

/// The photograph as page background: fitted to the width, top-aligned, continued below in its own bottom tone.
struct LiquidGlassPageBackground: View {
    let backdrop: LiquidGlassBackdrop
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            backdrop.base
            Image(uiImage: backdrop.sharp).resizable()
                .frame(width: backdrop.imageSize(for: width).width, height: backdrop.imageSize(for: width).height)
                .offset(x: backdrop.imageOffsetX(for: width))
        }
        .frame(width: width, alignment: .topLeading)
        .clipped()
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Glass levels: same material, different tint density (the bar holds its labels over any content).
enum LiquidGlassLevel {
    case hero, card, control, bar
    /// The three small area widgets: the most transparent level, with a soft light catch top left and a faint reflection
    /// along the lower edge (Etappe 3, 02.11.2026).
    case tile
    /// Routinen: the large timeline panel – a green-teal glass (reference interior #023228), light along the top and the
    /// bottom edge like the tiles.
    case panel

    /// Tint opacity over the blurred photograph.
    var tint: Double {
        switch self {
        case .hero: 0.42
        case .card: 0.40
        case .control: 0.45
        case .bar: 0.58
        case .tile: 0.50
        case .panel: 0.58
        }
    }

    /// Neutral veil that lifts the deep page a little (reference: cards +15…25 over the page).
    var veil: Double {
        switch self {
        case .hero: 0.03
        case .card: 0.055
        case .control: 0.05
        case .bar: 0.03
        case .tile: 0.02
        case .panel: 0.012
        }
    }

    /// Tint colour: the dark green of the system; the area widgets use the reference's lighter blue-teal glass (measured
    /// #1B3438 inside, lighter than the page – never a near-black slab).
    var tintColor: Color {
        switch self {
        case .tile: Color(hex: 0x2B4246)
        case .panel: Color(hex: 0x04382D)
        default: Color(hex: 0x0F302B)
        }
    }
}

/// Calm Liquid Glass behind a view, in any shape. Decorative: no touches, invisible to VoiceOver.
struct LiquidGlassSurface<S: InsettableShape>: ViewModifier {
    let level: LiquidGlassLevel
    let shape: S
    /// Faint wash of an area accent from the lower edge; nil = none.
    var accent: Color? = nil
    @Environment(\.liquidGlassBackdrop) private var backdrop
    @Environment(\.liquidGlassPageWidth) private var pageWidth
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    /// DEBUG preview switch (`FOCUS_QC_GLASS`); production never sets it.
    @Environment(\.calmGlassOverride) private var override

    /// Tint of the glass: a dark green that lifts the deep petrol page and calms bright mist.
    static var tintColor: Color { Color(hex: 0x0F302B) }

    func body(content: Content) -> some View {
        let high = override.increaseContrast ?? (contrast == .increased)
        let reduceTransparency = override.reduceTransparency ?? reduceTransparency
        qcContent(content).background {
            ZStack {
                if reduceTransparency {
                    shape.fill(Color(hex: 0x14302D))
                } else {
                    GeometryReader { proxy in
                        let frame = proxy.frame(in: .named(LiquidGlassBackdrop.coordinateSpace))
                        if let backdrop, pageWidth > 0 {
                            ZStack(alignment: .topLeading) {
                                backdrop.base
                                Image(uiImage: glassImage(backdrop)).resizable()
                                    .frame(width: backdrop.imageSize(for: pageWidth).width, height: backdrop.imageSize(for: pageWidth).height)
                                    .offset(x: backdrop.imageOffsetX(for: pageWidth))
                            }
                            .frame(width: pageWidth, alignment: .topLeading)
                            .offset(x: backdrop.origin.x - frame.minX, y: backdrop.origin.y - frame.minY)
                        }
                    }
                    .clipShape(shape)
                    // Pages without a photograph (the other tabs): content scrolls beneath the floating bar – the system
                    // material and a denser tint keep its labels readable.
                    if backdrop == nil && level == .bar { shape.fill(.ultraThinMaterial) }
                    let tint = backdrop == nil && level == .bar ? 0.8 : level.tint
                    shape.fill((high ? Self.tintColor : level.tintColor).opacity(high ? 0.86 : tint))
                    if !high { shape.fill(Color.white.opacity(level.veil)) }
                    if !high {
                        if let accent {
                            shape.fill(LinearGradient(colors: [.clear, accent.opacity(0.07)], startPoint: .center, endPoint: .bottom))
                        }
                        // Restrained light: a faint sheen at the top, light caught along the lower edge.
                        shape.fill(LinearGradient(stops: [.init(color: .white.opacity(0.04), location: 0), .init(color: .clear, location: 0.3),
                                                          .init(color: .clear, location: 0.8), .init(color: .white.opacity(0.03), location: 1)],
                                                  startPoint: .top, endPoint: .bottom))
                        if level == .tile || level == .panel {
                            // The reference's light: brighter along the top (L 62 vs 45 inside), light taken up again along
                            // the bottom edge (L 55), a soft catch in the upper left corner.
                            shape.fill(LinearGradient(stops: [.init(color: .white.opacity(0.07), location: 0), .init(color: .clear, location: 0.28),
                                                              .init(color: .clear, location: 0.8), .init(color: .white.opacity(0.05), location: 1)],
                                                      startPoint: .top, endPoint: .bottom))
                            shape.fill(RadialGradient(colors: [.white.opacity(0.05), .clear], center: .topLeading, startRadius: 0, endRadius: 90))
                        }
                    }
                }
            }
            .overlay {
                if high || reduceTransparency {
                    shape.strokeBorder(Color.white.opacity(high ? 0.45 : 0.14), lineWidth: 1)
                } else {
                    // The fine rim of the reference: bright at the top, a little quieter on the sides, brightest at the
                    // bottom edge.
                    shape.strokeBorder(LinearGradient(stops: [.init(color: .white.opacity(0.24), location: 0),
                                                              .init(color: .white.opacity(0.10), location: 0.5),
                                                              .init(color: .white.opacity(0.20), location: 1)],
                                                      startPoint: .top, endPoint: .bottom), lineWidth: 0.6)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        #if DEBUG
        .onGeometryChange(for: [CGFloat].self, of: { p in
            let g = p.frame(in: .global), n = p.frame(in: .named(LiquidGlassBackdrop.coordinateSpace))
            // The slice's screen origin: equal to the frame's when the backdrop is placed correctly.
            return [g.minX, g.minY, g.width, g.height, n.minX - (backdrop?.origin.x ?? 0), n.minY - (backdrop?.origin.y ?? 0)]
        }) { if LiquidGlassQC.logs { LiquidGlassQC.record($0, level) } }
        #endif
    }

    /// The card content – hidden in the DEBUG contrast check, so only the glass behind the type is measured.
    private func qcContent(_ content: Content) -> some View {
        #if DEBUG
        content.opacity(LiquidGlassQC.glassOnly ? 0 : 1)
        #else
        content
        #endif
    }

    /// The blurred copy – or, in the DEBUG alignment check, the unblurred one.
    private func glassImage(_ backdrop: LiquidGlassBackdrop) -> UIImage {
        #if DEBUG
        if LiquidGlassQC.align { return backdrop.sharp }
        #endif
        return backdrop.blurred
    }
}

#if DEBUG
/// QC (05.11.2026), DEBUG only: `FOCUS_QC_GLASS_ALIGN=1` shows every glass slice unblurred and logs each glass surface's
/// screen frame to `tmp/glasscards.txt`, so the slice can be measured against the page around it. Production never sets it.
enum LiquidGlassQC {
    static let align = ProcessInfo.processInfo.environment["FOCUS_QC_GLASS_ALIGN"] == "1"
    /// `FOCUS_QC_GLASS_ONLY=1`: the glass drawn, the card content hidden – the contrast check measures what lies behind the type.
    static let glassOnly = ProcessInfo.processInfo.environment["FOCUS_QC_GLASS_ONLY"] == "1"
    static var logs: Bool { align || glassOnly }

    /// Screen frame and – last two values – the screen origin of the backdrop slice (equal when the slice is aligned).
    @MainActor static func record(_ f: [CGFloat], _ level: LiquidGlassLevel) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("glasscards.txt")
        let line = String(format: "GLASSCARD-%@ %.2f %.2f %.2f %.2f %.2f %.2f\n", "\(level)", f[0], f[1], f[2], f[3], f[4], f[5])
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile(); handle.write(Data(line.utf8)); try? handle.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
    }
}
#endif

extension View {
    func liquidGlass<S: InsettableShape>(_ level: LiquidGlassLevel, in shape: S, accent: Color? = nil) -> some View {
        modifier(LiquidGlassSurface(level: level, shape: shape, accent: accent))
    }

    func liquidGlass(_ level: LiquidGlassLevel, cornerRadius: CGFloat, accent: Color? = nil) -> some View {
        liquidGlass(level, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), accent: accent)
    }
}
#endif
