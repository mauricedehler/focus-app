import Foundation
import Testing
@testable import FocusCore

/// Phase 4: Stable Response on the production state machine (deterministic, clock-free).
@Suite struct StableResponseFlowTests {
    let drill = LegacyDrills.stableResponse

    func machine(seed: UInt64 = 7, hold: Bool = true) throws -> TrialStateMachine {
        var m = try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
        if hold { m.holdBeforeBlocks = [1] }
        return m
    }

    @Test func definitionMatchesPhase4Spec() {
        #expect(drill.version == 3)
        #expect(drill.primarySkill == .sustainedAttention)
        #expect(drill.primaryTarget == .attentionStability)
        #expect(drill.secondaryTargets == [.responseControl])
        #expect(drill.evidence.neuroRoles == [.cognitiveCore] && drill.evidence.tier == .e2ResearchSupported)
        #expect(drill.validationIssues().isEmpty)
        let d = drill.difficulty(level: 1)!
        #expect(d.timing.responseEndsTrial && d.stimulusSet.targetProbability == 1)
        #expect(d.timing.minForeperiodMs < d.timing.maxForeperiodMs) // variable ISI
    }

    @Test func validResponseIsHitWithRTAgainstEstimatedOnset() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs + 4))
        #expect(m.recordResponse(atMs: t.plannedOnsetMs + 4 + 310) == .accepted(reactionTimeMs: 310))
        let r = m.closeActiveTrial(atMs: t.plannedOnsetMs + 314)!
        #expect(r.outcome == .hit && r.correct && r.reactionTimeMs == 310)
        #expect(r.plannedForeperiodMs == t.scheduled.foreperiodMs)
        #expect(r.isPractice && r.invalidReason == nil)
    }

    @Test func prematureResponsesAreCountedNotScored() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        #expect(m.recordResponse(atMs: t.plannedOnsetMs - 200) == .premature) // during foreperiod
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        #expect(m.recordResponse(atMs: t.plannedOnsetMs + 50) == .premature)  // anticipation < 100 ms
        let r = m.closeActiveTrial(atMs: t.plannedOnsetMs + 1_500)!
        #expect(r.outcome == .omission && r.prematureResponseCount == 2 && r.reactionTimeMs == nil)
        #expect(r.rawResponseTimestampsMs.count == 2)
    }

    @Test func timeoutIsOmission() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        #expect(m.nextEvent == .closeTrial(atMs: t.plannedOnsetMs + 1_500))
        let r = m.closeActiveTrial(atMs: t.plannedOnsetMs + 1_500)!
        #expect(r.outcome == .omission && r.omission && !r.correct)
    }

    @Test func duplicateResponsesAreExtrasAndRawIsKept() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        _ = m.recordResponse(atMs: t.plannedOnsetMs + 300)
        #expect(m.recordResponse(atMs: t.plannedOnsetMs + 305) == .extra) // second tap before the close
        let r = m.closeActiveTrial(atMs: t.plannedOnsetMs + 300)!
        #expect(r.reactionTimeMs == 300 && r.extraResponseCount == 1)
        #expect(r.rawResponseTimestampsMs == [t.plannedOnsetMs + 300, t.plannedOnsetMs + 305])
    }

    @Test func interruptionAndCancelKeepInvalidTrialsWithReason() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        let interrupted = m.pause(atMs: t.plannedOnsetMs + 100, reason: .interrupted)!
        #expect(interrupted.outcome == .invalid && interrupted.invalidReason == .interrupted)
        m.resume()
        let next = m.startNextTrial(at: 10_000)!
        let cancelled = m.pause(atMs: next.trialStartMs + 50, reason: .sessionCancelled)!
        #expect(cancelled.invalidReason == .sessionCancelled && cancelled.estimatedStimulusOnsetMs == nil)
        #expect(m.completed.count == 2)
    }

    @Test func holdsAfterPracticeUntilReleased() throws {
        var m = try machine()
        simulatePractice(&m)
        #expect(m.completed.count == 5 && m.completed.allSatisfy { $0.isPractice })
        #expect(m.isHeldAtBlockBoundary && m.heldBeforeBlock == 1 && !m.isFinished)
        #expect(m.startNextTrial(at: 99_000) == nil)
        m.releaseHold()
        #expect(m.startNextTrial(at: 99_000)?.scheduled.block == 1)
        #expect(m.scoredProgress == (0, 20)) // short V1 default: 2 × 10
    }

    /// Runs only the practice trials with 300 ms responses.
    func simulatePractice(_ m: inout TrialStateMachine) {
        var t = 0.0
        while let trial = m.startNextTrial(at: t) {
            m.stimulusPresented(.simulated(displayAtMs: trial.plannedOnsetMs))
            _ = m.recordResponse(atMs: trial.plannedOnsetMs + 300)
            m.closeActiveTrial(atMs: trial.plannedOnsetMs + 300)
            t = trial.plannedOnsetMs + 300
        }
    }
}

@Suite struct StableResponseAnalysisTests {
    /// Completed session: 5 practice (very slow RTs) + 60 scored trials with known RTs.
    func session(scoredRTs: (Int) -> Double?, invalidAt: Set<Int> = [], completed: Bool = true,
                 simulator: Bool = false, interrupted: Bool = false) throws -> SessionRecord {
        var s = SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                              createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: DeviceContext(model: "iPhone16,2", osVersion: "27", inputMethod: .touch,
                                                    displayRefreshRateHz: 60, isSimulator: simulator),
                              timingClock: .simulated)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        for i in 0..<65 {
            let practice = i < 5
            let onset = Double(i) * 3_000 + 2_000
            let rt: Double? = practice ? 2_000 : scoredRTs(i - 5)
            let invalid = invalidAt.contains(i)
            try s.append(TrialRecord(
                sessionId: s.id, userId: s.userId, drillId: "stable-response", drillVersion: 2,
                trialIndex: i, block: practice ? 0 : 1 + (i - 5) / 20, difficultyLevel: 1, isPractice: practice,
                stimulusId: "\(i)-dot", stimulusType: .dot, targetClass: .target,
                trialStartMs: onset - 2_000, plannedStimulusOnsetMs: onset,
                onsetPresentation: invalid ? nil : .simulated(displayAtMs: onset),
                rawResponseTimestampsMs: rt.map { [onset + $0] } ?? [],
                responseTimestampMs: invalid ? nil : rt.map { onset + $0 },
                outcome: invalid ? .invalid : (rt == nil ? .omission : .hit),
                invalidReason: invalid ? .interrupted : nil
            ))
        }
        if interrupted {
            try s.lifecycle.interrupt(at: Fixtures.t0, sessionTimeMs: 1, reason: .appBackgrounded)
            try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 2)
        }
        if completed { try s.lifecycle.complete(at: Fixtures.t0, sessionTimeMs: 200_000) }
        else { try s.lifecycle.abort(at: Fixtures.t0, sessionTimeMs: 100_000, reason: .userCancelled) }
        return s
    }

    /// RTs 300, 310, …, 390 repeating; scored trial 59 = 800 ms; scored 10 and 30 omitted.
    func rts(_ k: Int) -> Double? {
        if k == 10 || k == 30 { return nil }
        if k == 59 { return 800 }
        return 300 + Double(k % 10) * 10
    }

    @Test func practiceTrialsDoNotEnterScoredMetrics() throws {
        let s = try session(scoredRTs: rts)
        let a = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        #expect(a.metrics.counts.practice == 5)
        #expect(a.metrics.counts.targets == 60)
        #expect(a.metrics.reactionTime?.maxMs == 800) // practice RTs of 2 000 ms excluded
        #expect(a.timeOnTask.segments.map(\.scoredTrials) == [20, 20, 20])
        #expect(a.timeOnTask.segments.first?.firstTrialIndex == 5)
    }

    @Test func rtDescriptives() throws {
        let a = SessionAnalysis.analyze(try session(scoredRTs: rts), configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        let rt = try #require(a.metrics.reactionTime)
        // 58 hits: values 300…390 (two removed: k=10 → 300, k=30 → 300; k=59 → 800 instead of 390)
        var values: [Double] = (0..<60).compactMap(rts)
        values.sort()
        #expect(rt.count == 58)
        #expect(rt.medianMs == Statistics.median(values))
        #expect(rt.minMs == 300 && rt.maxMs == 800)
        #expect(abs(rt.sdMs! - Statistics.standardDeviation(values)!) < 1e-9)
        #expect(abs(rt.coefficientOfVariation! - rt.sdMs! / rt.meanMs) < 1e-12)
        #expect(rt.iqrMs == Statistics.interquartileRange(values))
        #expect(rt.madMs == Statistics.medianAbsoluteDeviation(values))
    }

    @Test func provisionalLapseThresholdAndClassification() throws {
        let a = SessionAnalysis.analyze(try session(scoredRTs: rts), configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        let l = try #require(a.metrics.lapses)
        let values = (0..<60).compactMap(rts)
        let expected = max(500, Statistics.median(values)! + 2.5 * Statistics.medianAbsoluteDeviation(values)!)
        #expect(l.thresholdMs == expected && l.thresholdMs == 500) // floor applies here
        #expect(l.isProvisional && l.strategy == .provisionalPrototype)
        #expect(l.count == 3)          // 2 omissions + the 800 ms response
        #expect(l.rate == 3.0 / 60.0)
    }

    @Test func timeOnTaskThirds() throws {
        // Slower in the late third: +100 ms for scored trials 40…59.
        let a = SessionAnalysis.analyze(try session(scoredRTs: { k in 300 + (k >= 40 ? 100 : 0) }),
                                        configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        let t = a.timeOnTask
        #expect(t.method == TimeOnTaskAnalysis.method)
        #expect(t.segments.map(\.position) == [.early, .middle, .late])
        #expect(t.segments.map { $0.reactionTime?.medianMs } == [300, 300, 400])
        #expect(t.medianRTChangeLateVsEarlyMs == 100)
        #expect(try #require(t.rtSlopeMsPerMinute) > 0)
        #expect(t.segments.map(\.lastTrialIndex) == [24, 44, 64])
    }

    @Test func thirdsWithRemainderAreDeterministic() {
        let trials = (0..<61).map { Fixtures.trial($0, block: 1, rt: 300) }
        #expect(TimeOnTaskAnalysis.compute(trials: trials, lapseThresholdMs: nil).segments.map(\.scoredTrials) == [21, 20, 20])
    }

    @Test func invalidAndPrematureDoNotEnterRTBasis() throws {
        let s = try session(scoredRTs: { _ in 300 }, invalidAt: [20, 21])
        let a = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        #expect(a.metrics.counts.invalid == 2 && a.metrics.reactionTime?.count == 58)
        #expect(a.metrics.lapses?.basisCount == 58)
    }

    @Test func qualityUsableForCleanCompleteSession() throws {
        let a = SessionAnalysis.analyze(try session(scoredRTs: { _ in 300 }), configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        #expect(a.quality.status == .usable && a.quality.reasons.isEmpty)
        #expect(a.reactionTimesProvisional)
    }

    @Test func qualityCautionForInterruptionSimulatorAndInvalidTrials() throws {
        let s = try session(scoredRTs: { _ in 300 }, invalidAt: [30], simulator: true, interrupted: true)
        let q = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0).quality
        #expect(q.status == .timingCaution)
        #expect(q.reasons == [.interruptions, .invalidTrialsPresent, .simulatorTiming])
    }

    @Test func cancelledOrSparseSessionIsInvalidButKept() throws {
        let cancelled = try session(scoredRTs: { _ in 300 }, completed: false)
        let q1 = SessionAnalysis.analyze(cancelled, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0).quality
        #expect(q1.status == .invalid && q1.reasons.contains(.sessionNotCompleted))

        let sparse = try session(scoredRTs: { k in k < 5 ? 300 : nil })
        let q2 = SessionAnalysis.analyze(sparse, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0).quality
        #expect(q2.status == .invalid && q2.reasons.contains(.tooFewReactionTimes))
    }

    @Test func lateCallbacksTriggerTimingCaution() throws {
        var s = try session(scoredRTs: { _ in 300 })
        s.trials = s.trials.map { t in
            let late = PresentationTiming(callbackMs: t.plannedStimulusOnsetMs + 0.5, targetTimestampMs: t.plannedStimulusOnsetMs,
                                          frameDurationMs: 1000.0 / 60)
            return TrialRecord(sessionId: t.sessionId, userId: t.userId, drillId: t.drillId, drillVersion: t.drillVersion,
                               trialIndex: t.trialIndex, block: t.block, difficultyLevel: 1, isPractice: t.isPractice,
                               stimulusId: t.stimulusId, stimulusType: .dot, targetClass: .target, trialStartMs: t.trialStartMs,
                               plannedStimulusOnsetMs: t.plannedStimulusOnsetMs, onsetPresentation: late,
                               rawResponseTimestampsMs: t.rawResponseTimestampsMs, responseTimestampMs: t.responseTimestampMs,
                               outcome: t.outcome)
        }
        let q = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0).quality
        #expect(q.status == .timingCaution && q.reasons == [.frequentLateCallbacks])
        #expect(q.lateCallbackPresentations == 60)
    }

    @Test func analysisSnapshotRoundTripsWithSession() throws {
        let repo = FileSessionRepository(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var s = try session(scoredRTs: rts)
        s.drill = DrillReference(drillId: "stable-response", drillVersion: 2, difficultyLevel: 1, stimulusSeed: 9,
                                 difficulty: LegacyDrills.stableResponse.difficulty(level: 1))
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        try repo.save(s)
        let loaded = try #require(try repo.session(id: s.id))
        #expect(loaded == s)
        #expect(loaded.analysis?.metrics.lapses?.thresholdMs == 500)
        #expect(loaded.drill?.difficulty == LegacyDrills.stableResponse.difficulty(level: 1))
        #expect(loaded.trials.filter(\.isPractice).count == 5)
        // Raw data is authoritative: recomputation gives the same result.
        #expect(SessionAnalysis.analyze(loaded, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0) == loaded.analysis)
    }
}
