import Foundation
import Testing
@testable import FocusCore

/// Drives a state machine the way `DisplayLinkTrialRunner` does, but with exact, deterministic times.
/// `respond` returns the RT (ms after actual onset) or nil for no response.
func simulate(
    _ m: inout TrialStateMachine, displayLagMs: Double = 0, respond: (ScheduledTrial) -> Double?
) {
    m.startNextTrial(at: 0)
    var steps = 0
    while let event = m.nextEvent, steps < 100_000 {
        steps += 1
        switch event {
        case .presentStimulus(let plannedMs):
            let onset = plannedMs + displayLagMs
            m.stimulusPresented(.simulated(displayAtMs: onset))
            if let scheduled = m.activeTrial?.scheduled, let rt = respond(scheduled) {
                _ = m.recordResponse(atMs: onset + rt)
            }
        case .hideStimulus(let atMs):
            m.stimulusHidden(.simulated(displayAtMs: atMs))
        case .closeTrial(let atMs):
            m.closeActiveTrial(atMs: atMs)
            m.startNextTrial(at: atMs)
        }
    }
}

@Suite struct SessionClockTests {
    @Test func convertsHostSecondsToSessionMs() {
        let source = ManualTimeSource(seconds: 100)
        let clock = SessionClock.start(using: source)
        #expect(clock.nowMs(using: source) == 0)
        source.advance(byMs: 1_234.5)
        #expect(abs(clock.nowMs(using: source) - 1_234.5) < 1e-6) // Double seconds → sub-ns rounding
        #expect(clock.sessionMs(fromHostSeconds: 100.25) == 250)
        #expect(clock.hostSeconds(fromSessionMs: 250) == 100.25)
    }
}

@Suite struct TrialSchedulerTests {
    let config = LegacyDrills.continuousShapes.difficulty(level: 1)!

    @Test func sameSeedReproducesExactSequence() {
        #expect(TrialScheduler.schedule(config, seed: 42) == TrialScheduler.schedule(config, seed: 42))
        #expect(TrialScheduler.schedule(config, seed: 42) != TrialScheduler.schedule(config, seed: 43))
    }

    @Test func practiceFirstThenExactTargetShareperBlock() {
        let plan = TrialScheduler.schedule(config, seed: 7)
        let s = config.structure
        #expect((s.practiceTrials, s.blockCount, s.trialsPerBlock) == (5, 2, 20)) // short V1 default
        #expect(plan.count == s.practiceTrials + s.blockCount * s.trialsPerBlock)
        #expect(plan.prefix(s.practiceTrials).allSatisfy { $0.isPractice && $0.block == 0 })
        #expect(plan.dropFirst(s.practiceTrials).allSatisfy { !$0.isPractice })
        #expect(plan.prefix(s.practiceTrials).filter { $0.targetClass == .target }.count == 4) // round(5 × 0.8)
        for block in 1...s.blockCount {
            let inBlock = plan.filter { $0.block == block }
            #expect(inBlock.count == 20)
            #expect(inBlock.filter { $0.targetClass == .target }.count == 16)
        }
        #expect(plan.map(\.index) == Array(0..<plan.count))
    }

    @Test func foreperiodsJitteredWithinConfiguredBounds() {
        let fps = TrialScheduler.schedule(config, seed: 3).map(\.foreperiodMs)
        #expect(fps.allSatisfy { (150...350).contains($0) && $0 == $0.rounded() })
        #expect(Set(fps).count > 30) // 45 draws from 201 whole-ms values
    }

    @Test func simpleReactionHasOnlyTargets() {
        let plan = TrialScheduler.schedule(LegacyDrills.stableResponse.difficulty(level: 1)!, seed: 9)
        #expect(plan.allSatisfy { $0.targetClass == .target && $0.stimulus == .dot })
    }
}

@Suite struct TrialStateMachineTests {
    let config = LegacyDrills.continuousShapes.difficulty(level: 1)!
    func machine(_ drill: DrillDefinition = LegacyDrills.continuousShapes, seed: UInt64 = 11) throws -> TrialStateMachine {
        try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: Fixtures.sessionId, userId: Fixtures.userId, seed: seed)
    }

    @Test func rejectsNonTrialDrillsAndUnknownLevels() {
        #expect(throws: TrialStateMachineError.notTrialBased("central-fixation-stability")) {
            try TrialStateMachine(drill: LegacyDrills.centralFixationStability, difficultyLevel: 1, sessionId: UUID(), userId: UUID(), seed: 1)
        }
        #expect(throws: TrialStateMachineError.unknownDifficultyLevel(9)) {
            try TrialStateMachine(drill: LegacyDrills.stableResponse, difficultyLevel: 9, sessionId: UUID(), userId: UUID(), seed: 1)
        }
    }

    @Test func eventSequenceForGoNoGo() throws {
        var m = try machine()
        let trial = m.startNextTrial(at: 1_000)!
        #expect(trial.plannedOnsetMs == 1_000 + trial.scheduled.foreperiodMs)
        #expect(m.nextEvent == .presentStimulus(plannedOnsetMs: trial.plannedOnsetMs))
        m.stimulusPresented(.simulated(displayAtMs: trial.plannedOnsetMs + 8))
        #expect(m.nextEvent == .hideStimulus(atMs: trial.plannedOnsetMs + 8 + 250))
        m.stimulusHidden(.simulated(displayAtMs: trial.plannedOnsetMs + 258))
        #expect(m.nextEvent == .closeTrial(atMs: trial.plannedOnsetMs + 8 + 900))
    }

    @Test func timeoutScoresOmissionOrCorrectRejection() throws {
        var m = try machine()
        simulate(&m) { _ in nil }
        let scored = m.completed.filter { !$0.isPractice }
        #expect(m.isFinished && m.completed.count == config.structure.totalTrials)
        #expect(scored.filter { $0.targetClass == .target }.allSatisfy { $0.outcome == .omission && $0.reactionTimeMs == nil })
        #expect(scored.filter { $0.targetClass == .nonTarget }.allSatisfy { $0.outcome == .correctRejection })
    }

    @Test func responseClassification() throws {
        var m = try machine()
        let trial = m.startNextTrial(at: 0)!
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs - 5) == .premature) // before presentation
        m.stimulusPresented(.simulated(displayAtMs: trial.plannedOnsetMs))
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 99) == .premature) // < 100 ms anticipation
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 330) == .accepted(reactionTimeMs: 330))
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 500) == .extra)
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 901) == .late)
        let r = m.closeActiveTrial(atMs: trial.plannedOnsetMs + 900)!
        #expect(r.reactionTimeMs == 330 && r.responseTimestampMs == trial.plannedOnsetMs + 330)
        #expect(r.prematureResponseCount == 2 && r.extraResponseCount == 2)
        #expect(r.rawResponseTimestampsMs.count == 5)
        #expect(r.estimatedStimulusOffsetMs == nil && r.offsetPresentation == nil) // never hidden → no fabricated offset
        #expect(m.recordResponse(atMs: 99_999) == .ignored)
    }

    @Test func simpleReactionResponseEndsTrialAndNextStartsThere() throws {
        var m = try machine(LegacyDrills.stableResponse)
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        #expect(m.nextEvent == .closeTrial(atMs: t.plannedOnsetMs + 1_500)) // no response yet → window end
        _ = m.recordResponse(atMs: t.plannedOnsetMs + 280)
        #expect(m.nextEvent == .closeTrial(atMs: t.plannedOnsetMs + 280))
        m.closeActiveTrial(atMs: t.plannedOnsetMs + 280)
        let next = m.startNextTrial(at: t.plannedOnsetMs + 280)!
        #expect(next.trialStartMs == t.plannedOnsetMs + 280)
    }

    @Test func fullRunKeepsPlannedAndActualOnset() throws {
        var m = try machine(LegacyDrills.stableResponse)
        simulate(&m, displayLagMs: 12) { _ in 300 }
        #expect(m.completed.count == 25)
        #expect(m.completed.allSatisfy { $0.estimatedOnsetErrorMs == 12 && $0.reactionTimeMs == 300 && $0.outcome == .hit })
        #expect(m.completed.prefix(5).allSatisfy { $0.isPractice })
        #expect(m.completed.map(\.trialIndex) == Array(0..<25))
    }

    @Test func pauseInvalidatesActiveTrialAndBlocksUntilResume() throws {
        var m = try machine()
        let t = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: t.plannedOnsetMs))
        _ = m.recordResponse(atMs: t.plannedOnsetMs + 300)
        let invalid = m.pause(atMs: t.plannedOnsetMs + 400)!
        #expect(invalid.outcome == .invalid && invalid.reactionTimeMs == nil && !invalid.correct)
        #expect(invalid.rawResponseTimestampsMs == [t.plannedOnsetMs + 300]) // raw data kept
        #expect(m.startNextTrial(at: 10_000) == nil)
        #expect(m.recordResponse(atMs: 10_001) == .ignored)
        m.resume()
        #expect(m.startNextTrial(at: 20_000)?.scheduled.index == 1)
    }

    @Test func pauseBeforePresentationIsInvalidWithoutOnset() throws {
        var m = try machine()
        m.startNextTrial(at: 0)
        let r = m.pause(atMs: 50)!
        #expect(r.outcome == .invalid && r.estimatedStimulusOnsetMs == nil && r.estimatedStimulusOffsetMs == nil)
    }

    @Test func recordsFeedMetricsEndToEnd() throws {
        var m = try machine()
        var targets = 0
        simulate(&m, displayLagMs: 4) { s in
            if s.targetClass == .nonTarget { return nil }
            targets += 1
            return targets % 25 == 0 ? nil : 350
        }
        let metrics = MetricCalculator.compute(trials: m.completed, configuration: DrillCatalog.provisionalScoring, displayRefreshRateHz: 60)
        #expect(metrics.counts.practice == 5)
        #expect(metrics.counts.targets == 32 && metrics.counts.commissions == 0)
        #expect(metrics.timing.meanOnsetErrorMs == 4)
        #expect(metrics.reactionTime?.medianMs == 350)
    }
}
