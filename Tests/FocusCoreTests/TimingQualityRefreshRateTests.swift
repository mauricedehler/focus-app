import Foundation
import Testing
@testable import FocusCore

@Suite struct TimingQualityRefreshRateTests {
    private func quality(observed: Double?, display: Int?) -> TimingQuality {
        MetricCalculator.timingQuality(trials: [], displayRefreshRateHz: display, observedRefreshRateHz: observed)
    }

    @Test func observed120() {
        let q = quality(observed: 120, display: 120)
        #expect(abs(q.frameDurationMs! - 1000.0 / 120) < 1e-9)
        #expect(q.refreshRateSource == .observed)
    }

    @Test func observed60() {
        let q = quality(observed: 60, display: 60)
        #expect(abs(q.frameDurationMs! - 1000.0 / 60) < 1e-9)
        #expect(q.refreshRateSource == .observed)
    }

    @Test func observedNilFallsBackToDisplay120() {
        let q = quality(observed: nil, display: 120)
        #expect(abs(q.frameDurationMs! - 1000.0 / 120) < 1e-9)
        #expect(q.refreshRateSource == .displayMaximum)
    }

    @Test func observedNilFallsBackToDisplay60() {
        let q = quality(observed: nil, display: 60)
        #expect(abs(q.frameDurationMs! - 1000.0 / 60) < 1e-9)
        #expect(q.refreshRateSource == .displayMaximum)
    }

    @Test func bothNilGivesNoFrameDuration() {
        let q = quality(observed: nil, display: nil)
        #expect(q.frameDurationMs == nil && q.onsetsLaterThanOneFrame == nil && q.refreshRateSource == nil)
    }

    /// Low Power Mode on a ProMotion device: screen maximum 120, actually 60.
    @Test func observed60WinsOverDisplay120() {
        let q = quality(observed: 60, display: 120)
        #expect(abs(q.frameDurationMs! - 1000.0 / 60) < 1e-9)
        #expect(q.refreshRateSource == .observed)
    }

    @Test func implausibleObservedRateIsIgnored() {
        #expect(quality(observed: 0, display: 120).refreshRateSource == .displayMaximum)
        #expect(quality(observed: 5_000, display: 120).refreshRateSource == .displayMaximum)
    }

    /// An onset error of 12 ms is within one 60-Hz frame (16.67 ms) but beyond one 120-Hz frame (8.33 ms).
    @Test func onsetsBeyondOneFrameUseEffectiveFrame() {
        let trial = Fixtures.trial(0, rt: 250, plannedLag: 12)
        let lowPower = MetricCalculator.timingQuality(trials: [trial], displayRefreshRateHz: 120, observedRefreshRateHz: 60)
        let maxOnly = MetricCalculator.timingQuality(trials: [trial], displayRefreshRateHz: 120)
        #expect(lowPower.onsetsLaterThanOneFrame == 0)
        #expect(maxOnly.onsetsLaterThanOneFrame == 1)
    }

    @Test func sessionAnalysisUsesObservedRate() {
        var s = SessionRecord(userId: UUID(), kind: .training, createdAt: Fixtures.t0, appVersion: "0.1.0",
                              device: DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: .touch,
                                                    displayRefreshRateHz: 120),
                              timingClock: .machAbsoluteTime)
        s.device.observedRefreshRateHz = 60
        let a = SessionAnalysis.analyze(s, configuration: DrillCatalog.provisionalScoring, at: Fixtures.t0)
        #expect(abs(a.metrics.timing.frameDurationMs! - 1000.0 / 60) < 1e-9)
    }
}
