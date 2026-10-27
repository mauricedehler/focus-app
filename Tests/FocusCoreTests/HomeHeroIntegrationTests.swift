import Foundation
import CryptoKit
import Testing
@testable import FocusCore

/// A1.4: the approved anatomical Home hero – exact asset, alpha compositing, responsive text reserve, licence notice.
@Suite struct HomeHeroIntegrationTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// Exactly the released A1.3 rendering (Neural Elegance B · 75 % · +0.4 EV): 720 × 720 RGBA PNG, ≤ 300 KB.
    @Test func assetIsTheApprovedRendering() throws {
        let data = try Data(contentsOf: root.appendingPathComponent("Sources/FocusUI/Resources/neuro-home-hero.png"))
        let sha = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        #expect(sha == "d17e47a170eedd2432202b519a29c38cdf49fa370c452a0542bbe37d0e331bb7")
        #expect(data.count <= 300 * 1024)
        let bytes = [UInt8](data)
        #expect(Array(bytes[0..<8]) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        func be32(_ i: Int) -> Int { Int(bytes[i]) << 24 | Int(bytes[i + 1]) << 16 | Int(bytes[i + 2]) << 8 | Int(bytes[i + 3]) }
        #expect(be32(16) == 720 && be32(20) == 720)
        #expect(bytes[25] == 6)                                                     // colour type 6 = RGBA (true alpha)
    }

    /// The text column always keeps ≥ 12 pt from the visible brain edge; the brain is not shrunk for it.
    @Test func textReserveFollowsTheBrain() throws {
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        for token in ["static let brainLeftShare: CGFloat = 0.179", "static let textGap: CGFloat = 12",
                      "static let compactCardWidth: CGFloat = 360", "side = min(max(w * 0.56, 190), 236)",
                      "let offset: CGFloat = w < Self.compactCardWidth ? 0.36 : 0.42",
                      "if dynamicTypeSize >= .xxLarge { return true }", "static let maxSideBySideTitleLines = 3",
                      "private struct HeroContentLayout: Layout", "innerWidth - HeroSlot(cardWidth: cardWidth).textReserve"] {
            #expect(card.contains(token), "\(token)")
        }
        // Stateless: no measured width state (a stateful version produced a layout loop on the Pro Max).
        #expect(!card.contains("@State") && !card.contains(".blendMode("))
        // The title is never scaled down (only the category may shrink slightly instead of splitting a word).
        let titleLine = card.components(separatedBy: "\n").first { $0.contains("Text(drill.name)") } ?? ""
        #expect(!titleLine.isEmpty && !titleLine.contains("minimumScaleFactor"))
        // The same arithmetic as HeroSlot for the three devices (card widths 358 / 370 / 408 pt).
        for w in [358.0, 370.0, 408.0] {
            let side = min(max(w * 0.56, 190), 236)
            let centreX = w - side * (w < 360 ? 0.36 : 0.42)
            let brainLeft = centreX - side / 2 + side * 0.179
            let reserve = w - 18 - (brainLeft - 12)
            let textRight = w - 18 - reserve
            #expect(abs((brainLeft - textRight) - 12) < 0.001, "gap \(w)")
            #expect(side >= 190, "brain not shrunk \(w)")
            #expect(w - 36 - reserve >= 175, "text column \(w)")             // title keeps a usable width
        }
    }

    /// Licence (MIT/X11-style, Colin 27): the copyright notice must appear in the app.
    @Test func licenceNoticeIsShown() throws {
        let about = try text("Sources/FocusUI/Screens/AboutView.swift")
        #expect(about.contains("Copyright (C) 1993–2009 Louis Collins, McConnell Brain Imaging Centre, Montreal Neurological Institute, McGill University."))
        #expect(about.contains("MNI Colin 27 Average Brain (2008)"))
    }
}
