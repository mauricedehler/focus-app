import Foundation
import Testing
@testable import FocusCore

/// Continuous Shapes (go/no-go: circle = respond, triangle = withhold) on the shared runtime and metrics.
@Suite struct ContinuousShapesTests {
    let drill = LegacyDrills.continuousShapes

    private func machine(seed: UInt64 = 21) throws -> TrialStateMachine {
        try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
    }

    /// Full run: targets answered at 300 ms except every 8th (omission); every 4th non-target answered (commission).
    private func fullRun(seed: UInt64 = 21) throws -> [TrialRecord] {
        var m = try machine(seed: seed)
        simulate(&m) { s in
            switch s.targetClass {
            case .target: s.index % 8 == 0 ? nil : 300 + Double(s.index % 5) * 20
            case .nonTarget: s.index % 4 == 0 ? 320 : nil
            }
        }
        return m.completed
    }

    private func analysis(_ trials: [TrialRecord]) -> TrialMetrics {
        MetricCalculator.compute(trials: trials, configuration: drill.scoring!, displayRefreshRateHz: 120, observedRefreshRateHz: 120)
    }

    @Test func definitionMatchesProductRole() {
        #expect(drill.version == 3)
        let structure = drill.difficulty(level: 1)!.structure
        #expect((structure.practiceTrials, structure.scoredTrials) == (5, 40)) // short V1 default
        #expect(drill.difficulty(level: 2)!.structure.scoredTrials == 300)    // longer variant kept
        #expect(drill.paradigm == .goNoGo)
        #expect(drill.category == .attentionEndurance)
        #expect(drill.primarySkill == .sustainedAttention)
        #expect(drill.primaryTarget == .attentionEndurance)
        #expect(drill.secondaryTargets == [.responseControl, .lapseControl])
        #expect(drill.evidence.neuroRoles == [.cognitiveCore])
        #expect(drill.evidence.tier == .e2ResearchSupported)
        let level = drill.difficulty(level: 1)!
        #expect(level.stimulusSet.targetStimulus == .circle && level.stimulusSet.nonTargetStimulus == .triangle)
        #expect((0.8...0.85).contains(level.stimulusSet.targetProbability))
        #expect(level.stimulusSet.sizePoints == 96)
        #expect(level.timing.stimulusDurationMs == 250 && !level.timing.responseEndsTrial)
        #expect(drill.scoring == DrillCatalog.provisionalScoring)
        #expect(drill.safety == .standard)
    }

    // 1–4
    @Test func outcomesFollowTargetClassAndResponse() throws {
        let trials = try fullRun()
        #expect(trials.count == 5 + 40)
        for t in trials {
            let responded = t.responseTimestampMs != nil
            switch (t.targetClass, responded) {
            case (.target, true): #expect(t.outcome == .hit)
            case (.target, false): #expect(t.outcome == .omission)
            case (.nonTarget, false): #expect(t.outcome == .correctRejection)
            case (.nonTarget, true): #expect(t.outcome == .commission)
            }
        }
        let outcomes = Set(trials.map(\.outcome))
        #expect(outcomes == [.hit, .omission, .correctRejection, .commission])
    }

    // 5
    @Test func prematureResponseIsCountedNotScored() throws {
        var m = try machine()
        m.startNextTrial(at: 0)
        guard case .presentStimulus(let planned)? = m.nextEvent else { Issue.record("no stimulus"); return }
        #expect(m.recordResponse(atMs: planned - 50) == .premature)  // before onset
        m.stimulusPresented(.simulated(displayAtMs: planned))
        #expect(m.recordResponse(atMs: planned + 60) == .premature)  // faster than the 100 ms threshold
        let closed = m.closeActiveTrial(atMs: planned + 900)
        let record = try #require(closed)
        #expect(record.prematureResponseCount == 2)
        #expect(record.responseTimestampMs == nil)
        #expect(record.outcome == (record.targetClass == .target ? .omission : .correctRejection))
    }

    // 6
    @Test func practiceIsStoredButExcluded() throws {
        let trials = try fullRun()
        let m = analysis(trials)
        #expect(trials.filter(\.isPractice).count == 5)
        #expect(m.counts.practice == 5)
        #expect(m.counts.valid == 40)
        #expect(m.counts.targets + m.counts.nonTargets == 40)
        #expect(m.counts.targets == 32) // 80 % go
    }

    // 7
    @Test func dPrimeNormalCase() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 180, targets: 192, falseAlarms: 6, nonTargets: 48, correction: .logLinear))
        let h = 180.5 / 193, f = 6.5 / 49
        #expect(abs(s.correctedHitRate - h) < 1e-12 && abs(s.correctedFalseAlarmRate - f) < 1e-12)
        #expect(abs(s.rawHitRate - 180.0 / 192) < 1e-12 && abs(s.rawFalseAlarmRate - 6.0 / 48) < 1e-12)
        #expect(abs(s.dPrime - (Statistics.inverseNormalCDF(h) - Statistics.inverseNormalCDF(f))) < 1e-12)
    }

    // 8
    @Test func dPrimeWithAllHitsStaysFinite() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 192, targets: 192, falseAlarms: 5, nonTargets: 48, correction: .logLinear))
        #expect(s.rawHitRate == 1 && s.correctedHitRate < 1)
        #expect(s.dPrime.isFinite && s.criterion.isFinite)
    }

    // 9
    @Test func dPrimeWithoutFalseAlarmsStaysFinite() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 170, targets: 192, falseAlarms: 0, nonTargets: 48, correction: .logLinear))
        #expect(s.rawFalseAlarmRate == 0 && s.correctedFalseAlarmRate > 0)
        #expect(s.dPrime.isFinite && s.criterion.isFinite)
    }

    // 10
    @Test func criterionFormula() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 150, targets: 192, falseAlarms: 20, nonTargets: 48, correction: .logLinear))
        let zh = Statistics.inverseNormalCDF(s.correctedHitRate), zf = Statistics.inverseNormalCDF(s.correctedFalseAlarmRate)
        #expect(abs(s.criterion - (-0.5 * (zh + zf))) < 1e-12)
    }

    // 11
    @Test func accuracyIsCorrectOverValid() throws {
        let m = analysis(try fullRun())
        let correct = m.counts.hits + m.counts.correctRejections
        #expect(abs(m.accuracy! - Double(correct) / Double(m.counts.valid)) < 1e-12)
        #expect(abs(m.hitRate! - Double(m.counts.hits) / Double(m.counts.targets)) < 1e-12)
        #expect(abs(m.falseAlarmRate! - Double(m.counts.commissions) / Double(m.counts.nonTargets)) < 1e-12)
        #expect(m.signalDetection?.signalTrials == m.counts.targets && m.signalDetection?.noiseTrials == m.counts.nonTargets)
    }

    // 12
    @Test func reactionTimesOnlyFromValidGoHits() throws {
        let trials = try fullRun()
        let m = analysis(trials)
        let hitRTs = trials.filter { !$0.isPractice && $0.outcome == .hit }.compactMap(\.reactionTimeMs)
        #expect(m.reactionTime?.count == hitRTs.count)
        #expect(m.reactionTime?.count == m.counts.hits)
        #expect(abs(m.reactionTime!.medianMs - Statistics.median(hitRTs)!) < 1e-9)
        // Commission RTs (320 ms) exist but never enter the RT summary: max hit RT is 380.
        #expect(m.reactionTime!.maxMs <= 380)
    }

    // 13
    @Test func lapseThresholdUsesGoHitsOnly() throws {
        let trials = try fullRun()
        let m = analysis(trials)
        let l = try #require(m.lapses)
        let hitRTs = trials.filter { !$0.isPractice && $0.outcome == .hit }.compactMap(\.reactionTimeMs)
        let expected = max(500, Statistics.median(hitRTs)! + 2.5 * Statistics.medianAbsoluteDeviation(hitRTs)!)
        #expect(abs(l.thresholdMs - expected) < 1e-9)
        #expect(l.isProvisional)
        #expect(l.basisCount == hitRTs.count)
        #expect(l.count == m.counts.omissions) // all hit RTs are < 500 ms here
    }

    // 14
    @Test func timeOnTaskThirdsWithCommissions() throws {
        let trials = try fullRun()
        let tot = TimeOnTaskAnalysis.compute(trials: trials, lapseThresholdMs: 500)
        #expect(tot.segments.map(\.scoredTrials) == [14, 13, 13])
        #expect(tot.segments.compactMap(\.commissions).reduce(0, +) == analysis(trials).counts.commissions)
        #expect(tot.segments.map(\.omissions).reduce(0, +) == analysis(trials).counts.omissions)
    }

    // 15
    @Test func interruptionInvalidatesActiveTrialAndIsExcluded() throws {
        var m = try machine()
        m.startNextTrial(at: 0)
        guard case .presentStimulus(let planned)? = m.nextEvent else { Issue.record("no stimulus"); return }
        m.stimulusPresented(.simulated(displayAtMs: planned))
        let paused = m.pause(atMs: planned + 100)
        let interrupted = try #require(paused)
        #expect(interrupted.outcome == .invalid && interrupted.invalidReason == .interrupted)
        #expect(interrupted.estimatedStimulusOnsetMs == planned)
        let metrics = analysis([interrupted])
        #expect(metrics.counts.valid == 0 && metrics.reactionTime == nil)
    }

    // 16
    @Test func backgroundAndForegroundContinueWithoutDuplicates() throws {
        var m = try machine()
        m.startNextTrial(at: 0)
        guard case .presentStimulus(let planned)? = m.nextEvent else { Issue.record("no stimulus"); return }
        m.stimulusPresented(.simulated(displayAtMs: planned))
        _ = m.pause(atMs: planned + 50)
        #expect(m.isPaused)
        #expect(m.recordResponse(atMs: planned + 300) == .ignored)
        #expect(m.startNextTrial(at: planned + 60) == nil)
        m.resume()
        // Continue the rest of the session after "foreground".
        var steps = 0
        m.startNextTrial(at: 10_000)
        while let event = m.nextEvent, steps < 100_000 {
            steps += 1
            switch event {
            case .presentStimulus(let p): m.stimulusPresented(.simulated(displayAtMs: p))
            case .hideStimulus(let at): m.stimulusHidden(.simulated(displayAtMs: at))
            case .closeTrial(let at): m.closeActiveTrial(atMs: at); m.startNextTrial(at: at)
            }
        }
        let indices = m.completed.map(\.trialIndex)
        #expect(indices == Array(0..<45))
        #expect(m.completed.filter { $0.outcome == .invalid }.count == 1)
    }

    // 17
    @Test func oldRecordsWithoutNewFieldsStillDecode() throws {
        // StimulusSet without sizePoints (e.g. Stable Response snapshots).
        let set = try FocusJSON.decoder().decode(StimulusSet.self, from: Data(#"{"targetStimulus":"dot","targetProbability":1}"#.utf8))
        #expect(set.sizePoints == nil)
        // Time-on-task segment written before `commissions` existed.
        let json = #"{"position":"early","scoredTrials":20,"validTrials":20,"hits":20,"omissions":0,"prematureResponses":0}"#
        let segment = try FocusJSON.decoder().decode(TimeOnTaskSegment.self, from: Data(json.utf8))
        #expect(segment.commissions == nil)
    }

    private func session(at offset: TimeInterval, observed: Double = 120, interrupted: Bool = false,
                         drillId: String? = nil) throws -> SessionRecord {
        var device = DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: .touch, displayRefreshRateHz: 120)
        device.observedRefreshRateHz = observed
        var s = SessionRecord(
            userId: Fixtures.userId, kind: .training,
            drill: DrillReference(drillId: drillId ?? drill.id, drillVersion: drill.version, difficultyLevel: 1, stimulusSeed: 1),
            createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: device,
            timingClock: .machAbsoluteTime, trials: try fullRun())
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if interrupted {
            try s.lifecycle.interrupt(at: s.createdAt.addingTimeInterval(10), sessionTimeMs: 10_000, reason: .appBackgrounded)
            try s.lifecycle.run(at: s.createdAt.addingTimeInterval(20), sessionTimeMs: 10_000)
        }
        try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(300), sessionTimeMs: 290_000)
        s.analysis = SessionAnalysis.analyze(s, configuration: drill.scoring!, at: s.createdAt)
        return s
    }

    // 18
    @Test func historyShowsGoNoGoValuesAndComparisonRules() throws {
        let a = try session(at: 0)
        let b = try session(at: 1_000, interrupted: true)
        let stable = try session(at: 2_000, drillId: LegacyDrills.stableResponse.id)
        let history = DrillHistory.build(sessions: [a, b, stable], drillId: drill.id, userId: Fixtures.userId)
        #expect(history.entries.map(\.id) == [b.id, a.id]) // Stable Response not mixed in
        let entry = try #require(history.entries.first { $0.id == a.id })
        #expect(entry.accuracy == a.analysis?.metrics.accuracy)
        #expect(entry.hitRate == a.analysis?.metrics.hitRate)
        #expect(entry.falseAlarmRate == a.analysis?.metrics.falseAlarmRate)
        #expect(entry.dPrime == a.analysis?.metrics.signalDetection?.dPrime)
        #expect(entry.medianRTMs != nil && entry.coefficientOfVariation != nil && entry.lapseRate != nil)
        #expect(history.entries.first { $0.id == b.id }?.exclusionReasons.contains(.interrupted) == true)
        #expect(history.comparableSeries.map(\.id) == [a.id])
        #expect(!history.hasEnoughForTrend)
    }

    @Test func stableResponseHistoryHasNoGoNoGoValues() throws {
        let s = try session(at: 0)
        var simple = s
        simple.trials = (0..<20).map { Fixtures.trial($0, block: 1, rt: 250) }
        simple.drill?.drillId = LegacyDrills.stableResponse.id
        simple.analysis = SessionAnalysis.analyze(simple, configuration: DrillCatalog.provisionalScoring, at: s.createdAt)
        let entry = try #require(DrillHistory.build(sessions: [simple], drillId: LegacyDrills.stableResponse.id, userId: nil).entries.first)
        #expect(entry.dPrime == nil && entry.accuracy == nil && entry.falseAlarmRate == nil)
    }

    // 19
    @Test func differentRefreshRatesAreFlagged() throws {
        let fast = try session(at: 1_000, observed: 120)
        let slow = try session(at: 0, observed: 60)
        let history = DrillHistory.build(sessions: [slow, fast], drillId: drill.id, userId: nil)
        #expect(history.referenceRefreshClass == .hz120)
        #expect(history.entries.first { $0.id == slow.id }?.differsFromReferenceRefreshClass == true)
        #expect(history.comparableSeries.map(\.id) == [fast.id])
    }
}
