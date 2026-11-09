import Foundation
import Testing
@testable import FocusCore

/// Full neuro reset: no active drills or assessments, retired sessions kept on disk but not shown,
/// infrastructure unchanged.
@Suite struct NeuroResetTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func uiFiles() -> [URL] {
        FileManager.default.enumerator(at: root.appendingPathComponent("Sources/FocusUI"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }

    private func text(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// String literals of all UI files (interpolations removed).
    private func uiLiterals() throws -> [(String, String)] {
        try uiFiles().flatMap { file -> [(String, String)] in
            let source = try String(contentsOf: file, encoding: .utf8)
            return source.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
                .filter { $0.offset % 2 == 1 }.map { (file.lastPathComponent, String($0.element)) }
        }
    }

    private func legacySession(_ drill: DrillDefinition, kind: SessionKind, complete: Bool = true) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: kind,
                              drill: DrillReference(drillId: drill.id, drillVersion: drill.version, difficultyLevel: 1, stimulusSeed: 7,
                                                    difficulty: drill.difficulty(level: 1)),
                              createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime,
                              trials: (0..<12).map { Fixtures.trial($0, rt: 300 + Double($0)) })
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 60_000) }
        return s
    }

    // 1, 2
    @Test func appHasNoActiveDrillsOrAssessments() throws {
        // Since Neurodrill 02 the active catalog holds exactly the new neuro-athletic drills; no assessment yet.
        #expect(DrillCatalog.all.map(\.id) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId, StroopClap.drillId,
                                               VORCancellation.drillId, SmoothPursuit.drillId, GazeStabilization.drillId,
                                               TongueCircles.drillId, AntiSaccades.drillId, NeuroBallControl.drillId, ThumbPinkySwitch.drillId] && DrillCatalog.assessmentDrillIds.isEmpty)
        // The registry also holds the breathwork drills (Breathwork tab only, not part of `DrillCatalog.all`).
        #expect(try DrillCatalog.registry().drills.keys.sorted()
            == [BoxBreathing.drillId, FourSevenEight.drillId, PhysiologicalSigh.drillId, AntiSaccades.drillId, NeuroBallControl.drillId, Convergence.drillId, SmoothPursuit.drillId,
                PeripheralAttention.drillId, PreciseSaccades.drillId, StroopClap.drillId, TongueCircles.drillId, VORCancellation.drillId, GazeStabilization.drillId,
                ThumbPinkySwitch.drillId])
        // Retired definitions stay readable (old data), but are not part of the active catalog.
        #expect(LegacyDrills.all.map(\.id) == ["central-fixation-stability", "stable-response", "continuous-shapes", "f-cpt"])
        for drill in LegacyDrills.all { #expect(try DrillCatalog.registry().drill(id: drill.id) == nil) }
    }

    // 3–8
    @Test func legacyFlowsAndResultViewsAreNotReachable() throws {
        for removed in ["Drills/TrialDrillView.swift", "Drills/TrialDrillController.swift", "Drills/DrillResultView.swift",
                        "Drills/DrillTexts.swift", "Drills/ReadinessView.swift", "Primer/FixationPrimerView.swift",
                        "Primer/FixationPrimerController.swift", "Assessment/FCPTViews.swift",
                        "Assessment/SustainedAttentionViews.swift", "Assessment/FunctionalProfileModelView.swift",
                        "Screens/DrillHistoryView.swift", "Experiments/DistractorTimingPilotViews.swift"] {
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Sources/FocusUI/\(removed)").path), "\(removed)")
        }
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        #expect(!router.contains("trialDrill") && !router.contains("drillHistory"))
        for file in uiFiles() {
            let source = try String(contentsOf: file, encoding: .utf8)
            for symbol in ["LegacyDrills", "TrialDrillView", "DrillHistoryView", "FixationPrimer", "FCPTAnalysis", "DistractorTimingPilot",
                           "SustainedAttention", "FunctionalProfile", "stableResponse", "continuousShapes", "fCPT",
                           "centralFixationStability"] {
                #expect(!source.contains(symbol), "\(file.lastPathComponent): \(symbol)")
            }
        }
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Sources/FocusCore/Experiments").path))
    }

    // 20
    @Test func noLegacyDrillNamesInVisibleUIStrings() throws {
        for (file, literal) in try uiLiterals() {
            for name in ["Stable Response", "Continuous Shapes", "Central Fixation", "F-CPT", "Distractor Timing Pilot",
                         "Sustained Attention Lab", "Aufmerksamkeitsprofil", "Profilmodell"] {
                #expect(!literal.contains(name), "\(file): \"\(literal)\"")
            }
        }
    }

    // 17, 18, 19 — since the dark-green redesign the library lives in the Training tab and Home is a dashboard.
    @Test func homeIsNeutralAndDebugToolsStayDebugOnly() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let tabs = try text("Sources/FocusUI/Screens/TabScreens.swift")
        // Neuro Library 2.0 replaced the old list (and its empty "Assessments" placeholder, no assessment drills exist).
        let library = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(library.contains("Text(\"Neuro\\nLibrary\")") && library.contains("ForEach(NeuroTrainingArea.allCases)"))
        #expect(!library.contains("Hier entstehen") && DrillCatalog.assessmentDrillIds.isEmpty)
        // No scores, readiness values or streaks on Home.
        for forbidden in ["/ 100", "Score", "Streak", "Badge"] { #expect(!home.contains(forbidden), "\(forbidden)") }
        // V6 D2: the readiness note left Home (no value, no placeholder); real activity and the suggestion stay
        // (V7.4: the activity is this week's `WeekActivity` in HomeActivityCard).
        // New Home (09.11.2026): no week card; the skills radar shows stored values only (none exist: "noch nicht gemessen").
        #expect(!home.contains("Readiness") && home.contains("FocusSkillProfile.current(sessions: model.sessions)") && home.contains("TodaysFocus.suggestion"))
        // Every former Home destination is still reachable from a tab root.
        for route in ["router.show(.history)", "router.show(.about)", "router.show(.neuroDrill(drill.id))"] {
            #expect((home + tabs + library).contains(route), "\(route)")
        }
        #expect(tabs.contains("router.show(.timingDiagnostics)"))
        // Timing diagnostics only inside `#if DEBUG`.
        for file in ["Sources/FocusUI/Screens/HomeView.swift", "Sources/FocusUI/Screens/TabScreens.swift",
                     "Sources/FocusUI/Navigation/AppRouter.swift", "Sources/FocusUI/Navigation/RootView.swift"] {
            var debugDepth: [Bool] = []
            for line in try text(file).components(separatedBy: "\n") {
                let t = line.trimmingCharacters(in: .whitespaces)
                if t.hasPrefix("#if") { debugDepth.append(t.contains("DEBUG")) } else if t.hasPrefix("#endif") { _ = debugDepth.popLast() }
                if t.contains("timingDiagnostics") || t.contains("TimingDiagnostics") { #expect(debugDepth.contains(true), "\(file): \(t)") }
            }
        }
    }

    // 9, 10, 11, 12
    @Test func retiredSessionsStayOnDiskUnchangedButAreNotShown() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("reset-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        var sessions = [try legacySession(LegacyDrills.stableResponse, kind: .training),
                        try legacySession(LegacyDrills.continuousShapes, kind: .training),
                        try legacySession(LegacyDrills.fCPT, kind: .assessment),
                        try legacySession(LegacyDrills.centralFixationStability, kind: .primer),
                        try legacySession(LegacyDrills.stableResponse, kind: .training, complete: false)]
        sessions[0].analysis = SessionAnalysis.analyze(sessions[0], configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        for s in sessions { try repo.save(s) }
        let files = try FileManager.default.contentsOfDirectory(at: dir.appendingPathComponent("sessions"), includingPropertiesForKeys: nil)
        let before = try Dictionary(uniqueKeysWithValues: files.map { ($0.lastPathComponent, try Data(contentsOf: $0)) })

        let loaded = try FileSessionRepository(directory: dir).allSessions()
        #expect(loaded.sessions.count == 5 && loaded.unreadable.isEmpty)              // persistence still reads them
        let visible = SessionVisibility.visible(loaded.sessions, activeDrills: try DrillCatalog.registry())
        #expect(visible.isEmpty)                                                       // nothing shown, nothing analyzed
        #expect(SessionRecoveryPolicy.unfinished(visible).isEmpty)                     // the unfinished one is not offered either

        let after = try Dictionary(uniqueKeysWithValues: files.map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
        #expect(after == before && after.count == 5)                                   // raw files untouched
        #expect(loaded.sessions.first { $0.id == sessions[0].id }?.trials == sessions[0].trials)

        // Sessions of an active drill are shown again (visibility depends only on the active registry).
        var registry = DrillRegistry()
        try registry.register(LegacyDrills.continuousShapes)
        #expect(SessionVisibility.visible(loaded.sessions, activeDrills: registry).map(\.id) == [sessions[1].id])
    }

    // 13, 14
    @Test func autosaveAndRecoveryInfrastructureStillWork() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("reset-recovery-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        let partial = try legacySession(LegacyDrills.continuousShapes, kind: .training, complete: false)
        try repo.save(partial)                                                         // autosave path (same write)
        let unfinished = SessionRecoveryPolicy.unfinished(try repo.allSessions().sessions)
        #expect(unfinished.map(\.id) == [partial.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(unfinished[0], detectedAt: Fixtures.t0, now: Fixtures.t0)
        try repo.save(ended)
        #expect(SessionRecoveryPolicy.unfinished(try repo.allSessions().sessions).isEmpty)
        #expect(try repo.allSessions().sessions.first?.trials == partial.trials)
    }

    // 15, 16
    @Test func timingEngineAndRTCalculationAreUnchanged() throws {
        // Schedules of the (retired) definitions are byte-identical to before the reset (FNV-1a 64).
        let expected = ["stable-response L1 42": "f99eea40ea65f9cf", "continuous-shapes L2 4242": "638687a608ed8bd4",
                        "f-cpt L1 987654321": "3b425c6e64623e59"]
        for (key, hash) in expected {
            let parts = key.split(separator: " ")
            let drill = try #require(LegacyDrills.all.first { $0.id == parts[0] })
            let level = try #require(drill.difficulty(level: Int(parts[1].dropFirst())!))
            let data = try FocusJSON.encoder().encode(TrialScheduler.schedule(level, seed: UInt64(parts[2])!))
            var h: UInt64 = 0xcbf2_9ce4_8422_2325
            for b in data { h ^= UInt64(b); h = h &* 0x0000_0100_0000_01b3 }
            #expect(String(h, radix: 16) == hash, "\(key)")
        }
        // RT = measured response − estimated onset; anticipation threshold unchanged.
        var m = try TrialStateMachine(drill: LegacyDrills.continuousShapes, difficultyLevel: 1, sessionId: UUID(), userId: UUID(), seed: 3)
        let started = m.startNextTrial(at: 0)
        let trial = try #require(started)
        m.stimulusPresented(.simulated(displayAtMs: trial.plannedOnsetMs + 4))
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 50) == .premature)
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 304) == .accepted(reactionTimeMs: 300))
        #expect(LegacyDrills.fCPT.difficulty(level: 1).map {
            DrillReference(drillId: "f-cpt", drillVersion: 1, difficultyLevel: 1, stimulusSeed: 1, difficulty: $0).configurationFingerprint
        } == "f-cpt|v1|L1|edb429421e8275cc")
    }
}
