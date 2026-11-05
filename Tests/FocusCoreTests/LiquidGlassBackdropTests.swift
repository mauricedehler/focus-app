import Foundation
import Testing
#if canImport(CoreImage)
import CoreImage
#endif

/// Regression (05.11.2026): `LiquidGlassBackdrop.load` crashed when a grading darkening was exactly 0 – Core Image yields
/// no image for a gradient between two fully clear colours, and the loader force-unwrapped it. FocusUI cannot be imported
/// here, so the cause is reproduced directly and the loader's source is checked for the guard.
@Suite struct LiquidGlassBackdropTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    #if canImport(CoreImage)
    private func gradient(_ a0: Double, _ a1: Double) -> CIImage? {
        CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: 0, y: 100), "inputColor0": CIColor(red: 0, green: 0.03, blue: 0.04, alpha: a0),
            "inputPoint1": CIVector(x: 0, y: 50), "inputColor1": CIColor(red: 0, green: 0.03, blue: 0.04, alpha: a1)])?.outputImage
    }

    @Test func fullyClearGradientYieldsNoImage() {
        // The cause: both ends clear → no image (this is what the old force unwrap hit).
        #expect(gradient(0, 0) == nil)
        // Any visible end still yields an image, so the loader keeps grading these exactly as before.
        #expect(gradient(0.001, 0) != nil)
        #expect(gradient(0, 0.94) != nil)
    }
    #endif

    @Test func renderedBackgroundsUseTheUngradedLoaderPath() throws {
        // Rendered page backgrounds pass no grading at all – every value exactly 0, the case that used to crash.
        let glass = try text("Sources/FocusUI/HomeFinal/LiquidGlass.swift")
        #expect(glass.contains("static let ungraded = Grading(skyShade: 0, textShade: 0, saturation: 1, fadeStrength: 0)"))
        #expect(glass.contains("grading: Grading = ungraded"))
        #expect(glass.contains("load(path: String") && glass.contains("prepare(cg, grading: grading, blurRadius: blurRadius)"))
    }

    @Test func loaderSkipsFullyClearLayersInsteadOfForceUnwrapping() throws {
        let glass = try text("Sources/FocusUI/HomeFinal/LiquidGlass.swift")
        // The grading lives in `prepare`, shared by photographs (`load`) and rendered page backgrounds (`rendered`).
        let loader = glass.components(separatedBy: "private static func prepare(")[1].components(separatedBy: "return LiquidGlassBackdrop(sharp:")[0]
        // No force unwrap of a filter or its output anywhere in the grading.
        for forbidden in ["outputImage!", "])!"] {
            #expect(!loader.contains(forbidden), "\(forbidden)")
        }
        // The vertical gradients are optional and skipped when both ends are clear; the text shade only exists above 0.
        #expect(loader.contains("-> CIImage? {") && loader.contains("guard a0 > 0 || a1 > 0 else { return nil }"))
        #expect(loader.contains("if let sky = gradient(") && loader.contains("if let fade = gradient("))
        #expect(loader.contains("if grading.textShade > 0,") && loader.contains("let maskV = gradient("))
    }
}
