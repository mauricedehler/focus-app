import Foundation

public enum DataQualityStatus: String, Codable, Sendable, CaseIterable {
    /// No known issue beyond the general, documented limits of phone timing.
    case usable
    /// Usable with care: interruptions, simulator, synthetic input or timing irregularities.
    case timingCaution
    /// Not interpretable (incomplete, too few valid trials/RTs). Kept and stored, never discarded.
    case invalid
}

public enum DataQualityReason: String, Codable, Sendable, CaseIterable {
    case sessionNotCompleted
    case tooFewValidTrials
    case tooFewReactionTimes
    case interruptions
    case invalidTrialsPresent
    case simulatorTiming
    case syntheticResponses
    case frequentLateCallbacks
    case unadjustedLateCallbacks
    case onsetErrorsBeyondOneFrame
}

/// Thresholds for the quality assessment. **Provisional engineering choices**, not validated cut-offs;
/// stored with every assessment so they can be revisited and the assessment recomputed.
public struct DataQualityPolicy: Codable, Sendable, Hashable {
    /// Below this share of valid scored trials → invalid.
    public var minValidShareForUsable: Double
    /// Fewer valid RTs → invalid (RT distribution not interpretable).
    public var minReactionTimes: Int
    /// Share of presentations with callbackAfterTarget above which → caution.
    public var maxLateCallbackShare: Double
    /// Share of presented trials with estimated onset error > 1 frame above which → caution.
    public var maxOnsetBeyondOneFrameShare: Double

    public init(minValidShareForUsable: Double, minReactionTimes: Int,
                maxLateCallbackShare: Double, maxOnsetBeyondOneFrameShare: Double) {
        self.minValidShareForUsable = minValidShareForUsable
        self.minReactionTimes = minReactionTimes
        self.maxLateCallbackShare = maxLateCallbackShare
        self.maxOnsetBeyondOneFrameShare = maxOnsetBeyondOneFrameShare
    }

    public static let provisional = DataQualityPolicy(
        minValidShareForUsable: 0.5, minReactionTimes: 10,
        maxLateCallbackShare: 0.1, maxOnsetBeyondOneFrameShare: 0.05
    )
}

public struct DataQualityAssessment: Codable, Sendable, Hashable {
    public var status: DataQualityStatus
    /// All reasons found (empty = usable). Order is stable (enum order).
    public var reasons: [DataQualityReason]
    public var policy: DataQualityPolicy
    public var scoredTrials: Int
    public var validScoredTrials: Int
    public var reactionTimes: Int
    public var interruptions: Int
    public var presentedTrials: Int
    public var lateCallbackPresentations: Int
    public var unadjustedLateCallbackPresentations: Int
    public var onsetsBeyondOneFrame: Int

    public static func assess(_ session: SessionRecord, policy: DataQualityPolicy) -> DataQualityAssessment {
        let scored = session.trials.filter { !$0.isPractice }
        let valid = scored.filter(\.isValid)
        let rts = valid.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs).count
        let presented = scored.compactMap(\.onsetPresentation)
        let late = presented.filter(\.callbackAfterTarget).count
        let unadjusted = presented.filter { $0.estimateMethod == .lateCallbackUnadjusted }.count
        let beyondFrame = scored.filter { t in
            guard let error = t.estimatedOnsetErrorMs, let frame = t.onsetPresentation?.frameDurationMs else { return false }
            return abs(error) > frame + frameComparisonToleranceMs
        }.count
        let validShare = scored.isEmpty ? 0 : Double(valid.count) / Double(scored.count)

        var invalidReasons: Set<DataQualityReason> = []
        var cautionReasons: Set<DataQualityReason> = []
        if session.phase != .completed { invalidReasons.insert(.sessionNotCompleted) }
        if validShare < policy.minValidShareForUsable { invalidReasons.insert(.tooFewValidTrials) }
        if rts < policy.minReactionTimes { invalidReasons.insert(.tooFewReactionTimes) }
        if session.lifecycle.interruptionCount > 0 { cautionReasons.insert(.interruptions) }
        if valid.count < scored.count { cautionReasons.insert(.invalidTrialsPresent) }
        if session.device.isSimulator { cautionReasons.insert(.simulatorTiming) }
        if session.device.inputMethod == .synthetic { cautionReasons.insert(.syntheticResponses) }
        if !presented.isEmpty, Double(late) / Double(presented.count) > policy.maxLateCallbackShare { cautionReasons.insert(.frequentLateCallbacks) }
        if unadjusted > 0 { cautionReasons.insert(.unadjustedLateCallbacks) }
        if !presented.isEmpty, Double(beyondFrame) / Double(presented.count) > policy.maxOnsetBeyondOneFrameShare {
            cautionReasons.insert(.onsetErrorsBeyondOneFrame)
        }

        let all = invalidReasons.union(cautionReasons)
        let status: DataQualityStatus = !invalidReasons.isEmpty ? .invalid : (cautionReasons.isEmpty ? .usable : .timingCaution)
        return DataQualityAssessment(
            status: status,
            reasons: DataQualityReason.allCases.filter(all.contains),
            policy: policy,
            scoredTrials: scored.count, validScoredTrials: valid.count, reactionTimes: rts,
            interruptions: session.lifecycle.interruptionCount, presentedTrials: presented.count,
            lateCallbackPresentations: late, unadjustedLateCallbackPresentations: unadjusted,
            onsetsBeyondOneFrame: beyondFrame
        )
    }
}

/// Versioned, stored snapshot of everything derived from a session's raw trials.
public struct SessionAnalysis: Codable, Sendable, Hashable {
    public var metricDefinitionsVersion: Int
    public var computedAt: Date
    public var metrics: TrialMetrics
    public var timeOnTask: TimeOnTaskAnalysis
    public var quality: DataQualityAssessment
    /// True until real-device timing validation (docs/TIMING.md) is complete. RTs are then
    /// "measured touch time minus estimated onset" with unvalidated device/display latency.
    public var reactionTimesProvisional: Bool
    /// F-CPT: per-condition metrics, distractor cost, probes. nil for other sessions. Optional; added after v3.
    public var assessment: FCPTAnalysis?
    /// F-CPT: seven sustained-attention subdimensions (no score). nil for other sessions and for analyses stored
    /// before it existed (`SessionRecord.sustainedAttentionAnalysis` derives it then). Optional.
    public var sustainedAttention: SustainedAttentionAnalysis?

    public static func analyze(
        _ session: SessionRecord, configuration: MetricConfiguration, policy: DataQualityPolicy = .provisional, at date: Date
    ) -> SessionAnalysis {
        let metrics = MetricCalculator.compute(trials: session.trials, configuration: configuration,
                                               displayRefreshRateHz: session.device.displayRefreshRateHz,
                                               observedRefreshRateHz: session.device.observedRefreshRateHz)
        var analysis = SessionAnalysis(
            metricDefinitionsVersion: FocusCore.metricDefinitionsVersion,
            computedAt: date,
            metrics: metrics,
            timeOnTask: TimeOnTaskAnalysis.compute(trials: session.trials, lapseThresholdMs: metrics.lapses?.thresholdMs),
            quality: DataQualityAssessment.assess(session, policy: policy),
            reactionTimesProvisional: true
        )
        if session.assessment != nil {
            analysis.assessment = FCPTAnalyzer.analyze(
                trials: session.trials, probes: session.assessment?.thoughtProbes ?? [], configuration: configuration,
                displayRefreshRateHz: session.device.displayRefreshRateHz,
                observedRefreshRateHz: session.device.observedRefreshRateHz)
            if let assessment = analysis.assessment {
                analysis.sustainedAttention = SustainedAttentionAnalyzer.analyze(
                    session: session, assessment: assessment, quality: analysis.quality)
            }
        }
        return analysis
    }
}
