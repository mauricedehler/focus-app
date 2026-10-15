import Foundation

// Sustained-attention subdimensions V1: a transparent, rule-based mapping of existing F-CPT v1 data onto seven
// separate subdimensions. No score, no 0–100 value, no norms, no ranking, no profile classification, no training
// recommendation. Every metric is recomputable from the raw trials and probes. All thresholds are provisional
// product choices, not validated cut-offs.
//
// Separation rule: a metric is PRIMARY in at most one subdimension. RT-based subdimensions (stability, endurance,
// lapse control, response control) use the clean condition only, so the distractor's influence enters only
// distraction resistance. Probe answers belong to internal focus; behavior after a probe belongs to focus recovery.

public enum SustainedAttentionSubdimension: String, Codable, Sendable, CaseIterable {
    case attentionStability
    case attentionEndurance
    case lapseControl
    case internalFocusControl
    case distractionResistance
    case responseControl
    case focusRecovery
}

/// How directly F-CPT v1 maps the subdimension. Internal classification.
public enum EvidenceStatus: String, Codable, Sendable, CaseIterable {
    /// Measured directly by the assessment.
    case direct
    /// Relevant data exist but cover the subdimension only in part.
    case partial
    /// Only indirect, not yet validated derivation.
    case exploratory
    /// F-CPT v1 does not provide the data.
    case notYetMeasured
}

public enum DataSufficiency: String, Codable, Sendable, CaseIterable {
    case sufficient
    case limited
    case insufficient
}

/// Why data sufficiency is below `sufficient`. Rule-based, see `SustainedAttentionThresholds`.
public enum SufficiencyReason: String, Codable, Sendable, CaseIterable {
    case sessionNotCompleted
    case dataInvalid
    case interrupted
    case simulatorOrSynthetic
    case timingCaution
    case fewValidReactionTimes
    case fewGoTrials
    case fewNoGoTrials
    case shortObservationPeriod
    case fewThoughtProbes
    case singleCondition
    case fewRecoveryEvents
}

/// Design-level limitations of F-CPT v1 for a subdimension (independent of the session's data).
public enum SubdimensionLimitation: String, Codable, Sendable, CaseIterable {
    /// Only the clean part is used (the distractor part enters only distraction resistance).
    case cleanPartOnly
    /// RT = measured touch time minus estimated onset; device latency not validated.
    case reactionTimesProvisional
    /// About 2½ minutes clean task; longer courses are not observed.
    case shortObservationPeriod
    /// d′ per third rests on few no-go trials.
    case fewNoGoPerSegment
    /// Lapse threshold max(500 ms, median + 2.5 × MAD) is provisional and relative to the session's own RTs.
    case provisionalLapseThreshold
    /// Self-report, unverified.
    case selfReport
    /// A probe interrupts the task itself.
    case probesInterruptTask
    /// Clean always precedes distractor: order, practice and time-on-task are mixed into the difference.
    case sequentialConditions
    /// The ring appears 150 ms before the digit and may also act as a warning cue.
    case ringMayActAsWarningCue
    /// Raw indicators only; no recovery measure is derived.
    case rawIndicatorsOnly
}

/// Every metric a subdimension can report. Units follow the suffix (Ms = milliseconds, Rate/Share = 0...1,
/// Count = whole number, Seconds). Values come from existing analyses or raw trials, never estimated.
public enum SubdimensionMetricKey: String, Codable, Sendable, CaseIterable {
    // Clean-condition RT distribution
    case cleanRTCoefficientOfVariation
    case cleanRTStandardDeviationMs
    case cleanRTInterquartileRangeMs
    case cleanRTMedianAbsoluteDeviationMs
    case cleanRTP90Ms
    case cleanRTP95Ms
    case cleanRTMedianMs
    case cleanValidReactionTimesCount
    case cleanSegmentCVEarly, cleanSegmentCVMiddle, cleanSegmentCVLate
    // Time on task (clean thirds)
    case cleanSegmentMedianRTEarlyMs, cleanSegmentMedianRTMiddleMs, cleanSegmentMedianRTLateMs
    case medianRTChangeLateVsEarlyMs
    case rtSlopeMsPerMinute
    case cvChangeLateVsEarly
    case omissionChangeLateVsEarlyCount
    case dPrimeChangeLateVsEarly
    case cleanSegmentLapsesEarlyCount, cleanSegmentLapsesMiddleCount, cleanSegmentLapsesLateCount
    case cleanTaskSpanSeconds
    case cleanValidTrialsCount
    // Lapses (clean)
    case cleanLapseCount
    case cleanLapseRate
    case cleanSlowHitCount
    case cleanLapseThresholdMs
    case consecutiveLapsePairsCount
    case longestLapseRunCount
    case cleanOmissionCount
    // Thought probes
    case probesAnsweredCount
    case probesNotFullyOnTaskCount
    case probesInternalOffTaskCount
    case probesMindWanderingCount
    case probesMindBlankCount
    case probesTaskRelatedThoughtsCount
    case probesExternalDistractionCount
    case preProbeMedianRTMs
    case selfReportMindWandering
    case selfReportEffort
    // Distractor − clean
    case costAccuracy
    case costMedianRTMs
    case costCoefficientOfVariation
    case costDPrime
    case costFalseAlarmRate
    case costOmissionRate
    case ringTrialMedianRTMs
    case noRingTrialMedianRTMs
    case ringTrialCommissionsCount
    case selfReportDistractorInterference
    // Response control (clean)
    case cleanFalseAlarmRate
    case cleanCommissionCount
    case cleanCriterion
    case cleanPrematureResponsesCount
    case cleanDPrime
    case cleanHitRate
    // Recovery after probes
    case recoveryEventsCount
    case afterProbeFirstHitRTMedianMs
    case afterProbeFollowingRTMedianMs
    case afterProbeDeltaVsLocalBaselineMedianMs
    case afterProbeTrialsUntilFirstHitMedian
}

public struct SubdimensionMetric: Codable, Sendable, Hashable {
    public var key: SubdimensionMetricKey
    /// nil = not computable from this session's data (never replaced by zero).
    public var value: Double?
    /// Denominator for counts ("4 of 102"); nil otherwise.
    public var outOf: Int?

    public init(_ key: SubdimensionMetricKey, _ value: Double?, outOf: Int? = nil) {
        self.key = key
        self.value = value
        self.outOf = outOf
    }
}

/// Which descriptive statement the UI may make. No evaluative keys exist.
public enum SubdimensionInterpretation: String, Codable, Sendable {
    /// Describe the values of this session.
    case describeValues
    /// Data too thin: show raw values only, no statement.
    case rawValuesOnly
    /// Nothing to show (e.g. no data of this kind in the session).
    case notAvailable
}

public struct SubdimensionAnalysis: Codable, Sendable, Hashable {
    public var subdimension: SustainedAttentionSubdimension
    public var evidenceStatus: EvidenceStatus
    public var dataSufficiency: DataSufficiency
    public var sufficiencyReasons: [SufficiencyReason]
    public var primaryMetrics: [SubdimensionMetric]
    public var secondaryMetrics: [SubdimensionMetric]
    public var contextMetrics: [SubdimensionMetric]
    public var interpretation: SubdimensionInterpretation
    public var limitations: [SubdimensionLimitation]

    public func metric(_ key: SubdimensionMetricKey) -> SubdimensionMetric? {
        (primaryMetrics + secondaryMetrics + contextMetrics).first { $0.key == key }
    }

    public func value(_ key: SubdimensionMetricKey) -> Double? { metric(key)?.value }
}

/// Raw behavior around one thought probe. No recovery measure is derived from it.
public struct ProbeWindowIndicators: Codable, Sendable, Hashable {
    public var probeIndex: Int
    public var answer: ThoughtProbeAnswer
    public var beforeTrialIndex: Int
    /// Valid hit RTs in the last `SustainedAttentionThresholds.probeWindowTrials` scored trials before the probe.
    public var preWindowHitRTsMs: [Double]
    public var preWindowOmissions: Int
    public var preWindowCommissions: Int
    /// Median of `preWindowHitRTsMs` (local baseline); nil without hits.
    public var localBaselineMedianMs: Double?
    /// Scored trials (any outcome) between the probe and the first valid hit.
    public var trialsUntilFirstHit: Int?
    public var firstValidHitRTMs: Double?
    /// Up to three valid hit RTs following the first one.
    public var followingValidHitRTsMs: [Double]
    /// firstValidHitRTMs − localBaselineMedianMs.
    public var firstHitDeltaVsLocalBaselineMs: Double?
}

public struct SustainedAttentionAnalysis: Codable, Sendable, Hashable {
    public static let modelVersion = 1

    public var modelVersion: Int
    /// `AssessmentRecord.protocolId` / `protocolVersion` the analysis was derived from (e.g. "f-cpt" v1).
    public var sourceProtocolId: String
    public var sourceAssessmentVersion: Int
    /// Always all seven subdimensions, in `SustainedAttentionSubdimension.allCases` order.
    public var subdimensions: [SubdimensionAnalysis]
    public var probeWindows: [ProbeWindowIndicators]

    public func subdimension(_ s: SustainedAttentionSubdimension) -> SubdimensionAnalysis? {
        subdimensions.first { $0.subdimension == s }
    }
}

/// Provisional, rule-based data-sufficiency thresholds (V1). Not validated; tied to `modelVersion`.
public enum SustainedAttentionThresholds {
    /// Stability: valid clean hit RTs.
    public static let stabilitySufficientRTs = 60
    public static let stabilityLimitedRTs = 20
    /// Endurance: valid hit RTs in every clean third, and minimum clean span.
    public static let enduranceSufficientRTsPerSegment = 20
    public static let enduranceLimitedRTsPerSegment = 10
    public static let enduranceSufficientSpanSeconds = 300.0
    /// Lapse control: valid clean go trials (opportunities for a lapse).
    public static let lapseSufficientGoTrials = 80
    public static let lapseLimitedGoTrials = 30
    /// Response control: valid clean no-go trials.
    public static let responseSufficientNoGoTrials = 40
    public static let responseLimitedNoGoTrials = 10
    /// Internal focus: answered thought probes.
    public static let probesSufficient = 10
    public static let probesLimited = 1
    /// Distraction resistance: per condition.
    public static let distractionSufficientRTsPerCondition = 20
    public static let distractionLimitedRTsPerCondition = 10
    public static let distractionSufficientNoGoPerCondition = 20
    /// Focus recovery: probes followed by a valid hit.
    public static let recoverySufficientEvents = 12
    public static let recoveryLimitedEvents = 6
    /// Scored trials before a probe used as its local window.
    public static let probeWindowTrials = 5
    /// Valid hits after the first one recorded per probe.
    public static let followingHitsAfterProbe = 3
}

extension SustainedAttentionSubdimension {
    /// Fixed for F-CPT v1. Changes only with a new assessment design (e.g. counterbalanced order).
    public var evidenceStatusV1: EvidenceStatus {
        switch self {
        case .attentionStability, .lapseControl, .responseControl: .direct
        case .attentionEndurance, .internalFocusControl: .partial
        case .distractionResistance, .focusRecovery: .exploratory
        }
    }

    public var designLimitationsV1: [SubdimensionLimitation] {
        switch self {
        case .attentionStability: [.cleanPartOnly, .reactionTimesProvisional]
        case .attentionEndurance: [.cleanPartOnly, .shortObservationPeriod, .fewNoGoPerSegment]
        case .lapseControl: [.cleanPartOnly, .provisionalLapseThreshold]
        case .internalFocusControl: [.selfReport, .probesInterruptTask]
        case .distractionResistance: [.sequentialConditions, .ringMayActAsWarningCue]
        case .responseControl: [.cleanPartOnly]
        case .focusRecovery: [.probesInterruptTask, .rawIndicatorsOnly]
        }
    }

    /// Internal method note: why these metrics, what they do NOT show, known confounds.
    public var methodNote: String {
        switch self {
        case .attentionStability:
            "Dispersion of valid clean-condition hit RTs (CV, SD, IQR, MAD, p90/p95). Describes moment-to-moment RT variability within one session. Does not separate attentional from motor or device variability; RTs are touch time minus estimated onset. Commissions, probes and distractor cost are deliberately not used."
        case .attentionEndurance:
            "Change across equal thirds of the clean condition (median RT, CV, omissions, d′ where each third has enough no-go trials, OLS slope). Only ~2.5 min are observed, so this is not a vigilance-decrement or fatigue measure; practice, motivation and probe interruptions also change performance over time."
        case .lapseControl:
            "Lapses = omissions + hits ≥ max(500 ms, median + 2.5 × MAD) in the clean condition; plus clustering of consecutive lapses. Threshold is provisional and relative to the session's own RTs, so counts are not comparable across sessions with very different RT distributions. Not a clinical marker. p90/p95 stay with stability."
        case .internalFocusControl:
            "Thought-probe answers (self-report); internal off-task = mind wandering, mind blank, task-related thoughts. External distraction is reported separately. Pre-probe RTs are secondary. Three probes give a very coarse sample; answers are unverified and the probe itself interrupts the task."
        case .distractionResistance:
            "Distractor − clean differences (accuracy, median RT, CV, d′, false-alarm and omission rate) plus ring vs. no-ring trials within the distractor part. Clean and distractor conditions are sequential in v1. Condition differences therefore also contain order, practice and time-on-task effects. The ring precedes the digit by 150 ms and may also act as a temporal warning cue."
        case .responseControl:
            "False-alarm rate, commissions and criterion c on no-go trials of the clean condition (log-linear corrected). Negative c = tends to respond, positive c = tends to withhold; no direction is better per se. Only ~18 no-go trials in v1, so rates are coarse. Distractor-part commissions belong to distraction resistance."
        case .focusRecovery:
            "Raw indicators after each thought probe: first valid hit RT, the next three valid hit RTs, and the first RT minus the median of the hits in the five trials before the probe. Only probes are used as interruption events; rings are within-trial cues, not interruptions. Three events per session do not support a recovery measure; no score is derived."
        }
    }
}

public enum SustainedAttentionAnalyzer {
    /// Derives all seven subdimensions. Requires the session's F-CPT analysis and data-quality assessment.
    public static func analyze(session: SessionRecord, assessment: FCPTAnalysis,
                               quality: DataQualityAssessment) -> SustainedAttentionAnalysis {
        let scored = session.trials.filter { !$0.isPractice }.sorted { $0.trialIndex < $1.trialIndex }
        let clean = scored.filter { $0.condition == .clean }
        let probes = session.assessment?.thoughtProbes ?? []
        let report = session.assessment?.selfReport
        let windows = probes.map { probeWindow($0, scored: scored) }
        let gate = globalGate(session: session, quality: quality)

        func build(_ s: SustainedAttentionSubdimension, sufficiency: (DataSufficiency, [SufficiencyReason]),
                   primary: [SubdimensionMetric], secondary: [SubdimensionMetric], context: [SubdimensionMetric]) -> SubdimensionAnalysis {
            var (level, reasons) = sufficiency
            if let cap = gate.cap {
                level = min(level, cap)
                reasons = gate.reasons + reasons
            }
            let hasValues = primary.contains { $0.value != nil }
            return SubdimensionAnalysis(
                subdimension: s, evidenceStatus: s.evidenceStatusV1, dataSufficiency: level,
                sufficiencyReasons: reasons, primaryMetrics: primary, secondaryMetrics: secondary, contextMetrics: context,
                interpretation: !hasValues ? .notAvailable : (level == .insufficient ? .rawValuesOnly : .describeValues),
                limitations: s.designLimitationsV1)
        }

        let c = assessment.clean
        let rt = c.reactionTime
        let segments = assessment.cleanTimeOnTask.segments
        let rtCount = rt?.count ?? 0
        let cleanGo = c.counts.targets
        let cleanNoGo = c.counts.nonTargets

        // 1. Stability
        let stability = build(
            .attentionStability,
            sufficiency: level(rtCount, sufficient: SustainedAttentionThresholds.stabilitySufficientRTs,
                               limited: SustainedAttentionThresholds.stabilityLimitedRTs, reason: .fewValidReactionTimes),
            primary: [
                .init(.cleanRTCoefficientOfVariation, rt?.coefficientOfVariation),
                .init(.cleanRTStandardDeviationMs, rt?.sdMs),
                .init(.cleanRTInterquartileRangeMs, rt?.iqrMs),
                .init(.cleanRTMedianAbsoluteDeviationMs, rt?.madMs),
                .init(.cleanRTP90Ms, rt?.p90Ms),
                .init(.cleanRTP95Ms, rt?.p95Ms),
            ],
            secondary: [
                .init(.cleanSegmentCVEarly, segments[safe: 0]?.reactionTime?.coefficientOfVariation),
                .init(.cleanSegmentCVMiddle, segments[safe: 1]?.reactionTime?.coefficientOfVariation),
                .init(.cleanSegmentCVLate, segments[safe: 2]?.reactionTime?.coefficientOfVariation),
                .init(.cleanValidReactionTimesCount, Double(rtCount)),
            ],
            context: [
                .init(.cleanRTMedianMs, rt?.medianMs),
                .init(.cleanLapseRate, c.lapses?.rate),
            ])

        // 2. Endurance
        let segmentRTs = segments.map { $0.reactionTime?.count ?? 0 }
        let minSegmentRTs = segments.count == 3 ? (segmentRTs.min() ?? 0) : 0
        var endurance = level(minSegmentRTs, sufficient: SustainedAttentionThresholds.enduranceSufficientRTsPerSegment,
                              limited: SustainedAttentionThresholds.enduranceLimitedRTsPerSegment, reason: .fewValidReactionTimes)
        let span = cleanSpanSeconds(clean, probes: probes)
        if endurance.0 == .sufficient, (span ?? 0) < SustainedAttentionThresholds.enduranceSufficientSpanSeconds {
            endurance = (.limited, endurance.1 + [.shortObservationPeriod])
        }
        let early = segments[safe: 0], late = segments[safe: 2]
        let dEarly = assessment.cleanSegmentDPrime[safe: 0] ?? nil
        let dLate = assessment.cleanSegmentDPrime[safe: 2] ?? nil
        let attentionEndurance = build(
            .attentionEndurance, sufficiency: endurance,
            primary: [
                .init(.cleanSegmentMedianRTEarlyMs, early?.reactionTime?.medianMs),
                .init(.cleanSegmentMedianRTMiddleMs, segments[safe: 1]?.reactionTime?.medianMs),
                .init(.cleanSegmentMedianRTLateMs, late?.reactionTime?.medianMs),
                .init(.medianRTChangeLateVsEarlyMs, assessment.cleanTimeOnTask.medianRTChangeLateVsEarlyMs),
                .init(.rtSlopeMsPerMinute, assessment.cleanTimeOnTask.rtSlopeMsPerMinute),
                .init(.cvChangeLateVsEarly, difference(early?.reactionTime?.coefficientOfVariation, late?.reactionTime?.coefficientOfVariation)),
                .init(.omissionChangeLateVsEarlyCount, early.flatMap { e in late.map { Double($0.omissions - e.omissions) } }),
                .init(.dPrimeChangeLateVsEarly, difference(dEarly, dLate)),
            ],
            secondary: [
                .init(.cleanSegmentLapsesEarlyCount, segments[safe: 0]?.lapses.map(Double.init)),
                .init(.cleanSegmentLapsesMiddleCount, segments[safe: 1]?.lapses.map(Double.init)),
                .init(.cleanSegmentLapsesLateCount, segments[safe: 2]?.lapses.map(Double.init)),
            ],
            context: [
                .init(.cleanTaskSpanSeconds, span),
                .init(.cleanValidTrialsCount, Double(c.counts.valid)),
            ])

        // 3. Lapse control
        let threshold = c.lapses?.thresholdMs
        let run = threshold.map { lapseRuns(clean, thresholdMs: $0) }
        let slowHits = threshold.map { t in Double(clean.filter { $0.isValid && $0.outcome == .hit && ($0.reactionTimeMs ?? 0) >= t }.count) }
        let lapseControl = build(
            .lapseControl,
            sufficiency: level(c.lapses == nil ? 0 : cleanGo, sufficient: SustainedAttentionThresholds.lapseSufficientGoTrials,
                               limited: SustainedAttentionThresholds.lapseLimitedGoTrials, reason: .fewGoTrials),
            primary: [
                .init(.cleanLapseCount, c.lapses.map { Double($0.count) }, outOf: cleanGo),
                .init(.cleanLapseRate, c.lapses?.rate),
                .init(.cleanSlowHitCount, slowHits, outOf: c.counts.hits),
            ],
            secondary: [
                .init(.consecutiveLapsePairsCount, run.map { Double($0.pairs) }),
                .init(.longestLapseRunCount, run.map { Double($0.longest) }),
            ],
            context: [
                .init(.cleanOmissionCount, Double(c.counts.omissions), outOf: cleanGo),
                .init(.cleanLapseThresholdMs, threshold),
                .init(.cleanSegmentLapsesEarlyCount, segments[safe: 0]?.lapses.map(Double.init)),
                .init(.cleanSegmentLapsesMiddleCount, segments[safe: 1]?.lapses.map(Double.init)),
                .init(.cleanSegmentLapsesLateCount, segments[safe: 2]?.lapses.map(Double.init)),
            ])

        // 4. Internal focus
        let answered = probes.count
        func count(_ a: ThoughtProbeAnswer) -> Double { Double(probes.filter { $0.answer == a }.count) }
        let internalOff = probes.filter { [.mindWandering, .mindBlank, .taskRelatedThoughts].contains($0.answer) }.count
        let internalFocus = build(
            .internalFocusControl,
            sufficiency: level(answered, sufficient: SustainedAttentionThresholds.probesSufficient,
                               limited: SustainedAttentionThresholds.probesLimited, reason: .fewThoughtProbes),
            primary: answered == 0 ? [.init(.probesAnsweredCount, nil)] : [
                .init(.probesAnsweredCount, Double(answered)),
                .init(.probesNotFullyOnTaskCount, Double(assessment.probes.notFullyOnTask), outOf: answered),
                .init(.probesInternalOffTaskCount, Double(internalOff), outOf: answered),
                .init(.probesMindWanderingCount, count(.mindWandering), outOf: answered),
                .init(.probesMindBlankCount, count(.mindBlank), outOf: answered),
                .init(.probesTaskRelatedThoughtsCount, count(.taskRelatedThoughts), outOf: answered),
            ],
            secondary: [
                .init(.preProbeMedianRTMs, Statistics.median(windows.flatMap(\.preWindowHitRTsMs))),
            ],
            context: [
                .init(.probesExternalDistractionCount, answered == 0 ? nil : count(.externalDistraction), outOf: answered),
                .init(.selfReportMindWandering, report?.mindWanderingFrequency.map(Double.init)),
                .init(.selfReportEffort, report?.effort.map(Double.init)),
            ])

        // 5. Distraction resistance
        let d = assessment.distractor
        let cost = assessment.distractorCost
        let distractorScored = scored.filter { $0.condition == .distractor && $0.isValid }
        let ring = distractorScored.filter { $0.distractor?.presentation != nil }
        let noRing = distractorScored.filter { $0.distractor == nil }
        func medianHitRT(_ t: [TrialRecord]) -> Double? { Statistics.median(t.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs)) }
        let distraction = build(
            .distractionResistance, sufficiency: distractionSufficiency(clean: c, distractor: d),
            primary: [
                .init(.costMedianRTMs, cost.medianRTMs),
                .init(.costFalseAlarmRate, cost.commissionRate),
                .init(.costAccuracy, cost.accuracy),
                .init(.costCoefficientOfVariation, cost.coefficientOfVariation),
                .init(.costDPrime, cost.dPrime),
                .init(.costOmissionRate, cost.omissionRate),
            ],
            secondary: [
                .init(.ringTrialMedianRTMs, medianHitRT(ring)),
                .init(.noRingTrialMedianRTMs, medianHitRT(noRing)),
                .init(.ringTrialCommissionsCount, ring.isEmpty ? nil : Double(ring.filter(\.commission).count),
                      outOf: ring.filter { $0.targetClass == .nonTarget }.count),
            ],
            context: [
                .init(.selfReportDistractorInterference, report?.distractorInterference.map(Double.init)),
            ])

        // 6. Response control
        let sdt = c.signalDetection
        let responseControl = build(
            .responseControl,
            sufficiency: level(cleanNoGo, sufficient: SustainedAttentionThresholds.responseSufficientNoGoTrials,
                               limited: SustainedAttentionThresholds.responseLimitedNoGoTrials, reason: .fewNoGoTrials),
            primary: [
                .init(.cleanCommissionCount, cleanNoGo == 0 ? nil : Double(c.counts.commissions), outOf: cleanNoGo),
                .init(.cleanFalseAlarmRate, c.falseAlarmRate),
                .init(.cleanCriterion, sdt?.criterion),
            ],
            secondary: [
                .init(.cleanPrematureResponsesCount, Double(c.counts.prematureResponses)),
            ],
            context: [
                .init(.cleanDPrime, sdt?.dPrime),
                .init(.cleanHitRate, c.hitRate),
            ])

        // 7. Focus recovery (raw indicators only)
        let events = windows.filter { $0.firstValidHitRTMs != nil }
        let recovery = build(
            .focusRecovery,
            sufficiency: level(events.count, sufficient: SustainedAttentionThresholds.recoverySufficientEvents,
                               limited: SustainedAttentionThresholds.recoveryLimitedEvents, reason: .fewRecoveryEvents),
            primary: [
                .init(.afterProbeFirstHitRTMedianMs, Statistics.median(events.compactMap(\.firstValidHitRTMs))),
                .init(.afterProbeFollowingRTMedianMs, Statistics.median(events.flatMap(\.followingValidHitRTsMs))),
                .init(.afterProbeDeltaVsLocalBaselineMedianMs, Statistics.median(events.compactMap(\.firstHitDeltaVsLocalBaselineMs))),
            ],
            secondary: [
                .init(.afterProbeTrialsUntilFirstHitMedian, Statistics.median(events.compactMap { $0.trialsUntilFirstHit.map(Double.init) })),
            ],
            context: [
                .init(.recoveryEventsCount, Double(events.count), outOf: answered),
            ])

        return SustainedAttentionAnalysis(
            modelVersion: SustainedAttentionAnalysis.modelVersion,
            sourceProtocolId: session.assessment?.protocolId ?? session.drill?.drillId ?? "",
            sourceAssessmentVersion: session.assessment?.protocolVersion ?? session.drill?.drillVersion ?? 0,
            subdimensions: [stability, attentionEndurance, lapseControl, internalFocus, distraction, responseControl, recovery],
            probeWindows: windows)
    }

    // MARK: Rules

    /// Session-wide caps: not completed / invalid → insufficient; interruptions, simulator, synthetic input or
    /// timing irregularities → at most limited.
    static func globalGate(session: SessionRecord, quality: DataQualityAssessment) -> (cap: DataSufficiency?, reasons: [SufficiencyReason]) {
        var insufficient: [SufficiencyReason] = []
        var limited: [SufficiencyReason] = []
        if session.phase != .completed { insufficient.append(.sessionNotCompleted) }
        if quality.status == .invalid { insufficient.append(.dataInvalid) }
        if session.lifecycle.interruptionCount > 0 { limited.append(.interrupted) }
        if session.device.isSimulator || session.device.inputMethod == .synthetic { limited.append(.simulatorOrSynthetic) }
        let timingReasons: Set<DataQualityReason> = [.frequentLateCallbacks, .unadjustedLateCallbacks, .onsetErrorsBeyondOneFrame]
        if quality.reasons.contains(where: timingReasons.contains) { limited.append(.timingCaution) }
        if !insufficient.isEmpty { return (.insufficient, insufficient + limited) }
        if !limited.isEmpty { return (.limited, limited) }
        return (nil, [])
    }

    static func level(_ n: Int, sufficient: Int, limited: Int, reason: SufficiencyReason) -> (DataSufficiency, [SufficiencyReason]) {
        if n >= sufficient { return (.sufficient, []) }
        return (n >= limited ? .limited : .insufficient, [reason])
    }

    static func distractionSufficiency(clean: TrialMetrics, distractor: TrialMetrics) -> (DataSufficiency, [SufficiencyReason]) {
        guard clean.counts.valid > 0, distractor.counts.valid > 0 else { return (.insufficient, [.singleCondition]) }
        let rts = min(clean.reactionTime?.count ?? 0, distractor.reactionTime?.count ?? 0)
        let noGo = min(clean.counts.nonTargets, distractor.counts.nonTargets)
        if rts < SustainedAttentionThresholds.distractionLimitedRTsPerCondition { return (.insufficient, [.fewValidReactionTimes]) }
        var reasons: [SufficiencyReason] = []
        if rts < SustainedAttentionThresholds.distractionSufficientRTsPerCondition { reasons.append(.fewValidReactionTimes) }
        if noGo < SustainedAttentionThresholds.distractionSufficientNoGoPerCondition { reasons.append(.fewNoGoTrials) }
        return (reasons.isEmpty ? .sufficient : .limited, reasons)
    }

    // MARK: Raw derivations

    static func probeWindow(_ probe: ThoughtProbeRecord, scored: [TrialRecord]) -> ProbeWindowIndicators {
        let before = scored.filter { $0.trialIndex < probe.beforeTrialIndex }.suffix(SustainedAttentionThresholds.probeWindowTrials)
        let pre = before.filter(\.isValid)
        let preRTs = pre.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs)
        let baseline = Statistics.median(preRTs)

        let after = scored.filter { $0.trialIndex >= probe.beforeTrialIndex }
        let firstHit = after.firstIndex { $0.isValid && $0.outcome == .hit && $0.reactionTimeMs != nil }
        let first = firstHit.flatMap { after[$0].reactionTimeMs }
        let following = firstHit.map { i in
            Array(after[(i + 1)...].filter { $0.isValid && $0.outcome == .hit }.compactMap(\.reactionTimeMs)
                .prefix(SustainedAttentionThresholds.followingHitsAfterProbe))
        } ?? []
        return ProbeWindowIndicators(
            probeIndex: probe.probeIndex, answer: probe.answer, beforeTrialIndex: probe.beforeTrialIndex,
            preWindowHitRTsMs: preRTs, preWindowOmissions: pre.filter(\.omission).count,
            preWindowCommissions: pre.filter(\.commission).count, localBaselineMedianMs: baseline,
            trialsUntilFirstHit: firstHit, firstValidHitRTMs: first, followingValidHitRTsMs: following,
            firstHitDeltaVsLocalBaselineMs: difference(baseline, first))
    }

    /// Lapses among valid go trials in order: count of adjacent lapse pairs and the longest run.
    static func lapseRuns(_ trials: [TrialRecord], thresholdMs: Double) -> (pairs: Int, longest: Int) {
        let go = trials.filter { $0.isValid && $0.targetClass == .target }.sorted { $0.trialIndex < $1.trialIndex }
        var pairs = 0, longest = 0, current = 0
        for t in go {
            let lapse = t.omission || (t.outcome == .hit && (t.reactionTimeMs ?? 0) >= thresholdMs)
            if lapse {
                current += 1
                if current >= 2 { pairs += 1 }
                longest = max(longest, current)
            } else {
                current = 0
            }
        }
        return (pairs, longest)
    }

    /// First clean trial start → last clean stimulus onset, minus time spent on probes inside that span (seconds).
    static func cleanSpanSeconds(_ clean: [TrialRecord], probes: [ThoughtProbeRecord]) -> Double? {
        guard let first = clean.first, let last = clean.last, last.trialIndex > first.trialIndex else { return nil }
        let start = first.trialStartMs, end = last.timeSinceSessionStartMs
        let paused = probes.filter { $0.shownAtMs >= start && $0.answeredAtMs <= end }
            .reduce(0) { $0 + ($1.answeredAtMs - $1.shownAtMs) }
        return (end - start - paused) / 1000
    }

    /// b − a; nil if either is missing.
    static func difference(_ a: Double?, _ b: Double?) -> Double? { a.flatMap { x in b.map { $0 - x } } }
}

extension DataSufficiency: Comparable {
    private var rank: Int {
        switch self {
        case .insufficient: 0
        case .limited: 1
        case .sufficient: 2
        }
    }

    public static func < (lhs: DataSufficiency, rhs: DataSufficiency) -> Bool { lhs.rank < rhs.rank }
}

// MARK: Personal baseline (intra-individual only)

/// Comparison of one F-CPT session with the same person's EARLIER comparable sessions. Comparable = same drill
/// version and configuration fingerprint, same device model, same refresh class, completed, not interrupted,
/// real input on a real device, data not invalid. No population, no norms.
public struct SustainedAttentionComparison: Sendable {
    public enum Mode: Equatable, Sendable {
        /// The session itself is not comparable (reasons from the history rules).
        case notComparable([HistoryExclusionReason])
        /// Only this session.
        case singleSession
        /// 2–4 comparable sessions: show the previous one only, cautiously.
        case change
        /// ≥ `DrillHistory.minimumSessionsForTrend` comparable sessions: a range over them may be shown.
        case trendAvailable
    }

    public let mode: Mode
    /// Earlier comparable sessions plus this one, oldest first (empty when not comparable).
    public let series: [SustainedAttentionAnalysis]

    public var previous: SustainedAttentionAnalysis? { series.count >= 2 ? series[series.count - 2] : nil }

    /// Metric compared over sessions per subdimension; nil = not compared (exploratory / too few events).
    public static func comparedMetric(_ s: SustainedAttentionSubdimension) -> SubdimensionMetricKey? {
        switch s {
        case .attentionStability: .cleanRTCoefficientOfVariation
        case .attentionEndurance: .medianRTChangeLateVsEarlyMs
        case .lapseControl: .cleanLapseRate
        case .responseControl: .cleanFalseAlarmRate
        case .internalFocusControl, .distractionResistance, .focusRecovery: nil
        }
    }

    public static func build(for current: SessionRecord, sessions: [SessionRecord]) -> SustainedAttentionComparison {
        let entry = HistoryEntry(session: current)
        guard entry.isComparable, let drillId = current.drill?.drillId else {
            return .init(mode: .notComparable(entry.exclusionReasons), series: [])
        }
        let earlier = sessions.filter { s in
            guard s.id != current.id, s.userId == current.userId, s.drill?.drillId == drillId,
                  s.createdAt < current.createdAt else { return false }
            let e = HistoryEntry(session: s)
            return e.isComparable && e.deviceModel == entry.deviceModel && e.refreshClass == entry.refreshClass
                && e.configurationFingerprint == entry.configurationFingerprint
        }
        .sorted { $0.createdAt < $1.createdAt }
        let series = (earlier + [current]).compactMap(\.sustainedAttentionAnalysis)
        let mode: Mode = series.count >= DrillHistory.minimumSessionsForTrend ? .trendAvailable
            : (series.count >= 2 ? .change : .singleSession)
        return .init(mode: mode, series: series)
    }
}

extension SessionRecord {
    /// Stored subdimension analysis, or derived from the stored F-CPT analysis for sessions saved before it existed.
    public var sustainedAttentionAnalysis: SustainedAttentionAnalysis? {
        guard let analysis else { return nil }
        if let stored = analysis.sustainedAttention { return stored }
        guard let assessment = analysis.assessment else { return nil }
        return SustainedAttentionAnalyzer.analyze(session: self, assessment: assessment, quality: analysis.quality)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
