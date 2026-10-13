import Foundation

/// Behavioral metrics for one trial-based session. Every value comes from valid trials only;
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
    /// Mean of the slowest `MetricConfiguration.slowTailFraction` of RTs.
    public var slowTailMeanMs: Double?
}

public struct SignalDetectionSummary: Codable, Sendable, Hashable {
    public var correction: SignalDetectionCorrection
    /// z(H) - z(F)
    public var dPrime: Double
    /// -(z(H) + z(F)) / 2; negative = liberal (tends to respond)
    public var criterion: Double
}

public struct LapseSummary: Codable, Sendable, Hashable {
    public var thresholdMs: Double
    /// target omissions + hits with RT >= threshold
    public var count: Int
    /// count / targets
    public var rate: Double?
}

public struct BlockSummary: Codable, Sendable, Hashable {
    public var block: Int
    public var validTrials: Int
    public var accuracy: Double?
    public var medianReactionTimeMs: Double?
}

/// Deviation of actual from planned stimulus onsets. Phones are not lab equipment —
/// this makes the error visible instead of pretending it is zero.
public struct TimingQuality: Codable, Sendable, Hashable {
    public var measuredOnsets: Int
    public var meanOnsetErrorMs: Double?
    public var p95OnsetErrorMs: Double?
    public var maxOnsetErrorMs: Double?
    /// Frame duration used for `onsetsLaterThanOneFrame` (from the device refresh rate).
    public var frameDurationMs: Double?
    public var onsetsLaterThanOneFrame: Int?
}

public enum MetricCalculator {
    public static func compute(
        trials: [TrialRecord], configuration: MetricConfiguration, displayRefreshRateHz: Int?
    ) -> TrialMetrics {
        let valid = trials.filter(\.isValid)
        let targets = valid.filter { $0.targetClass == .target }
        let nonTargets = valid.filter { $0.targetClass == .nonTarget }
        let hits = valid.filter { $0.outcome == .hit }
        let commissions = valid.filter(\.commission).count
        let omissions = valid.filter(\.omission).count

        let counts = OutcomeCounts(
            valid: valid.count,
            invalid: trials.count - valid.count,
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

        var lapses: LapseSummary?
        if let threshold = configuration.lapseThresholdMs {
            let count = omissions + hitRTs.filter { $0 >= threshold }.count
            lapses = LapseSummary(thresholdMs: threshold, count: count, rate: ratio(count, targets.count))
        }

        let slopePairs = hits.compactMap { t -> (Double, Double)? in
            guard let rt = t.reactionTimeMs, let onset = t.actualStimulusOnsetMs else { return nil }
            return (onset / 60_000, rt)
        }

        let blocks = Set(trials.map(\.block)).sorted().map { b in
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
            timing: timingQuality(trials: trials, displayRefreshRateHz: displayRefreshRateHz)
        )
    }

    public static func reactionTimeSummary(_ rts: [Double], slowTailFraction: Double?) -> ReactionTimeSummary? {
        guard let median = Statistics.median(rts), let mean = Statistics.mean(rts),
              let iqr = Statistics.interquartileRange(rts) else { return nil }
        let sd = Statistics.standardDeviation(rts)
        return ReactionTimeSummary(
            count: rts.count,
            medianMs: median,
            meanMs: mean,
            sdMs: sd,
            coefficientOfVariation: sd.flatMap { mean > 0 ? $0 / mean : nil },
            iqrMs: iqr,
            slowTailMeanMs: slowTailFraction.flatMap { Statistics.slowTailMean(rts, fraction: $0) }
        )
    }

    /// Standard equal-variance signal detection: d′ = z(H) − z(F), c = −(z(H) + z(F)) / 2.
    public static func signalDetection(
        hits: Int, targets: Int, falseAlarms: Int, nonTargets: Int, correction: SignalDetectionCorrection
    ) -> SignalDetectionSummary? {
        guard targets > 0, nonTargets > 0 else { return nil }
        let h: Double
        let f: Double
        switch correction {
        case .none:
            h = Double(hits) / Double(targets)
            f = Double(falseAlarms) / Double(nonTargets)
            guard h > 0, h < 1, f > 0, f < 1 else { return nil }
        case .logLinear:
            h = (Double(hits) + 0.5) / (Double(targets) + 1)
            f = (Double(falseAlarms) + 0.5) / (Double(nonTargets) + 1)
        }
        let zh = Statistics.inverseNormalCDF(h)
        let zf = Statistics.inverseNormalCDF(f)
        return SignalDetectionSummary(correction: correction, dPrime: zh - zf, criterion: -(zh + zf) / 2)
    }

    public static func timingQuality(trials: [TrialRecord], displayRefreshRateHz: Int?) -> TimingQuality {
        let errors = trials.compactMap(\.onsetErrorMs)
        let frame = displayRefreshRateHz.flatMap { $0 > 0 ? 1000.0 / Double($0) : nil }
        return TimingQuality(
            measuredOnsets: errors.count,
            meanOnsetErrorMs: Statistics.mean(errors),
            p95OnsetErrorMs: Statistics.percentile(errors, 0.95),
            maxOnsetErrorMs: errors.max(),
            frameDurationMs: frame,
            onsetsLaterThanOneFrame: frame.map { f in errors.filter { $0 > f }.count }
        )
    }

    private static func ratio(_ a: Int, _ b: Int) -> Double? {
        b == 0 ? nil : Double(a) / Double(b)
    }
}
