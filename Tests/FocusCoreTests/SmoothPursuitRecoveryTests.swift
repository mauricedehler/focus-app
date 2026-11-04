import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 06 – unexpected app end during a session. The controller autosaves at start, training start, every pause
/// (exact active time) and at every full 5 s checkpoint of the engine; this suite replays that sequence on the core
/// engine, "kills" the process at a given moment (the last autosave is what is on disk) and runs the existing recovery.
@Suite struct SmoothPursuitRecoveryTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let id = UUID(uuidString: "00000000-0000-0000-0000-0000000000F6")!

    /// Replays a session up to `crashAtMs` (session time) and returns the last autosaved record, the autosave count and
    /// the engine. `pauseAtMs` pauses there (and never resumes before the crash).
    static func persistedAtCrash(_ c: PursuitModeConfiguration, crashAtMs: Double, pauseAtMs: Double? = nil,
                                 resume: (pause: Double, resume: Double)? = nil, step: Double = 8.33)
        throws -> (saved: SessionRecord, saves: Int, engine: PursuitSessionEngine) {
        var s = SessionRecord(id: id, userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: SmoothPursuit.drillId, drillVersion: SmoothPursuit.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0, appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        s.smoothPursuit = PursuitRecord(configuration: c)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var saved = s, saves = 1                                                    // start
        var e = PursuitSessionEngine(configuration: c)
        e.start(atMs: 0)
        func store(_ ms: Double) { let stored = s.smoothPursuit?.activeTrainingMs ?? 0; s.smoothPursuit?.activeTrainingMs = max(stored, ms) }
        var t = 0.0
        while t < crashAtMs {
            if let p = pauseAtMs, t >= p, !e.timeline.isPaused {
                e.pause(atMs: t)
                try s.lifecycle.interrupt(at: Fixtures.t0, sessionTimeMs: t, reason: .appBackgrounded)
                store(e.trainingActiveMs(atMs: t))
                saved = s; saves += 1
            }
            if let r = resume {
                if t >= r.pause, t < r.resume, !e.timeline.isPaused {
                    e.pause(atMs: t); store(e.trainingActiveMs(atMs: t))
                    try s.lifecycle.interrupt(at: Fixtures.t0, sessionTimeMs: t, reason: .userPaused); saved = s; saves += 1
                } else if t >= r.resume, e.timeline.isPaused {
                    e.resume(atMs: t)
                    try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: t); saved = s; saves += 1
                }
            }
            for ev in e.tick(atMs: t) {
                switch ev {
                case .trainingStarted: saved = s; saves += 1
                case .finished:
                    store(e.trainingActiveMs(atMs: t))
                    try s.lifecycle.complete(at: Fixtures.t0, sessionTimeMs: t)
                    s.smoothPursuit?.audioCues = e.audioCues
                    saved = s; saves += 1
                default: break
                }
            }
            if let ms = e.checkpoint(atMs: t) { store(ms); saved = s; saves += 1 }
            t += step
        }
        return (saved, saves, e)
    }

    static func recover(_ s: SessionRecord) throws -> SessionRecord {
        try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
    }

    // MARK: Crash moments

    @Test(arguments: PursuitVariant.allCases)
    func crashAfterTenSecondsKeepsTenSeconds(_ v: PursuitVariant) throws {
        // Preparation 3 s + 10.4 s of training.
        let r = try Self.persistedAtCrash(v.configuration, crashAtMs: 13_400)
        #expect(r.saved.smoothPursuit?.activeTrainingMs == 10_000)
        #expect(r.saved.phase == .running && !r.saved.phase.isTerminal)
        let ended = try Self.recover(r.saved)
        #expect(ended.phase == .aborted && ended.lifecycle.abortReason == .appTerminated)
        #expect(SessionOutcome(ended) == .endedAfterAppExit && !SessionOutcome(ended).isRegularlyCompleted)
        #expect(TrainingActivity.activeSeconds(ended) == 10)
        #expect(ended.smoothPursuit?.audioCues.isEmpty == true)                       // no gong
    }

    @Test(arguments: PursuitVariant.allCases)
    func crashAfterTwentyFiveSecondsKeepsTwentyFiveSeconds(_ v: PursuitVariant) throws {
        let r = try Self.persistedAtCrash(v.configuration, crashAtMs: 3_000 + 25_000 + 300)
        #expect(r.saved.smoothPursuit?.activeTrainingMs == 25_000)
        let ended = try Self.recover(r.saved)
        #expect(TrainingActivity.activeSeconds(ended) == 25 && ended.phase == .aborted)
    }

    @Test(arguments: PursuitVariant.allCases)
    func crashDuringPauseKeepsTheExactTimeAndAddsNothingForThePause(_ v: PursuitVariant) throws {
        // Paused at 12.3 s of training, then 10 minutes in the background, then the process ends.
        let r = try Self.persistedAtCrash(v.configuration, crashAtMs: 3_000 + 12_300 + 600_000, pauseAtMs: 3_000 + 12_300)
        let ms = try #require(r.saved.smoothPursuit?.activeTrainingMs)
        #expect(abs(ms - 12_300) < 10)                                               // one frame step, never the pause
        #expect(r.saved.phase == .interrupted)
        let ended = try Self.recover(r.saved)
        #expect(ended.recovery?.lastPersistedPhase == .interrupted && abs(TrainingActivity.activeSeconds(ended) - 12.3) < 0.01)
    }

    @Test(arguments: PursuitVariant.allCases)
    func crashJustBeforeTheEndKeepsTheLastCheckpointWithoutGong(_ v: PursuitVariant) throws {
        let c = v.configuration
        let r = try Self.persistedAtCrash(c, crashAtMs: c.preparationMs + c.trainingDurationMs - 100)
        let expected = ((c.trainingDurationMs - 100) / 5_000).rounded(.down) * 5_000
        #expect(r.saved.smoothPursuit?.activeTrainingMs == expected)
        #expect(!r.engine.isFinished && r.engine.audioCues.isEmpty && r.saved.phase == .running)
        let ended = try Self.recover(r.saved)
        #expect(SessionOutcome(ended) == .endedAfterAppExit && ended.smoothPursuit?.audioCues.isEmpty == true)
        #expect(TrainingActivity.activeSeconds(ended) < c.trainingDurationMs / 1000)
    }

    @Test func pauseAndResumeBeforeTheCrashCountOnlyActiveTime() throws {
        // 8 s training, 60 s pause, 9 s more training, crash → 17 s trained, last checkpoint 15 s.
        let r = try Self.persistedAtCrash(PursuitVariant.directional.configuration, crashAtMs: 3_000 + 8_000 + 60_000 + 9_000,
                                          resume: (3_000 + 8_000, 3_000 + 8_000 + 60_000))
        #expect(r.saved.smoothPursuit?.activeTrainingMs == 15_000)
        #expect(r.engine.trainingActiveMs(atMs: 80_000) < 17_100)
    }

    @Test func crashDuringPreparationStoresNoTrainingTime() throws {
        let r = try Self.persistedAtCrash(PursuitVariant.infinity.configuration, crashAtMs: 2_000)
        #expect(r.saved.smoothPursuit?.activeTrainingMs == 0)
        #expect(TrainingActivity.activeSeconds(try Self.recover(r.saved)) == 0)
    }

    // MARK: Checkpoint rule

    @Test func checkpointsAreSparseMonotonicAndNeverAheadOfTheTrainedTime() {
        var e = PursuitSessionEngine(configuration: PursuitVariant.variableSpeed.configuration)
        e.start(atMs: 0)
        var points: [Double] = []
        var t = 0.0
        while t < 60_000 {
            _ = e.tick(atMs: t)
            if let ms = e.checkpoint(atMs: t) {
                #expect(ms <= e.trainingActiveMs(atMs: t))
                points.append(ms)
            }
            t += 8.33
        }
        #expect(points == stride(from: 5_000.0, to: 45_000, by: 5_000).map { $0 })  // 8 writes in 45 s, none at the end
        #expect(e.checkpoint(atMs: 70_000) == nil)
        var p = PursuitSessionEngine(configuration: PursuitVariant.infinity.configuration)
        p.start(atMs: 0)
        _ = p.tick(atMs: 3_000)
        p.pause(atMs: 3_000)
        #expect(p.checkpoint(atMs: 100_000) == nil)                                   // no checkpoint while paused
        var a = PursuitSessionEngine(configuration: PursuitVariant.infinity.configuration)
        a.start(atMs: 0)
        _ = a.tick(atMs: 10_000)
        a.abort(atMs: 10_000)
        #expect(a.checkpoint(atMs: 20_000) == nil)
    }

    // MARK: Repeated recovery, duplicates, history

    @Test func repeatedRecoveryIsRefusedAndChangesNothing() throws {
        let r = try Self.persistedAtCrash(PursuitVariant.realWorld.configuration, crashAtMs: 20_000)
        let ended = try Self.recover(r.saved)
        #expect(throws: SessionRecoveryError.alreadyEnded(.aborted)) { try Self.recover(ended) }
        #expect(SessionRecoveryPolicy.unfinished([ended]).isEmpty)
        #expect(SessionRecoveryPolicy.unfinished([r.saved]).map(\.id) == [Self.id])
    }

    @Test func autosavesKeepOneSessionAndHistoryShowsTheRecoveredTime() throws {
        let r = try Self.persistedAtCrash(PursuitVariant.variableSpeed.configuration, crashAtMs: 3_000 + 25_200)
        #expect(r.saves == 1 + 1 + 5)                                                // start, training start, 5 checkpoints
        let ended = try Self.recover(r.saved)
        #expect(ended.id == r.saved.id && ended.createdAt == r.saved.createdAt)       // same file, no second session
        // Repository: saving by id replaces the file.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pursuit-recovery-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        try repo.save(r.saved)
        try repo.save(ended)
        let loaded = try repo.allSessions().sessions
        #expect(loaded.count == 1 && loaded[0].phase == .aborted)
        let other = [try SmoothPursuitVariantTests.completedSession(PursuitVariant.variableSpeed.configuration, offset: -100)]
        let h = PursuitHistory.entries(loaded + other, variant: .variableSpeed)
        #expect(h.count == 2 && h[0].id == Self.id && !h[0].completed && h[0].activeSeconds == 25)
        #expect(h[1].completed && h[1].activeSeconds == 45)                          // the other record is untouched
        #expect(PursuitHistory.summary(h[0]).hasPrefix("25 Sekunden"))
    }

    // MARK: Compatibility, wiring

    @Test func storedSessionsWithoutCheckpointsStillDecodeAndRecover() throws {
        // A session saved by the previous version (only start / training start) is still recovered – with 0 s, as stored.
        var old = pursuitBlankSession()
        old.drill = DrillReference(drillId: SmoothPursuit.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil)
        old.smoothPursuit = PursuitRecord(configuration: .display(PursuitDisplayConfiguration()))
        try old.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(old))
        let ended = try Self.recover(back)
        #expect(ended.smoothPursuit == old.smoothPursuit && TrainingActivity.activeSeconds(ended) == 0)
    }

    @Test func controllerWiresCheckpointsAndPauseTime() throws {
        let c = try source("Sources/FocusUI/Pursuit/PursuitSessionController.swift")
        #expect(c.contains("if let checkpointMs = engine.checkpoint(atMs: targetMs) { saveCheckpoint(checkpointMs) }"))
        let pause = try #require(c.components(separatedBy: "func pause(").last?.components(separatedBy: "func resume()").first)
        #expect(pause.contains("storeActiveTime(engine.trainingActiveMs(atMs: now))") && pause.contains("persist()"))
        let save = try #require(c.components(separatedBy: "private func saveCheckpoint").last?.components(separatedBy: "private func storeActiveTime").first)
        #expect(save.contains("persist()") && !save.contains("gong") && !save.contains("lifecycle"))
        #expect(c.contains("max(stored, ms)"))
        #expect(c.components(separatedBy: "gong.playOnce()").count == 2)
    }
}
