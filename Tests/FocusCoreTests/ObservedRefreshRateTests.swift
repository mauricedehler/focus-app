import Foundation
import Testing
@testable import FocusCore

@Suite struct ObservedRefreshRateTests {
    /// Consecutive display-link samples at a fixed frame duration.
    private func frames(count: Int, frameMs: Double, start: Double = 0, firstIndex: Int = 0) -> [FrameSample] {
        (0..<count).map { i in
            let t = start + Double(i) * frameMs
            return FrameSample(index: firstIndex + i, callbackMs: t + 0.5, timestampMs: t, targetTimestampMs: t + frameMs)
        }
    }

    @Test func recordsObservedRateRoundedToTenthHz() {
        #expect(FrameStatistics.compute(frames(count: 200, frameMs: 1000.0 / 120), excludingPauses: []).recordedRefreshRateHz == 120.0)
        #expect(FrameStatistics.compute(frames(count: 200, frameMs: 1000.0 / 60), excludingPauses: []).recordedRefreshRateHz == 60.0)
    }

    @Test func tooFewFramesGiveNil() {
        let few = FrameStatistics.compute(frames(count: FrameStatistics.minimumIntervalsForRecordedRate, frameMs: 8.333), excludingPauses: [])
        #expect(few.intervals.count == FrameStatistics.minimumIntervalsForRecordedRate - 1)
        #expect(few.recordedRefreshRateHz == nil)
        #expect(FrameStatistics.compute([], excludingPauses: []).recordedRefreshRateHz == nil)
        #expect(FrameStatistics.recordedRefreshRate(medianIntervalMs: nil, intervalCount: 500) == nil)
    }

    @Test func pausesDoNotDistortObservedRate() {
        let before = frames(count: 100, frameMs: 1000.0 / 120)
        let after = frames(count: 100, frameMs: 1000.0 / 120, start: 10_000, firstIndex: 100)
        let stats = FrameStatistics.compute(before + after, excludingPauses: [800...10_000])
        #expect(stats.recordedRefreshRateHz == 120.0)
    }

    @Test func filesWithoutObservedRateStillDecode() throws {
        var s = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: Fixtures.device, timingClock: .simulated)
        s.device.observedRefreshRateHz = nil
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(!json.contains("observedRefreshRateHz"))
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(decoded == s && decoded.device.observedRefreshRateHz == nil)
    }

    @Test func observedRateRoundTripsNextToMaximumRate() throws {
        var s = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: .touch,
                                                    displayRefreshRateHz: 120),
                              timingClock: .machAbsoluteTime)
        s.device.observedRefreshRateHz = 60.0
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(decoded.device.displayRefreshRateHz == 120)
        #expect(decoded.device.observedRefreshRateHz == 60.0)
    }
}
