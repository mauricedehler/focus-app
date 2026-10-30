import Foundation
import Testing
@testable import FocusCore

/// V9 AX pause bar: with accessibility text sizes (portrait) the pause button of a box session sits in a fixed bar below
/// the scrolling content – reachable without scrolling, nothing covered, the credit line below it; normal sizes unchanged.
@Suite struct BoxPauseBarTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private var layout: String {
        get throws {
            try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
                .components(separatedBy: "struct BoxSessionLayout: View {")[1].components(separatedBy: "\n}\n")[0]
        }
    }

    @Test func axSizesPinThePauseButtonBelowTheScrollArea() throws {
        let l = try layout
        let portrait = l.components(separatedBy: "} else {")[1].components(separatedBy: ".frame(width: geo.size.width, height: geo.size.height)")[0]
        #expect(portrait.contains("let pinned = dynamicTypeSize.isAccessibilitySize"))
        #expect(portrait.contains("details(pause: !pinned)"))
        // The bar follows the ScrollView in the same VStack: outside the scroll content, so it never scrolls away and
        // covers nothing; VoiceOver reaches it after the content (top-to-bottom order: ✕, content, pause).
        let scroll = portrait.range(of: "ScrollView(.vertical)")!, bar = portrait.range(of: "if pinned {\n                        pauseButton")!
        #expect(scroll.upperBound < bar.lowerBound)
        #expect(portrait.contains(".frame(height: Self.pauseBarHeight)"))
        // The scroll content's centring height leaves room for the bar.
        #expect(portrait.contains("geo.size.height - 56 - (pinned ? Self.pauseBarHeight : 0)"))
        #expect(l.contains("static let pauseBarHeight: CGFloat = 86 + 2 * FocusSpacing.s"))
    }

    @Test func normalSizesAndLandscapeKeepTheButtonInTheContent() throws {
        let l = try layout
        // Landscape: unchanged (the button in the details column); portrait without AX: in the content as before.
        #expect(l.contains("ScrollView(.vertical) { details(pause: true).padding(.vertical, FocusSpacing.s) }"))
        let details = l.components(separatedBy: "private func details(pause: Bool) -> some View {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(details.contains("if pause {\n                pauseButton\n                    .padding(.top, FocusSpacing.s)\n                    .padding(.bottom, FocusSpacing.m)"))
        // One button definition: same size, same action, hidden and inactive while paused.
        #expect(l.components(separatedBy: "RoundPauseButton(").count == 2)
        #expect(l.contains(".opacity(controller.isPaused ? 0 : 1)\n            .disabled(controller.isPaused)"))
    }

    @Test func theButtonIsLargeEnoughAndNothingSitsBelowIt() throws {
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        let button = components.components(separatedBy: "struct RoundPauseButton: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(button.contains("var size: CGFloat = 86") && button.contains(".frame(width: size, height: size)"))   // ≥ 44 × 44 pt
        #expect(button.contains(".accessibilityLabel(\"Pause\")"))
        // Nothing is placed over or below the layout (no credit line on the session screen): the bar is the last element.
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        #expect(session.contains("            layout(c)\n") && !session.contains("layout(c).safeAreaInset"))
        // Timing untouched: the bar only calls the existing pause.
        let l = try layout
        #expect(!l.contains("Timer") && !l.contains("withAnimation"))
    }
}
