import Foundation
import Testing
@testable import FocusCore

@Suite struct ConfigurationComparabilityTests {
    private let sr = LegacyDrills.stableResponse

    /// Completed, comparable-looking Stable Response session with the given drill reference.
    private func session(at offset: TimeInterval, reference: DrillReference) throws -> SessionRecord {
        var device = DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: .touch, displayRefreshRateHz: 120)
        device.observedRefreshRateHz = 120
        var s = SessionRecord(userId: Fixtures.userId, kind: .training, drill: reference,
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: device,
                              timingClock: .machAbsoluteTime, trials: (0..<20).map { Fixtures.trial($0, block: 1, rt: 250) })
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(60), sessionTimeMs: 60_000)
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: s.createdAt)
        return s
    }

    private func v3Reference() -> DrillReference {
        DrillReference(drillId: sr.id, drillVersion: sr.version, difficultyLevel: 1, stimulusSeed: 7,
                       difficulty: sr.difficulty(level: 1))
    }

    private func v2Reference() -> DrillReference {
        var old = sr.difficulty(level: 1)!
        old.structure = TrialStructure(practiceTrials: 5, blockCount: 3, trialsPerBlock: 20)
        return DrillReference(drillId: sr.id, drillVersion: 2, difficultyLevel: 1, stimulusSeed: 3, difficulty: old)
    }

    @Test func v2AndV3AreNotComparable() throws {
        let v2 = try session(at: 0, reference: v2Reference())
        let v3 = try session(at: 1_000, reference: v3Reference())
        let history = DrillHistory.build(sessions: [v2, v3], drillId: sr.id, userId: nil)
        #expect(history.referenceDrillVersion == 3)
        let old = try #require(history.entries.first { $0.id == v2.id })
        #expect(old.differsFromReferenceConfiguration && old.drillVersion == 2)
        #expect(old.isComparable) // valid session in itself, just a different configuration
        #expect(history.comparableSeries.map(\.id) == [v3.id])
    }

    @Test func sameVersionAndConfigurationAreComparable() throws {
        let a = try session(at: 0, reference: v3Reference())
        var bReference = v3Reference()
        bReference.stimulusSeed = 99 // the seed is not part of the configuration
        let b = try session(at: 1_000, reference: bReference)
        #expect(a.drill?.configurationFingerprint == b.drill?.configurationFingerprint)
        let history = DrillHistory.build(sessions: [a, b], drillId: sr.id, userId: nil)
        #expect(history.entries.allSatisfy { !$0.differsFromReferenceConfiguration })
        #expect(history.comparableSeries.map(\.id) == [a.id, b.id])
    }

    @Test func sameVersionButChangedParametersIsAnotherConfiguration() throws {
        var changed = v3Reference()
        changed.difficulty?.timing.maxForeperiodMs = 3_000
        let a = try session(at: 0, reference: changed)
        let b = try session(at: 1_000, reference: v3Reference())
        #expect(a.drill?.configurationFingerprint != b.drill?.configurationFingerprint)
        let history = DrillHistory.build(sessions: [a, b], drillId: sr.id, userId: nil)
        #expect(history.entries.first { $0.id == a.id }?.differsFromReferenceConfiguration == true)
        #expect(history.comparableSeries.map(\.id) == [b.id])
    }

    @Test func fingerprintIsStableAndHandlesSessionsWithoutSnapshot() throws {
        #expect(v3Reference().configurationFingerprint == v3Reference().configurationFingerprint)
        #expect(v3Reference().configurationFingerprint.hasPrefix("stable-response|v3|L1|"))
        let bare = DrillReference(drillId: sr.id, drillVersion: 2, difficultyLevel: 1, stimulusSeed: nil)
        #expect(bare.configurationFingerprint == "stable-response|v2|L1")
        // An old session file (v2, no difficulty snapshot, no newer fields) still loads and is classified.
        let old = try session(at: 0, reference: bare)
        let json = try FocusJSON.encoder().encode(old)
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: json)
        #expect(decoded == old)
        let current = try session(at: 1_000, reference: v3Reference())
        let history = DrillHistory.build(sessions: [decoded, current], drillId: sr.id, userId: nil)
        #expect(history.entries.first { $0.id == old.id }?.differsFromReferenceConfiguration == true)
    }
}
