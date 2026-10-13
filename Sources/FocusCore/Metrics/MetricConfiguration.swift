import Foundation

/// Version of the metric definitions in `MetricCalculator`. Bump when any definition changes,
/// so recomputed results can be traced to the rules that produced them.
public let metricDefinitionsVersion = 1

/// How extreme hit / false-alarm rates (0 or 1) are handled for d′ and c.
/// No default on purpose: the choice must be made explicitly per drill.
public enum SignalDetectionCorrection: String, Codable, Sendable, CaseIterable {
    /// Plain rates; d′ and c are undefined (nil) when a rate is 0 or 1.
    case none
    /// Add 0.5 to counts and 1 to trial totals (Hautus, 1995).
    case logLinear
}

/// Parameters that define how a drill's raw trials are turned into metrics.
/// Values are drill-specific and must be set explicitly — nothing here has a hidden default.
public struct MetricConfiguration: Codable, Sendable, Hashable {
    /// Hit RTs at or above this value, plus target omissions, count as lapses. nil = no lapse metric.
    public var lapseThresholdMs: Double?
    /// Fraction (0...1] of slowest hit RTs averaged for the slow tail. nil = not computed.
    public var slowTailFraction: Double?
    public var signalDetectionCorrection: SignalDetectionCorrection

    public init(lapseThresholdMs: Double?, slowTailFraction: Double?, signalDetectionCorrection: SignalDetectionCorrection) {
        self.lapseThresholdMs = lapseThresholdMs
        self.slowTailFraction = slowTailFraction
        self.signalDetectionCorrection = signalDetectionCorrection
    }
}
