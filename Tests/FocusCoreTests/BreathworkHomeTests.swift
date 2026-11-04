import Foundation
import Testing
@testable import FocusCore

/// FOCUS Breathwork Premium: the four cards are the four real modes of BREATH-001/-002 with their real durations, every
/// card starts through the existing mode flow, "Dein Verlauf" uses stored sessions only, and nothing is invented.
@Suite struct BreathworkHomeTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var page: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift") } }

    @Test func theTabShowsThePageAndKeepsTheExerciseList() throws {
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(rootView.contains("case .breathwork: BreathworkHomeView()") && rootView.contains("case .breathworkLibrary: BreathworkLibraryView()"))
        // Both exercises stay reachable with their introduction (the existing list) through "Alle anzeigen".
        #expect(try page.contains("router.show(.breathworkLibrary)") && page.contains("router.show(.history)"))
    }

    @Test func theFourCardsAreTheFourRealModes() throws {
        let p = try page
        #expect(BreathMode.allCases.count == 4)
        // Two startable modes; Box Breathing is offered in the library's Daily Regulation (04.11.2026).
        for mode in ["quickReset", "dailyRegulation"] { #expect(p.contains(".init(mode: .\(mode),"), "\(mode)") }
        #expect(!p.contains(".init(mode: .classicBox,") && !p.contains(".init(mode: .customBox,"))
        // Titles from the existing texts, durations as on the existing exercise cards – no invented protocols or effects.
        #expect(BreathTexts.modeTitle(.quickReset) == "Quick Reset" && BreathTexts.modeTitle(.dailyRegulation) == "Daily Regulation")
        #expect(BreathTexts.cardMeta == "1–3 Zyklen oder 5 Min" && BoxBreathingTexts.cardMeta == "Classic 3 Min · Custom 1–5 Min")
        #expect(p.contains("\"1–3 Zyklen · \\(PhysiologicalSigh.name)\"") && p.contains("\"5 Min · \\(PhysiologicalSigh.name)\""))
        // Sleep & Recovery and Performance & Activation: previews without a start, no invented exercise or duration.
        #expect(p.contains(".init(mode: nil, title: BreathworkCategory.sleepRecovery.title, detail: \"In Vorbereitung\"")
                && p.contains(".init(mode: nil, title: BreathworkCategory.performanceActivation.title, detail: \"In Vorbereitung\""))
        #expect(p.contains(".accessibilityAddTraits(card.mode == nil ? [] : .isButton)") && p.contains("if let mode = card.mode {"))
        for invented in ["Focus Protocol", "Sleep Protocol", "Performance Protocol", "Sofortige Regulation", "Tiefe Entspannung",
                         "Konzentration & Klarheit", "Aktivierung & Energie", "Dein Atem-Cockpit"] {
            #expect(!p.contains(invented), "\(invented)")
        }
    }

    @Test func everyCardStartsThroughTheExistingModeFlow() throws {
        let p = try page
        #expect(p.contains("return InstructionGate.entryRoute(.breath(mode))"))
        #expect(p.contains("return BoxIntro.isCompleted(c) ? .boxReady(c) : .boxInstructions(c)"))
        #expect(p.contains("return .boxReady(.customBox(.custom()))"))
        #expect(p.contains("router.show(BreathworkStart.route(mode))"))
        // The card's tap area is its visible shape – the oversized photo must not cover "Alle anzeigen" (found in the
        // simulator: a tap on the link opened Quick Reset).
        #expect(p.contains(".clipShape(shape)\n        // The photo is drawn larger") && p.contains(".contentShape(shape)"))
    }

    @Test func historyUsesStoredSessionsOnly() throws {
        let p = try page
        #expect(p.contains("BreathworkActivity.isBreathwork($0)") && p.contains("TrainingActivity.activeSeconds")
                && p.contains("BreathworkActivity.buckets(sessions, range: .week, now: now)"))
        #expect(p.contains("Noch keine Atem-Sessions"))
        // The sample values exist only behind the DEBUG QC switch.
        let debug = try #require(p.range(of: "#if DEBUG"))
        let sample = try #require(p.range(of: "completedSessions: 8, totalMinutes: 37"))
        #expect(debug.lowerBound < sample.lowerBound)
    }

    @Test func theApprovedImagesAreBundled() throws {
        let res = root.appendingPathComponent("Sources/FocusUI/Resources")
        for name in ["bwk-header", "bwk-quick-reset", "bwk-daily-regulation", "bwk-sleep-recovery", "bwk-performance-activation"] {
            #expect(FileManager.default.fileExists(atPath: res.appendingPathComponent("\(name).jpg").path), "\(name)")
        }
    }
}
