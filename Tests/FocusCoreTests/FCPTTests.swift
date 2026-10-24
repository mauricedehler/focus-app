import Foundation
import Testing
@testable import FocusCore

/// F-CPT v1 on the shared runtime, metrics, persistence and history.
@Suite struct FCPTTests {
    let drill = LegacyDrills.fCPT
    var config: DifficultyConfiguration { drill.difficulty(level: 1)! }
    let seed: UInt64 = 4242

    // Expectations derived from the configuration.
    var practice: Int { config.structure.practiceTrials }
    var perBlock: Int { config.structure.trialsPerBlock }
    func blocks(_ c: TrialCondition) -> [Int] {
        config.blockConditions!.enumerated().filter { $0.element == c }.map { $0.offset + 1 }
    }
    func trials(_ c: TrialCondition) -> Int { blocks(c).count * perBlock }
    var noGoPerBlock: Int { perBlock - Int((Double(perBlock) * config.stimulusSet.targetProbability).rounded()) }
    var distractorsPerBlock: Int { Int((Double(perBlock) * config.distractors!.probability).rounded()) }
    var scored: Int { config.structure.scoredTrials }
    var probeCount: Int { config.thoughtProbes!.blocks.count }

    /// Drives the machine like the app: holds (practice end, condition change, probes) are released,
    /// visual distractors are "drawn" at their planned time. `respond` returns an RT or nil.
    func run(probes: Bool = true, respond: (ScheduledTrial) -> Double?) throws -> (TrialStateMachine, [ThoughtProbeRecord]) {
        var m = try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
        m.holdBeforeBlocks = [1, 4]
        let probeIndices = config.thoughtProbes!.trialIndices(in: m.schedule, seed: seed)
        if probes { m.holdBeforeTrialIndices = Set(probeIndices) }
        var records: [ThoughtProbeRecord] = []
        var now = 0.0
        m.startNextTrial(at: now)
        var steps = 0
        while !m.isFinished, steps < 200_000 {
            steps += 1
            guard let event = m.nextEvent else {
                // Held: answer a probe if this is one, then continue.
                if let before = m.heldBeforeTrialIndex, probeIndices.contains(before), probes {
                    records.append(ThoughtProbeRecord(
                        probeIndex: records.count, beforeTrialIndex: before, afterTrialIndex: m.completed.last?.trialIndex,
                        condition: m.schedule[before].condition, shownAtMs: now, answeredAtMs: now + 4_000,
                        answer: records.count == 0 ? .onTask : .mindWandering))
                    now += 4_000
                }
                m.releaseHold()
                m.startNextTrial(at: now)
                continue
            }
            switch event {
            case .presentStimulus(let planned):
                if let plan = m.activeTrial?.scheduled.distractor {
                    m.distractorPresented(.simulated(displayAtMs: planned + plan.onsetOffsetMs))
                    m.distractorHidden(.simulated(displayAtMs: planned + plan.onsetOffsetMs + plan.durationMs))
                }
                m.stimulusPresented(.simulated(displayAtMs: planned))
                if let s = m.activeTrial?.scheduled, let rt = respond(s) { _ = m.recordResponse(atMs: planned + rt) }
            case .hideStimulus(let at):
                m.stimulusHidden(.simulated(displayAtMs: at))
            case .closeTrial(let at):
                m.closeActiveTrial(atMs: at)
                now = at
                m.startNextTrial(at: at)
            }
        }
        return (m, records)
    }

    /// Go answered at 300–380 ms except every 9th go (omission); every 3rd no-go answered (commission).
    func standardResponder(_ s: ScheduledTrial) -> Double? {
        switch s.targetClass {
        case .target: s.index % 9 == 0 ? nil : 300 + Double(s.index % 5) * 20
        case .nonTarget: s.index % 3 == 0 ? 330 : nil
        }
    }

    func session(trials: [TrialRecord], probes: [ThoughtProbeRecord], observed: Double = 120,
                         input: InputMethod = .touch, complete: Bool = true, version: Int? = nil,
                         offset: TimeInterval = 0) throws -> SessionRecord {
        var device = DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: input, displayRefreshRateHz: 120)
        device.observedRefreshRateHz = observed
        var s = SessionRecord(
            id: Fixtures.sessionId, userId: Fixtures.userId, kind: .assessment,
            drill: DrillReference(drillId: drill.id, drillVersion: version ?? drill.version, difficultyLevel: 1,
                                  stimulusSeed: seed, difficulty: config),
            createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: device,
            timingClock: .machAbsoluteTime, trials: trials)
        var record = AssessmentRecord(protocolId: drill.id, protocolVersion: drill.version,
                                      plannedProbeTrialIndices: probes.map(\.beforeTrialIndex))
        record.thoughtProbes = probes
        s.assessment = record
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(420), sessionTimeMs: 420_000) }
        s.analysis = SessionAnalysis.analyze(s, configuration: drill.scoring!, at: s.createdAt)
        return s
    }

    private func fullAnalysis() throws -> (SessionRecord, FCPTAnalysis) {
        let (m, probes) = try run(respond: standardResponder)
        let s = try session(trials: m.completed, probes: probes)
        return (s, try #require(s.analysis?.assessment))
    }

    // MARK: Definition and schedule

    @Test func definitionIsAnAssessmentWithProvisionalV1Parameters() {
        #expect(drill.validationIssues().isEmpty)
        #expect(LegacyDrills.assessmentDrillIds == [drill.id])
        #expect(drill.version == 1 && drill.paradigm == .goNoGo && drill.evidence.neuroRoles == [.none])
        // Shortened V1 product defaults: 10 practice, 120 clean, 80 distractor; 34 go / 6 no-go per block of 40.
        #expect(practice == 10 && trials(.clean) == 120 && trials(.distractor) == 80)
        #expect(perBlock - noGoPerBlock == 34 && noGoPerBlock == 6 && distractorsPerBlock == 16)
        #expect(config.blockConditions == [.clean, .clean, .clean, .distractor, .distractor])
        #expect((config.timing.minForeperiodMs, config.timing.maxForeperiodMs, config.timing.responseWindowMs) == (200, 400, 900))
        // ≈ 1.2 s per trial: clean 120 ≈ 144 s, distractor 80 ≈ 96 s.
        #expect(abs(config.estimatedMainDurationSeconds() - 240) < 1)
        #expect(drill.nominalDurationSeconds == 240)
        #expect(!config.stimulusSet.targetSymbols!.contains("3") && config.stimulusSet.nonTargetSymbols == ["3"])
    }

    // 2, 3
    @Test func blocksAreClassifiedAndDistractorsPlannedOnlyInDistractorBlocks() {
        let plan = TrialScheduler.schedule(config, seed: seed)
        #expect(plan.filter { $0.condition == .practice }.count == practice)
        #expect(plan.filter { $0.condition == .clean }.count == trials(.clean))
        #expect(plan.filter { $0.condition == .distractor }.count == trials(.distractor))
        #expect(plan.filter { $0.condition == .clean }.allSatisfy { (1...3).contains($0.block) })
        let withDistractor = plan.filter { $0.distractor != nil }
        #expect(withDistractor.count == distractorsPerBlock * blocks(.distractor).count)
        #expect(withDistractor.allSatisfy { $0.condition == .distractor && $0.distractor?.onsetOffsetMs == -150 })
        // Every distractor starts ≥ 40 ms after trial start (device finding: earlier ones could not be shown on time)
        // and ends before the digit.
        #expect(withDistractor.allSatisfy { $0.foreperiodMs + $0.distractor!.onsetOffsetMs >= DrillValidation.minimumDistractorLeadAfterTrialStartMs })
        #expect(withDistractor.allSatisfy { $0.distractor!.onsetOffsetMs + $0.distractor!.durationMs < 0 })
        let positions = Set(withDistractor.compactMap { $0.distractor?.position })
        #expect(positions.isSubset(of: ["top", "right", "bottom", "left"]) && !positions.isEmpty)
        for block in blocks(.distractor) { #expect(plan.filter { $0.block == block && $0.distractor != nil }.count == distractorsPerBlock) }
        // Symbols follow the rule: "3" exactly on no-go trials.
        #expect(plan.allSatisfy { ($0.symbol == "3") == ($0.targetClass == .nonTarget) })
        for block in 1...config.structure.blockCount {
            #expect(plan.filter { $0.block == block && $0.targetClass == .nonTarget }.count == noGoPerBlock)
        }
        // Deterministic.
        #expect(plan == TrialScheduler.schedule(config, seed: seed))
    }

    @Test func otherDrillsAreNotAnnotated() {
        let plan = TrialScheduler.schedule(LegacyDrills.continuousShapes.difficulty(level: 1)!, seed: seed)
        #expect(plan.allSatisfy { $0.condition == nil && $0.symbol == nil && $0.distractor == nil })
    }

    @Test func probeScheduleIsDeterministicAndInsideTheBlocks() {
        let plan = TrialScheduler.schedule(config, seed: seed)
        let probes = config.thoughtProbes!.trialIndices(in: plan, seed: seed)
        #expect(probes.count == probeCount)
        #expect(probes == config.thoughtProbes!.trialIndices(in: plan, seed: seed))
        for (index, block) in zip(probes, config.thoughtProbes!.blocks) {
            let inBlock = plan.filter { $0.block == block }.map(\.index)
            let position = inBlock.firstIndex(of: index)
            let schedule = config.thoughtProbes!
            #expect(position.map { (schedule.minTrialInBlock...schedule.maxTrialInBlock).contains($0) } == true)
        }
    }

    // MARK: Outcomes

    // 1, 4–7, 24
    @Test func outcomesConditionsAndPracticeExclusion() throws {
        let (m, probes) = try run(respond: standardResponder)
        let trials = m.completed
        #expect(trials.count == practice + scored)              // probes are not trials
        #expect(probes.count == probeCount)
        #expect(trials.map(\.trialIndex) == Array(0..<(practice + scored)))
        for t in trials {
            switch (t.targetClass, t.responseTimestampMs != nil) {
            case (.target, true): #expect(t.outcome == .hit)
            case (.target, false): #expect(t.outcome == .omission)
            case (.nonTarget, false): #expect(t.outcome == .correctRejection)
            case (.nonTarget, true): #expect(t.outcome == .commission)
            }
            #expect(t.condition != nil && t.stimulusSymbol != nil)
        }
        let a = try fullAnalysis().1
        #expect(a.overall.counts.practice == 0)                  // practice never reaches condition metrics
        #expect(a.overall.counts.valid == scored && a.clean.counts.valid == self.trials(.clean)
                && a.distractor.counts.valid == self.trials(.distractor))
        let s = try session(trials: trials, probes: probes)
        #expect(s.analysis?.metrics.counts.practice == practice)
    }

    // 8
    @Test func prematureResponseIsCountedNotScored() throws {
        var m = try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
        m.startNextTrial(at: 0)
        guard case .presentStimulus(let planned)? = m.nextEvent else { Issue.record("no stimulus"); return }
        #expect(m.recordResponse(atMs: planned - 30) == .premature)
        m.stimulusPresented(.simulated(displayAtMs: planned))
        #expect(m.recordResponse(atMs: planned + 50) == .premature)
        let closed = m.closeActiveTrial(atMs: planned + 900)
        let r = try #require(closed)
        #expect(r.prematureResponseCount == 2 && r.responseTimestampMs == nil && r.reactionTimeMs == nil)
    }

    // 9, 26, 27
    @Test func interruptionMakesTrialInvalidAndKeepsMeasuredDistractorTiming() throws {
        var m = try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
        let target = try #require(m.schedule.first { $0.distractor != nil })
        // Fast-forward: close everything before the distractor trial.
        var now = 0.0
        while true {
            guard let started = m.startNextTrial(at: now) else { m.releaseHold(); continue }
            if started.scheduled.index == target.index { break }
            m.stimulusPresented(.simulated(displayAtMs: started.plannedOnsetMs))
            now = started.plannedOnsetMs + 900
            m.closeActiveTrial(atMs: now)
        }
        let active = try #require(m.activeTrial)
        m.distractorPresented(.simulated(displayAtMs: active.plannedOnsetMs - 200))
        let paused = m.pause(atMs: active.plannedOnsetMs - 100)               // backgrounded before the digit
        let r = try #require(paused)
        #expect(r.outcome == .invalid && r.invalidReason == .interrupted)
        #expect(r.distractor?.estimatedOnsetMs == active.plannedOnsetMs - 200)  // measured distractor kept
        #expect(r.estimatedStimulusOnsetMs == nil && r.reactionTimeMs == nil)   // nothing invented
        #expect(r.condition == .distractor)
    }

    // MARK: Metrics

    // 10–14
    @Test func signalDetectionAndAccuracyReuseTheSharedImplementation() throws {
        let a = try fullAnalysis().1
        for m in [a.overall, a.clean, a.distractor] {
            let c = m.counts
            let direct = try #require(MetricCalculator.signalDetection(hits: c.hits, targets: c.targets, falseAlarms: c.commissions,
                                                                       nonTargets: c.nonTargets, correction: .logLinear))
            #expect(m.signalDetection == direct)
            let h = (Double(c.hits) + 0.5) / Double(c.targets + 1), f = (Double(c.commissions) + 0.5) / Double(c.nonTargets + 1)
            #expect(abs(direct.dPrime - (Statistics.inverseNormalCDF(h) - Statistics.inverseNormalCDF(f))) < 1e-12)
            #expect(abs(direct.criterion + 0.5 * (Statistics.inverseNormalCDF(h) + Statistics.inverseNormalCDF(f))) < 1e-12)
            #expect(abs(m.accuracy! - Double(c.hits + c.correctRejections) / Double(c.valid)) < 1e-12)
        }
        let go = trials(.clean) - noGoPerBlock * blocks(.clean).count
        let perfect = try #require(MetricCalculator.signalDetection(hits: go, targets: go, falseAlarms: 0,
                                                                    nonTargets: noGoPerBlock * blocks(.clean).count, correction: .logLinear))
        #expect(perfect.rawHitRate == 1 && perfect.rawFalseAlarmRate == 0 && perfect.dPrime.isFinite && perfect.criterion.isFinite)
    }

    // 15–20
    @Test func reactionTimeStatisticsComeFromValidGoHitsOnly() throws {
        let (s, a) = try fullAnalysis()
        for (metrics, condition) in [(a.clean, TrialCondition.clean), (a.distractor, .distractor)] {
            let hits = s.trials.filter { $0.condition == condition && $0.outcome == .hit }.compactMap(\.reactionTimeMs)
            let rt = try #require(metrics.reactionTime)
            #expect(rt.count == hits.count && rt.count == metrics.counts.hits)
            #expect(abs(rt.medianMs - Statistics.median(hits)!) < 1e-9)
            #expect(abs(rt.coefficientOfVariation! - Statistics.standardDeviation(hits)! / Statistics.mean(hits)!) < 1e-12)
            #expect(abs(rt.iqrMs - Statistics.interquartileRange(hits)!) < 1e-9)
            #expect(abs(rt.madMs - Statistics.medianAbsoluteDeviation(hits)!) < 1e-9)
            #expect(rt.p90Ms == Statistics.percentile(hits, 0.9) && rt.p95Ms == Statistics.percentile(hits, 0.95))
            let lapses = try #require(metrics.lapses)
            #expect(abs(lapses.thresholdMs - max(500, rt.medianMs + 2.5 * rt.madMs)) < 1e-9)
            #expect(lapses.isProvisional && lapses.basisCount == hits.count)
        }
    }

    // 21
    @Test func cleanTimeOnTaskThirdsWithSegmentDPrime() throws {
        let (s, a) = try fullAnalysis()
        let third = trials(.clean) / 3
        #expect(a.cleanTimeOnTask.segments.map(\.scoredTrials) == [third, third, trials(.clean) - 2 * third])
        #expect(a.cleanSegmentDPrime.allSatisfy { $0 != nil })   // 6 no-go per third ≥ minimum of 5
        #expect(a.cleanSegmentDPrime.count == 3)
        for (segment, d) in zip(a.cleanTimeOnTask.segments, a.cleanSegmentDPrime) {
            let range = segment.firstTrialIndex!...segment.lastTrialIndex!
            let t = s.trials.filter { range.contains($0.trialIndex) && $0.isValid }
            let noGo = t.filter { $0.targetClass == .nonTarget }
            if noGo.count >= FCPTAnalysis.minimumNoGoTrialsForSegmentDPrime {
                let go = t.filter { $0.targetClass == .target }
                let expected = MetricCalculator.signalDetection(hits: go.filter { $0.outcome == .hit }.count, targets: go.count,
                                                                falseAlarms: noGo.filter(\.commission).count, nonTargets: noGo.count,
                                                                correction: .logLinear)?.dPrime
                #expect(d == expected)
            } else {
                #expect(d == nil)
            }
        }
        #expect(a.distractorTimeOnTask.segments.map(\.scoredTrials).reduce(0, +) == trials(.distractor))
    }

    // 22
    @Test func distractorCostIsDistractorMinusClean() throws {
        let a = try fullAnalysis().1
        let c = a.clean, d = a.distractor, cost = a.distractorCost
        #expect(abs(cost.accuracy! - (d.accuracy! - c.accuracy!)) < 1e-12)
        #expect(abs(cost.medianRTMs! - (d.reactionTime!.medianMs - c.reactionTime!.medianMs)) < 1e-12)
        #expect(abs(cost.coefficientOfVariation! - (d.reactionTime!.coefficientOfVariation! - c.reactionTime!.coefficientOfVariation!)) < 1e-12)
        #expect(abs(cost.commissionRate! - (d.falseAlarmRate! - c.falseAlarmRate!)) < 1e-12)
        let om = { (m: TrialMetrics) in Double(m.counts.omissions) / Double(m.counts.targets) }
        #expect(abs(cost.omissionRate! - (om(d) - om(c))) < 1e-12)
        #expect(abs(cost.dPrime! - (d.signalDetection!.dPrime - c.signalDetection!.dPrime)) < 1e-12)
        let planned = distractorsPerBlock * blocks(.distractor).count
        #expect(a.trialsWithDistractor == planned && a.trialsWithDistractorShown == planned)
    }

    // 23, 24
    @Test func thoughtProbesAreStoredSeparatelyAndSummarized() throws {
        let (s, a) = try fullAnalysis()
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(decoded.assessment == s.assessment)
        #expect(decoded.assessment?.thoughtProbes.count == 3)
        #expect(decoded.trials.allSatisfy { $0.thoughtProbe == nil })   // never attached to a trial
        #expect(a.probes.answered == probeCount && a.probes.notFullyOnTask == probeCount - 1 && a.probes.counts[.onTask] == 1)
        #expect(a.afterProbe.count == 3)
        for (probe, after) in zip(s.assessment!.thoughtProbes, a.afterProbe) {
            let following = s.trials.filter { $0.trialIndex >= probe.beforeTrialIndex }.sorted { $0.trialIndex < $1.trialIndex }
            let first = following.firstIndex { $0.outcome == .hit }
            #expect(after.trialsUntilFirstHit == first && after.firstHitRTMs == first.flatMap { following[$0].reactionTimeMs })
        }
        #expect(s.assessment!.thoughtProbes.map(\.condition) == [.clean, .clean, .distractor])
    }

    @Test func validationRejectsDistractorsAtTrialStart() {
        var bad = drill
        bad.difficultyLevels[0].distractors?.onsetOffsetMs = -200   // 200 ms foreperiod → onset at trial start
        #expect(bad.validationIssues().contains { $0.message.contains("distractor may start before the trial is active") })
        #expect(drill.validationIssues().isEmpty)
    }

    // 25 — not implemented in V1 (every tap is a response; a button would add accidental responses).
    @Test func noSelfCaughtEventsAreRecordedInV1() throws {
        let (s, _) = try fullAnalysis()
        #expect(s.trials.allSatisfy { $0.selfCaughtLapse == nil })
    }

    // MARK: Persistence, recovery, history

    // 28, 29, 30
    @Test func autosavedAssessmentIsRecoverableAndExcludedWhenIncomplete() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fcpt-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        let (m, probes) = try run(respond: standardResponder)
        let partial = try session(trials: Array(m.completed.prefix(80)), probes: Array(probes.prefix(1)), complete: false)
        try repo.save(partial)                                                // autosave mid-assessment, then process end
        let unfinished = SessionRecoveryPolicy.unfinished(try FileSessionRepository(directory: dir).allSessions().sessions)
        #expect(unfinished.map(\.id) == [partial.id])
        var found = unfinished[0]
        found.analysis = nil                                                  // the app never analyzes unfinished sessions
        let ended = try SessionRecoveryPolicy.endAsIncomplete(found, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.trials == partial.trials && ended.assessment == partial.assessment && ended.analysis == nil)
        let history = DrillHistory.build(sessions: [ended], drillId: drill.id, userId: nil)
        #expect(history.entries.first?.exclusionReasons.contains(.notCompleted) == true && history.comparableSeries.isEmpty)
    }

    // 31
    @Test func olderRecordsDecode() throws {
        let trial = Fixtures.trial(0, rt: 300)
        var json = String(decoding: try FocusJSON.encoder().encode(trial), as: UTF8.self)
        #expect(!json.contains("\"condition\"") && !json.contains("stimulusSymbol"))
        let decoded = try FocusJSON.decoder().decode(TrialRecord.self, from: Data(json.utf8))
        #expect(decoded.condition == nil && decoded.stimulusSymbol == nil)
        json = #"{"count":3,"iqrMs":10,"madMs":5,"maxMs":320,"meanMs":300,"medianMs":300,"minMs":280}"#
        let rt = try FocusJSON.decoder().decode(ReactionTimeSummary.self, from: Data(json.utf8))
        #expect(rt.p90Ms == nil && rt.p95Ms == nil)
        let distractor = try FocusJSON.decoder().decode(DistractorMetadata.self, from: Data(#"{"modality":"visual","type":"x"}"#.utf8))
        #expect(distractor.position == nil && distractor.plannedOffsetFromStimulusMs == nil)
    }

    // 32
    @Test func configurationFingerprintCoversAssessmentStructure() {
        let base = DrillReference(drillId: drill.id, drillVersion: 1, difficultyLevel: 1, stimulusSeed: 1, difficulty: config)
        var otherSeed = base
        otherSeed.stimulusSeed = 2
        #expect(base.configurationFingerprint == otherSeed.configurationFingerprint)
        for change in [
            { (c: inout DifficultyConfiguration) in c.distractors?.probability = 0.5 },
            { $0.thoughtProbes?.blocks = [2, 3] },
            { $0.blockConditions = [.clean, .clean, .distractor, .distractor, .distractor] },
            { $0.stimulusSet.targetProbability = 0.9 },
            { $0.timing.maxForeperiodMs = 500 },
        ] {
            var changed = config
            change(&changed)
            var reference = base
            reference.difficulty = changed
            #expect(reference.configurationFingerprint != base.configurationFingerprint)
        }
    }

    // 33, 34, 35
    @Test func historyComparesOnlyMatchingCompletedRealSessions() throws {
        let (m, probes) = try run(respond: standardResponder)
        let current = try session(trials: m.completed, probes: probes, offset: 3_000)
        let oldVersion = try session(trials: m.completed, probes: probes, version: 0, offset: 2_000)
        let sixty = try session(trials: m.completed, probes: probes, observed: 60, offset: 1_000)
        let synthetic = try session(trials: m.completed, probes: probes, input: .synthetic, offset: 500)
        // Give each session its own id (the fixture sessions share one).
        let sessions = [current, oldVersion, sixty, synthetic].map { s -> SessionRecord in
            var copy = SessionRecord(id: UUID(), userId: s.userId, kind: s.kind, drill: s.drill, createdAt: s.createdAt,
                                     appVersion: s.appVersion, device: s.device, timingClock: s.timingClock, trials: s.trials)
            copy.lifecycle = s.lifecycle
            copy.assessment = s.assessment
            copy.analysis = s.analysis
            return copy
        }
        let history = DrillHistory.build(sessions: sessions, drillId: drill.id, userId: Fixtures.userId)
        let byDate = Dictionary(uniqueKeysWithValues: history.entries.map { ($0.date, $0) })
        #expect(history.comparableSeries.map(\.date) == [current.createdAt])
        #expect(byDate[oldVersion.createdAt]?.differsFromReferenceConfiguration == true)
        #expect(byDate[sixty.createdAt]?.differsFromReferenceRefreshClass == true)
        #expect(byDate[synthetic.createdAt]?.exclusionReasons.contains(.syntheticResponses) == true)
        let entry = try #require(byDate[current.createdAt])
        #expect(entry.distractorCost == current.analysis?.assessment?.distractorCost)
        #expect(entry.probesAnswered == probeCount && entry.probesNotFullyOnTask == probeCount - 1)
        #expect(entry.omissions == current.analysis?.metrics.counts.omissions && entry.commissions != nil)
    }

    // 36
    @Test func dataQualityReflectsCompletionInterruptionsAndInput() throws {
        let (m, probes) = try run(respond: standardResponder)
        #expect(try session(trials: m.completed, probes: probes).analysis?.quality.status == .usable)
        #expect(try session(trials: m.completed, probes: probes, input: .synthetic).analysis?.quality.reasons.contains(.syntheticResponses) == true)
        #expect(try session(trials: Array(m.completed.prefix(40)), probes: [], complete: false).analysis?.quality.status == .invalid)
        var interrupted = try session(trials: m.completed, probes: probes, complete: false)
        try interrupted.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 60_000, reason: .appBackgrounded)
        try interrupted.lifecycle.run(at: Fixtures.t0.addingTimeInterval(70), sessionTimeMs: 60_000)
        try interrupted.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(420), sessionTimeMs: 420_000)
        let q = SessionAnalysis.analyze(interrupted, configuration: drill.scoring!, at: Fixtures.t0).quality
        #expect(q.reasons.contains(.interruptions) && q.status == .timingCaution)
    }

    // 38
    @Test func userFacingTextsContainNoDiagnosticLanguage() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/FocusUI")
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        #expect(files.count > 10)
        let forbidden = ["ADHS", "ADHD", "Aufmerksamkeitsdefizit", "Hyperaktiv", "Störung", "Diagnose:", "diagnostiziert",
                         "Gehirn", "Frontallappen", "präfrontal", "Dopamin", "Normwert", "unterdurchschnittlich",
                         "überdurchschnittlich", "Defizit"]
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            // Only string literals matter (comments may explain what is NOT claimed).
            // "Gehirnerschütterung" (concussion) is the medical term of the safety notices, not a statement about the brain.
            let literals = text.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
                .filter { $0.offset % 2 == 1 }.map { $0.element.replacingOccurrences(of: "Gehirnerschütterung", with: "") }
            for literal in literals {
                for word in forbidden where literal.localizedCaseInsensitiveContains(word) && !isNegatedDisclaimer(String(literal), word)
                    && !Self.allowedSymptomLabels.contains(where: { literal.contains($0) }) {
                    Issue.record("\(file.lastPathComponent): \"\(literal)\" contains \(word)")
                }
            }
        }
    }

    /// Safety-question answer options that name a symptom (not a diagnosis), e.g. "Doppelbilder / andere Sehstörungen".
    static let allowedSymptomLabels = ["Sehstörung"]

    /// Explicit disclaimers ("kein ADHS-Test", "keine Normwerte") are allowed: the word is preceded by "kein…".
    private func isNegatedDisclaimer(_ literal: String, _ word: String) -> Bool {
        let lower = literal.lowercased()
        guard let range = lower.range(of: word.lowercased()) else { return false }
        let before = lower[..<range.lowerBound].suffix(30)
        return before.contains("kein")
    }
}
