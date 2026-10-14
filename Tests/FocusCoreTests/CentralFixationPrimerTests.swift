import Foundation
import Testing
@testable import FocusCore

@Suite struct CentralFixationPrimerTests {
    private let flowId = UUID()

    private func readiness() throws -> ReadinessResponse {
        try ReadinessModel.v1.makeResponse(
            answers: [.sleepQuality: 4, .fatigue: 2, .stress: 3, .motivation: 5, .currentFocus: 3], recordedAt: Fixtures.t0)
    }

    private func primer(_ config: FixationConfiguration = .standard, withReadiness: Bool = true) throws -> SessionRecord {
        var s = try CentralFixationSession.make(
            userId: Fixtures.userId, flowId: flowId, configuration: config, createdAt: Fixtures.t0,
            appVersion: "0.1.0", device: Fixtures.device, readiness: withReadiness ? try readiness() : nil)
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(5), sessionTimeMs: 0)
        s.fixation?.startedAt = Fixtures.t0.addingTimeInterval(5)
        return s
    }

    private func finished(_ s: SessionRecord, reached: Bool = true, report: PrimerSelfReport? = nil) throws -> SessionRecord {
        var s = s
        let ms = reached ? s.fixation!.plannedDurationMs : 12_000
        try CentralFixationSession.finish(&s, at: Fixtures.t0.addingTimeInterval(60), completedDurationMs: ms,
                                          sessionTimeMs: ms, reachedPlannedDuration: reached, selfReport: report)
        return s
    }

    /// Completed Stable Response session in the same flow, linked to `link`.
    private func stableResponse(link: PrimerLink?, flow: UUID? = nil) throws -> SessionRecord {
        var s = SessionRecord(
            userId: Fixtures.userId, kind: .training,
            drill: DrillReference(drillId: DrillCatalog.stableResponse.id, drillVersion: DrillCatalog.stableResponse.version,
                                  difficultyLevel: 1, stimulusSeed: 1),
            createdAt: Fixtures.t0.addingTimeInterval(70), appVersion: "0.1.0", device: Fixtures.device,
            timingClock: .machAbsoluteTime, trials: (0..<20).map { Fixtures.trial($0, block: 1, rt: 250) })
        s.flowId = flow
        s.primer = link
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(75), sessionTimeMs: 0)
        try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(260), sessionTimeMs: 185_000)
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        return s
    }

    // 1
    @Test func createsOwnPrimerSession() throws {
        let s = try primer()
        #expect(s.kind == .primer)
        #expect(s.drill?.drillId == DrillCatalog.centralFixationStability.id)
        #expect(s.drill?.drillVersion == DrillCatalog.centralFixationStability.version)
        #expect(s.flowId == flowId)
        #expect(s.readiness != nil)
        #expect(s.lifecycle.events.map(\.phase) == [.created, .readiness, .running])
        #expect(s.trials.isEmpty)
    }

    // 2
    @Test func defaultsTo45Seconds() {
        #expect(FixationConfiguration.standard.durationSeconds == 45)
        #expect(FixationConfiguration.standard.targetDiameterPoints == FixationConfiguration.defaultTargetDiameterPoints)
        #expect(!FixationConfiguration.standard.isDebugOverride)
        #expect(DrillCatalog.centralFixationStability.nominalDurationSeconds == 45)
    }

    // 3
    @Test func allowsOnly30_45_60Seconds() throws {
        #expect(try FixationConfiguration(durationSeconds: 30).durationSeconds == 30)
        #expect(try FixationConfiguration(durationSeconds: 60).durationSeconds == 60)
        #expect(throws: FixationConfigurationError.durationNotAllowed(50)) { try FixationConfiguration(durationSeconds: 50) }
        #expect(throws: FixationConfigurationError.durationNotAllowed(120)) { try FixationConfiguration(durationSeconds: 120) }
        #expect(throws: FixationConfigurationError.invalidTargetSize(0)) { try FixationConfiguration(targetDiameterPoints: 0) }
        #expect(try primer(FixationConfiguration(durationSeconds: 60)).fixation?.plannedDurationMs == 60_000)
        #expect(FixationConfiguration.debugOverride(durationSeconds: 5).isDebugOverride)
    }

    // 4
    @Test func completionState() throws {
        let s = try finished(primer())
        #expect(s.fixation?.outcome == .completed)
        #expect(s.phase == .completed)
        #expect(s.fixation?.completedDurationMs == 45_000)
        let link = PrimerLink(primerSession: s)
        #expect(link.completed && !link.stoppedForSymptoms && link.allowsAutomaticContinuation)

        let early = try finished(primer(), reached: false)
        #expect(early.fixation?.outcome == .cancelled)
        #expect(early.lifecycle.abortReason == .userCancelled)
        #expect(!PrimerLink(primerSession: early).completed)
    }

    // 5
    @Test func interruptionIsRecorded() throws {
        var s = try primer()
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(20), sessionTimeMs: 15_000, reason: .appBackgrounded)
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(40), sessionTimeMs: 35_000)
        s = try finished(s)
        #expect(s.lifecycle.interruptionCount == 1)
        #expect(s.fixation?.outcome == .completed)
    }

    // 6
    @Test func symptomStopIsRecorded() throws {
        let report = try PrimerSelfReport(easeOfHoldingGaze: 2, discomfortReported: true, symptoms: [.dizziness, .nausea])
        let s = try finished(primer(), reached: false, report: report)
        #expect(s.fixation?.outcome == .stoppedForSymptoms)
        #expect(s.phase == .aborted)
        #expect(s.lifecycle.abortReason == .safetyStop)
        #expect(s.lifecycle.events.last?.safetyCriterion == .meaningfulDizziness)
    }

    // 7
    @Test func selfReportPersists() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("primer-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        let report = try PrimerSelfReport(easeOfHoldingGaze: 4, discomfortReported: false)
        let s = try finished(primer(), report: report)
        try repo.save(s)
        let loaded = try #require(try repo.session(id: s.id))
        #expect(loaded.fixation?.selfReport == report)
        #expect(loaded.fixation == s.fixation)
    }

    @Test func selfReportValidation() {
        #expect(throws: PrimerSelfReportError.easeOutOfScale(7)) { try PrimerSelfReport(easeOfHoldingGaze: 7) }
        #expect(throws: PrimerSelfReportError.symptomsWithoutDiscomfort) {
            try PrimerSelfReport(discomfortReported: false, symptoms: [.headache])
        }
    }

    // 8
    @Test func primerIsLinkedToStableResponse() throws {
        let p = try finished(primer(), report: try PrimerSelfReport(easeOfHoldingGaze: 4, discomfortReported: false))
        let sr = try stableResponse(link: PrimerLink(primerSession: p), flow: flowId)
        #expect(sr.flowId == p.flowId)
        #expect(sr.primer?.primerSessionId == p.id)
        #expect(sr.primer?.primerDrillId == DrillCatalog.centralFixationStability.id)
        #expect(sr.primer?.plannedDurationSeconds == 45)
        #expect(sr.primer?.completedDurationSeconds == 45)
        #expect(sr.primer?.selfReport?.easeOfHoldingGaze == 4)
        // Trial data stay separate.
        #expect(p.trials.isEmpty && sr.trials.count == 20 && sr.fixation == nil)
    }

    // 9
    @Test func stableResponseStoresPrimerCondition() throws {
        let p = try finished(primer())
        let sr = try stableResponse(link: PrimerLink(primerSession: p), flow: flowId)
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(sr))
        #expect(decoded.primer?.condition == .centralFixation)
        #expect(decoded == sr)
    }

    // 10
    @Test func noPrimerConditionWorks() throws {
        let sr = try stableResponse(link: .noPrimer, flow: UUID())
        #expect(sr.primer?.condition == PrimerCondition.none)
        #expect(sr.primer?.primerSessionId == nil)
        #expect(PrimerLink.noPrimer.allowsAutomaticContinuation)
        let entry = try #require(DrillHistory.build(sessions: [sr], drillId: DrillCatalog.stableResponse.id, userId: nil).entries.first)
        #expect(entry.primerCondition == PrimerCondition.none && entry.isComparable)
    }

    // 11
    @Test func oldSessionsWithoutPrimerFieldsLoad() throws {
        let sr = try stableResponse(link: nil)
        let json = String(decoding: try FocusJSON.encoder().encode(sr), as: UTF8.self)
        #expect(!json.contains("\"primer\"") && !json.contains("flowId") && !json.contains("\"fixation\""))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(decoded.primer == nil && decoded.flowId == nil && decoded.fixation == nil)
        let entry = try #require(DrillHistory.build(sessions: [decoded], drillId: DrillCatalog.stableResponse.id, userId: nil).entries.first)
        #expect(entry.primerCondition == nil && entry.isComparable)
    }

    // 12
    @Test func historyShowsPrimerMetadataWithoutMixingInPrimerSessions() throws {
        let p = try finished(primer())
        let withPrimer = try stableResponse(link: PrimerLink(primerSession: p), flow: flowId)
        let history = DrillHistory.build(sessions: [p, withPrimer], drillId: DrillCatalog.stableResponse.id, userId: nil)
        #expect(history.entries.map(\.id) == [withPrimer.id]) // primer session is not a Stable Response entry
        #expect(history.entries.first?.primerCondition == .centralFixation)
        #expect(history.entries.first?.primer?.completed == true)
    }

    @Test func debugPrimerIsNotComparable() throws {
        let p = try finished(primer(.debugOverride(durationSeconds: 5)))
        let sr = try stableResponse(link: PrimerLink(primerSession: p), flow: flowId)
        let entry = try #require(DrillHistory.build(sessions: [sr], drillId: DrillCatalog.stableResponse.id, userId: nil).entries.first)
        #expect(entry.exclusionReasons.contains(.debugPrimer))
    }

    // 13
    @Test func symptomStopBlocksAutomaticContinuation() throws {
        let report = try PrimerSelfReport(discomfortReported: true, symptoms: [.eyeStrain])
        let completedButUnwell = try finished(primer(), reached: true, report: report)
        #expect(completedButUnwell.fixation?.outcome == .stoppedForSymptoms)
        #expect(!PrimerLink(primerSession: completedButUnwell).allowsAutomaticContinuation)
        let unspecified = try finished(primer(), reached: false, report: try PrimerSelfReport(discomfortReported: true))
        #expect(!PrimerLink(primerSession: unspecified).allowsAutomaticContinuation)
        #expect(unspecified.lifecycle.events.last?.safetyCriterion == .worseningWellbeing)
    }

    // 14
    @Test func noObjectiveFixationMetricsAreGenerated() throws {
        let s = try finished(primer(), report: try PrimerSelfReport(easeOfHoldingGaze: 3, discomfortReported: false))
        #expect(s.trials.isEmpty)
        #expect(s.analysis == nil)
        #expect(DrillCatalog.centralFixationStability.scoring == nil)
        let data = try FocusJSON.encoder().encode(s.fixation)
        let keys = Set(try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any]).keys)
        // Only durations, outcome and the self-report — nothing that looks like a gaze measurement.
        #expect(keys == ["configuration", "startedAt", "endedAt", "completedDurationMs", "outcome", "selfReport"])
    }

    @Test func centralFixationDefinitionMakesNoRegulationClaim() {
        let d = DrillCatalog.centralFixationStability
        #expect(d.version == 2)
        #expect(d.category == .visualAttentionControl)
        #expect(!d.secondarySkills.contains(.arousalControl))
        #expect(d.evidence.neuroRoles == [.neuroPrimer, .neuroSupport])
    }
}
