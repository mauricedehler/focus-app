import Foundation
import Testing
@testable import FocusCore

@Suite struct TrialRecordTests {
    @Test func scoringFlagsAreDerivedFromOutcome() {
        let hit = Fixtures.trial(0, rt: 320)
        #expect(hit.outcome == .hit && hit.correct && !hit.omission && !hit.commission)
        #expect(hit.reactionTimeMs == 320)

        let omission = Fixtures.trial(1)
        #expect(omission.omission && !omission.correct && omission.reactionTimeMs == nil)

        let commission = Fixtures.trial(2, target: false, rt: 280)
        #expect(commission.commission && !commission.correct && commission.reactionTimeMs == 280)

        let rejection = Fixtures.trial(3, target: false)
        #expect(rejection.outcome == .correctRejection && rejection.correct)
    }

    @Test func timingFields() {
        let t = Fixtures.trial(4, onset: 5_012, plannedLag: 12)
        #expect(t.plannedStimulusOnsetMs == 5_000)
        #expect(t.estimatedStimulusOnsetMs == 5_012)
        #expect(t.estimatedOnsetErrorMs == 12)
        #expect(t.timeSinceSessionStartMs == 5_012)
    }

    @Test func invalidTrialHasNoOnsetOrRT() {
        let t = Fixtures.trial(5, rt: 300, invalid: true)
        #expect(!t.isValid && t.estimatedOnsetErrorMs == nil && t.reactionTimeMs == nil)
    }

    @Test func distractorMetadataRoundTrip() throws {
        let base = Fixtures.trial(6, rt: 400)
        let t = TrialRecord(
            sessionId: base.sessionId, userId: base.userId, drillId: base.drillId, drillVersion: 1,
            trialIndex: 6, block: 0, difficultyLevel: 3, stimulusId: "6", stimulusType: .circle, targetClass: .target,
            distractor: DistractorMetadata(modality: .auditory, type: "notification-tone", plannedOnsetMs: 6_100, presentation: .simulated(displayAtMs: 6_104), durationMs: 150),
            trialStartMs: 6_000, plannedStimulusOnsetMs: 6_300, onsetPresentation: .simulated(displayAtMs: 6_300),
            rawResponseTimestampsMs: [6_250, 6_700, 6_900], responseTimestampMs: 6_700,
            prematureResponseCount: 1, extraResponseCount: 1, outcome: .hit, thoughtProbe: .mindWandering, selfCaughtLapse: true
        )
        #expect(t.distractorPresent && t.reactionTimeMs == 400)
        let decoded = try FocusJSON.decoder().decode(TrialRecord.self, from: FocusJSON.encoder().encode(t))
        #expect(decoded == t)
    }
}

@Suite struct ReadinessTests {
    @Test func completeResponse() throws {
        let answers: [ReadinessItemID: Int] = [.sleepQuality: 4, .fatigue: 2, .stress: 3, .motivation: 5, .currentFocus: 3]
        let r = try ReadinessModel.v1.makeResponse(answers: answers, recordedAt: Fixtures.t0)
        #expect(r.modelVersion == 1)
        #expect(r.answers.map(\.item) == ReadinessItemID.allCases)
        #expect(r.value(for: .fatigue) == 2)
    }

    @Test func rejectsMissingOutOfScaleAndUnknown() {
        #expect(throws: ReadinessError.missingAnswer(.sleepQuality)) {
            try ReadinessModel.v1.makeResponse(answers: [:], recordedAt: Fixtures.t0)
        }
        let all: [ReadinessItemID: Int] = [.sleepQuality: 6, .fatigue: 2, .stress: 3, .motivation: 5, .currentFocus: 3]
        #expect(throws: ReadinessError.outOfScale(.sleepQuality, 6)) {
            try ReadinessModel.v1.makeResponse(answers: all, recordedAt: Fixtures.t0)
        }
        let small = ReadinessModel(version: 9, items: [ReadinessItem(id: .stress, highValueMeans: "tense")])
        #expect(throws: ReadinessError.unknownItem(.fatigue)) {
            try small.makeResponse(answers: [.stress: 2, .fatigue: 1], recordedAt: Fixtures.t0)
        }
    }
}

@Suite struct SessionLifecycleTests {
    @Test func happyPathWithInterruption() throws {
        var l = SessionLifecycle(createdAt: Fixtures.t0)
        try l.beginReadiness(at: Fixtures.t0.addingTimeInterval(1))
        try l.run(at: Fixtures.t0.addingTimeInterval(30), sessionTimeMs: 0)
        try l.interrupt(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 30_000, reason: .appBackgrounded)
        try l.run(at: Fixtures.t0.addingTimeInterval(70), sessionTimeMs: 40_000)
        try l.complete(at: Fixtures.t0.addingTimeInterval(200), sessionTimeMs: 170_000)

        #expect(l.phase == .completed)
        #expect(l.events.map(\.phase) == [.created, .readiness, .running, .interrupted, .running, .completed])
        #expect(l.interruptionCount == 1)
        #expect(l.startedAt == Fixtures.t0.addingTimeInterval(30))
        #expect(l.endedAt == Fixtures.t0.addingTimeInterval(200))
        #expect(l.events[3].interruptionReason == .appBackgrounded)
    }

    @Test func rejectsInvalidTransitions() throws {
        var l = SessionLifecycle(createdAt: Fixtures.t0)
        #expect(throws: SessionLifecycleError.invalidTransition(from: .created, to: .completed)) {
            try l.complete(at: Fixtures.t0, sessionTimeMs: nil)
        }
        try l.run(at: Fixtures.t0, sessionTimeMs: 0)
        #expect(throws: SessionLifecycleError.invalidTransition(from: .running, to: .readiness)) {
            try l.beginReadiness(at: Fixtures.t0)
        }
        try l.complete(at: Fixtures.t0, sessionTimeMs: 1)
        #expect(throws: SessionLifecycleError.invalidTransition(from: .completed, to: .aborted)) {
            try l.abort(at: Fixtures.t0, sessionTimeMs: nil, reason: .userCancelled)
        }
        #expect(l.endedAt != nil)
    }

    @Test func safetyStopRequiresCriterion() throws {
        var l = SessionLifecycle(createdAt: Fixtures.t0)
        try l.run(at: Fixtures.t0, sessionTimeMs: 0)
        #expect(throws: SessionLifecycleError.missingReason(.aborted)) {
            try l.abort(at: Fixtures.t0, sessionTimeMs: 10, reason: .safetyStop)
        }
        try l.abort(at: Fixtures.t0, sessionTimeMs: 10, reason: .safetyStop, safetyCriterion: .doubleVision)
        #expect(l.abortReason == .safetyStop && l.events.last?.safetyCriterion == .doubleVision)
    }

    @Test func abortAllowedFromEveryNonTerminalPhase() {
        for phase in SessionPhase.allCases {
            #expect(SessionLifecycle.isAllowed(from: phase, to: .aborted) == !phase.isTerminal)
        }
    }
}

@Suite struct SessionRecordTests {
    func runningSession() throws -> SessionRecord {
        var s = SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: "test-fixture", drillVersion: 1, difficultyLevel: 1, stimulusSeed: 42),
                              createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .simulated)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        return s
    }

    @Test func appendsTrialsInOrderOnlyWhileRunning() throws {
        var s = try runningSession()
        try s.append(Fixtures.trial(0, rt: 300))
        try s.append(Fixtures.trial(1))
        #expect(throws: SessionRecordError.trialOutOfOrder(1)) { try s.append(Fixtures.trial(1)) }

        try s.lifecycle.complete(at: Fixtures.t0, sessionTimeMs: 2_000)
        #expect(throws: SessionRecordError.notRunning(.completed)) { try s.append(Fixtures.trial(2)) }
        #expect(s.trials.count == 2)
    }

    @Test func rejectsTrialsFromOtherSessions() throws {
        var s = try runningSession()
        let base = Fixtures.trial(0)
        let foreign = TrialRecord(
            sessionId: UUID(), userId: base.userId, drillId: base.drillId, drillVersion: 1, trialIndex: 0, block: 0,
            difficultyLevel: 1, stimulusId: "0", stimulusType: .circle, targetClass: .target, trialStartMs: 0,
            plannedStimulusOnsetMs: 300, onsetPresentation: .simulated(displayAtMs: 300), rawResponseTimestampsMs: [], responseTimestampMs: nil,
            outcome: .omission
        )
        #expect(throws: SessionRecordError.foreignTrial) { try s.append(foreign) }
    }
}
