import Foundation
import Testing
@testable import FocusCore

/// Step E5: the last used mode (separate from the training experience), the shorter start for known modes, "Modus
/// ändern" on the saccade ready screens only, and a clean navigation stack.
@Suite struct AdaptiveNavigationTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }
    private enum End { case completed, aborted, safety, open }
    private func saccade(_ mode: SaccadeMode?, _ end: End, at offset: TimeInterval, drill: String = PreciseSaccades.drillId) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drill, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: Fixtures.device,
                              timingClock: .machAbsoluteTime)
        if let mode {
            s.preciseSaccades = PreciseSaccadesRecord(configuration: mode == .display ? .display(DisplaySaccadeConfiguration())
                                                                                      : .realWorld(RealWorldSaccadeConfiguration()))
        }
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        switch end {
        case .completed: try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(33), sessionTimeMs: 33_000)
        case .aborted: try s.lifecycle.abort(at: s.createdAt.addingTimeInterval(9), sessionTimeMs: 9_000, reason: .userCancelled)
        case .safety: try s.lifecycle.abort(at: s.createdAt.addingTimeInterval(9), sessionTimeMs: 9_000, reason: .safetyStop,
                                            safetyCriterion: SafetyStopCriterion.allCases.first)
        case .open: break
        }
        return s
    }

    @Test func noHistoryMeansNoLastMode() {
        #expect(LastUsedMode.saccadeMode(sessions: []) == nil)
    }

    @Test func anEndedEarlySessionSetsTheLastModeButNeverTheExperience() throws {
        let sessions = [try saccade(.display, .completed, at: 0), try saccade(.display, .completed, at: 60),
                        try saccade(.realWorld, .aborted, at: 120)]
        #expect(LastUsedMode.saccadeMode(sessions: sessions) == .realWorld)
        #expect(TrainingExperience.completedSessions(drillId: PreciseSaccades.drillId, mode: "real-world", in: sessions) == 0)
        #expect(TrainingExperience.completedSessions(drillId: PreciseSaccades.drillId, mode: "display", in: sessions) == 2)
        // Only aborted sessions: a last mode, still no experience.
        let onlyAborted = [try saccade(.display, .aborted, at: 0)]
        #expect(LastUsedMode.saccadeMode(sessions: onlyAborted) == .display)
        #expect(TrainingExperience.completedSessions(drillId: PreciseSaccades.drillId, mode: "display", in: onlyAborted) == 0)
        // A safety stop is not a clearance either: it only names the mode; the entry still runs through stage and READY.
        #expect(LastUsedMode.saccadeMode(sessions: [try saccade(.display, .safety, at: 0)]) == .display)
    }

    @Test func unreliableRecordsAreSkipped() throws {
        let completedDisplay = try saccade(.display, .completed, at: 0)
        // An unfinished session (open recovery) is not an ended choice; a record without mode is never guessed.
        let open = try saccade(.realWorld, .open, at: 60)
        let noMode = try saccade(nil, .completed, at: 120)
        let otherDrill = try saccade(nil, .completed, at: 180, drill: Convergence.drillId)
        #expect(LastUsedMode.saccadeMode(sessions: [completedDisplay, open, noMode, otherDrill]) == .display)
        #expect(LastUsedMode.saccadeMode(sessions: [open, noMode]) == nil)
        // A mode that no longer exists is not accepted.
        #expect(LastUsedMode.mode(drillId: PreciseSaccades.drillId, validModes: ["real-world"], sessions: [completedDisplay]) == nil)
        // Deleted sessions are not in the list: removing the newest falls back to the one before.
        let newer = try saccade(.realWorld, .completed, at: 240)
        #expect(LastUsedMode.saccadeMode(sessions: [completedDisplay, newer]) == .realWorld)
        #expect(LastUsedMode.saccadeMode(sessions: [completedDisplay]) == .display)
    }

    @Test func modesHaveIndependentStages() throws {
        let name = "focus.tests.e5.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
        let store = InstructionStatusStore(defaults: d), legacy = InstructionCompletionStore(defaults: d)
        let display = InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: "display")!
        let real = InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: "real-world")!
        store.markCompleted(display)
        let sessions = [try saccade(.display, .completed, at: 0), try saccade(.display, .completed, at: 60)]
        let proto = { (m: String) in InstructionProtocol(drillId: PreciseSaccades.drillId, mode: m, drillVersion: 1, texts: ["x"]) }
        // Display = TRAIN, Realitätsmodus = LEARN: no instruction progress carries over between the modes.
        #expect(store.stage(display, legacy: proto("display"), legacyStore: legacy, sessions: sessions) == .train)
        #expect(store.stage(real, legacy: proto("real-world"), legacyStore: legacy, sessions: sessions) == .learn)
    }

    @Test func entryPointsShareTheGateAndTheStackStaysClean() throws {
        let detail = try text("Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift")
        #expect(detail.contains("router.show(ExerciseActions.startRoute(drillId: profile.drillId, sessions: model.sessions))"))
        let lib = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(lib.contains("LastUsedMode.saccadeMode(sessions: sessions) ?? session.preciseSaccades?.modeId"))
        // Home and Today's Focus open the detail page (overview with safety context), which then starts adaptively.
        #expect(try text("Sources/FocusUI/Screens/TodaysFocusCard.swift").contains("router.show(.neuroDrill(drill.id))"))
        #expect(try text("Sources/FocusUI/Screens/HomeSections.swift").contains("router.show(.neuroDrill(drill.id))"))
        // Stack: REMEMBER and "Modus ändern" replace the current screen; no duplicate target on top of itself.
        let nav = try text("Sources/FocusUI/Support/AdaptiveEntry.swift")
        #expect(nav.contains("if !path.isEmpty { path.removeLast() }\n        if path.last != route { path.append(route) }"))
    }

    @Test func changeModeIsOnlyOnTheSaccadeReadyScreens() throws {
        let layout = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(layout.contains("var changeModeRoute: AppRoute? = nil") && layout.contains("if let changeModeRoute {")
                && layout.contains("Button { AdaptiveNavigation.replaceTop(with: changeModeRoute, router: router) } label: {")
                && layout.contains("Label(\"Modus ändern\", systemImage: \"arrow.left.arrow.right\")"))
        // In the header beside the mode, before the safety card; 44 pt; stacked at large text; one occurrence only.
        let ready = layout.components(separatedBy: "struct DrillReadyLayout")[1]
        let change = ready.range(of: "Label(\"Modus ändern\"")!.lowerBound
        #expect(change < ready.range(of: "SafetyStepCard(paragraphs: safety)")!.lowerBound)
        #expect(ready.contains(".frame(minHeight: 44)") && ready.contains("dynamicTypeSize >= .xxLarge")
                && ready.components(separatedBy: "Label(\"Modus ändern\"").count - 1 == 1)
        // Without the option the header is exactly the previous subtitle line.
        #expect(ready.contains("} else {\n                        Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)\n                    }"))
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").components(separatedBy: ".changingMode(to: .saccadeModeSelection)").count - 1 == 2)
        for f in ["Convergence/ConvergenceIntroViews.swift", "Peripheral/PeripheralViews.swift", "Stroop/StroopIntroViews.swift",
                  "VOR/VORIntroViews.swift", "Pursuit/PursuitIntroViews.swift", "GazeStab/GazeStabIntroViews.swift",
                  "Tongue/TongueIntroViews.swift", "Breathwork/BreathworkSessionViews.swift", "Breathwork/BoxBreathingViews.swift"] {
            #expect(!(try text("Sources/FocusUI/" + f)).contains("changingMode"), "\(f)")
        }
        // READY stays before every training: no entry goes to a session.
        #expect(!(try text("Sources/FocusUI/Support/AdaptiveEntry.swift")).contains("Session("))
    }
}
