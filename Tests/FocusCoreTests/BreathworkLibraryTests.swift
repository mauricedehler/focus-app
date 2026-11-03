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
        #expect(BreathworkCategory.sleepRecovery.modes.isEmpty && BreathworkCategory.performanceActivation.modes.isEmpty)
        // Every existing mode is offered exactly once; the drill ids are the existing ones.
        let all = BreathworkCategory.allCases.flatMap(\.modes)
        #expect(Set(all) == Set(BreathMode.allCases) && all.count == BreathMode.allCases.count)
        #expect(BreathworkCategory.quickReset.drillIds == [PhysiologicalSigh.drillId])
        #expect(BreathworkCategory.dailyRegulation.drillIds == [PhysiologicalSigh.drillId, BoxBreathing.drillId])
    }

    @Test func countsAndDurationsAreTheRealOnes() {
        #expect(BreathworkCategory.quickReset.countText == "1 Übung" && BreathworkCategory.dailyRegulation.countText == "3 Übungen")
        #expect(BreathworkCategory.sleepRecovery.countText == nil && !BreathworkCategory.sleepRecovery.isAvailable)
        #expect(BreathworkCategory.durationText(.quickReset) == "1–3 Zyklen" && BreathworkCategory.durationText(.dailyRegulation) == "5 Min"
                && BreathworkCategory.durationText(.classicBox) == "3 Min" && BreathworkCategory.durationText(.customBox) == "1–5 Min")
        #expect(BreathworkCategory.modeTitle(.classicBox) == "Box Breathing – Classic" && BreathworkCategory.modeTitle(.customBox) == "Box Breathing – Custom")
    }

    @Test func emptyAreasOfferNoStart() throws {
        let v = try view
        // Only available areas are buttons; the others are a plain card with a non-interactive hourglass.
        #expect(v.contains("if category.isAvailable {\n                                    Button { router.show(.breathworkCategory(category.rawValue)) }"))
        #expect(v.contains("Image(systemName: \"hourglass\")") && v.contains("In Vorbereitung · noch keine Übung"))
        #expect(v.contains(".accessibilityAddTraits(category.isAvailable ? .isButton : [])"))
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
