import Foundation
import Testing

/// Home & Routinen redesign, Phase 1 (Design Foundation): the Calm Glass system with its accessibility fallbacks, the
/// approved area accents, a DEBUG-only preview – and no production screen changed yet.
@Suite struct CalmGlassTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    @Test func glassHasFallbacksForTransparencyContrastAndMotion() throws {
        let glass = try text("Sources/FocusUI/Design/CalmGlass.swift")
        // The system settings are read (with a DEBUG-preview override that production never sets).
        for token in ["@Environment(\\.accessibilityReduceTransparency)", "@Environment(\\.colorSchemeContrast)",
                      "@Environment(\\.accessibilityReduceMotion)", "override.reduceTransparency ?? reduceTransparency",
                      "override.increaseContrast ?? (contrast == .increased)", "override.reduceMotion ?? reduceMotion"] {
            #expect(glass.contains(token), "\(token)")
        }
        // Reduce Transparency: opaque material. Increase Contrast: dense tint ≥ 0.82, solid contour. Both: no veil, sheen,
        // rim light or shadow (the light effects exist only in the translucent branch).
        #expect(glass.contains("if r.opaque {") && glass.contains("FocusColor.glassOpaqueTop"))
        #expect(glass.contains("static let highContrastTint = 0.82") && glass.contains("FocusColor.glassTintDeep.opacity(CalmGlassRendering.highContrastTint)"))
        #expect(glass.contains("var showsLightEffects: Bool { !opaque && !highContrast }")
                && glass.contains("r.showsLightEffects ? Color.black.opacity(m.shadow) : .clear"))
        let translucent = glass.components(separatedBy: "} else if r.highContrast {")[1].components(separatedBy: ".overlay {")[0]
        #expect(translucent.contains("m.veil") && translucent.contains("m.rimLight") && translucent.contains("m.sheen"))
        #expect(glass.contains("shape.strokeBorder(FocusColor.glassStrokeHighContrast, lineWidth: 1)"))
        // Phase 1b: the reference glass lifts the backdrop (white veil), it does not darken it; balanced is the default.
        #expect(glass.contains("static let defaultValue = CalmGlassMaterial.balanced"))
        for preset in ["static let subtle = CalmGlassMaterial(", "static let balanced = CalmGlassMaterial(", "static let deep = CalmGlassMaterial("] {
            #expect(glass.contains(preset), "\(preset)")
        }
        // Motion: only the shared, reducible press and step animations; no loops, timers or animation of the glass itself.
        #expect(glass.contains("FocusMotion.resolved(FocusMotion.press, reduceMotion: reduced)")
                && glass.contains("FocusMotion.resolved(FocusMotion.step, reduceMotion: reduced)"))
        for forbidden in ["repeatForever", "TimelineView", "Timer", "phaseAnimator", "keyframeAnimator"] {
            #expect(!glass.contains(forbidden), "\(forbidden)")
        }
        // The surface is decorative; controls keep 44 pt touch targets and selected state is not colour alone.
        #expect(glass.contains(".accessibilityHidden(true)") && glass.components(separatedBy: "minWidth: 44, minHeight: 44").count - 1 == 2)
        // Phase 2: the floating tab bar shows its selected tab by pill, weight and trait – never colour alone.
        #expect(glass.components(separatedBy: "[.isSelected, .isButton]").count - 1 == 2 && glass.contains("struct CalmGlassTabBar"))
        #expect(glass.contains("[.isSelected, .isButton]") && glass.contains("dynamicTypeSize.isAccessibilitySize")
                && glass.contains(".lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)"))
    }

    @Test func areaAccentsAreTheApprovedExceptionOnly() throws {
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("case .neuro: FocusColor.sageGreen") && theme.contains("case .breathwork: FocusColor.neuralBlue")
                && theme.contains("case .protocols: FocusColor.warmGold"))
        // Typography of the hierarchy: native system font, Dynamic Type relative styles.
        for style in ["case .glassWordmark: (13, .regular, .footnote, 7, false)", "case .glassGreeting: (31, .regular, .largeTitle, -0.6, false)",
                      "case .glassEyebrow: (11.5, .regular, .caption1, 2.2, false)", "case .glassHeroTitle: (20, .semibold, .title3, -0.3, false)",
                      "case .glassSectionTitle: (18, .medium, .headline, -0.2, false)", "case .glassCardTitle: (13, .semibold, .footnote, -0.1, false)",
                      "case .glassRowTitle: (16, .regular, .callout, -0.2, false)", "case .glassMeta: (14, .regular, .subheadline, 0, false)",
                      "case .glassCaption: (11.5, .regular, .caption1, 0, false)"] {
            #expect(theme.contains(style), "\(style)")
        }
    }

    @Test func previewIsDebugOnlyAndTouchesNoData() throws {
        let preview = try text("Sources/FocusUI/Screens/CalmGlassPreview.swift")
        #expect(preview.hasPrefix("#if DEBUG && canImport(UIKit)"))
        #expect(preview.contains("case .final: HomeReferencePreview()"))
        for forbidden in ["AppModel", "model.", "save(", "repository", "UserDefaults", "AppStorage", "FileManager"] {
            #expect(!preview.contains(forbidden), "\(forbidden)")
        }
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        let debugBlock = router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[1].components(separatedBy: "#endif")[0]
        #expect(debugBlock.contains("case calmGlassPreview(String)"))
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(rootView.contains("case .calmGlassPreview(let page): CalmGlassPreview(page: page)")
                && rootView.contains("case \"glass\": router.show(.calmGlassPreview(arg))"))
    }

    /// Phase 1 scope: no production screen uses the glass yet (Home, tabs and training flows are unchanged).
    @Test func noProductionScreenUsesTheGlassYet() throws {
        let files = FileManager.default.enumerator(at: root.appendingPathComponent("Sources/FocusUI"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        // HomeFinal/: the isolated Stage 2 components (not wired into Home or the navigation, HomeFinalTests).
        for file in files where !["CalmGlass.swift", "CalmGlassPreview.swift", "FocusTheme.swift"].contains(file.lastPathComponent)
            && !file.path.contains("/HomeFinal/") {
            // The DEBUG route to the preview is the only reference outside the two files.
            let s = try String(contentsOf: file, encoding: .utf8)
                .replacingOccurrences(of: "CalmGlassPreview(page: page)", with: "").replacingOccurrences(of: "calmGlassPreview", with: "")
            #expect(!s.contains("calmGlass(") && !s.contains("CalmGlass") && !s.contains("FocusAreaAccent"), "\(file.lastPathComponent)")
        }
    }
}
