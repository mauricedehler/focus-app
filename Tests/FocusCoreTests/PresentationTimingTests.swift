import Foundation
import Testing
@testable import FocusCore

@Suite struct PresentationTimingTests {
    let frame = 1000.0 / 60

    @Test func onTimeCallbackUsesTargetTimestamp() {
        let p = PresentationTiming(callbackMs: 990, targetTimestampMs: 1_000, frameDurationMs: frame)
        #expect(!p.callbackAfterTarget)
        #expect(p.estimatedDisplayMs == 1_000 && p.estimateMethod == .targetTimestamp)
        #expect(p.callbackLeadMs == 10)
    }

    @Test func callbackExactlyAtTargetIsNotLate() {
        let p = PresentationTiming(callbackMs: 1_000, targetTimestampMs: 1_000, frameDurationMs: frame)
        #expect(!p.callbackAfterTarget && p.estimatedDisplayMs == 1_000)
    }

    @Test func lateCallbackMovesEstimateToNextFrame() {
        // Simulator pattern: callback ~0.5 ms after its targetTimestamp.
        let p = PresentationTiming(callbackMs: 1_000.5, targetTimestampMs: 1_000, frameDurationMs: frame)
        #expect(p.callbackAfterTarget)
        #expect(p.estimateMethod == .nextFrameAfterLateCallback)
        #expect(abs(p.estimatedDisplayMs - (1_000 + frame)) < 1e-9)
        #expect(p.estimatedDisplayMs > p.callbackMs)
    }

    @Test func veryLateCallbackSkipsSeveralFrames() {
        let p = PresentationTiming(callbackMs: 1_020, targetTimestampMs: 1_000, frameDurationMs: frame)
        #expect(abs(p.estimatedDisplayMs - (1_000 + 2 * frame)) < 1e-9) // first boundary after 1 020
    }

    @Test func lateCallbackWithoutFrameDurationIsFlaggedNotAdjusted() {
        let p = PresentationTiming(callbackMs: 1_001, targetTimestampMs: 1_000, frameDurationMs: nil)
        #expect(p.callbackAfterTarget && p.estimateMethod == .lateCallbackUnadjusted)
        #expect(p.estimatedDisplayMs == 1_000)
    }

    @Test func simulatedTimingIsLabelled() {
        let p = PresentationTiming.simulated(displayAtMs: 500)
        #expect(p.estimateMethod == .simulated && !p.callbackAfterTarget)
        #expect(p.callbackMs == 500 && p.targetTimestampMs == 500 && p.estimatedDisplayMs == 500)
    }

    @Test func reactionTimeIsMeasuredResponseMinusEstimatedOnset() {
        let late = PresentationTiming(callbackMs: 1_000.5, targetTimestampMs: 1_000, frameDurationMs: frame)
        let t = TrialRecord(
            sessionId: Fixtures.sessionId, userId: Fixtures.userId, drillId: "x", drillVersion: 1,
            trialIndex: 0, block: 1, difficultyLevel: 1, stimulusId: "0", stimulusType: .dot, targetClass: .target,
            trialStartMs: 0, plannedStimulusOnsetMs: 1_000, onsetPresentation: late,
            rawResponseTimestampsMs: [1_316.667], responseTimestampMs: 1_316.667, outcome: .hit
        )
        #expect(abs(t.reactionTimeMs! - (1_316.667 - (1_000 + frame))) < 1e-9)
        #expect(abs(t.estimatedOnsetErrorMs! - frame) < 1e-9)
        #expect(t.onsetCallbackAfterTarget == true)
    }

    @Test func stateMachineScoresAgainstEstimatedOnset() throws {
        var m = try TrialStateMachine(drill: LegacyDrills.stableResponse, difficultyLevel: 1,
                                      sessionId: UUID(), userId: UUID(), seed: 1)
        let trial = m.startNextTrial(at: 0)!
        let late = PresentationTiming(callbackMs: trial.plannedOnsetMs + 0.5, targetTimestampMs: trial.plannedOnsetMs, frameDurationMs: frame)
        m.stimulusPresented(late)
        let onset = late.estimatedDisplayMs
        // 105 ms after the predicted frame but only ~88 ms after the estimated onset → premature.
        #expect(m.recordResponse(atMs: trial.plannedOnsetMs + 105) == .premature)
        #expect(m.recordResponse(atMs: onset + 250) == .accepted(reactionTimeMs: 250))
        let r = m.closeActiveTrial(atMs: onset + 250)!
        #expect(r.onsetPresentation == late && r.reactionTimeMs == 250)
    }
}

@Suite struct SchemaV2Tests {
    @Test func schemaVersionIsCurrent() {
        #expect(focusSchemaVersion == 3)
        #expect(TimingDiagnosticRun(startedAt: Fixtures.t0, device: Fixtures.device, maximumFramesPerSecond: 60, isSimulator: false,
                                    configuration: .standard, clockStart: ClockReading(sessionMs: 0, wallClock: Fixtures.t0)).schemaVersion == focusSchemaVersion)
    }

    @Test func newTimingFieldsArePersistedUnderExplicitNames() throws {
        let frame = 1000.0 / 120
        let onset = PresentationTiming(callbackMs: 1_000.4, targetTimestampMs: 1_000, frameDurationMs: frame)
        let offset = PresentationTiming(callbackMs: 1_195, targetTimestampMs: 1_200, frameDurationMs: frame)
        let t = TrialRecord(
            sessionId: Fixtures.sessionId, userId: Fixtures.userId, drillId: "x", drillVersion: 1,
            trialIndex: 0, block: 0, difficultyLevel: 1, isPractice: true, stimulusId: "0", stimulusType: .circle,
            targetClass: .target, trialStartMs: 0, plannedStimulusOnsetMs: 1_000,
            onsetPresentation: onset, offsetPresentation: offset,
            rawResponseTimestampsMs: [1_300], responseTimestampMs: 1_300, outcome: .hit
        )
        let json = String(decoding: try FocusJSON.encoder().encode(t), as: UTF8.self)
        for key in ["\"isPractice\" : true", "\"onsetPresentation\"", "\"offsetPresentation\"", "\"callbackAfterTarget\" : true",
                    "\"estimateMethod\" : \"nextFrameAfterLateCallback\"", "\"estimatedStimulusOnsetMs\"",
                    "\"estimatedStimulusOffsetMs\"", "\"plannedStimulusOnsetMs\"", "\"targetTimestampMs\"", "\"callbackMs\""] {
            #expect(json.contains(key), "missing \(key)")
        }
        #expect(!json.contains("actualStimulus"), "no field may claim an actual/measured display time")
        let decoded = try FocusJSON.decoder().decode(TrialRecord.self, from: Data(json.utf8))
        #expect(decoded == t && decoded.isPractice && decoded.estimatedStimulusOffsetMs == 1_200)
    }

    @Test func repositoryReportsOlderSchemaAsUnreadable() throws {
        let repo = FileSessionRepository(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var session = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                                    device: Fixtures.device, timingClock: .simulated)
        try repo.save(session)
        session.schemaVersion = 1
        let old = repo.directory.appendingPathComponent("sessions/old.json")
        try FocusJSON.encoder().encode(session).write(to: old)
        let loaded = try repo.allSessions()
        #expect(loaded.sessions.count == 1)
        #expect(loaded.unreadable.map(\.lastPathComponent) == ["old.json"])
    }

    @Test func simulatorModelIdentifierIsUsed() {
        let sim = DeviceContext.resolveModel(environment: ["SIMULATOR_MODEL_IDENTIFIER": "iPhone18,1"], hardwareIdentifier: "arm64")
        #expect(sim.model == "iPhone18,1" && sim.isSimulator)
        let device = DeviceContext.resolveModel(environment: [:], hardwareIdentifier: "iPhone16,2")
        #expect(device.model == "iPhone16,2" && !device.isSimulator)
        let empty = DeviceContext.resolveModel(environment: ["SIMULATOR_MODEL_IDENTIFIER": ""], hardwareIdentifier: "iPhone16,2")
        #expect(!empty.isSimulator)
    }

    @Test func timingQualityCountsLateCallbacks() {
        let frame = 1000.0 / 60
        let trials = (0..<4).map { i -> TrialRecord in
            let planned = Double(i) * 1_000
            let p = PresentationTiming(callbackMs: planned + (i < 3 ? 0.5 : -2), targetTimestampMs: planned, frameDurationMs: frame)
            return TrialRecord(sessionId: Fixtures.sessionId, userId: Fixtures.userId, drillId: "x", drillVersion: 1,
                               trialIndex: i, block: 1, difficultyLevel: 1, stimulusId: "\(i)", stimulusType: .dot,
                               targetClass: .target, trialStartMs: planned - 500, plannedStimulusOnsetMs: planned,
                               onsetPresentation: p, rawResponseTimestampsMs: [], responseTimestampMs: nil, outcome: .omission)
        }
        let q = MetricCalculator.timingQuality(trials: trials, displayRefreshRateHz: 60)
        #expect(q.presentedOnsets == 4 && q.lateCallbackPresentations == 3)
        #expect(q.onsetsLaterThanOneFrame == 0) // a one-frame shift is not "more than one frame"
    }
}

@Suite struct DiagnosticsV2Tests {
    @Test func summarySeparatesPredictedAndEstimatedOnsetError() {
        let frame = 1000.0 / 60
        var run = TimingDiagnosticRun(startedAt: Fixtures.t0, device: Fixtures.device, maximumFramesPerSecond: 60, isSimulator: true,
                                      configuration: .standard, clockStart: ClockReading(sessionMs: 0, wallClock: Fixtures.t0))
        run.trials = (0..<5).map { i in
            let planned = 500 + Double(i) * 1_000
            let late = i < 4 // 4 of 5 callbacks after target
            let p = PresentationTiming(callbackMs: planned + (late ? 0.5 : -3), targetTimestampMs: planned, frameDurationMs: frame)
            return TrialRecord(sessionId: Fixtures.sessionId, userId: Fixtures.userId, drillId: "x", drillVersion: 1,
                               trialIndex: i, block: 1, difficultyLevel: 1, stimulusId: "\(i)", stimulusType: .square,
                               targetClass: .target, trialStartMs: planned - 500, plannedStimulusOnsetMs: planned,
                               onsetPresentation: p, rawResponseTimestampsMs: [], responseTimestampMs: nil, outcome: .omission)
        }
        run.frames = (0..<200).map { FrameSample(index: $0, callbackMs: Double($0) * frame + 0.5,
                                                timestampMs: Double($0) * frame, targetTimestampMs: Double($0 + 1) * frame) }
        let s = TimingDiagnosticSummary.compute(run)
        #expect(s.lateCallbackPresentations == 4)
        #expect(s.estimateMethods == ["nextFrameAfterLateCallback": 4, "targetTimestamp": 1])
        #expect(s.predictedOnsetError?.max == 0)                 // targetTimestamp == planned
        #expect(abs(s.onsetError!.max - frame) < 1e-9)           // estimate one frame later
        #expect(s.onsetsWithinOneFrame == 5 && s.onsetsLaterThanOneFrame == 0)
        #expect(s.presentationCallbackLead?.min == -0.5)
    }
}

@Suite struct LateDeliveredInputTests {
    @Test func responseFromBeforeTrialStartIsNotPrematureInNextTrial() throws {
        var m = try TrialStateMachine(drill: LegacyDrills.continuousShapes, difficultyLevel: 1,
                                      sessionId: UUID(), userId: UUID(), seed: 4)
        let first = m.startNextTrial(at: 0)!
        m.stimulusPresented(.simulated(displayAtMs: first.plannedOnsetMs))
        let windowEnd = first.plannedOnsetMs + 900
        m.closeActiveTrial(atMs: windowEnd)
        m.startNextTrial(at: windowEnd)
        // Touch happened 5 ms before the window end but was delivered after the close.
        #expect(m.recordResponse(atMs: windowEnd - 5) == .beforeTrialStart)
        let second = m.closeActiveTrial(atMs: windowEnd + 2_000)!
        #expect(second.prematureResponseCount == 0)
        #expect(second.responsesBeforeTrialStartCount == 1)
        #expect(second.rawResponseTimestampsMs == [windowEnd - 5]) // kept as raw data
        #expect(second.responseTimestampMs == nil)
    }
}
