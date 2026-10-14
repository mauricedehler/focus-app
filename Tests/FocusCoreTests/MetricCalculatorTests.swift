import Foundation
import Testing
@testable import FocusCore

@Suite struct StatisticsTests {
    @Test func descriptives() {
        let xs: [Double] = [1, 2, 3, 4, 100]
        #expect(Statistics.median(xs) == 3)
        #expect(Statistics.mean(xs) == 22)
        #expect(Statistics.interquartileRange(xs) == 2)
        #expect(Statistics.slowTailMean(xs, fraction: 0.2) == 100)
        #expect(Statistics.slowTailMean(xs, fraction: 0) == nil)
        #expect(abs(Statistics.standardDeviation([2, 4, 4, 4, 5, 5, 7, 9])! - 2.13809) < 1e-5)
        #expect(Statistics.standardDeviation([1]) == nil)
        #expect(Statistics.median([]) == nil)
    }

    @Test func slope() {
        #expect(Statistics.slope(x: [0, 1, 2, 3], y: [300, 310, 320, 330]) == 10)
        #expect(Statistics.slope(x: [0, 1], y: [1, 2]) == nil)
        #expect(Statistics.slope(x: [1, 1, 1], y: [1, 2, 3]) == nil)
    }

    @Test func inverseNormalKnownValues() {
        #expect(abs(Statistics.inverseNormalCDF(0.5)) < 1e-9)
        #expect(abs(Statistics.inverseNormalCDF(0.975) - 1.959964) < 1e-5)
        #expect(abs(Statistics.inverseNormalCDF(0.01) + 2.326348) < 1e-5)
    }
}

@Suite struct MetricCalculatorTests {
    let config = MetricConfiguration(lapseThreshold: .fixed(ms: 500), slowTailFraction: 0.25, signalDetectionCorrection: .logLinear)

    /// 8 targets (6 hits, 2 omissions) + 4 non-targets (1 commission) + 1 invalid, over 2 blocks.
    var trials: [TrialRecord] {
        [
            Fixtures.trial(0, block: 0, rt: 300),
            Fixtures.trial(1, block: 0, rt: 320),
            Fixtures.trial(2, block: 0, target: false),
            Fixtures.trial(3, block: 0, rt: 340),
            Fixtures.trial(4, block: 0),
            Fixtures.trial(5, block: 0, target: false, rt: 250),
            Fixtures.trial(6, block: 1, rt: 360),
            Fixtures.trial(7, block: 1, target: false),
            Fixtures.trial(8, block: 1, rt: 380),
            Fixtures.trial(9, block: 1, rt: 600, plannedLag: 20),
            Fixtures.trial(10, block: 1, target: false),
            Fixtures.trial(11, block: 1),
            Fixtures.trial(12, block: 1, rt: 300, invalid: true),
        ]
    }

    @Test func countsAndRates() {
        let m = MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: 60)
        #expect(m.counts.valid == 12 && m.counts.invalid == 1)
        #expect(m.counts.targets == 8 && m.counts.nonTargets == 4)
        #expect(m.counts.hits == 6 && m.counts.omissions == 2)
        #expect(m.counts.commissions == 1 && m.counts.correctRejections == 3)
        #expect(m.accuracy == 9.0 / 12.0)
        #expect(m.hitRate == 6.0 / 8.0)
        #expect(m.falseAlarmRate == 0.25)
        #expect(m.definitionsVersion == metricDefinitionsVersion)
    }

    @Test func reactionTimesUseHitsOnly() throws {
        let rt = try #require(MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: nil).reactionTime)
        // hits: 300, 320, 340, 360, 380, 600 (commission 250 and invalid trial excluded)
        #expect(rt.count == 6)
        #expect(rt.medianMs == 350)
        #expect(rt.meanMs == 383.3333333333333)
        #expect(rt.iqrMs == 360 + 0.75 * 20 - (320 + 0.25 * 20))
        #expect(rt.slowTailMeanMs == Double(600 + 380) / 2) // ceil(6 * 0.25) = 2 slowest
        #expect(abs(rt.coefficientOfVariation! - rt.sdMs! / rt.meanMs) < 1e-12)
    }

    @Test func lapsesNeedExplicitThreshold() {
        let m = MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: nil)
        #expect(m.lapses?.thresholdMs == 500 && m.lapses?.count == 3 && m.lapses?.rate == 3.0 / 8.0) // 2 omissions + 600 ms
        var noLapse = config
        noLapse.lapseThreshold = nil
        noLapse.slowTailFraction = nil
        let m2 = MetricCalculator.compute(trials: trials, configuration: noLapse, displayRefreshRateHz: nil)
        #expect(m2.lapses == nil && m2.reactionTime?.slowTailMeanMs == nil)
    }

    @Test func signalDetectionCorrections() throws {
        let sdt = try #require(MetricCalculator.signalDetection(hits: 6, targets: 8, falseAlarms: 1, nonTargets: 4, correction: .logLinear))
        let zh = Statistics.inverseNormalCDF(6.5 / 9), zf = Statistics.inverseNormalCDF(1.5 / 5)
        #expect(abs(sdt.dPrime - (zh - zf)) < 1e-12)
        #expect(abs(sdt.criterion + (zh + zf) / 2) < 1e-12)

        let plain = try #require(MetricCalculator.signalDetection(hits: 6, targets: 8, falseAlarms: 1, nonTargets: 4, correction: .none))
        #expect(abs(plain.dPrime - (Statistics.inverseNormalCDF(0.75) - Statistics.inverseNormalCDF(0.25))) < 1e-12)

        // Perfect hit rate: undefined without correction, defined with it.
        #expect(MetricCalculator.signalDetection(hits: 8, targets: 8, falseAlarms: 1, nonTargets: 4, correction: .none) == nil)
        #expect(MetricCalculator.signalDetection(hits: 8, targets: 8, falseAlarms: 1, nonTargets: 4, correction: .logLinear) != nil)
        // No non-targets (simple reaction): no SDT at all.
        #expect(MetricCalculator.signalDetection(hits: 8, targets: 8, falseAlarms: 0, nonTargets: 0, correction: .logLinear) == nil)
    }

    @Test func blocksAndTimeOnTask() throws {
        let m = MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: nil)
        #expect(m.blocks.map(\.block) == [0, 1])
        #expect(m.blocks[0].medianReactionTimeMs == 320)
        #expect(m.blocks[1].medianReactionTimeMs == 380)
        #expect(m.blocks[1].validTrials == 6) // invalid trial 12 excluded
        #expect(try #require(m.timeOnTaskSlopeMsPerMinute) > 0)
    }

    @Test func timingQualityMakesOnsetErrorVisible() {
        let m = MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: 60)
        #expect(m.timing.presentedOnsets == 12) // invalid trial has no onset
        #expect(m.timing.maxOnsetErrorMs == 20)
        #expect(m.timing.onsetsLaterThanOneFrame == 1)
        let unknownRate = MetricCalculator.compute(trials: trials, configuration: config, displayRefreshRateHz: nil)
        #expect(unknownRate.timing.onsetsLaterThanOneFrame == nil)
    }

    @Test func emptyInputYieldsNilNotZero() {
        let m = MetricCalculator.compute(trials: [], configuration: config, displayRefreshRateHz: 60)
        #expect(m.accuracy == nil && m.hitRate == nil && m.reactionTime == nil && m.signalDetection == nil)
        #expect(m.lapses?.rate == nil)
    }
}
