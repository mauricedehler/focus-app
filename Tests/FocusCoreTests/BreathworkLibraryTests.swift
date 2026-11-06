import Foundation
import Testing
@testable import FocusCore

/// FOCUS Breathwork Library: the four areas as presentation only – the existing modes in their approved areas, no
/// invented exercise for Sleep & Recovery or Performance & Activation, every start through the existing flow.
@Suite struct BreathworkLibraryTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var view: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkLibraryView.swift") } }

    @Test func theAreasHoldTheApprovedModes() {
        #expect(BreathworkCategory.allCases.map(\.title) == ["Quick Reset", "Daily Regulation", "Sleep & Recovery", "Performance & Activation"])
        #expect(BreathworkCategory.quickReset.modes == [.quickReset])
        #expect(BreathworkCategory.dailyRegulation.modes == [.dailyRegulation, .classicBox, .customBox])
        // BREATH-004 (B4.4): 4-7-8 Breathing is the first and only exercise of Sleep & Recovery.
        #expect(BreathworkCategory.sleepRecovery.modes == [.fourSevenEight] && BreathworkCategory.performanceActivation.modes.isEmpty)
        // Every existing mode is offered exactly once; the drill ids are the existing ones.
        let all = BreathworkCategory.allCases.flatMap(\.modes)
        #expect(Set(all) == Set(BreathMode.allCases) && all.count == BreathMode.allCases.count)
        #expect(BreathworkCategory.quickReset.drillIds == [PhysiologicalSigh.drillId])
        #expect(BreathworkCategory.dailyRegulation.drillIds == [PhysiologicalSigh.drillId, BoxBreathing.drillId])
        #expect(BreathworkCategory.sleepRecovery.drillIds == [FourSevenEight.drillId])
    }

    @Test func countsAndDurationsAreTheRealOnes() {
        #expect(BreathworkCategory.quickReset.countText == "1 Übung" && BreathworkCategory.dailyRegulation.countText == "3 Übungen")
        #expect(BreathworkCategory.sleepRecovery.countText == "1 Übung" && BreathworkCategory.sleepRecovery.isAvailable)
        #expect(BreathworkCategory.performanceActivation.countText == nil && !BreathworkCategory.performanceActivation.isAvailable)
        #expect(BreathworkCategory.durationText(.fourSevenEight) == "4 Zyklen · ca. 1 Min" && BreathworkCategory.modeTitle(.fourSevenEight) == "4-7-8 Breathing")
        #expect(BreathworkCategory.durationText(.quickReset) == "1–3 Zyklen" && BreathworkCategory.durationText(.dailyRegulation) == "5 Min"
                && BreathworkCategory.durationText(.classicBox) == "3 Min" && BreathworkCategory.durationText(.customBox) == "1–5 Min")
        #expect(BreathworkCategory.modeTitle(.classicBox) == "Box Breathing – Classic" && BreathworkCategory.modeTitle(.customBox) == "Box Breathing – Custom")
    }

    @Test func everyAreaOpensItsPageButEmptyAreasStartNothing() throws {
        let v = try view
        // All four cards open their area page (04.11.2026) – the arrow never starts a session.
        #expect(v.contains("ForEach(BreathworkCategory.allCases) { category in\n                                Button { router.show(.breathworkCategory(category.rawValue)) }"))
        #expect(!v.contains("hourglass") && v.contains(".accessibilityAddTraits(.isButton)"))
        // On an area without exercises the page shows its empty state only: no mode rows, no start, no history links.
        #expect(v.contains("if let upcoming = category.upcoming {\n                                upcomingCard(upcoming)"))
        #expect(BreathworkCategory.performanceActivation.upcoming?.title == "Neue Inhalte in Vorbereitung")
        #expect(BreathworkCategory.quickReset.upcoming == nil && BreathworkCategory.dailyRegulation.upcoming == nil
                && BreathworkCategory.sleepRecovery.upcoming == nil)
        #expect(BreathworkCategory.performanceActivation.drillIds.isEmpty)
        // The empty state is read as one element, and no invented exercise, duration or effect appears.
        #expect(v.contains(".accessibilityLabel(\"\\(upcoming.title). \\(upcoming.text)\")"))
        for text in [BreathworkCategory.performanceActivation.upcoming?.text ?? ""] {
            #expect(!text.contains("Min") && !text.contains("verbessert") && !text.contains("steigert"))
        }
    }

    @Test func startsIntroductionAndHistoryUseTheExistingScreens() throws {
        let v = try view
        #expect(v.contains("router.show(BreathworkStart.route(mode))"))
        #expect(v.contains("router.show(.neuroDrill(drillId))") && v.contains("router.show(.neuroDrillHistory(drillId))"))
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(rootView.contains("case .breathworkLibrary: BreathworkLibraryView()")
                && rootView.contains("case .breathworkCategory(let id): BreathworkCategoryView(category: BreathworkCategory(rawValue: id) ?? .quickReset)"))
        // The card tap area is the visible card (the oversized photo must not catch neighbouring taps).
        #expect(v.contains(".contentShape(shape)"))
    }

    @Test func theAreaImagesAreBundled() {
        let res = root.appendingPathComponent("Sources/FocusUI/Resources")
        for name in ["bwk-quick-reset", "bwk-daily-regulation", "bwk-sleep-recovery", "bwk-performance-activation"] {
            #expect(FileManager.default.fileExists(atPath: res.appendingPathComponent("\(name).jpg").path), "\(name)")
        }
    }
}
