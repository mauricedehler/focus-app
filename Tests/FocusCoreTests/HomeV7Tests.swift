import Foundation
import Testing
@testable import FocusCore

/// FOCUS V7.1 – premium hero card and scroll protection (docs/design/V7_PREMIUM_UI_REFINEMENT.md §3.1, §3.4).
/// The B5 brain, its asset and its positioning logic are untouched; only the surface around it changes.
@Suite struct HomeV7Tests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// V7.1 hero light "Reference Glow" (approved): drawn first, centred on the visible brain, soft Gaussian-like
    /// falloff (no hard edge), warm component faint; off with Increase Contrast. One fixed design – no variant logic or
    /// debug switch remains. Text contrast against the lit background is measured in the simulator (V7 doc §7).
    @Test func lightSpaceSitsBehindTheBrainOnly() throws {
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        let body = card.components(separatedBy: "HeroContentLayout(title: drill.homeTitle")[1]
        let light = try #require(body.range(of: "TodaysFocusLight()"))
        let brain = try #require(body.range(of: "TodaysFocusVisual("))
        #expect(light.lowerBound < brain.lowerBound)                                   // light, then brain, then text
        #expect(card.contains("return CGRect(x: visible.midX + visible.width * 0.05 - w / 2, y: visible.midY - h / 2"))
        let light7 = card.components(separatedBy: "enum HeroLight {")[1].components(separatedBy: "\n}\n")[0]
        #expect(light7.contains("static let core = 0.72, halo = 0.40, warm = 0.12"))
        #expect(light7.contains("static let spread = CGSize(width: 2.4, height: 1.9)") && light7.contains("static let rimPeak = 0.62"))
        #expect(light7.contains("(0, 1), (0.18, 0.82), (0.36, 0.55), (0.55, 0.28), (0.72, 0.11), (0.86, 0.035), (1, 0)"))
        // No leftover variant logic or review switch anywhere in the app sources.
        for token in ["HeroLightStyle", "FOCUS_QC_HERO_LIGHT", "rimGlow", ".balanced", "Premium Balanced"] {
            #expect(!card.contains(token), "\(token)")
        }
        let lightView = card.components(separatedBy: "private struct TodaysFocusLight: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(lightView.contains(".opacity(contrast == .increased ? 0 : 1)") && lightView.contains(".accessibilityHidden(true)"))
        #expect(lightView.contains("FocusColor.heroWarm"))
        // The brain itself is unchanged: same asset accessor, same positioning formula.
        #expect(card.contains("if let hero = NeuroAsset.homeHero {") && card.contains("x: slot.brainLeft - b.minX * slot.side"))
    }

    /// Light edge brighter on the brain side; plain hairline with Increase Contrast. Button: ~50 pt, bold label,
    /// restrained shadow that disappears with Increase Contrast; the start action is unchanged.
    @Test func edgeAndButtonFollowV71() throws {
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        let rim = card.components(separatedBy: "private struct TodaysFocusRim: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(rim.contains("if contrast == .increased {") && rim.contains("FocusColor.hairline"))
        #expect(rim.contains("startPoint: .bottomLeading, endPoint: .topTrailing") && rim.contains("opacity(HeroLight.rimPeak), location: 1"))
        #expect(rim.contains(".blur(radius: 3)"))                                      // soft glow on the brain side
        let button = card.components(separatedBy: "struct HeroPrimaryButtonStyle: ButtonStyle {")[1].components(separatedBy: "\n}\n")[0]
        #expect(button.contains(".frame(maxWidth: .infinity, minHeight: 50)") && button.contains(".focusFont(.heroButton)"))
        #expect(button.contains("opacity(contrast == .increased ? 0 : 0.28), radius: 8"))
        #expect(card.contains("Button { router.show(.neuroDrill(drill.id)) } label: {"))
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("case .heroTitle: (27, .bold, .title1, -0.6, false)") && theme.contains("case .heroButton: (17, .bold, .headline, -0.2, false)"))
        // The column measurement uses the same weight as the rendered title (no overlap with the brain).
        #expect(card.contains("pointSize(for: dynamicTypeSize), weight: .bold)"))
    }

    /// WCAG contrast of the dark label on both ends of the mint gradient (≥ 4.5 : 1 everywhere, bold 17 pt).
    @Test func startButtonContrast() {
        func lin(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        func lum(_ hex: Int) -> Double {
            let r = lin(Double((hex >> 16) & 0xFF) / 255), g = lin(Double((hex >> 8) & 0xFF) / 255), b = lin(Double(hex & 0xFF) / 255)
            return 0.2126 * r + 0.7152 * g + 0.0722 * b
        }
        func ratio(_ a: Int, _ b: Int) -> Double { let (x, y) = (lum(a), lum(b)); return (max(x, y) + 0.05) / (min(x, y) + 0.05) }
        #expect(ratio(0x04241A, 0x78F2CC) >= 7)                                         // top of the button
        #expect(ratio(0x04241A, 0x2FB58A) >= 4.5)                                       // bottom of the button
    }

    /// Scroll protection: height from the device's safe area (no fixed status-bar value), no touches, not in VoiceOver.
    @Test func statusBarScrollProtection() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(home.contains(".overlay(alignment: .top) { StatusBarScrollFade() }"))
        let fade = try text("Sources/FocusUI/Screens/HomeSections.swift").components(separatedBy: "struct StatusBarScrollFade: View {")[1]
            .components(separatedBy: "\n}\n")[0]
        #expect(fade.contains("let top = proxy.safeAreaInsets.top") && fade.contains(".frame(height: top + Self.fadeLength)"))
        #expect(fade.contains(".allowsHitTesting(false)") && fade.contains(".accessibilityHidden(true)"))
        #expect(!fade.contains("47") && !fade.contains("59") && !fade.contains("62"))   // no hard-coded status-bar heights
    }

    // MARK: V7.2 – header, week calendar, navigation

    /// Header: 30 pt bold greeting (neutral, no name), date line above; profile 42 pt disc in a 44 pt target.
    @Test func headerV72() throws {
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("case .homeGreeting: (30, .bold, .largeTitle, -0.6, false)"))
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(home.contains("Text(Self.greeting(for: .now)).focusFont(.homeGreeting)"))
        #expect(home.contains("\"Guten Morgen.\"") && !home.contains("userName") && !home.contains("model.name"))
        let profile = home.components(separatedBy: "private var profileButton: some View {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(profile.contains(".frame(width: 42, height: 42)") && profile.contains(".frame(width: 44, height: 44)"))
        #expect(profile.contains("router.selectedTab = .profile") && !profile.contains(".shadow("))       // no glow
    }

    /// Week strip: same data and logic; today = luminous mint tile (shadow off with Increase Contrast), real training
    /// days = small mint dot; seven columns capped at .xxxLarge with the full content in one VoiceOver element.
    @Test func weekStripV72() throws {
        let strip = try text("Sources/FocusUI/Screens/HomeSections.swift").components(separatedBy: "struct HomeWeekStrip: View {")[1]
            .components(separatedBy: "\n}\n")[0]
        #expect(strip.contains(".fill(LinearGradient(colors: [FocusColor.ctaTop, FocusColor.ctaBottom]"))
        #expect(strip.contains(".shadow(color: FocusColor.ctaBottom.opacity(contrast == .increased ? 0 : 0.25)"))
        #expect(strip.contains("Circle().fill(day.trained ? FocusColor.accentBright : .clear).frame(width: 5, height: 5)"))
        #expect(strip.contains(".frame(minWidth: 38, minHeight: 38)") && strip.contains("fontWeight(day.isToday ? .bold : .medium)"))
        #expect(strip.contains(".dynamicTypeSize(...DynamicTypeSize.xxxLarge)") && strip.contains(".accessibilityElement(children: .ignore)"))
        #expect(!strip.contains("Button") && !strip.contains("onTapGesture"))                         // still not interactive
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(home.contains("HomeWeekStrip(days: TrainingWeek.days(model.sessions, now: .now))"))      // same data source
    }

    /// Navigation: five tabs unchanged; 21 pt icons (active semibold/filled), 10.5 pt labels, dot + colour + weight for
    /// the active state, 44 pt targets, labels capped at xLarge with the Large Content Viewer.
    @Test func tabBarV72() throws {
        let bar = try text("Sources/FocusUI/Design/FocusComponents.swift").components(separatedBy: "struct FocusTabBar: View {")[1]
        #expect(bar.contains(".font(.system(size: 21, weight: active ? .semibold : .regular))"))
        #expect(bar.contains("NeuroTabGlyph(lineWidth: active ? 1.8 : 1.45)"))
        #expect(bar.contains("if active { Circle().fill(FocusColor.sageGreen).frame(width: 4, height: 4)"))
        #expect(bar.contains(".frame(maxWidth: .infinity, minHeight: 44)") && bar.contains(".dynamicTypeSize(...DynamicTypeSize.xLarge)"))
        #expect(bar.contains(".accessibilityShowsLargeContentViewer") && bar.contains("[.isSelected, .isButton]"))
        #expect(try text("Sources/FocusUI/Design/FocusTheme.swift").contains("case .tab: (10.5, .medium, .caption2, 0.1, false)"))
        // Neighbouring labels never touch at the largest tab text size (found at .xxLarge on the 17e).
        #expect(bar.contains(".lineLimit(1).minimumScaleFactor(0.75)") && bar.contains(".padding(.horizontal, 3)"))
        // No glow in the navigation.
        #expect(!bar.contains(".shadow(") && !bar.contains(".blur("))
    }
}
