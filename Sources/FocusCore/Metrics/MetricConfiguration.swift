import Foundation

/// Version of the metric definitions in `MetricCalculator`. Bump when any definition changes,
/// so recomputed results can be traced to the rules that produced them.
/// v2: practice trials excluded, adaptive lapse threshold, raw + corrected SDT rates.
/// v3: RT min/max/MAD, time-on-task thirds, data-quality assessment, onset error vs. estimated onset.
public let metricDefinitionsVersion = 3

/// How extreme hit / false-alarm rates (0 or 1) are handled for d′ and c.
public enum SignalDetectionCorrection: String, Codable, Sendable, CaseIterable {
    /// Plain rates; d′ and c are undefined (nil) when a rate is 0 or 1.
    case none
    /// Hautus (1995) log-linear: (count + 0.5) / (trials + 1) for both rates.
    case logLinear
}

/// How the lapse threshold is determined. **Provisional and non-clinical**: a lapse here is a
/// behavioral label for "unusually slow or missed response in this session", not a diagnosis.
public enum LapseThresholdStrategy: Codable, Sendable, Hashable {
    /// Fixed threshold in ms.
    case fixed(ms: Double)
    /// `max(floorMs, median + madMultiplier × madScale × MAD)` over the session's valid,
    /// scored (non-practice) hit RTs. MAD = median(|RT − median RT|), unscaled when `madScale` = 1
    /// (1.4826 would make it a consistent SD estimator under normality — not used by default).
    case adaptive(floorMs: Double, madMultiplier: Double, madScale: Double)

    /// Approved prototype strategy: max(500 ms, median RT + 2.5 × MAD).
    public static let provisionalPrototype = LapseThresholdStrategy.adaptive(floorMs: 500, madMultiplier: 2.5, madScale: 1)
}

/// Parameters that define how a drill's raw trials are turned into metrics.
/// Values are set explicitly per drill — nothing here has a hidden default.
public struct MetricConfiguration: Codable, Sendable, Hashable {
    /// nil = no lapse metric.
    public var lapseThreshold: LapseThresholdStrategy?
    /// Fraction (0...1] of slowest hit RTs averaged for the slow tail. nil = not computed.
    public var slowTailFraction: Double?
    public var signalDetectionCorrection: SignalDetectionCorrection

    public init(lapseThreshold: LapseThresholdStrategy?, slowTailFraction: Double?, signalDetectionCorrection: SignalDetectionCorrection) {
        self.lapseThreshold = lapseThreshold
        self.slowTailFraction = slowTailFraction
        self.signalDetectionCorrection = signalDetectionCorrection
    }
}
