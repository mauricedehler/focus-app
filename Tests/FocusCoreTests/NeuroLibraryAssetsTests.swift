import Foundation
import ImageIO
import Testing
@testable import FocusCore

/// Neuro Library 2.0 step B: the six approved artworks are bundled unchanged in content (scaled JPEG from the
/// checksummed originals), sharp enough for @3x, small enough for the bundle, described without effect claims, and only
/// shown through the shared artwork view. The asset preview exists in DEBUG builds only.
@Suite struct NeuroLibraryAssetsTests {
    private var root: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent() }
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    private let assets: [(name: String, width: Int)] = [
        ("nl2-library-hero", 1672), ("nl2-saccades", 1320), ("nl2-area-visual", 1320),
        ("nl2-area-vestibular", 1320), ("nl2-area-cognitive", 1320), ("nl2-area-sensorimotor", 1320),
    ]

    @Test func everyArtworkIsBundledSharpAndCompact() throws {
        for asset in assets {
            let file = root.appendingPathComponent("Sources/FocusUI/Resources/NeuroLibrary.xcassets/\(asset.name).imageset/\(asset.name).jpg")
            let source = try #require(CGImageSourceCreateWithURL(file as CFURL, nil), "\(asset.name)")
            let props = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
            let width = try #require(props[kCGImagePropertyPixelWidth] as? Int)
            let height = try #require(props[kCGImagePropertyPixelHeight] as? Int)
            #expect(width == asset.width, "\(asset.name)")
            #expect(abs(Double(width) / Double(height) - 16.0 / 9.0) < 0.01, "\(asset.name)")       // 16:9 rendering
            #expect(width >= 1320, "\(asset.name)")                                                    // Pro Max @3x width
            let bytes = try #require(try FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int)
            #expect(bytes < 600_000, "\(asset.name)")
            let contents = try text("Sources/FocusUI/Resources/NeuroLibrary.xcassets/\(asset.name).imageset/Contents.json")
            #expect(contents.contains("\"filename\" : \"\(asset.name).jpg\""))
        }
    }

    @Test func theOriginalsAreChecksummedAndOnlyScaled() throws {
        let script = try text("design/neuro-library/make_neuro_library_assets.sh")
        let code = script.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }.joined(separator: "\n")
        let doc = try text("docs/NEURO_LIBRARY_ASSETS.md")
        for sha in ["fafcf0d5c7264982bcb1561e72b44af5ebe4f416", "fdadfa9df24e4f4aa99810a92007c2f2482b58c7",
                    "ea50e897bf715d47f439612172709289e9e473cc", "c0a41262103e77b82a3f0230876960176de0c713",
                    "e7fc07986d3d1a4027241c4d9f7044389f3dffc0", "99334b132b0845ee56670d4cfb916c85611cec98"] {
            #expect(script.contains(sha) && doc.contains(sha), "\(sha)")
        }
        // Scaling and JPEG compression only – no filters or retouching.
        #expect(script.contains("sips -s format jpeg -s formatOptions 88 --resampleWidth"))
        for forbidden in ["blur", "sharpen", "filter", "CIFilter", "--matchTo"] { #expect(!code.contains(forbidden), "\(forbidden)") }
    }

    @Test func theArtworksAreDescribedWithoutEffectClaimsAndNeverReplacedBySymbols() throws {
        let art = try text("Sources/FocusUI/Design/NeuroArtwork.swift")
        for asset in assets { #expect(art.contains("\"\(asset.name)\""), "\(asset.name)") }
        #expect(art.contains("Image(rawValue, bundle: .module)") && !art.contains("systemName"))
        // Own prefix: never in the "neuro-<visual>" namespace of the line-art renderings (NeuroAsset), so no artwork can
        // replace a line drawing of the instructions (regression: "neuro-saccades").
        #expect(try text("Sources/FocusUI/Design/NeuroLineArt.swift").contains("UIImage(named: \"neuro-\\(visual.rawValue)\\(suffix)\""))
        let catalog = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources/NeuroLibrary.xcassets").path)
        #expect(catalog.filter { $0.hasSuffix(".imageset") }.allSatisfy { $0.hasPrefix("nl2-") } && catalog.contains("nl2-saccades.imageset"))
        let descriptions = art.components(separatedBy: "var accessibilityDescription: String {")[1].components(separatedBy: "\n    }\n")[0]
        for claim in ["aktiv", "stärkt", "verbessert", "Dopamin", "Frontallappen", "Gehirn"] { #expect(!descriptions.contains(claim), "\(claim)") }
        // Decorative unless asked otherwise: the surrounding text carries the meaning.
        #expect(art.contains("var decorative = true") && art.contains(".accessibilityHidden(decorative)"))
    }

    @Test func theAssetPreviewIsDebugOnly() throws {
        let preview = try text("Sources/FocusUI/Screens/NeuroLibraryAssetPreview.swift")
        #expect(preview.hasPrefix("#if DEBUG && canImport(UIKit)"))
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        let debugBlock = router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[1].components(separatedBy: "#endif")[0]
        #expect(debugBlock.contains("case neuroLibraryAssetPreview"))
    }
}
