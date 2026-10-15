import Foundation

/// Behavioral metrics for one trial-based session. Every value comes from valid, scored
/// (non-practice) trials; only `timing` also uses practice trials, since it describes the device.
/// nil means "not computable from this data or not configured", never zero.
/// No composite or weighted scores — those require empirical validation first.
public struct TrialMetrics: Codable, Sendable, Hashable {
    public var definitionsVersion: Int
    public var configuration: MetricConfiguration
    public var counts: OutcomeCounts
    /// correct / valid trials
    public var accuracy: Double?
    /// hits / targets
    public var hitRate: Double?
    /// commissions / non-targets
    public var falseAlarmRate: Double?
    /// Distribution of hit reaction times.
    public var reactionTime: ReactionTimeSummary?
    public var signalDetection: SignalDetectionSummary?
    public var lapses: LapseSummary?
    /// OLS slope of hit RT over stimulus onset time, ms per minute (positive = slowing).
    public var timeOnTaskSlopeMsPerMinute: Double?
    public var blocks: [BlockSummary]
    public var timing: TimingQuality
}

public struct OutcomeCounts: Codable, Sendable, Hashable {
    /// Practice trials present in the input (not part of any other count).
    public var practice: Int
    public var valid: Int
    public var invalid: Int
    public var targets: Int
    public var nonTargets: Int
    public var hits: Int
    public var omissions: Int
    public var commissions: Int
    public var correctRejections: Int
    public var prematureResponses: Int
    public var extraResponses: Int
}

public struct ReactionTimeSummary: Codable, Sendable, Hashable {
    public var count: Int
    public var medianMs: Double
    public var meanMs: Double
    /// Sample SD (n - 1); nil with fewer than 2 RTs.
    public var sdMs: Double?
    /// sd / mean
    public var coefficientOfVariation: Double?
    /// q3 - q1 (linear interpolation percentiles)
    public var iqrMs: Double
    public var minMs: Double
    public var maxMs: Double
    /// Unscaled median absolute deviation: median(|RT − median RT|).
    public var madMs: Double
    /// Mean of the slowest `MetricConfiguration.slowTailFraction` of RTs.
    public var slowTailMeanMs: Double?
    /// 90th / 95th percentile of the hit RTs (simple slow-tail indicators). Optional: older analyses lack them.
    public var p90Ms: Double?
    public var p95Ms: Double?
}

public struct SignalDetectionSummary: Codable, Sendable, Hashable {
    public var correction: SignalDetectionCorrection
    public var signalTrials: Int
    public var noiseTrials: Int
    /// hits / signal trials
    public var rawHitRate: Double
    /// false alarms / noise trials
    public var rawFalseAlarmRate: Double
    /// Rates actually used for z-transformation (equal to raw rates for `.none`).
    public var correctedHitRate: Double
    public var correctedFalseAlarmRate: Double
    /// Z(correctedHitRate) − Z(correctedFalseAlarmRate)
    public var dPrime: Double
    /// −0.5 × (Z(correctedHitRate) + Z(correctedFalseAlarmRate)); negative = liberal (tends to respond)
    public var criterion: Double
}

/// Provisional, non-clinical behavioral label.
public struct LapseSummary: Codable, Sendable, Hashable {
    public var strategy: LapseThresholdStrategy
    /// Threshold actually applied in this session.
    public var thresholdMs: Double
    /// Inputs of an adaptive threshold (nil for `.fixed`).
    public var basisMedianMs: Double?
    public var basisMadMs: Double?
    /// Number of valid scored hit RTs the threshold was derived from.
    public var basisCount: Int
    /// target omissions + hits with RT >= threshold
    public var count: Int
    /// count / targets
    public var rate: Double?
    public var isProvisional: Bool
}

public struct BlockSummary: Codable, Sendable, Hashable {
    public var block: Int
    public var validTrials: Int
    public var accuracy: Double?
    public var medianReactionTimeMs: Double?
}

/// Deviation of ESTIMATED from PLANNED stimulus onsets, plus how often the presenting callback ran
/// after its own targetTimestamp. Phones are not lab equipment — this makes the error visible.
public struct TimingQuality: Codable, Sendable, Hashable {
    /// Trials with a presentation record.
    public var presentedOnsets: Int
    /// estimated − planned onset
    public var meanOnsetErrorMs: Double?
    public var p95OnsetErrorMs: Double?
    public var maxOnsetErrorMs: Double?
    /// Presentations whose callback started after its targetTimestamp (estimate shifted to a later frame).
    public var lateCallbackPresentations: Int
    /// Frame duration used for `onsetsLaterThanOneFrame` (1000 / effective refresh rate).
    public var frameDurationMs: Double?
    public var onsetsLaterThanOneFrame: Int?
    /// Where the refresh rate behind `frameDurationMs` came from. `nil` in analyses computed before it existed.
    public var refreshRateSource: RefreshRateSource?
}

public enum RefreshRateSource: String, Codable, Sendable {
    /// Observed from display-link frame intervals of the session (`DeviceContext.observedRefreshRateHz`).
    case observed
    /// Maximum rate of the screen (`DeviceContext.displayRefreshRateHz`) — fallback only.
    case displayMaximum
}

/// Tolerance for frame-category comparisons, so floating-point noise (e.g. 16.6667 vs 16.66670001)
/// does not move a value across a frame boundary. 1 ns — far below any meaningful timing difference.
public let frameComparisonToleranceMs = 1e-6

public enum MetricCalculator {
    public static func compute(
        trials: [TrialRecord], configuration: MetricConfiguration, displayRefreshRateHz: Int?,
        observedRefreshRateHz: Double? = nil
    ) -> TrialMetrics {
        let scored = trials.filter { !$0.isPractice }
        let valid = scored.filter(\.isValid)
        let targets = valid.filter { $0.targetClass == .target }
        let nonTargets = valid.filter { $0.targetClass == .nonTarget }
        let hits = valid.filter { $0.outcome == .hit }
        let commissions = valid.filter(\.commission).count
        let omissions = valid.filter(\.omission).count

        let counts = OutcomeCounts(
            practice: trials.count - scored.count,
            valid: valid.count,
            invalid: scored.count - valid.count,
            targets: targets.count,
            nonTargets: nonTargets.count,
            hits: hits.count,
            omissions: omissions,
            commissions: commissions,
            correctRejections: valid.filter { $0.outcome == .correctRejection }.count,
            prematureResponses: valid.reduce(0) { $0 + $1.prematureResponseCount },
            extraResponses: valid.reduce(0) { $0 + $1.extraResponseCount }
        )

        let hitRTs = hits.compactMap(\.reactionTimeMs)

        let lapses = configuration.lapseThreshold.flatMap {
            lapseSummary(strategy: $0, hitRTs: hitRTs, omissions: omissions, targets: targets.count)
        }

        let slopePairs = hits.compactMap { t -> (Double, Double)? in
            guard let rt = t.reactionTimeMs, let onset = t.estimatedStimulusOnsetMs else { return nil }
            return (onset / 60_000, rt)
        }

        let blocks = Set(scored.map(\.block)).sorted().map { b in
            let inBlock = valid.filter { $0.block == b }
            return BlockSummary(
                block: b,
                validTrials: inBlock.count,
                accuracy: ratio(inBlock.filter(\.correct).count, inBlock.count),
                medianReactionTimeMs: Statistics.median(inBlock.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs))
            )
        }

        return TrialMetrics(
            definitionsVersion: metricDefinitionsVersion,
            configuration: configuration,
            counts: counts,
            accuracy: ratio(valid.filter(\.correct).count, valid.count),
            hitRate: ratio(hits.count, targets.count),
            falseAlarmRate: ratio(commissions, nonTargets.count),
            reactionTime: reactionTimeSummary(hitRTs, slowTailFraction: configuration.slowTailFraction),
            signalDetection: signalDetection(
                hits: hits.count, targets: targets.count, falseAlarms: commissions, nonTargets: nonTargets.count,
                correction: configuration.signalDetectionCorrection
            ),
            lapses: lapses,
            timeOnTaskSlopeMsPerMinute: Statistics.slope(x: slopePairs.map(\.0), y: slopePairs.map(\.1)),
            blocks: blocks,
            timing: timingQuality(trials: trials, displayRefreshRateHz: displayRefreshRateHz,
                                  observedRefreshRateHz: observedRefreshRateHz)
        )
    }

    public static func reactionTimeSummary(_ rts: [Double], slowTailFraction: Double?) -> ReactionTimeSummary? {
        guard let median = Statistics.median(rts), let mean = Statistics.mean(rts),
              let iqr = Statistics.interquartileRange(rts), let minRT = rts.min(), let maxRT = rts.max(),
              let mad = Statistics.medianAbsoluteDeviation(rts) else { return nil }
        let sd = Statistics.standardDeviation(rts)
        return ReactionTimeSummary(
            count: rts.count,
            medianMs: median,
            meanMs: mean,
            sdMs: sd,
            coefficientOfVariation: sd.flatMap { mean > 0 ? $0 / mean : nil },
            iqrMs: iqr,
            minMs: minRT,
            maxMs: maxRT,
            madMs: mad,
            slowTailMeanMs: slowTailFraction.flatMap { Statistics.slowTailMean(rts, fraction: $0) },
            p90Ms: Statistics.percentile(rts, 0.9),
            p95Ms: Statistics.percentile(rts, 0.95)
        )
    }

    /// Lapses = target omissions + hits with RT ≥ threshold. nil if an adaptive threshold has no RTs to derive from.
    public static func lapseSummary(
        strategy: LapseThresholdStrategy, hitRTs: [Double], omissions: Int, targets: Int
    ) -> LapseSummary? {
        let threshold: Double
        var median: Double?
        var mad: Double?
        switch strategy {
        case .fixed(let ms):
            threshold = ms
        case .adaptive(let floorMs, let multiplier, let scale):
            guard let m = Statistics.median(hitRTs), let d = Statistics.medianAbsoluteDeviation(hitRTs) else { return nil }
            median = m
            mad = d
            threshold = max(floorMs, m + multiplier * scale * d)
        }
        let count = omissions + hitRTs.filter { $0 >= threshold }.count
        return LapseSummary(
            strategy: strategy, thresholdMs: threshold, basisMedianMs: median, basisMadMs: mad,
            basisCount: hitRTs.count, count: count, rate: ratio(count, targets), isProvisional: true
        )
    }

    /// Equal-variance signal detection on (optionally corrected) rates:
    /// d′ = Z(H) − Z(F), c = −0.5 × (Z(H) + Z(F)).
    public static func signalDetection(
        hits: Int, targets: Int, falseAlarms: Int, nonTargets: Int, correction: SignalDetectionCorrection
    ) -> SignalDetectionSummary? {
        guard targets > 0, nonTargets > 0 else { return nil }
        let rawH = Double(hits) / Double(targets)
        let rawF = Double(falseAlarms) / Double(nonTargets)
        let h: Double
        let f: Double
        switch correction {
        case .none:
            guard rawH > 0, rawH < 1, rawF > 0, rawF < 1 else { return nil }
            h = rawH
            f = rawF
        case .logLinear:
            h = (Double(hits) + 0.5) / (Double(targets) + 1)
            f = (Double(falseAlarms) + 0.5) / (Double(nonTargets) + 1)
        }
        let zh = Statistics.inverseNormalCDF(h)
        let zf = Statistics.inverseNormalCDF(f)
        return SignalDetectionSummary(
            correction: correction, signalTrials: targets, noiseTrials: nonTargets,
            rawHitRate: rawH, rawFalseAlarmRate: rawF, correctedHitRate: h, correctedFalseAlarmRate: f,
            dPrime: zh - zf, criterion: -0.5 * (zh + zf)
        )
    }

    /// Plausible range for an observed refresh rate; values outside are ignored (fallback to display maximum).
    public static let plausibleRefreshRateHz: ClosedRange<Double> = 20...480

    /// Refresh rate for frame-based limits: observed if present and plausible, else the display maximum, else nil.
    public static func effectiveRefreshRate(observedHz: Double?, displayHz: Int?) -> (hz: Double, source: RefreshRateSource)? {
        if let observedHz, plausibleRefreshRateHz.contains(observedHz) { return (observedHz, .observed) }
        if let displayHz, displayHz > 0 { return (Double(displayHz), .displayMaximum) }
        return nil
    }

    public static func timingQuality(
        trials: [TrialRecord], displayRefreshRateHz: Int?, observedRefreshRateHz: Double? = nil
    ) -> TimingQuality {
        let errors = trials.compactMap(\.estimatedOnsetErrorMs)
        let rate = effectiveRefreshRate(observedHz: observedRefreshRateHz, displayHz: displayRefreshRateHz)
        let frame = rate.map { 1000.0 / $0.hz }
        return TimingQuality(
            presentedOnsets: errors.count,
            meanOnsetErrorMs: Statistics.mean(errors),
            p95OnsetErrorMs: Statistics.percentile(errors, 0.95),
            maxOnsetErrorMs: errors.max(),
            lateCallbackPresentations: trials.filter { $0.onsetCallbackAfterTarget == true }.count,
            frameDurationMs: frame,
            onsetsLaterThanOneFrame: frame.map { f in errors.filter { $0 > f + frameComparisonToleranceMs }.count },
            refreshRateSource: rate?.source
        )
    }

    private static func ratio(_ a: Int, _ b: Int) -> Double? {
        b == 0 ? nil : Double(a) / Double(b)
    }
}
