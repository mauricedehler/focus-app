import Foundation
import Testing
@testable import FocusCore

@Suite struct TimingDiagnosticsTests {
    func makeRun(onsetLags: [Double], frameTimestamps: [Double], nominalFrameMs: Double = 1000.0 / 60) throws -> TimingDiagnosticRun {
        var run = TimingDiagnosticRun(
            startedAt: Fixtures.t0, device: Fixtures.device, maximumFramesPerSecond: 60, isSimulator: true,
            configuration: .standard, clockStart: ClockReading(sessionMs: 0, wallClock: Fixtures.t0)
        )
        run.trials = onsetLags.enumerated().map { i, lag in Fixtures.trial(i, block: 1, onset: Double(i) * 1_000 + 500, plannedLag: lag) }
        run.frames = frameTimestamps.enumerated().map { i, t in
            FrameSample(index: i, callbackMs: t + 1, timestampMs: t, targetTimestampMs: t + nominalFrameMs)
        }
        return run
    }

    @Test func diagnosticDrillRunsOnProductionStateMachine() throws {
        let config = TimingDiagnosticConfiguration.standard
        let drill = config.makeDrill()
        #expect(drill.validationIssues().isEmpty)
        var m = try TrialStateMachine(drill: drill, difficultyLevel: 1, sessionId: UUID(), userId: UUID(), seed: config.seed)
        simulate(&m, displayLagMs: 3) { _ in nil }
        #expect(m.completed.count == config.trialCount)
        #expect(m.completed.allSatisfy { $0.estimatedOnsetErrorMs == 3 })
        // Onset spacing = 400 ms window + foreperiod (500–1500 ms, jittered) + 3 ms display lag.
        let onsets = m.completed.compactMap(\.estimatedStimulusOnsetMs)
        let spacing = zip(onsets, onsets.dropFirst()).map { $1 - $0 }
        #expect(spacing.allSatisfy { (903...1_903).contains($0) })
        #expect(Set(spacing).count > 10)
    }

    @Test func onsetErrorDistributionAndFrameCategories() throws {
        let frame = 1000.0 / 60
        let lags: [Double] = [0, 2, -3, 5, 8, 20, 40, 1, 0, 4]
        let frames = (0..<100).map { Double($0) * frame }
        let s = TimingDiagnosticSummary.compute(try makeRun(onsetLags: lags, frameTimestamps: frames))
        let e = try #require(s.onsetError)
        #expect(e.count == 10)
        #expect(e.median == 3)
        #expect(e.min == -3 && e.max == 40)
        #expect(abs(e.mean - 7.7) < 1e-9)
        #expect(e.p90 >= e.median && e.p95 >= e.p90 && e.p99 >= e.p95)
        #expect(abs(s.referenceFrameMs! - frame) < 1e-9)
        #expect(s.onsetsWithinOneFrame == 8)    // |lag| ≤ 16.67
        #expect(s.onsetsLaterThanOneFrame == 2) // 20, 40
        #expect(s.onsetsLaterThanTwoFrames == 1) // 40
        #expect(abs(s.observedRefreshHz! - 60) < 1e-6)
        #expect(s.droppedFrames == 0)
    }

    @Test func detectsDroppedFrames() throws {
        let frame = 1000.0 / 60
        var times = (0..<10).map { Double($0) * frame }
        times += (12..<20).map { Double($0) * frame }   // gap of 3 intervals → 2 dropped
        times += (23..<30).map { Double($0) * frame }   // gap of 4 intervals → 3 dropped
        let s = TimingDiagnosticSummary.compute(try makeRun(onsetLags: [0], frameTimestamps: times))
        #expect(s.droppedFrames == 5)
        #expect(s.callbacksWithGap == 2)
        #expect(abs(s.frameInterval!.max - 4 * frame) < 1e-9)
    }

    @Test func interruptionGapIsNotCountedAsDroppedFrames() throws {
        let frame = 1000.0 / 60
        let times = (0..<10).map { Double($0) * frame } + (0..<10).map { 10_000 + Double($0) * frame }
        var run = try makeRun(onsetLags: [0], frameTimestamps: times)
        run.events = [
            DiagnosticEvent(kind: .interruptionBegan, sessionMs: 160, wallClock: Fixtures.t0),
            DiagnosticEvent(kind: .interruptionEnded, sessionMs: 9_990, wallClock: Fixtures.t0),
        ]
        let s = TimingDiagnosticSummary.compute(run)
        #expect(s.droppedFrames == 0 && s.callbacksWithGap == 0)
        #expect(s.frameInterval?.count == 18) // the paused interval is excluded
        #expect(s.interruptions == 1)
    }

    @Test func clockDriftAndLatency() throws {
        var run = try makeRun(onsetLags: [0], frameTimestamps: [0, 16.7, 33.4])
        run.clockEnd = ClockReading(sessionMs: 60_000, wallClock: Fixtures.t0.addingTimeInterval(60.002))
        run.events = [
            DiagnosticEvent(kind: .interruptionBegan, sessionMs: 10_000, wallClock: Fixtures.t0),
            DiagnosticEvent(kind: .interruptionEnded, sessionMs: 12_000, wallClock: Fixtures.t0),
        ]
        let s = TimingDiagnosticSummary.compute(run)
        #expect(abs(s.clockDriftMs! - 2) < 1e-3)
        #expect(s.runDurationMs == 60_000)
        #expect(s.callbackLatency?.median == 1)
        #expect(s.interruptions == 1)
    }

    @Test func emptyRunHasNoStatistics() throws {
        let s = TimingDiagnosticSummary.compute(try makeRun(onsetLags: [], frameTimestamps: []))
        #expect(s.onsetError == nil && s.frameInterval == nil && s.observedRefreshHz == nil)
        #expect(s.presentedTrials == 0 && s.droppedFrames == 0)
    }

    @Test func storeRoundTripKeepsRawData() throws {
        let store = DiagnosticRunStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var run = try makeRun(onsetLags: [1, 2, 3], frameTimestamps: [0, 8.3, 16.6])
        run.hostClockOffsetMs = 0.0001
        let url = try store.save(run)
        #expect(url.pathExtension == "json" && !url.lastPathComponent.contains(":"))
        #expect(try store.load(url) == run)
        #expect(try store.allRunURLs().map(\.lastPathComponent) == [url.lastPathComponent]) // dir listing resolves /var → /private/var
    }
}
