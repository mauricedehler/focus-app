import Foundation

/// Initial, transparent time-on-task view: performance in ordered thirds of the scored trials.
/// Descriptive only — no fatigue score, no significance claim. Recomputable from raw trials.
public struct TimeOnTaskAnalysis: Codable, Sendable, Hashable {
    public static let method = "equalThirdsByScoredTrialOrder"

    /// Always `TimeOnTaskAnalysis.method`; stored so exports stay self-describing.
    public var method: String
    public var segments: [TimeOnTaskSegment]
    /// OLS slope of hit RT over estimated onset time (ms per minute); positive = slowing.
    public var rtSlopeMsPerMinute: Double?
    /// Median RT of the late minus the early third (ms); nil if either has no RT.
    public var medianRTChangeLateVsEarlyMs: Double?

    /// Scored (non-practice) trials sorted by `trialIndex` are split into three consecutive parts of
    /// as-equal-as-possible size (remainder goes to the earlier parts: 61 → 21/20/20). Invalid trials
    /// keep their position, so boundaries depend only on the schedule, not on performance.
    /// Lapses use the session's lapse threshold (pass nil to omit).
    public static func compute(trials: [TrialRecord], lapseThresholdMs: Double?) -> TimeOnTaskAnalysis {
        let scored = trials.filter { !$0.isPractice }.sorted { $0.trialIndex < $1.trialIndex }
        let labels = [TimeOnTaskSegment.Position.early, .middle, .late]
        let base = scored.count / 3
        let remainder = scored.count % 3
        var segments: [TimeOnTaskSegment] = []
        var start = 0
        for (i, position) in labels.enumerated() {
            let size = base + (i < remainder ? 1 : 0)
            let slice = Array(scored[start..<(start + size)])
            start += size
            segments.append(TimeOnTaskSegment(position: position, trials: slice, lapseThresholdMs: lapseThresholdMs))
        }

        let hits = scored.filter { $0.outcome == .hit }
        let pairs = hits.compactMap { t -> (Double, Double)? in
            guard let rt = t.reactionTimeMs, let onset = t.estimatedStimulusOnsetMs else { return nil }
            return (onset / 60_000, rt)
        }
        var change: Double?
        if let early = segments.first?.reactionTime?.medianMs, let late = segments.last?.reactionTime?.medianMs {
            change = late - early
        }
        return TimeOnTaskAnalysis(
            method: method, segments: segments,
            rtSlopeMsPerMinute: Statistics.slope(x: pairs.map(\.0), y: pairs.map(\.1)),
            medianRTChangeLateVsEarlyMs: change
        )
    }
}

public struct TimeOnTaskSegment: Codable, Sendable, Hashable {
    public enum Position: String, Codable, Sendable { case early, middle, late }

    public var position: Position
    /// trialIndex range covered (nil for an empty segment).
    public var firstTrialIndex: Int?
    public var lastTrialIndex: Int?
    public var scoredTrials: Int
    public var validTrials: Int
    public var hits: Int
    public var omissions: Int
    /// Responses to non-targets (go/no-go). Optional: analyses computed before it existed lack it.
    public var commissions: Int?
    public var prematureResponses: Int
    public var lapses: Int?
    public var reactionTime: ReactionTimeSummary?

    init(position: Position, trials: [TrialRecord], lapseThresholdMs: Double?) {
        let valid = trials.filter(\.isValid)
        let hitRTs = valid.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs)
        let omissions = valid.filter(\.omission).count
        self.position = position
        firstTrialIndex = trials.first?.trialIndex
        lastTrialIndex = trials.last?.trialIndex
        scoredTrials = trials.count
        validTrials = valid.count
        hits = hitRTs.count
        self.omissions = omissions
        commissions = valid.filter(\.commission).count
        prematureResponses = valid.reduce(0) { $0 + $1.prematureResponseCount }
        lapses = lapseThresholdMs.map { threshold in omissions + hitRTs.filter { $0 >= threshold }.count }
        reactionTime = MetricCalculator.reactionTimeSummary(hitRTs, slowTailFraction: nil)
    }
}
