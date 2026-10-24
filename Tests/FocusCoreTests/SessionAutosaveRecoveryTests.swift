import Foundation
import Testing
@testable import FocusCore

/// Autosave/recovery as the drill controllers use it: every step is saved to a real `FileSessionRepository`,
/// a "process end" drops all in-memory state, and a fresh repository instance reads the files back.
@Suite struct SessionAutosaveRecoveryTests {
    private let dir = FileManager.default.temporaryDirectory.appendingPathComponent("autosave-\(UUID().uuidString)")
    private var repo: FileSessionRepository { FileSessionRepository(directory: dir) }
    /// Simulates an app restart: new repository instance, nothing kept in memory.
    private func relaunch() -> FileSessionRepository { FileSessionRepository(directory: dir) }

    private func readiness() throws -> ReadinessResponse {
        try ReadinessModel.v1.makeResponse(
            answers: [.sleepQuality: 3, .fatigue: 3, .stress: 2, .motivation: 4, .currentFocus: 3], recordedAt: Fixtures.t0)
    }

    /// Session as `TrialDrillController.prepareSession()` creates it (before the drill starts).
    private func prepared(flowId: UUID = UUID(), withReadiness: Bool = true) throws -> SessionRecord {
        let sr = LegacyDrills.stableResponse
        var s = SessionRecord(
            id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
            drill: DrillReference(drillId: sr.id, drillVersion: sr.version, difficultyLevel: 1, stimulusSeed: 5,
                                  difficulty: sr.difficulty(level: 1)),
            createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime,
            readiness: withReadiness ? try readiness() : nil)
        if withReadiness { try s.lifecycle.beginReadiness(at: Fixtures.t0) }
        s.flowId = flowId
        s.primer = .noPrimer
        return s
    }

    private func machine() throws -> TrialStateMachine {
        try TrialStateMachine(drill: LegacyDrills.stableResponse, difficultyLevel: 1,
                              sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: 5)
    }

    /// Runs `count` trials with 300 ms responses, appending and autosaving after each one.
    private func runTrials(_ count: Int, _ m: inout TrialStateMachine, _ s: inout SessionRecord, from start: Double = 0) throws -> Double {
        var t = start
        for _ in 0..<count {
            guard let trial = m.startNextTrial(at: t) else { break }
            m.stimulusPresented(.simulated(displayAtMs: trial.plannedOnsetMs))
            _ = m.recordResponse(atMs: trial.plannedOnsetMs + 300)
            let closed = m.closeActiveTrial(atMs: trial.plannedOnsetMs + 300)
            try s.append(try #require(closed))
            try repo.save(s)
            t = trial.plannedOnsetMs + 300
        }
        return t
    }

    // 1
    @Test func sessionIsSavedRightAfterCreation() throws {
        let s = try prepared(withReadiness: false)
        try repo.save(s)
        let loaded = try #require(try relaunch().session(id: s.id))
        #expect(loaded.phase == .created && loaded.trials.isEmpty)
    }

    // 2
    @Test func readinessIsPersistedBeforeTheDrillStarts() throws {
        let s = try prepared()
        try repo.save(s)
        let loaded = try #require(try relaunch().session(id: s.id))
        #expect(loaded.phase == .readiness)
        #expect(loaded.readiness == s.readiness)
    }

    // 3, 20
    @Test func trialsArePersistedDuringTheSessionWithoutDuplicates() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        try repo.save(s)
        var m = try machine()
        _ = try runTrials(7, &m, &s)
        try repo.save(s) // repeated autosave of the same state
        try repo.save(s)
        let loaded = try #require(try relaunch().session(id: s.id))
        #expect(loaded.phase == .running)
        #expect(loaded.trials.map(\.trialIndex) == Array(0..<7))
        #expect(throws: SessionRecordError.trialOutOfOrder(6)) { try s.append(s.trials[6]) }
    }

    // 4, 6, 7
    @Test func backgroundingPersistsInterruptedTrialWithRawTimestampsOnly() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        let t = try runTrials(3, &m, &s)
        // Trial 3 is running: stimulus shown, an anticipation response recorded, then the app goes inactive.
        let started = m.startNextTrial(at: t)
        let active = try #require(started)
        m.stimulusPresented(.simulated(displayAtMs: active.plannedOnsetMs))
        _ = m.recordResponse(atMs: active.plannedOnsetMs + 40) // premature (< 100 ms)
        let paused = m.pause(atMs: active.plannedOnsetMs + 60)
        try s.append(try #require(paused))
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(30), sessionTimeMs: active.plannedOnsetMs + 60,
                                  reason: .appBackgrounded)
        try repo.save(s)

        let loaded = try #require(try relaunch().session(id: s.id))
        #expect(loaded.phase == .interrupted)
        let last = try #require(loaded.trials.last)
        #expect(last.trialIndex == 3 && last.outcome == .invalid && last.invalidReason == .interrupted)
        #expect(last.estimatedStimulusOnsetMs == active.plannedOnsetMs)            // measured onset kept
        #expect(last.rawResponseTimestampsMs == [active.plannedOnsetMs + 40])       // raw timestamp kept
        #expect(last.responseTimestampMs == nil && last.reactionTimeMs == nil)      // nothing invented
    }

    // 5, 8, 12
    @Test func processEndLeavesRecoverableSessionThatEndsAsIncomplete() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        _ = try runTrials(4, &m, &s)
        // Process ends here (no final save). Next launch:
        let restarted = relaunch()
        let unfinished = SessionRecoveryPolicy.unfinished(try restarted.allSessions().sessions)
        #expect(unfinished.map(\.id) == [s.id])

        let found = unfinished[0]
        let ended = try SessionRecoveryPolicy.endAsIncomplete(found, detectedAt: Fixtures.t0.addingTimeInterval(500),
                                                             now: Fixtures.t0.addingTimeInterval(510))
        try restarted.save(ended)
        let reloaded = try #require(try relaunch().session(id: s.id))
        #expect(reloaded.phase == .aborted && reloaded.phase != .completed)
        #expect(reloaded.lifecycle.abortReason == .appTerminated)
        #expect(reloaded.recovery?.lastPersistedPhase == .running)
        #expect(reloaded.trials == found.trials)   // raw data untouched
        #expect(reloaded.analysis == nil)          // no performance interpretation
        #expect(SessionRecoveryPolicy.unfinished(try relaunch().allSessions().sessions).isEmpty)
    }

    // 9, 10
    @Test func recoveredSessionIsShownAsNotCompletedAndExcludedFromTrend() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        _ = try runTrials(4, &m, &s)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0.addingTimeInterval(60))
        let history = DrillHistory.build(sessions: [ended], drillId: LegacyDrills.stableResponse.id, userId: nil)
        let entry = try #require(history.entries.first)
        #expect(entry.exclusionReasons.contains(.notCompleted) && !entry.isComparable)
        #expect(history.comparableSeries.isEmpty && !history.hasEnoughForTrend)
        // Also while still unresolved (phase running):
        let open = DrillHistory.build(sessions: [s], drillId: LegacyDrills.stableResponse.id, userId: nil)
        #expect(open.entries.first?.exclusionReasons.contains(.notCompleted) == true)
    }

    // 11 (Session Data Safety V1): discarding moves the file into the trash – no longer a permanent deletion.
    @Test func recoveredSessionCanBeDiscarded() throws {
        let s = try prepared()
        try repo.save(s)
        try relaunch().moveToTrash(id: s.id)
        #expect(try relaunch().session(id: s.id) == nil)
        #expect(try relaunch().allSessions().sessions.isEmpty)
        #expect(try relaunch().trashedSessions().entries.map(\.session.id) == [s.id])
        #expect(throws: SessionTrashError.notFound(s.id)) { try relaunch().moveToTrash(id: s.id) }   // nothing left to move
    }

    // 13
    @Test func restartCreatesNewSessionWithoutMixingTrials() throws {
        var old = try prepared()
        try old.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        _ = try runTrials(3, &m, &old)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(old, detectedAt: Fixtures.t0, now: Fixtures.t0)
        try repo.save(ended)
        // "Neu starten": a fresh session with its own id; the old file stays as it was.
        let fresh = SessionRecord(userId: Fixtures.userId, kind: .training, drill: old.drill, createdAt: Fixtures.t0.addingTimeInterval(100),
                                  appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        try repo.save(fresh)
        let all = try relaunch().allSessions().sessions
        #expect(all.count == 2 && fresh.id != old.id)
        #expect(all.first { $0.id == fresh.id }?.trials.isEmpty == true)
        #expect(all.first { $0.id == old.id }?.trials == ended.trials)
    }

    // 14, 15, 16
    @Test func centralFixationAutosavesAndRecoversWithoutStartingTraining() throws {
        let flow = UUID()
        var primer = try CentralFixationSession.make(userId: Fixtures.userId, flowId: flow, configuration: .standard,
                                                     createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device,
                                                     readiness: try readiness())
        try primer.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        try repo.save(primer)                                       // autosave at start
        try primer.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(20), sessionTimeMs: 20_000, reason: .appBackgrounded)
        primer.fixation?.completedDurationMs = 20_000
        try repo.save(primer)                                       // autosave on interruption; then the process ends

        let restarted = relaunch()
        let unfinished = SessionRecoveryPolicy.unfinished(try restarted.allSessions().sessions)
        #expect(unfinished.map(\.id) == [primer.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(unfinished[0], detectedAt: Fixtures.t0, now: Fixtures.t0.addingTimeInterval(90))
        try restarted.save(ended)

        let all = try relaunch().allSessions().sessions
        #expect(all.count == 1)                                     // no Stable Response session was created
        #expect(all[0].flowId == flow)
        #expect(all[0].fixation?.outcome == .incomplete)
        #expect(all[0].fixation?.completedDurationMs == 20_000)
        #expect(all[0].readiness != nil)
        let link = PrimerLink(primerSession: all[0])
        #expect(!link.completed && !link.stoppedForSymptoms)
    }

    @Test func flowIdSurvivesAutosaveAndRecoveryOfTrainingSession() throws {
        let flow = UUID()
        var s = try prepared(flowId: flow)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        try repo.save(s)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(try #require(try relaunch().session(id: s.id)),
                                                             detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.flowId == flow && ended.primer == .noPrimer)
    }

    // 17
    @Test func oldSessionFilesStillLoad() throws {
        let s = try prepared()
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(!json.contains("\"recovery\""))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(decoded.recovery == nil && decoded == s)
        let outcome = try FocusJSON.decoder().decode([PrimerOutcome].self, from: Data(#"["completed","stoppedForSymptoms","cancelled"]"#.utf8))
        #expect(outcome == [.completed, .stoppedForSymptoms, .cancelled])
    }

    // 18
    @Test func completedSessionsBehaveAsBefore() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        _ = try runTrials(3, &m, &s)
        try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 60_000)
        try repo.save(s)
        #expect(SessionRecoveryPolicy.unfinished(try relaunch().allSessions().sessions).isEmpty)
        #expect(throws: SessionRecoveryError.alreadyEnded(.completed)) {
            try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
        }
        let loaded = try #require(try relaunch().session(id: s.id))
        #expect(loaded.recovery == nil && loaded.phase == .completed)
    }

    @Test func activeSessionsOfThisProcessAreNotOfferedForRecovery() throws {
        let s = try prepared()
        #expect(SessionRecoveryPolicy.unfinished([s], excluding: [s.id]).isEmpty)
        #expect(SessionRecoveryPolicy.unfinished([s]).map(\.id) == [s.id])
    }

    // 19
    @Test func atomicOverwriteKeepsOneValidFileAndNoLeftovers() throws {
        var s = try prepared()
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var m = try machine()
        for _ in 0..<3 {
            _ = try runTrials(1, &m, &s, from: s.trials.last.map { ($0.responseTimestampMs ?? 0) } ?? 0)
            try repo.save(s)
        }
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.appendingPathComponent("sessions").path)
        #expect(files == ["\(s.id.uuidString).json"])               // no temporary files left behind
        #expect(try relaunch().session(id: s.id)?.trials.count == 3)
        // A damaged file is reported as unreadable, never silently dropped or crashing the load.
        try Data("{ not json".utf8).write(to: dir.appendingPathComponent("sessions/broken.json"))
        let result = try relaunch().allSessions()
        #expect(result.sessions.count == 1 && result.unreadable.count == 1)
    }
}
