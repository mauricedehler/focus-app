import Foundation
import Testing
@testable import FocusCore

@Suite struct ProductFlowHistoryTests {
    private static let answers: [ReadinessItemID: Int] = [.sleepQuality: 4, .fatigue: 2, .stress: 3, .motivation: 5, .currentFocus: 3]

    /// Completed Stable Response session with 5 practice + 20 main hits and its analysis snapshot.
    private func session(
        at date: Date, model: String = "iPhone17,1", display: Int? = 120, observed: Double? = 120,
        readiness: Bool = true, interrupted: Bool = false, completed: Bool = true,
        input: InputMethod = .touch, rt: Double = 250, frameMs: Double? = nil
    ) throws -> SessionRecord {
        var device = DeviceContext(model: model, osVersion: "27.0", inputMethod: input, displayRefreshRateHz: display)
        device.observedRefreshRateHz = observed
        let response = readiness ? try ReadinessModel.v1.makeResponse(answers: Self.answers, recordedAt: date) : nil
        let practice = (0..<5).map { Fixtures.trial($0, block: 0, rt: 9_000, practice: true) }
        let main = (5..<25).map { Fixtures.trial($0, block: 1, rt: rt + Double($0), frameMs: frameMs) }
        var s = SessionRecord(
            userId: Fixtures.userId, kind: .training,
            drill: DrillReference(drillId: DrillCatalog.stableResponse.id, drillVersion: DrillCatalog.stableResponse.version,
                                  difficultyLevel: 1, stimulusSeed: 1),
            createdAt: date, appVersion: "0.1.0", device: device, timingClock: .machAbsoluteTime,
            readiness: response, trials: practice + main
        )
        if readiness { try s.lifecycle.beginReadiness(at: date) }
        try s.lifecycle.run(at: date.addingTimeInterval(10), sessionTimeMs: 0)
        if interrupted {
            try s.lifecycle.interrupt(at: date.addingTimeInterval(20), sessionTimeMs: 10_000, reason: .appBackgrounded)
            try s.lifecycle.run(at: date.addingTimeInterval(30), sessionTimeMs: 10_000)
        }
        if completed {
            try s.lifecycle.complete(at: date.addingTimeInterval(200), sessionTimeMs: 190_000)
        } else {
            try s.lifecycle.abort(at: date.addingTimeInterval(60), sessionTimeMs: 50_000, reason: .userCancelled)
        }
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: date)
        return s
    }

    private func tempRepository() throws -> FileSessionRepository {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("focus-flow-\(UUID().uuidString)")
        return FileSessionRepository(directory: dir)
    }

    @Test func readinessIsStoredAndLinkedToSession() throws {
        let repo = try tempRepository()
        let s = try session(at: Fixtures.t0)
        try repo.save(s)
        let loaded = try #require(try repo.session(id: s.id))
        let readiness = try #require(loaded.readiness)
        #expect(readiness.modelVersion == ReadinessModel.v1.version)
        for (item, value) in Self.answers { #expect(readiness.value(for: item) == value) }
        #expect(loaded.lifecycle.events.map(\.phase) == [.created, .readiness, .running, .completed])
        #expect(loaded.drill?.drillId == DrillCatalog.stableResponse.id)
    }

    @Test func practiceTrialsStayExcluded() throws {
        let s = try session(at: Fixtures.t0)
        let a = try #require(s.analysis)
        #expect(a.metrics.counts.practice == 5)
        #expect(a.metrics.reactionTime?.count == 20)
        #expect((a.metrics.reactionTime?.maxMs ?? 0) < 1_000) // practice RTs of 9 s are not included
        #expect(a.timeOnTask.segments.map(\.scoredTrials).reduce(0, +) == 20)
    }

    @Test func historyLoadsMultipleSessionsNewestFirst() throws {
        let repo = try tempRepository()
        for day in 0..<3 { try repo.save(try session(at: Fixtures.t0.addingTimeInterval(Double(day) * 86_400))) }
        let loaded = try repo.allSessions().sessions
        let history = DrillHistory.build(sessions: loaded, drillId: DrillCatalog.stableResponse.id, userId: Fixtures.userId)
        #expect(history.entries.count == 3)
        #expect(history.entries.map(\.date) == history.entries.map(\.date).sorted(by: >))
        #expect(history.comparableSeries.count == 3)
        #expect(history.entries.allSatisfy { $0.medianRTMs != nil && $0.coefficientOfVariation != nil && $0.lapseRate != nil })
    }

    @Test func oldSessionsWithoutReadinessStillLoad() throws {
        let s = try session(at: Fixtures.t0, readiness: false)
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(!json.contains("\"readiness\""))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(decoded.readiness == nil)
        let entry = try #require(DrillHistory.build(sessions: [decoded], drillId: DrillCatalog.stableResponse.id, userId: nil).entries.first)
        #expect(!entry.hasReadiness && entry.isComparable)
    }

    @Test func sessionsWithoutObservedRateStillLoadAndFallBack() throws {
        let s = try session(at: Fixtures.t0, display: 120, observed: nil)
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(!json.contains("observedRefreshRateHz"))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        let entry = try #require(DrillHistory.build(sessions: [decoded], drillId: DrillCatalog.stableResponse.id, userId: nil).entries.first)
        #expect(entry.refreshRateHz == 120 && !entry.refreshRateIsObserved && entry.refreshClass == .hz120)
    }

    @Test func differentRefreshRatesAndDevicesAreFlagged() throws {
        let newest = try session(at: Fixtures.t0.addingTimeInterval(3_000), observed: 120)
        let lowPower = try session(at: Fixtures.t0.addingTimeInterval(2_000), display: 120, observed: 60)
        let otherDevice = try session(at: Fixtures.t0.addingTimeInterval(1_000), model: "iPhone16,1", display: 60, observed: 60)
        let history = DrillHistory.build(sessions: [otherDevice, lowPower, newest], drillId: DrillCatalog.stableResponse.id, userId: nil)
        #expect(history.referenceRefreshClass == .hz120 && history.referenceDeviceModel == "iPhone17,1")
        let byId = Dictionary(uniqueKeysWithValues: history.entries.map { ($0.id, $0) })
        #expect(byId[newest.id]?.differsFromReferenceRefreshClass == false)
        #expect(byId[lowPower.id]?.refreshClass == .hz60)
        #expect(byId[lowPower.id]?.differsFromReferenceRefreshClass == true)
        #expect(byId[lowPower.id]?.differsFromReferenceDevice == false)
        #expect(byId[otherDevice.id]?.differsFromReferenceDevice == true)
        #expect(history.comparableSeries.map(\.id) == [newest.id])
    }

    @Test func interruptedAbortedAndSyntheticSessionsAreNotComparable() throws {
        let normal = try session(at: Fixtures.t0)
        let interrupted = try session(at: Fixtures.t0.addingTimeInterval(1_000), interrupted: true)
        let aborted = try session(at: Fixtures.t0.addingTimeInterval(2_000), completed: false)
        let synthetic = try session(at: Fixtures.t0.addingTimeInterval(3_000), input: .synthetic)
        let history = DrillHistory.build(sessions: [normal, interrupted, aborted, synthetic], drillId: DrillCatalog.stableResponse.id, userId: nil)
        let byId = Dictionary(uniqueKeysWithValues: history.entries.map { ($0.id, $0) })
        #expect(byId[interrupted.id]?.exclusionReasons.contains(.interrupted) == true)
        #expect(byId[aborted.id]?.exclusionReasons.contains(.notCompleted) == true)
        #expect(byId[synthetic.id]?.exclusionReasons.contains(.syntheticResponses) == true)
        #expect(history.comparableSeries.map(\.id) == [normal.id])
        // The reference comes from the newest *comparable* session, not the newest overall.
        #expect(history.entries.first?.id == synthetic.id)
        #expect(history.referenceDeviceModel == "iPhone17,1")
    }

    /// Sessions from before `observedRefreshRateHz`: a 60 Hz run on a 120 Hz screen must not count as 120 Hz.
    @Test func legacySessionUsesPresentationFrameDurationNotDisplayMaximum() throws {
        let current = try session(at: Fixtures.t0.addingTimeInterval(1_000), display: 120, observed: 120)
        let legacy60 = try session(at: Fixtures.t0, display: 120, observed: nil, frameMs: 1000.0 / 60)
        let legacy120 = try session(at: Fixtures.t0.addingTimeInterval(500), display: 120, observed: nil, frameMs: 1000.0 / 120)
        let history = DrillHistory.build(sessions: [legacy60, legacy120, current], drillId: DrillCatalog.stableResponse.id, userId: nil)
        let byId = Dictionary(uniqueKeysWithValues: history.entries.map { ($0.id, $0) })
        #expect(byId[legacy60.id]?.refreshRateHz == 60 && byId[legacy60.id]?.refreshRateIsObserved == true)
        #expect(byId[legacy60.id]?.differsFromReferenceRefreshClass == true)
        #expect(byId[legacy120.id]?.refreshClass == .hz120 && byId[legacy120.id]?.differsFromReferenceRefreshClass == false)
        #expect(history.comparableSeries.map(\.id) == [legacy120.id, current.id])
    }

    @Test func trendNeedsEnoughComparableSessions() throws {
        let four = try (0..<4).map { try session(at: Fixtures.t0.addingTimeInterval(Double($0) * 3_600)) }
        #expect(!DrillHistory.build(sessions: four, drillId: DrillCatalog.stableResponse.id, userId: nil).hasEnoughForTrend)
        let five = four + [try session(at: Fixtures.t0.addingTimeInterval(5 * 3_600))]
        #expect(DrillHistory.build(sessions: five, drillId: DrillCatalog.stableResponse.id, userId: nil).hasEnoughForTrend)
    }

    @Test func otherDrillsAndUsersAreNotMixedIn() throws {
        var other = try session(at: Fixtures.t0)
        other.drill?.drillId = "continuous-shapes"
        let mine = try session(at: Fixtures.t0)
        let history = DrillHistory.build(sessions: [other, mine], drillId: DrillCatalog.stableResponse.id, userId: Fixtures.userId)
        #expect(history.entries.map(\.id) == [mine.id])
        #expect(DrillHistory.build(sessions: [mine], drillId: DrillCatalog.stableResponse.id, userId: UUID()).entries.isEmpty)
    }
}
