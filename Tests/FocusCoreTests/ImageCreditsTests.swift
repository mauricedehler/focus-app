import Foundation
import ImageIO
import Testing
@testable import FocusCore

/// V9 breathwork landscapes: the two adapted Stellisee files, their reproducible build and the complete, accessible
/// credit (CC BY-SA 4.0: title, author, source, licence link, changes, scope).
@Suite struct ImageCreditsTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func text(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test func bothAssetsArePortraitSizedAndSmall() throws {
        for landscape in BreathworkLandscape.allCases {
            let url = root.appendingPathComponent("Sources/FocusUI/Resources/breath-landscape-\(landscape.rawValue).jpg")
            let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
            let props = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
            #expect(props[kCGImagePropertyPixelWidth] as? Int == 1320 && props[kCGImagePropertyPixelHeight] as? Int == 2868, "\(landscape)")
            let bytes = try #require(try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
            #expect(bytes < 600_000, "\(landscape): \(bytes) bytes")                  // decoded once, ~15 MB at most
            // The licence travels with the file (JPEG comment written by the build script).
            let data = try Data(contentsOf: url)
            #expect(data.range(of: Data("CC BY-SA 4.0".utf8)) != nil && data.range(of: Data("Wikimedia Commons".utf8)) != nil)
        }
    }

    @Test func theBuildIsReproducibleAndVerified() throws {
        let script = try text("design/landscapes/make_breath_landscapes.py")
        #expect(script.contains("dd2493e32ff7edf221a15455e317448015247230") && script.contains("72d9783b9b99227cdd2a4f6a89c1697019dfa271"))
        #expect(script.contains("https://upload.wikimedia.org/wikipedia/commons/c/c2/Sunrise_on_the_Matterhorn.jpg"))
        #expect(script.contains("does not match the Commons file page"))
        #expect(script.contains("SIZE = (1320, 2868)") && script.contains("Image.LANCZOS"))
        for forbidden in ["ImageEnhance", "ImageFilter", "ImageOps.colorize", ".point("] { #expect(!script.contains(forbidden), "\(forbidden)") }
        let doc = try text("docs/IMAGE_CREDITS.md")
        #expect(doc.contains("dd2493e32ff7edf221a15455e317448015247230") && doc.contains("72d9783b9b99227cdd2a4f6a89c1697019dfa271"))
        #expect(doc.contains("CC BY-SA 4.0") && doc.contains("Weitergabe unter gleichen Bedingungen"))
    }

    @Test func theCreditPageIsCompleteAndAccessible() throws {
        let view = try text("Sources/FocusUI/Screens/ImageCreditsView.swift")
        for required in ["Sunrise on the Matterhorn", "Jean Schmitt", "File:Sunrise_on_the_Matterhorn.jpg",
                         "Matterhorn reflecting in Stellisee at sunset", "Giles Laurent",
                         "File:043_Matterhorn_reflecting_in_Stellisee_at_sunset_Photo_by_Giles_Laurent.jpg",
                         "https://creativecommons.org/licenses/by-sa/4.0/deed.de", "CC BY-SA 4.0",
                         "Hochformat-Ausschnitt", "Die bearbeiteten Bilddateien stehen ebenfalls unter CC BY-SA 4.0.",
                         "nicht für die übrige App"] {
            #expect(view.contains(required), "\(required)")
        }
        // Left-aligned wrapping at AX sizes, 44 pt link targets, hints for VoiceOver.
        #expect(view.contains(".multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)"))
        #expect(view.contains(".frame(minHeight: 44)") && view.contains(".accessibilityHint(\"Öffnet die Dateiseite im Browser\")"))
        let about = try text("Sources/FocusUI/Screens/AboutView.swift")
        #expect(about.contains("NavigationLink(\"Bildnachweise der Breathwork-Landschaften\") { ImageCreditsView() }"))
    }
}
