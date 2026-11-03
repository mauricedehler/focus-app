import Foundation
import Testing
@testable import FocusCore

/// FOCUS V5 Phase B/C: the design system may evolve, the running training (EXECUTE) may not.
@Suite struct FocusV5DesignTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// EXECUTE chrome reads only the frozen pre-V5 values, never the evolving text colours or button styles.
    @Test func executeChromeUsesFrozenValues() throws {
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        let chrome = theme.components(separatedBy: "enum TrainingChrome {")[1].components(separatedBy: "}")[0]
        #expect(chrome.contains("textPrimary = Color.white") && chrome.contains("textSecondary = Color(hex: 0xC9D1D5)")
            && chrome.contains("buttonHeight: CGFloat = 44"))
        #expect(theme.contains("case .trainingScreenTitle: (26, .semibold, .title1, 0, false)")
            && theme.contains("case .trainingButton: (13, .semibold, .footnote, 1.3, false)")
            && theme.contains("case .screenLabel: (13, .medium, .footnote, 3, false)")
            && theme.contains("case .statLabel: (12, .regular, .caption1, 0, false)"))

        let layouts = try text("Sources/FocusUI/Design/TrainingLayouts.swift")
        for token in ["FocusColor.textPrimary", "FocusColor.textSecondary", "FocusColor.textMuted", "(PrimaryButtonStyle(",
                      "(SecondaryButtonStyle(", ".focusFont(.trainingTitle)", ".focusFont(.button)"] {
            #expect(!layouts.contains(token), "TrainingLayouts: \(token)")
        }
        let pause = try text("Sources/FocusUI/Design/FocusComponents.swift")
            .components(separatedBy: "struct RoundPauseButton: View {")[1].components(separatedBy: "// MARK:")[0]
        #expect(pause.contains("TrainingChrome.textPrimary") && !pause.contains("FocusColor.textPrimary"))

        // The session views (stimulus screens with top bar, countdown and pause) of all display drills.
        for file in ["VOR/VORViews.swift", "Stroop/StroopViews.swift", "Pursuit/PursuitViews.swift",
                     "Neuro/PreciseSaccadesViews.swift", "Peripheral/PeripheralViews.swift", "Convergence/ConvergenceViews.swift",
                     "GazeStab/GazeStabViews.swift", "Tongue/TongueViews.swift",
                     "AntiSaccade/AntiSaccadeViews.swift", "BallControl/BallControlViews.swift", "ThumbPinky/ThumbPinkyViews.swift", "Stroop/StroopNamingViews.swift"] {
            let source = try text("Sources/FocusUI/" + file)
            guard let start = source.range(of: #"struct [A-Za-z]*SessionView: View \{"#, options: .regularExpression) else {
                Issue.record("\(file): no session view"); continue
            }
            let session = source[start.lowerBound...].components(separatedBy: "\n}\n")[0]
            for token in ["FocusColor.text", "PrimaryButtonStyle(", "SecondaryButtonStyle(", ".focusFont(.button)"] {
                #expect(!session.contains(token), "\(file): \(token) in EXECUTE")
            }
        }
    }

    /// V5 type: sentence case for labels, headers and buttons; capitals only for the wordmark and the frozen chrome.
    @Test func labelsAndButtonsUseSentenceCase() throws {
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        let label = components.components(separatedBy: "struct SectionLabel: View {")[1].components(separatedBy: "\n}\n")[0]
        let header = components.components(separatedBy: "struct ScreenHeader: View {")[1].components(separatedBy: "\n}\n")[0]
        let primary = components.components(separatedBy: "struct PrimaryButtonStyle: ButtonStyle {")[1].components(separatedBy: "\n}\n")[0]
        let secondary = components.components(separatedBy: "struct SecondaryButtonStyle: ButtonStyle {")[1].components(separatedBy: "\n}\n")[0]
        for (name, part) in [("SectionLabel", label), ("ScreenHeader", header), ("PrimaryButtonStyle", primary),
                             ("SecondaryButtonStyle", secondary)] {
            #expect(!part.contains("uppercased()") && !part.contains("textCase(.uppercase)"), "\(name)")
        }
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(!hero.contains("textCase(.uppercase)") && !hero.contains("uppercased()"))
    }

    /// Five tabs (Home · Training · Breathwork · Fortschritt · Profil), every item a 44 pt target.
    @Test func tabBarHasFiveAreas() throws {
        let bar = try text("Sources/FocusUI/Design/FocusComponents.swift")
            .components(separatedBy: "struct FocusTabBar: View {")[1]
        let order = ["item(.home,", "item(.training,", "item(.breathwork,", "item(.progress,", "item(.profile,"]
        let positions = order.map { bar.range(of: $0)?.lowerBound }
        #expect(positions.allSatisfy { $0 != nil } && zip(positions, positions.dropFirst()).allSatisfy { $0! < $1! })
        #expect(bar.contains(".frame(maxWidth: .infinity, minHeight: 44)"))
    }

    /// Home V5: no invented numbers in the hero; the drill's line art stays until a reviewed asset exists.
    @Test func homeHeroShowsOnlyStoredData() throws {
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        for forbidden in ["/100", "/ 100", "Readiness", "Score", " %\""] { #expect(!hero.contains(forbidden), "\(forbidden)") }
        #expect(hero.contains("NeuroIllustration(visual: visual)") && hero.contains("TodaysFocusStatus(drillId: drill.id, sessions: model.sessions)"))
        #expect(hero.contains("router.show(.neuroDrill(drill.id))"))
    }

    /// A1 slot: the bundled rendering `neuro-home-hero` (not bundled yet); a candidate from disk only in DEBUG builds.
    @Test func homeHeroSlotPreviewIsDebugOnly() throws {
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        let slot = art.components(separatedBy: "static var homeHero: UIImage? {")[1].components(separatedBy: "\n    }\n")[0]
        let debugBlock = slot.components(separatedBy: "#if DEBUG")[1].components(separatedBy: "#endif")[0]
        #expect(debugBlock.contains("FOCUS_QC_HERO_IMAGE") && !slot.replacingOccurrences(of: debugBlock, with: "").contains("FOCUS_QC_HERO_IMAGE"))
        #expect(slot.contains("UIImage(named: \"neuro-home-hero\", in: .module, with: nil)"))
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        // A1.4: the approved asset has a true alpha channel → plain compositing, no lighten blend.
        #expect(hero.contains("if let hero = NeuroAsset.homeHero") && !hero.contains(".blendMode("))
    }
}
