import Foundation
import Testing
@testable import FocusCore

/// Breathwork "Alpine Calm" (11.11.2026): the Home mountain, the breathing orb and the areas in the shared FOCUS glass –
/// real data only, the existing navigation, an orb that never paces a breath.
@Suite struct BreathworkAlpineTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var alpine: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkAlpineViews.swift") } }
    private var home: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift") } }

    @Test func theAlpinePageIsTheBreathworkTabAndTheOldPageOnlyADebugComparison() throws {
        let h = try home
        #expect(h.contains("if ProcessInfo.processInfo.environment[\"FOCUS_QC_BW_LEGACY\"] == \"1\" { legacyPage } else { alpinePage }"))
        let release = try #require(h.components(separatedBy: "#else").dropFirst().first?.components(separatedBy: "#endif").first)
        #expect(release.trimmingCharacters(in: .whitespacesAndNewlines) == "alpinePage")
        #expect(try text("Sources/FocusUI/Navigation/RootView.swift").contains("case .breathwork: BreathworkHomeView()"))
    }

    /// Navigation fix 76822a8 on the Alpine page: the `.onChange` that arms `RootNavigationGate` hangs on the shared `body`,
    /// so it guards the Alpine page and the legacy comparison alike – never on `legacyPage` alone, where the Alpine page
    /// would push into a running back animation again (black page, dead back button).
    @Test func theNavigationGateGuardsTheAlpinePageFromBody() throws {
        let h = try home
        let onChange = ".onChange(of: router.paths[.breathwork]?.isEmpty ?? true) { wasEmpty, isEmpty in"
        let body = try #require(h.components(separatedBy: "    var body: some View {").dropFirst().first?
            .components(separatedBy: "@ViewBuilder private var page: some View {").first)
        #expect(body.contains(onChange) && body.contains("guard let pop = gate.stackChanged(wasEmpty: wasEmpty, isEmpty: isEmpty, at: RootNavigationGate.monotonicNow()) else { return }")
                && body.contains("transitions.observeRunningTransition(") && body.contains("NavigationTransitionAnchor(observer: transitions)"))
        let legacy = try #require(h.components(separatedBy: "private var legacyPage: some View {").dropFirst().first?
            .components(separatedBy: "var historySummary: BreathworkHistorySummary {").first)
        #expect(!legacy.contains(onChange) && !legacy.contains("gate."))
        #expect(h.components(separatedBy: onChange).count - 1 == 1)
        // Every Alpine entry goes through the one gated `navigate`.
        #expect(h.contains("    func navigate(haptic: Bool = true, _ show: () -> Void) {\n        guard gate.allowsPush(stackIsEmpty: router.path.isEmpty, now: RootNavigationGate.monotonicNow()) else { return }"))
        let a = try alpine
        for entry in ["navigate { router.show(BreathworkStart.route(mode)) }", "navigate { router.show(.breathworkCategory(category.rawValue)) }",
                      "navigate(haptic: false) { router.show(.breathworkLibrary) }", "navigate(haptic: false) { router.show(.history) }"] {
            #expect(a.contains(entry), "\(entry)")
        }
        // No path push on the Alpine page outside `navigate`.
        let pushes = a.components(separatedBy: "router.show(").count - 1
        #expect(pushes == 4)
    }

    @Test func itUsesItsOwnAlpineStillnessPhotographAndTheSharedGlass() throws {
        let a = try alpine
        // Breathwork's own approved photograph (12.11.2026), placed like the Home picture; the Home asset stays as it is.
        #expect(a.contains("UIImage(named: \"BreathworkBackgroundAlpine\", in: .module, compatibleWith: nil)") && !a.contains("SummitHomeBackground("))
        #expect(a.contains("let top = safeTop + offset - height * Self.peak") && a.contains("dynamicTypeSize.isAccessibilitySize ? Self.accessibilityPeakOffset : BreathworkHomeView.Alpine.peakOffset")
                && a.contains(".frame(width: screen.width, height: height)"))
        let assets = root.appendingPathComponent("Sources/FocusUI/Resources/FocusBackgrounds.xcassets")
        let contents = try String(contentsOf: assets.appendingPathComponent("BreathworkBackgroundAlpine.imageset/Contents.json"), encoding: .utf8)
        #expect(contents.contains("\"filename\" : \"BreathworkBackgroundAlpine.png\""))
        #expect(FileManager.default.fileExists(atPath: assets.appendingPathComponent("FocusHomeMountain.imageset/FocusHomeMountain.png").path))
        // The photograph scrolls with the page, so no heading passes over the snow.
        #expect(a.contains("BreathAlpineBackground(screen: screen, safeTop: page.safeAreaInsets.top)\n                        .frame(width: screen.width, height: screen.height)"))
        #expect(!a.contains("Image(\""))
        // One material: the FOCUS glass; no second glass system, no gold, no photo cards.
        #expect(a.contains(".focusLiquidGlass(.prominent)") && a.contains(".focusLiquidGlass(.standard)"))
        #expect(!a.contains(".liquidGlass(") && !a.contains("glassEffect(") && !a.contains("Ref.gold"))
        #expect(a.contains("BreathAlpineHistoryCard(summary: historySummary, now: now)"))
    }

    @Test func theOrbCardShowsRealDataAndOpensTheSafeEntryOnly() throws {
        let a = try alpine
        #expect(a.contains("navigate { router.show(BreathworkStart.route(mode)) }"))
        #expect(!a.contains("router.show(.breathSession") && !a.contains("router.show(.boxSession"))
        #expect(a.contains("RefPlayButton(diameter: 46, label: \"\\(hero.title) öffnen\")"))
        // The last used exercise, otherwise Daily Regulation; title and duration from the library.
        #expect(a.contains("let mode = recent?.mode ?? .dailyRegulation") && a.contains("title = BreathworkCategory.modeTitle(mode)")
                && a.contains("duration = BreathworkCategory.durationText(mode)"))
        // No fixed timing shown for the exercises without one.
        #expect(a.contains("case .customBox, .fourSevenEight:\n                inhale = nil; exhale = nil"))
        #expect(!a.contains("\"Ruhe\"") && !a.contains("4 Min") && !a.contains("6 s"))
    }

    @Test func theOrbIsAmbientReducibleAndNeverRepeatsAnAnimation() throws {
        let a = try alpine
        let orb = try #require(a.components(separatedBy: "struct BreathAlpineOrb: View {").dropFirst().first?
            .components(separatedBy: "struct BreathAlpineOrbLine").first)
        #expect(orb.contains("TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || !visible || !active))"))
        #expect(try alpine.contains("active: router.path.isEmpty"))
        #expect(orb.contains("let t = reduceMotion ? 0 :") && orb.contains(".accessibilityHidden(true)"))
        // It turns, it never scales – no breathing rhythm can be read from it.
        #expect(!orb.contains("scaleEffect") && !orb.contains("repeatForever"))
    }

    @Test func theHistoryCardShowsStoredSessionsOnlyWithRealWeekdays() throws {
        let a = try alpine
        let card = try #require(a.components(separatedBy: "struct BreathAlpineHistoryCard: View {").dropFirst().first)
        // Figures from `BreathworkHistorySummary` only (the stored sessions) – no sample values in the card.
        #expect(card.contains("summary.completedSessions") && card.contains("summary.totalMinutes") && card.contains("summary.days"))
        #expect(!card.contains("FOCUS_QC") && card.contains("if summary.isEmpty {"))
        // The weekdays of the last 7 days in the device calendar, today last.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let wednesday = calendar.date(from: DateComponents(year: 2026, month: 11, day: 11, hour: 12))!
        #expect(BreathAlpineWeekdays.labels(now: wednesday, calendar: calendar) == ["Do", "Fr", "Sa", "So", "Mo", "Di", "Mi"])
        #expect(card.contains(".dynamicTypeSize(...DynamicTypeSize.xxLarge)"))
    }

    @Test func theAreasKeepTheirRoutesAndRealCounts() throws {
        let a = try alpine
        #expect(a.contains("navigate { router.show(.breathworkCategory(category.rawValue)) }"))
        #expect(a.contains("navigate(haptic: false) { router.show(.breathworkLibrary) }") && a.contains("navigate(haptic: false) { router.show(.history) }"))
        #expect(a.contains("let detail = category.countText ?? \"In Vorbereitung\""))
        #expect(BreathworkCategory.allCases.count == 4 && BreathworkCategory.performanceActivation.countText == nil)
        // VoiceOver: the area, its exercises and what the tap does.
        #expect(a.contains(".accessibilityHint(on ? \"Öffnet den Bereich mit seinen Übungen\" : \"Öffnet die Vorschau des Bereichs\")"))
    }
}
