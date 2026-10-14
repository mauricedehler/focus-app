import Foundation
import Testing
@testable import FocusCore

@Suite struct FileSessionRepositoryTests {
    func tempRepository() -> FileSessionRepository {
        FileSessionRepository(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    }

    func completedSession(userId: UUID) throws -> SessionRecord {
        let readiness = try ReadinessModel.v1.makeResponse(
            answers: [.sleepQuality: 4, .fatigue: 2, .stress: 3, .motivation: 5, .currentFocus: 3],
            recordedAt: Fixtures.t0.addingTimeInterval(0.25) // sub-second precision must survive
        )
        var s = SessionRecord(userId: userId, kind: .training,
                              drill: DrillReference(drillId: "test-fixture", drillVersion: 1, difficultyLevel: 1, stimulusSeed: .max),
                              createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .simulated,
                              readiness: readiness)
        try s.lifecycle.beginReadiness(at: Fixtures.t0.addingTimeInterval(0.5))
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(20.123), sessionTimeMs: 0)
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(25), sessionTimeMs: 4_877, reason: .systemAlert)
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(30), sessionTimeMs: 9_877)
        try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(80), sessionTimeMs: 59_877)
        return s
    }

    @Test func roundTripPreservesEverything() throws {
        let repo = tempRepository()
        let userId = try repo.localUserId()
        var session = try completedSession(userId: userId)
        session.trials = [
            Fixtures.trial(0, rt: 312.5, plannedLag: 3),
            Fixtures.trial(1, target: false, rt: 280),
        ].map { t in
            TrialRecord(sessionId: session.id, userId: userId, drillId: t.drillId, drillVersion: t.drillVersion,
                        trialIndex: t.trialIndex, block: t.block, difficultyLevel: t.difficultyLevel, stimulusId: t.stimulusId,
                        stimulusType: t.stimulusType, targetClass: t.targetClass, trialStartMs: t.trialStartMs,
                        plannedStimulusOnsetMs: t.plannedStimulusOnsetMs, onsetPresentation: t.onsetPresentation,
                        rawResponseTimestampsMs: t.rawResponseTimestampsMs, responseTimestampMs: t.responseTimestampMs,
                        outcome: t.outcome)
        }
        try repo.save(session)

        let loaded = try repo.allSessions()
        #expect(loaded.unreadable.isEmpty)
        #expect(loaded.sessions == [session])
        #expect(try repo.session(id: session.id) == session)
        #expect(try repo.session(id: UUID()) == nil)
        #expect(loaded.sessions[0].trials[0].estimatedOnsetErrorMs == 3)
        #expect(loaded.sessions[0].drill?.stimulusSeed == .max)
        #expect(loaded.sessions[0].schemaVersion == focusSchemaVersion)
    }

    @Test func unreadableFilesAreReportedNotDropped() throws {
        let repo = tempRepository()
        try repo.save(try completedSession(userId: try repo.localUserId()))
        let broken = repo.directory.appendingPathComponent("sessions/broken.json")
        try Data("{ not json".utf8).write(to: broken)

        let loaded = try repo.allSessions()
        #expect(loaded.sessions.count == 1)
        #expect(loaded.unreadable.map(\.lastPathComponent) == ["broken.json"])
        #expect(FileManager.default.fileExists(atPath: broken.path))
    }

    @Test func emptyRepository() throws {
        let loaded = try tempRepository().allSessions()
        #expect(loaded.sessions.isEmpty && loaded.unreadable.isEmpty)
    }

    @Test func localUserIdIsStable() throws {
        let repo = tempRepository()
        #expect(try repo.localUserId() == repo.localUserId())
    }
}
