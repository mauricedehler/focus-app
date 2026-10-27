import Foundation
import CryptoKit
import ImageIO
import CoreGraphics
import Testing
@testable import FocusCore

/// A1.4: the approved anatomical Home hero – exact asset, alpha compositing, responsive text reserve, licence notice.
@Suite struct HomeHeroIntegrationTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// Exactly the released V6 B5 rendering "Final Signature Brain" (Colin 27, translucent neural, lossless): 720 × 720
    /// RGBA PNG. Lossless by decision (fine light details); the size budget was raised from 300 KB to ≤ 800 KB for it.
    @Test func assetIsTheApprovedRendering() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("Sources/FocusUI/Resources/neuro-home-hero.png"))
        let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        #expect(sha == "ddcd9010cab8ce4756125bdb877886684b257e235f1729966ad0ba21f612d6ac")
        #expect(data.count <= 800 * 1024)
        let bytes = [UInt8](data)
        #expect(Array(bytes[0..<8]) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        func be32(_ i: Int) -> Int { Int(bytes[i]) << 24 | Int(bytes[i + 1]) << 16 | Int(bytes[i + 2]) << 8 | Int(bytes[i + 3]) }
        #expect(be32(16) == 720 && be32(20) == 720)
        #expect(bytes[25] == 6)                                                     // colour type 6 = RGBA (true alpha)
    }

    /// V6: the text column always keeps ≥ 12 pt from the visible brain edge; the brain is not shrunk for it – a long
    /// word widens the column and moves the brain right instead (V6_HOME_LAYOUT.md §4.3.1).
    @Test func textReserveFollowsTheBrain() throws {
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        for token in ["static let brainLeftShare: CGFloat = 0.179", "static let textGap: CGFloat = 12",
                      "static let padding: CGFloat = 20", "static let minHeight: CGFloat = 268",
                      "let column = min(max(0.44 * w - 8, longest), maxColumn)", "let maxColumn = 0.56 * w - Self.padding", ".kern: FocusFont.heroTitle.spec.tracking",
                      "side = stacked ? min(0.62 * w, 250) : min(0.84 * w, 330)",
                      "brainLeft = Self.padding + column + Self.textGap",
                      "let stacked = dynamicTypeSize >= .xxLarge || longest > maxColumn", "static let maxSideBySideTitleLines = 4",
                      "private struct HeroContentLayout: Layout",
                      "x: slot.brainLeft - b.minX * slot.side"] {
            #expect(card.contains(token), "\(token)")
        }
        // Stateless: no measured width state (a stateful version produced a layout loop on the Pro Max).
        #expect(!card.contains("@State") && !card.contains(".blendMode("))
        // The title is never scaled down; the brain is drawn first, so text and button always lie above it.
        let titleLine = card.components(separatedBy: "\n").first { $0.contains("Text(drill.homeTitle)") } ?? ""
        #expect(!titleLine.isEmpty && !titleLine.contains("minimumScaleFactor") && !card.contains("minimumScaleFactor"))
        let layout = card.components(separatedBy: "HeroContentLayout(title: drill.homeTitle")[1]
        #expect(layout.range(of: "TodaysFocusVisual(")!.lowerBound < layout.range(of: "Text(drill.homeTitle)")!.lowerBound)
        // The same arithmetic as HeroSlot for the three devices (card widths 358 / 370 / 408 pt), short and long words
        // (26 pt semibold: "Sakkaden" ≈ 114 pt, "Unterdrückung" ≈ 173 pt).
        for w in [358.0, 370.0, 408.0] {
            for longest in [114.0, 173.0, 178.0] {
                let maxColumn = 0.56 * w - 20
                let column = min(max(0.44 * w - 8, longest), maxColumn)
                let side = min(0.84 * w, 330)
                let brainLeft = 20 + column + 12
                #expect(abs(brainLeft - (20 + column) - 12) < 0.001, "gap \(w)")
                #expect(column >= longest, "word fits \(w) \(longest)")              // no stacking needed at standard size
                #expect(side >= 300, "brain not shrunk \(w)")
                #expect(w - brainLeft >= 0.40 * w, "brain presence \(w) \(longest)")  // ≥ 40 % of the card width visible
            }
        }
    }

    /// The layout uses the visible brain of the image actually shown: the constants match the bundled PNG's alpha
    /// channel (± 2 px), and at large text sizes the brain gets its own band – the text starts 12 pt below the
    /// visible brain, a rendering cut on the right bleeds over the card edge (V6 B3 finding).
    @Test func brainBoundsMatchTheAssetAndStackingKeepsItsOwnBand() throws {
        let url = root.appendingPathComponent("Sources/FocusUI/Resources/neuro-home-hero.png")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let w = image.width, h = image.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = try #require(CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h { for x in 0..<w where px[(y * w + x) * 4 + 3] >= 128 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        } }
        let tol = 2.0 / Double(w)
        #expect(abs(Double(minX) / Double(w) - 0.179) <= tol && abs(Double(minY) / Double(h) - 0.186) <= tol)
        #expect(abs(Double(maxX + 1) / Double(w) - 1.0) <= tol && abs(Double(maxY + 1) / Double(h) - 0.958) <= tol)

        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        for token in ["static let defaultBounds = CGRect(x: brainLeftShare, y: brainTopShare, width: brainRightShare - brainLeftShare,",
                      "var brainHeight: CGFloat { bounds.height * side }",
                      "let textTop = bandTop + slot.brainHeight + FocusSpacing.s",
                      "let x = b.maxX > 0.985 ? w - slot.side : w * 0.5 - b.midX * slot.side",
                      "let brainTop = max(height * 0.5 + 8 - (b.midY - b.minY) * slot.side, statusFrame.maxY + 6)"] {
            #expect(card.contains(token), "\(token)")
        }
        // Candidate measurement only in DEBUG; release uses the verified constants.
        let helper = card.components(separatedBy: "enum HeroImageBounds {")[1].components(separatedBy: "\n}\n")[0]
        #expect(helper.contains("#if DEBUG") && helper.contains("FOCUS_QC_HERO_IMAGE") && helper.contains("return HeroSlot.defaultBounds"))
    }

    /// Licence (MIT/X11-style, Colin 27): the copyright notice must appear in the app.
    @Test func licenceNoticeIsShown() throws {
        let about = try text("Sources/FocusUI/Screens/AboutView.swift")
        #expect(about.contains("Copyright (C) 1993–2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University."))
        #expect(about.contains("MNI Colin 27 Average Brain (2008)"))
    }
}
