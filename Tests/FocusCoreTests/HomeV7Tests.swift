import Foundation
import Testing
#if canImport(AppKit)
import AppKit
#endif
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
        // Home Final: the photograph runs under the status bar like the reference; the page starts from the device's safe
        // area (no fixed value). The shared fade stays for the other screens.
        let page = try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift")
        #expect(page.contains(".padding(.top, max(page.safeAreaInsets.top - 14, 8))"))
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
        // Home Final (02.11.2026): the greeting comes from HomeGreeting with the optional, separately stored name.
        #expect(home.contains("greeting: HomeGreeting.lines(HomeClock.period(for: now), name: name)") && !home.contains("model.name"))
        #expect(home.contains("@AppStorage(HomeGreeting.nameKey)") && home.contains("profile: { router.selectedTab = .profile }"))
        let page = try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift")
        let profile = page.components(separatedBy: "Button(action: actions.profile) {")[1].components(separatedBy: ".accessibilityLabel(\"Profil\")")[0]
        #expect(profile.contains(".frame(width: 44, height: 44)") && !profile.contains(".shadow("))       // 44 pt, no glow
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
        // Home Final: the week strip left Home. New Home (09.11.2026): no week card either – the activity lives in Fortschritt.
        #expect(!home.contains("HomeWeekStrip") && !home.contains("CompletedWeek("))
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

    // MARK: V7.3 – training list and icon system

    /// List card in the hero's turquoise family but quieter (no light space, no glow), rows ≥ 66 pt, uniform icon tiles;
    /// tap target, route, order, recommendation and labels unchanged; category names unchanged until approved.
    @Test func trainingListV73() throws {
        let sections = try text("Sources/FocusUI/Screens/HomeSections.swift")
        let list = sections.components(separatedBy: "struct HomeQuickList: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(list.contains(".background(LinearGradient(colors: [FocusColor.listTop, FocusColor.listBase]"))
        #expect(list.contains("contrast == .increased ? FocusColor.hairline : FocusColor.accentText.opacity(0.10)"))
        #expect(list.contains("DrillTile(symbol: drill.homeSymbol, custom: FocusSymbol.forDrill(drill.id))") && list.contains("minHeight: 66"))
        #expect(list.contains(".focusFont(.rowTitle)") && list.contains(".focusFont(.rowDetail)"))
        #expect(list.contains("router.show(.neuroDrill(drill.id))") && list.contains(".accessibilityHint(\"Öffnet die Einführung\")"))
        #expect(list.contains("s · \\(drill.homeCategory)") && list.contains("Sekunden, \\(drill.homeCategory)"))   // visible = spoken
        #expect(!list.contains(".shadow(") && !list.contains(".blur("))                 // no glow in the list
        let tile = sections.components(separatedBy: "struct DrillTile: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(tile.contains(".font(.system(size: 20, weight: .medium))") && tile.contains(".frame(width: 44, height: 44)"))
        #expect(tile.contains("contrast == .increased") && tile.contains(".accessibilityHidden(true)"))
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("case .rowTitle: (16.5, .semibold, .callout, -0.2, false)") && theme.contains("case .rowDetail: (13, .regular, .footnote, 0, false)"))
        // Home Final: the quick list left Home (its drills are reached through the Neuro area card and the library).
        #expect(!(try text("Sources/FocusUI/Screens/HomeView.swift")).contains("HomeQuickList("))
    }

    /// Icon system: six distinct SF Symbols, one family, each showing the task – no duplicates, no placeholder.
    @Test func drillIconsAreDistinctAndMeaningful() throws {
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        let block = names.components(separatedBy: "var homeSymbol: String {")[1].components(separatedBy: "\n    }\n")[0]
        let expected = ["PreciseSaccades.drillId: \"eye\"", "SmoothPursuit.drillId: \"infinity\"",
                        "Convergence.drillId: \"arrow.down.right.and.arrow.up.left\"", "PeripheralAttention.drillId: \"scope\"",
                        "VORCancellation.drillId: \"gyroscope\"", "StroopClap.drillId: \"hands.clap\"",
                        "GazeStabilization.drillId: \"dot.scope\"", "TongueCircles.drillId: \"mouth\"",
                        "AntiSaccades.drillId: \"arrow.left.arrow.right\"", "NeuroBallControl.drillId: \"tennisball\"", "ThumbPinkySwitch.drillId: \"hand.raised.fingers.spread\""]
        for e in expected { #expect(block.contains(e), "\(e)") }
        let symbols = expected.map { $0.components(separatedBy: "\"")[1] }
        #expect(Set(symbols).count == 11)
    }

    /// V7.3 Home categories (approved): short, activity-describing, Home only. VOR keeps its category for now.
    /// Library, introductions and the data model keep the original categories.
    @Test func homeCategoriesAreShortAndHomeOnly() throws {
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        let block = names.components(separatedBy: "var homeCategory: String {")[1].components(separatedBy: "\n    }\n")[0]
        let expected = ["PreciseSaccades.drillId: \"Blicksprünge\"", "Convergence.drillId: \"Nah-Fern-Sehen\"",
                        "PeripheralAttention.drillId: \"Zentrum & Peripherie\"", "StroopClap.drillId: \"Wort-Farb-Konflikt\"",
                        "SmoothPursuit.drillId: \"Blickfolge\\u{00AD}bewegung\"", "VORCancellation.drillId: \"Mitbewegtes Ziel\"",
                        "GazeStabilization.drillId: \"Ruhendes Ziel\"", "TongueCircles.drillId: \"Zungenkreise\"",
                        "AntiSaccades.drillId: \"Gegenblick\"", "NeuroBallControl.drillId: \"Werfen & Fangen\"", "ThumbPinkySwitch.drillId: \"Fingerwechsel\""]
        for e in expected { #expect(block.contains(e), "\(e)") }
        #expect(block.contains("default: category.shortDisplayName"))
        #expect(VORCancellation.name == "VOR-Unterdrückung")                            // drill name unchanged
        for word in ["Gehirn", "Hirn", "aktiviert", "neuronal", "verbessert"] { #expect(!block.contains(word), "\(word)") }
        // Home only: library (Training tab) and the stored category stay untouched.
        let library = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")       // Neuro Library 2.0
        #expect(!library.contains("homeCategory") && library.contains("drill.category.shortDisplayName"))
        #expect(PreciseSaccades.drill.category == .oculomotorControl && VORCancellation.drill.category == .vestibuloOcularCoordination)
        #if canImport(AppKit)
        // One line on the iPhone 17e at the standard size: row text width ≈ 358 − 2·14 − 44 − 16 − 24 = 246 pt (13 pt regular).
        let font = NSFont.systemFont(ofSize: 13, weight: .regular)
        for (seconds, category) in [(30, "Blicksprünge"), (30, "Nah-Fern-Sehen"), (40, "Zentrum & Peripherie"),
                                    (45, "Wort-Farb-Konflikt"), (40, "Blickfolgebewegung"), (40, "Mitbewegtes Ziel"),
                                    (30, "Ruhendes Ziel"), (40, "Zungenkreise"), (30, "Gegenblick"), (60, "Werfen & Fangen"), (30, "Fingerwechsel")] {
            let width = NSAttributedString(string: "\(seconds) s · \(category)", attributes: [.font: font]).size().width
            #expect(width <= 246, "\(category): \(width) pt")
        }
        #endif
    }

    // MARK: V7.3.1 – FOCUS custom symbols (prototype)

    /// Real SF custom symbols (Regular-M template, filled outlines, guides) for Stroop B and VOR B, generated from the
    /// editable source; both symbolsets reference their SVG.
    @Test func customSymbolTemplatesAreValid() throws {
        let catalog = "Sources/FocusUI/Resources/FocusSymbols.xcassets/"
        for name in ["focus.saccades.jump", "focus.convergence.near", "focus.peripheral.field", "focus.stroop.conflict",
                     "focus.vor.movingtarget", "focus.pursuit.eight", "focus.vor.stabilization",
                     "focus.tongue.circle", "focus.antisaccade.opposite", "focus.ball.control", "focus.thumb.pinky"] {
            let svg = try text(catalog + "\(name).symbolset/\(name).svg")
            for id in ["id=\"Baseline-M\"", "id=\"Capline-M\"", "id=\"left-margin-Regular-M\"", "id=\"right-margin-Regular-M\"",
                       "id=\"Regular-M\"", "id=\"Symbols\"", "generated by design/icons/source/focus-icons.swift"] {
                #expect(svg.contains(id), "\(name): \(id)")
            }
            #expect(!svg.components(separatedBy: "id=\"Symbols\"")[1].contains("stroke"))   // glyph = filled outlines only
            let contents = try text(catalog + "\(name).symbolset/Contents.json")
            #expect(contents.contains("\"filename\" : \"\(name).svg\""))
            // The checked-in template equals the generator output (source and asset never drift).
            #expect(svg == (try text("design/icons/templates/\(name).svg")))
        }
        #expect(try text("design/icons/source/focus-icons.swift").contains("let stroke: CGFloat = 2.1"))
    }

    /// Production: all six drills use their FOCUS symbol in every build (no debug switch); each symbol falls back to
    /// the drill's previous SF Symbol when its asset cannot be loaded. The library and introductions are unchanged.
    @Test func signatureIconsAreActiveWithSFFallback() throws {
        let symbols = try text("Sources/FocusUI/Design/FocusSymbols.swift")
        #expect(symbols.contains("var isBundled: Bool { UIImage(named: rawValue, in: .module, with: nil) != nil }"))
        #expect(symbols.contains("var image: Image { isBundled ? Image(rawValue, bundle: .module) : Image(systemName: fallback) }"))
        // All six drills mapped, each to its own symbol, each with the previous Home SF Symbol as fallback.
        let mapping = [("PreciseSaccades", "saccadesJump", "eye"), ("Convergence", "convergenceNear", "arrow.down.right.and.arrow.up.left"),
                       ("PeripheralAttention", "peripheralField", "scope"), ("StroopClap", "stroopConflict", "hands.clap"),
                       ("VORCancellation", "vorMovingTarget", "gyroscope"), ("SmoothPursuit", "pursuitEight", "infinity"),
                       ("GazeStabilization", "vorStabilization", "dot.scope"), ("TongueCircles", "tongueCircle", "mouth"),
                       ("AntiSaccades", "antiSaccade", "arrow.left.arrow.right"), ("NeuroBallControl", "ballControl", "tennisball"),
                       ("ThumbPinkySwitch", "thumbPinky", "hand.raised.fingers.spread")]
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        for (drill, symbol, sf) in mapping {
            #expect(symbols.contains("case \(drill).drillId: .\(symbol)"), "\(drill)")
            #expect(symbols.contains("case .\(symbol): \"\(sf)\""), "fallback \(symbol)")
            #expect(names.contains("case \(drill).drillId: \"\(sf)\""), "SF \(drill)")
        }
        #expect(Set(mapping.map(\.1)).count == 11)
        // Active in every build: no preview switch, no DEBUG gate around the symbol resolution.
        #expect(!symbols.contains("FOCUS_QC_FOCUS_ICONS") && !symbols.contains("#if DEBUG") && !symbols.contains("func preview"))
        let sections = try text("Sources/FocusUI/Screens/HomeSections.swift")
        #expect(sections.contains("DrillTile(symbol: drill.homeSymbol, custom: FocusSymbol.forDrill(drill.id))"))
        #expect(sections.contains("(custom?.image ?? Image(systemName: symbol))"))
        // Release availability: the six symbolsets are resources of FocusUI (processed into Assets.car for every config).
        #expect(try text("Package.swift").contains("resources: [.process(\"Resources\")]"))
        let catalog = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources/FocusSymbols.xcassets").path)
        #expect(Set(catalog.filter { $0.hasSuffix(".symbolset") }) == Set(FocusSymbolNames.all.map { "\($0).symbolset" }))
        // Icons are decorative: the row label keeps name, duration and category for VoiceOver.
        #expect(sections.contains(".accessibilityLabel(\"\\(drill.name), \\(Int(drill.nominalDurationSeconds)) Sekunden, \\(drill.homeCategory)\")"))
    }
}

/// The eleven symbol names of the FOCUS icon family (asset names in `FocusSymbols.xcassets`).
enum FocusSymbolNames {
    static let all = ["focus.saccades.jump", "focus.convergence.near", "focus.peripheral.field", "focus.stroop.conflict",
                      "focus.vor.movingtarget", "focus.pursuit.eight", "focus.vor.stabilization", "focus.tongue.circle",
                      "focus.antisaccade.opposite", "focus.ball.control", "focus.thumb.pinky"]
}
