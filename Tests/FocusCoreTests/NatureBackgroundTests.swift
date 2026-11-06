import Foundation
import Testing
#if canImport(ImageIO)
import ImageIO
#endif

/// Breathwork background (06.11.2026): the user's own waterfall photograph as the full-screen background of the Breathwork
/// home page, the same view behind the page and in the glass of "Dein Verlauf", placed at the screen top; soft local
/// shades only where text lies. Home, Neuro and Progress unchanged.
@Suite struct NatureBackgroundTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    @Test func breathworkShowsTheUsersWaterfallPhotograph() throws {
        let set = "Sources/FocusUI/Resources/FocusBackgrounds.xcassets/FocusBreathworkWaterfall.imageset"
        #expect(try text("\(set)/Contents.json").contains("\"filename\" : \"FocusBreathworkWaterfall.jpg\""))
        #if canImport(ImageIO)
        // 3 : 4 like the original (3024 × 4032), only scaled down; the original is archived unchanged.
        if let src = CGImageSourceCreateWithURL(root.appendingPathComponent("\(set)/FocusBreathworkWaterfall.jpg") as CFURL, nil),
           let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
            #expect(props[kCGImagePropertyPixelWidth] as? Int == 2151 && props[kCGImagePropertyPixelHeight] as? Int == 2868)
        } else { Issue.record("FocusBreathworkWaterfall.jpg missing") }
        #endif
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("design/nature/originals/breathwork-waterfall-IMG_7392.jpeg").path))
        let nature = try text("Sources/FocusUI/HomeFinal/NatureBackground.swift")
        #expect(nature.contains("static let breathwork = NaturePhoto(resource: \"FocusBreathworkWaterfall\""))
        #expect(nature.contains("UIImage(named: resource, in: .module, compatibleWith: nil)"))
        let breath = try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift")
        #expect(breath.contains("let nature = NaturePhoto.breathwork.resolved.forTextSize(dynamicTypeSize)"))
        #expect(breath.contains("NaturePageBackground(photo: nature, size: NaturePhoto.screen(page))"))
        #expect(breath.contains(".environment(\\.liquidGlassBackdrop, nature.glass(page))"))
        #expect(breath.contains(".environment(\\.liquidGlassPageWidth, NaturePhoto.screen(page).width)"))
        // Photo cards and navigation untouched.
        for route in ["router.show(.breathworkCategory(card.category.rawValue))", "router.show(.breathworkLibrary)", "router.show(.history)"] {
            #expect(breath.contains(route), "\(route)")
        }
        // Home, Neuro and Progress keep their approved backgrounds.
        for path in ["Sources/FocusUI/HomeFinal/HomeFinalPage.swift", "Sources/FocusUI/HomeFinal/NeuroTrainingView.swift",
                     "Sources/FocusUI/Progress/ProgressDashboardView.swift"] {
            #expect(!(try text(path)).contains("NaturePhoto"), "\(path)")
        }
    }

    @Test func shadesAreLocalAndSoft() throws {
        let nature = try text("Sources/FocusUI/HomeFinal/NatureBackground.swift")
        let breath = nature.components(separatedBy: "static let breathwork = NaturePhoto(")[1].components(separatedBy: "\n}\n")[0]
        // Natural Premium: soft spots behind the text lines, a broader shade only at accessibility sizes.
        #expect(breath.contains("spots: [Spot(") && breath.contains("largeTextShade: ["))
        #expect(nature.contains("EllipticalGradient(stops: [.init(color: .black.opacity(spot.opacity), location: 0),"))
        #expect(nature.contains("guard size.isAccessibilitySize, let shade = largeTextShade else { return self }"))
    }

    @Test func glassCopyIsTheSameViewPlacedAtTheScreenTop() throws {
        let nature = try text("Sources/FocusUI/HomeFinal/NatureBackground.swift")
        // Same view and size for page and glass; the page origin (safe area) is measured, never assumed.
        #expect(nature.contains("LiquidGlassBackdrop.rendered(\"nature-\\(resource)\\(Self.qcKey)\\(largeText ? \"-ax\" : \"\")\", size: size, base: base,"))
        #expect(nature.contains("NaturePageBackground(photo: photo, size: size)") && nature.contains("let photo = self\n"))
        #expect(nature.contains("let origin = page.frame(in: .global).origin") && nature.contains("placed(at: CGPoint(x: -origin.x, y: -origin.y))"))
        // Fill without distortion around the focus point; decorative for VoiceOver.
        #expect(nature.contains("let scale = max(size.width / image.size.width, size.height / image.size.height) * max(photo.zoom, 1)"))
        #expect(nature.contains(".accessibilityHidden(true)"))
        // QC overrides exist only in DEBUG builds.
        let resolved = nature.components(separatedBy: "var resolved: NaturePhoto {")[1].components(separatedBy: "private static var qcKey")[0]
        #expect(resolved.contains("#if DEBUG") && resolved.contains("#else\n        return self\n        #endif"))
    }

    @Test func registerDocumentsThePhotograph() throws {
        let register = try text("docs/NATURE_BACKGROUNDS.md")
        for needle in ["FocusBreathworkWaterfall", "IMG_7392", "3024 × 4032", "Maurice Dehler", "iPhone 16"] {
            #expect(register.contains(needle), "\(needle)")
        }
    }
}
