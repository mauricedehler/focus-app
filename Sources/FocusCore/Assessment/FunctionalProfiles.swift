import Foundation

// Functional profile framework V1: seven sustained-attention profiles as static, rule-ready DEFINITIONS.
// Definition ≠ classification. Nothing here evaluates a session, matches a person to a profile, ranks profiles
// or produces a number. Profiles are functional working models (patterns of task behavior), not clinical categories.
//
// Planned later, as separate components (NOT implemented in V1):
//   ProfileEvidenceEvaluator — reads a SustainedAttentionAnalysis and reports which evidence lines are present.
//   ProfileRuleEngine        — combines signal FAMILIES (never single metrics) under the minimum data requirements.
//   ProfileClassification    — the stored result, only once rules are validated.

// MARK: Signal families

/// Groups of metrics that carry the same underlying information. Metrics of one family are ONE signal,
/// never several independent ones (e.g. CV, SD, IQR and MAD are all response variability).
public enum SignalFamily: String, Sendable, CaseIterable {
    /// A — overall response speed.
    case responseSpeed
    /// B — dispersion of response times.
    case responseVariability
    /// C — lapses and the slow tail of the RT distribution.
    case lapseSlowTail
    /// D — missed go trials and go/no-go discrimination (omissions, hit rate, d′).
    case vigilanceErrors
    /// E — responses to no-go trials and response bias (commissions, false-alarm rate, criterion, premature).
    case responseInhibition
    /// F — change across the course of the task.
    case timeOnTask
    /// G — self-reported internally directed attention and behavior before probes.
    case internalAttention
    /// H — behavior and reports around external, task-irrelevant stimuli.
    case externalDistraction
    /// I — behavior after an interruption (thought probe).
    case recovery
    /// J — self-reported state before/after the task. Context only, never evidence for a profile.
    case readinessContext

    /// Families that share trials or definitions with this one. Evidence lines from overlapping families
    /// of the same source are not independent. Symmetric (see `overlaps(_:)`).
    static let overlapPairs: [(SignalFamily, SignalFamily)] = [
        (.responseVariability, .lapseSlowTail),   // slow hits inflate SD / CV
        (.responseSpeed, .lapseSlowTail),         // slow hits shift speed measures
        (.lapseSlowTail, .vigilanceErrors),       // omissions are part of the lapse count
        (.responseInhibition, .vigilanceErrors),  // d′ and criterion use hits AND false alarms
        (.timeOnTask, .responseSpeed),            // time-on-task = the same trials split by time
        (.timeOnTask, .responseVariability),
        (.timeOnTask, .lapseSlowTail),
        (.timeOnTask, .vigilanceErrors),
        (.recovery, .internalAttention),          // the same probe events
        (.externalDistraction, .timeOnTask),      // v1: distractor part always follows the clean part
    ]

    public func overlaps(_ other: SignalFamily) -> Bool {
        Self.overlapPairs.contains { ($0.0 == self && $0.1 == other) || ($0.1 == self && $0.0 == other) }
    }

    /// Phase-9 metrics belonging to this family.
    public var metrics: [SubdimensionMetricKey] { SubdimensionMetricKey.allCases.filter { $0.signalFamily == self } }

    /// Readiness items are only ever context (J).
    public var readinessItems: [ReadinessItemID] { self == .readinessContext ? ReadinessItemID.allCases : [] }
}

/// Where a signal comes from. Two sources of one family (e.g. behavior and self-report) are separate lines.
public enum SignalSource: String, Sendable, CaseIterable {
    case behavior
    case selfReport
}

extension SubdimensionMetricKey {
    /// Family of a metric; nil for data-amount values (counts of trials/events/time), which are not signals.
    public var signalFamily: SignalFamily? {
        switch self {
        case .cleanRTMedianMs:
            .responseSpeed
        case .cleanRTCoefficientOfVariation, .cleanRTStandardDeviationMs, .cleanRTInterquartileRangeMs,
             .cleanRTMedianAbsoluteDeviationMs, .cleanSegmentCVEarly, .cleanSegmentCVMiddle, .cleanSegmentCVLate:
            .responseVariability
        case .cleanRTP90Ms, .cleanRTP95Ms, .cleanLapseCount, .cleanLapseRate, .cleanSlowHitCount, .cleanLapseThresholdMs,
             .consecutiveLapsePairsCount, .longestLapseRunCount:
            .lapseSlowTail
        case .cleanOmissionCount, .cleanHitRate, .cleanDPrime:
            .vigilanceErrors
        case .cleanFalseAlarmRate, .cleanCommissionCount, .cleanCriterion, .cleanPrematureResponsesCount:
            .responseInhibition
        case .cleanSegmentMedianRTEarlyMs, .cleanSegmentMedianRTMiddleMs, .cleanSegmentMedianRTLateMs,
             .medianRTChangeLateVsEarlyMs, .rtSlopeMsPerMinute, .cvChangeLateVsEarly, .omissionChangeLateVsEarlyCount,
             .dPrimeChangeLateVsEarly, .cleanSegmentLapsesEarlyCount, .cleanSegmentLapsesMiddleCount, .cleanSegmentLapsesLateCount:
            .timeOnTask
        case .probesNotFullyOnTaskCount, .probesInternalOffTaskCount, .probesMindWanderingCount, .probesMindBlankCount,
             .probesTaskRelatedThoughtsCount, .preProbeMedianRTMs, .selfReportMindWandering:
            .internalAttention
        case .costAccuracy, .costMedianRTMs, .costCoefficientOfVariation, .costDPrime, .costFalseAlarmRate, .costOmissionRate,
             .ringTrialMedianRTMs, .noRingTrialMedianRTMs, .ringTrialCommissionsCount, .probesExternalDistractionCount,
             .selfReportDistractorInterference:
            .externalDistraction
        case .afterProbeFirstHitRTMedianMs, .afterProbeFollowingRTMedianMs, .afterProbeDeltaVsLocalBaselineMedianMs,
             .afterProbeTrialsUntilFirstHitMedian:
            .recovery
        case .selfReportEffort:
            .readinessContext
        case .cleanValidReactionTimesCount, .cleanValidTrialsCount, .cleanTaskSpanSeconds, .probesAnsweredCount,
             .recoveryEventsCount:
            nil
        }
    }

    public var signalSource: SignalSource {
        switch self {
        case .probesNotFullyOnTaskCount, .probesInternalOffTaskCount, .probesMindWanderingCount, .probesMindBlankCount,
             .probesTaskRelatedThoughtsCount, .probesExternalDistractionCount, .probesAnsweredCount,
             .selfReportMindWandering, .selfReportEffort, .selfReportDistractorInterference:
            .selfReport
        default:
            .behavior
        }
    }
}

// MARK: Profile definitions

/// Stable technical ids (unchanged since V1; not persisted). Names shown to anyone come only from `displayName`.
public enum FunctionalProfileType: String, Sendable, CaseIterable {
    case lowArousal
    case underloadBoredom
    case overloadFastFatigue
    case mindWanderingDominant
    case externalDistractibility
    case inhibitionLimited
    case stateInstabilityFastLapse
}

/// V1: every profile is only defined. There is no "active" status.
public enum ProfileDefinitionStatus: String, Sendable {
    case conceptDefined
}

/// How well F-CPT v1 data could support this profile at all (not a statement about a person).
public enum ProfileMeasurability: String, Sendable, CaseIterable {
    case reasonablyMeasurable
    case partiallyMeasurable
    case weaklyMeasurable
    case notYetMeasurable
}

/// Whether current data would be enough to write and test a future rule.
public enum FutureRuleReadiness: String, Sendable {
    case sufficientForFutureRule
    case insufficientForFutureRule
}

public enum SignalRole: String, Sendable {
    case primary
    case secondary
    case contextual
    /// Data in this line pointing the other way would speak AGAINST the profile.
    case conflicting
}

/// How an evidence line relates to the profile's other lines (derived, see `FunctionalProfileDefinition.independence`).
public enum SignalIndependence: String, Sendable {
    case independentSignal
    case overlappingSignal
    case contextualSignal
}

public struct ProfileEvidenceLine: Sendable, Hashable {
    public let family: SignalFamily
    public let source: SignalSource
    public let role: SignalRole
    /// What in this line is relevant for the profile (or, for `.conflicting`, what would speak against it).
    public let indicator: String
}

public enum DataMinimumKind: String, Sendable, CaseIterable {
    case validReactionTimes
    case validGoTrials
    case validNoGoTrials
    case reactionTimesPerTimeSegment
    case observationSeconds
    case answeredThoughtProbes
    case bothConditions
    case distractorPresentGoTrials
    case recoveryEvents
    case readinessRecorded
    /// Task variants with different load (e.g. easy vs. demanding).
    case loadManipulation
    /// A direct boredom / monotony self-report item.
    case boredomSelfReport
    /// A simple-RT baseline separating motor speed from attention.
    case motorSpeedBaseline
    /// Clean/distractor order counterbalanced or interleaved.
    case counterbalancedConditions

    /// Whether F-CPT v1 records this at all.
    public var availableInFCPTv1: Bool {
        switch self {
        case .loadManipulation, .boredomSelfReport, .motorSpeedBaseline, .counterbalancedConditions: false
        default: true
        }
    }
}

/// One rule-based data requirement. Below `limitedAt` the profile is not derivable; between `limitedAt` and
/// `sufficientAt` data are limited. Provisional values, aligned with `SustainedAttentionThresholds` where shared.
public struct DataMinimum: Sendable, Hashable {
    public let kind: DataMinimumKind
    public let limitedAt: Int
    public let sufficientAt: Int
    /// Required for any future rule; optional ones only sharpen it.
    public let required: Bool
}

public struct ProfileDataRequirements: Sendable, Hashable {
    /// Families that must be present (with enough data) before the profile could be considered.
    public let requiredFamilies: [SignalFamily]
    public let minimums: [DataMinimum]
    public let limitedWhen: String
    public let notDerivableWhen: String
}

/// Static definition of one functional profile. Contains no field that could hold a match, likelihood, rank or value.
public struct FunctionalProfileDefinition: Sendable {
    public let profileType: FunctionalProfileType
    /// Neutral working name (English, developer-facing). Describes a pattern, never a cause or a person.
    public let displayName: String
    public let status: ProfileDefinitionStatus
    public let functionalDefinition: String
    public let relevantSubdimensions: [SustainedAttentionSubdimension]
    public let evidenceLines: [ProfileEvidenceLine]
    public let conflictingIndicators: [String]
    public let alternativeExplanations: [String]
    public let minimumDataRequirements: ProfileDataRequirements
    public let currentMeasurability: ProfileMeasurability
    /// How directly F-CPT v1 maps the profile's primary families.
    public let evidenceStrength: EvidenceStatus
    public let futureRuleReadiness: FutureRuleReadiness
    public let limitations: [String]
    public let futureDataNeeded: [String]
    public let scientificNote: String

    public var primarySignalFamilies: [SignalFamily] { families(.primary) }
    public var secondarySignalFamilies: [SignalFamily] { families(.secondary) }
    public var contextualSignalFamilies: [SignalFamily] { families(.contextual) }
    public var conflictingSignalFamilies: [SignalFamily] { families(.conflicting) }

    /// Primary + secondary lines (the lines a future rule would combine).
    public var supportingLines: [ProfileEvidenceLine] { evidenceLines.filter { $0.role == .primary || $0.role == .secondary } }

    /// Independent = no other supporting line of the same source comes from an overlapping family.
    /// nil for conflicting lines: they are counter-indicators, not evidence (neither independent nor contextual).
    public func independence(of line: ProfileEvidenceLine) -> SignalIndependence? {
        if line.role == .conflicting { return nil }
        if line.role == .contextual { return .contextualSignal }
        let overlapping = supportingLines.contains { other in
            other != line && other.source == line.source && (other.family == line.family || other.family.overlaps(line.family))
        }
        return overlapping ? .overlappingSignal : .independentSignal
    }

    private func families(_ role: SignalRole) -> [SignalFamily] {
        var seen: [SignalFamily] = []
        for line in evidenceLines where line.role == role && !seen.contains(line.family) { seen.append(line.family) }
        return seen
    }
}

// MARK: Catalog (V1)

public enum FunctionalProfileCatalog {
    public static let definitionsVersion = 1

    public static func definition(_ type: FunctionalProfileType) -> FunctionalProfileDefinition {
        all.first { $0.profileType == type }!
    }

    private static func line(_ family: SignalFamily, _ source: SignalSource, _ role: SignalRole, _ indicator: String) -> ProfileEvidenceLine {
        ProfileEvidenceLine(family: family, source: source, role: role, indicator: indicator)
    }

    private static func minimum(_ kind: DataMinimumKind, _ limited: Int, _ sufficient: Int, required: Bool = true) -> DataMinimum {
        DataMinimum(kind: kind, limitedAt: limited, sufficientAt: sufficient, required: required)
    }

    typealias T = SustainedAttentionThresholds

    public static let all: [FunctionalProfileDefinition] = [
        FunctionalProfileDefinition(
            profileType: .lowArousal, displayName: "Low Activation Pattern", status: .conceptDefined,
            functionalDefinition: "Generally low activation or response readiness: responses are slower and more often very slow or missing across the whole task, not only later in it.",
            relevantSubdimensions: [.attentionStability, .lapseControl, .attentionEndurance],
            evidenceLines: [
                line(.responseSpeed, .behavior, .primary, "Slower median RT across the whole clean part"),
                line(.lapseSlowTail, .behavior, .primary, "More lapses and a heavier slow tail from the start"),
                line(.vigilanceErrors, .behavior, .secondary, "More omissions"),
                line(.timeOnTask, .behavior, .secondary, "Slowing already present early, not only late"),
                line(.readinessContext, .selfReport, .contextual, "Readiness: fatigue, sleep quality, motivation, current focus; end-of-task effort"),
                line(.responseSpeed, .behavior, .conflicting, "Fast, stable responses"),
                line(.lapseSlowTail, .behavior, .conflicting, "Hardly any lapses"),
            ],
            conflictingIndicators: ["Fast and stable RTs", "Hardly any lapses or omissions", "Low self-reported fatigue together with good sleep (context only)"],
            alternativeExplanations: ["Deliberate careful response strategy", "Unfamiliarity with the task", "Tiredness from the day", "Low motivation", "Device, posture or context", "Individual motor speed"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.responseSpeed, .lapseSlowTail],
                minimums: [minimum(.validReactionTimes, T.stabilityLimitedRTs, T.stabilitySufficientRTs),
                           minimum(.validGoTrials, T.lapseLimitedGoTrials, T.lapseSufficientGoTrials),
                           minimum(.readinessRecorded, 1, 1, required: false),
                           minimum(.motorSpeedBaseline, 1, 1, required: false)],
                limitedWhen: "Fewer RTs or go trials than the sufficient values, or no readiness context.",
                notDerivableWhen: "Fewer valid RTs or go trials than the limited values; session incomplete or data invalid."),
            currentMeasurability: .weaklyMeasurable, evidenceStrength: .partial, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["Slow RT alone is not a low activation pattern", "No motor-speed baseline, so slow responding cannot be separated from movement speed", "Speed and lapse lines overlap and largely coincide with state instability", "Readiness is a single self-report, used as context only"],
            futureDataNeeded: ["Simple-RT baseline", "Readiness before and after the task", "Repeated sessions on the same device to see within-person variation"],
            scientificNote: "Arousal is not measured physiologically. The pattern would require slow AND lapse-prone performance from the start of the task, with time-on-task flat; readiness may only frame, never establish, it."),

        FunctionalProfileDefinition(
            profileType: .underloadBoredom, displayName: "Low-Stimulation Decline", status: .conceptDefined,
            functionalDefinition: "Performance declines when the task is monotonous and under-stimulating, with stable initial performance and increasing off-task thought later.",
            relevantSubdimensions: [.attentionEndurance, .internalFocusControl, .lapseControl],
            evidenceLines: [
                line(.timeOnTask, .behavior, .primary, "Later deterioration: more lapses, more variability, slower late RTs"),
                line(.internalAttention, .selfReport, .primary, "Mind-wandering reports increasing later in the session"),
                line(.lapseSlowTail, .behavior, .secondary, "Lapses concentrated late"),
                line(.vigilanceErrors, .behavior, .secondary, "Omissions late"),
                line(.responseVariability, .behavior, .contextual, "Relatively stable early performance"),
                line(.readinessContext, .selfReport, .contextual, "Effort, motivation"),
                line(.timeOnTask, .behavior, .conflicting, "Flat or improving performance over time"),
            ],
            conflictingIndicators: ["No change or improvement over time", "Off-task reports early rather than late", "High reported effort (points to high rather than low task demand)"],
            alternativeExplanations: ["Early performance decline (same decline, opposite assumed cause)", "Practice effects masking or mimicking change", "Random fluctuation in short segments", "Interruptions by probes"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.timeOnTask, .internalAttention],
                minimums: [minimum(.reactionTimesPerTimeSegment, T.enduranceLimitedRTsPerSegment, T.enduranceSufficientRTsPerSegment),
                           minimum(.observationSeconds, 300, 600),
                           minimum(.answeredThoughtProbes, 6, 12),
                           minimum(.loadManipulation, 1, 1),
                           minimum(.boredomSelfReport, 1, 1)],
                limitedWhen: "Short observation, few probes, or no boredom item.",
                notDerivableWhen: "Without a load manipulation or boredom report the decline cannot be attributed to low stimulation."),
            currentMeasurability: .notYetMeasurable, evidenceStrength: .notYetMeasured, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["Boredom is NOT measured directly in F-CPT v1", "Time-on-task decline is never interpreted as boredom on its own", "Only ~2½ minutes clean task", "3 probes cannot show a within-session increase"],
            futureDataNeeded: ["Easy vs. demanding task variants", "Short boredom / monotony item", "Longer task or more segments", "8–15 thought probes"],
            scientificNote: "Low-stimulation decline and early performance decline predict the same surface pattern (decline over time). They can only be separated by manipulating load and asking about boredom; until then the profile stays undefined in measurement."),

        FunctionalProfileDefinition(
            profileType: .overloadFastFatigue, displayName: "Early Performance Decline", status: .conceptDefined,
            functionalDefinition: "Initially relatively stable performance that deteriorates early and clearly in the task (functional pattern, not a fatigue statement).",
            relevantSubdimensions: [.attentionEndurance, .attentionStability, .lapseControl],
            evidenceLines: [
                line(.timeOnTask, .behavior, .primary, "Early → middle deterioration: CV, lapses, omissions up, d′ down"),
                line(.lapseSlowTail, .behavior, .secondary, "Lapses rising after the first segment"),
                line(.vigilanceErrors, .behavior, .secondary, "Omissions rising"),
                line(.readinessContext, .selfReport, .contextual, "Perceived effort, readiness fatigue"),
                line(.timeOnTask, .behavior, .conflicting, "Stable or improving segments"),
            ],
            conflictingIndicators: ["Stable or improving performance across segments", "Low reported effort", "Deterioration only in the last segment (fits low-stimulation decline better)"],
            alternativeExplanations: ["Random fluctuation between short segments", "Learning effects in the opposite direction", "Distraction or probe interruptions", "Incomplete initial understanding of the task"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.timeOnTask],
                minimums: [minimum(.reactionTimesPerTimeSegment, T.enduranceLimitedRTsPerSegment, T.enduranceSufficientRTsPerSegment),
                           minimum(.observationSeconds, 120, 600),
                           minimum(.loadManipulation, 1, 1, required: false)],
                limitedWhen: "Short observation or few RTs per segment; d′ per segment based on few no-go trials.",
                notDerivableWhen: "Fewer than the limited RTs in any segment, session incomplete or data invalid."),
            currentMeasurability: .weaklyMeasurable, evidenceStrength: .partial, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["All primary indicators come from one family (time-on-task) and overlap", "~2½ minutes and ~6 no-go trials per third", "No load manipulation", "Never a fatigue statement"],
            futureDataNeeded: ["Longer task or repeated blocks", "Demanding task variant", "Effort ratings per block", "Repeated sessions"],
            scientificNote: "Segment differences in a short task are noisy; early improvement through practice works against early decline. Supporting lines overlap with time-on-task, so they are not independent evidence."),

        FunctionalProfileDefinition(
            profileType: .mindWanderingDominant, displayName: "Internally Directed Attention Pattern", status: .conceptDefined,
            functionalDefinition: "Internally directed thought (own thoughts, mind blank, task-related thoughts) is a relevant share of attention losses.",
            relevantSubdimensions: [.internalFocusControl, .lapseControl, .focusRecovery],
            evidenceLines: [
                line(.internalAttention, .selfReport, .primary, "Probe answers: own thoughts / mind blank / task-related thoughts (kept separate); end-of-task mind-wandering rating"),
                line(.internalAttention, .behavior, .secondary, "Performance in the trials before off-task reports"),
                line(.lapseSlowTail, .behavior, .secondary, "Lapses clustering near off-task probes"),
                line(.recovery, .behavior, .secondary, "Behavior after probes"),
                line(.externalDistraction, .selfReport, .contextual, "External distraction reports (to separate internal from external)"),
                line(.readinessContext, .selfReport, .contextual, "End-of-task effort"),
                line(.internalAttention, .selfReport, .conflicting, "Mostly on-task reports"),
            ],
            conflictingIndicators: ["Mostly 'on task' answers", "Off-task reports mainly external", "No performance difference before off-task vs. on-task probes"],
            alternativeExplanations: ["Probe answers are unverified self-report", "Demand characteristics of the question", "Probe timing coincides with segment effects", "Mind blank may reflect low activation rather than internal thought"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.internalAttention],
                minimums: [minimum(.answeredThoughtProbes, 3, 10),
                           minimum(.validReactionTimes, T.stabilityLimitedRTs, T.stabilitySufficientRTs, required: false)],
                limitedWhen: "Fewer than 10 answered probes.",
                notDerivableWhen: "Fewer than 3 answered probes."),
            currentMeasurability: .weaklyMeasurable, evidenceStrength: .partial, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["Only 3 thought probes in F-CPT v1", "Behavior around probes rests on 3 events", "Recovery and internal attention use the same probe events (overlapping)"],
            futureDataNeeded: ["8–15 probes per session", "Self-caught lapse button", "Repeated sessions"],
            scientificNote: "Probe-caught reports are the standard behavioral window on mind wandering, but with 3 probes a share can move by 33 percentage points per answer. Mind blank and own thoughts are recorded separately because they may reflect different states."),

        FunctionalProfileDefinition(
            profileType: .externalDistractibility, displayName: "External Distraction Sensitivity", status: .conceptDefined,
            functionalDefinition: "Performance changes under external, task-irrelevant stimuli.",
            relevantSubdimensions: [.distractionResistance, .attentionStability],
            evidenceLines: [
                line(.externalDistraction, .behavior, .primary, "Distractor cost; ring vs. no-ring trials within the distractor part"),
                line(.externalDistraction, .selfReport, .secondary, "Probe answer 'external distraction'; ring interference rating"),
                line(.responseVariability, .behavior, .contextual, "Baseline clean variability"),
                line(.responseSpeed, .behavior, .contextual, "Baseline clean speed"),
                line(.externalDistraction, .behavior, .conflicting, "No difference with vs. without rings"),
            ],
            conflictingIndicators: ["No or reversed cost with rings", "Ring trials not slower than no-ring trials", "Rings rated as not disturbing"],
            alternativeExplanations: ["Order effect (distractor part always second)", "Practice", "Time-on-task", "Ring acting as a warning cue (can speed up responses)", "Different no-go share between parts by chance"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.externalDistraction],
                minimums: [minimum(.bothConditions, 2, 2),
                           minimum(.distractorPresentGoTrials, 10, 30),
                           minimum(.validNoGoTrials, T.responseLimitedNoGoTrials, T.distractionSufficientNoGoPerCondition),
                           minimum(.counterbalancedConditions, 1, 1)],
                limitedWhen: "Fixed order or few ring trials / no-go trials per part.",
                notDerivableWhen: "Only one condition, or fewer than 10 ring trials with a response."),
            currentMeasurability: .weaklyMeasurable, evidenceStrength: .exploratory, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["Confounded by the fixed order clean → distractor (order, practice, time-on-task)", "Ring precedes the digit by 150 ms and may act as a cue", "12 no-go trials in the distractor part"],
            futureDataNeeded: ["Counterbalanced or interleaved conditions", "Distractors not time-locked to the stimulus", "More no-go trials per condition"],
            scientificNote: "Within-part ring vs. no-ring comparison avoids the order confound but not the cueing effect. Not strongly classifiable until the design is counterbalanced."),

        FunctionalProfileDefinition(
            profileType: .inhibitionLimited, displayName: "Response Inhibition Pattern", status: .conceptDefined,
            functionalDefinition: "Difficulty withholding a prepotent response on no-go trials, beyond what the general response bias explains.",
            relevantSubdimensions: [.responseControl],
            evidenceLines: [
                line(.responseInhibition, .behavior, .primary, "False-alarm rate, commissions, criterion, premature responses"),
                line(.vigilanceErrors, .behavior, .secondary, "Hit rate and d′ (separates 'responds to everything' from discrimination)"),
                line(.responseSpeed, .behavior, .contextual, "Speed (speed–accuracy trade-off)"),
                line(.readinessContext, .selfReport, .contextual, "Motivation, effort"),
                line(.responseInhibition, .behavior, .conflicting, "Low false-alarm rate, neutral/positive criterion, few premature responses"),
            ],
            conflictingIndicators: ["Very low false-alarm rate", "Neutral or positive criterion", "Hardly any premature responses"],
            alternativeExplanations: ["Aggressive speed strategy", "Misunderstanding of the no-go rule", "Low motivation", "Accidental taps", "Too few no-go trials for a stable rate"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.responseInhibition, .vigilanceErrors],
                minimums: [minimum(.validNoGoTrials, T.responseLimitedNoGoTrials, T.responseSufficientNoGoTrials),
                           minimum(.validGoTrials, T.lapseLimitedGoTrials, T.lapseSufficientGoTrials)],
                limitedWhen: "Fewer than 40 valid no-go trials (v1 clean part: 18).",
                notDerivableWhen: "Fewer than 10 valid no-go trials."),
            currentMeasurability: .partiallyMeasurable, evidenceStrength: .direct, futureRuleReadiness: .insufficientForFutureRule,
            limitations: ["Few no-go trials (18 in the clean part)", "Commissions alone are not an inhibition pattern", "Criterion and d′ share hits and false alarms with vigilance errors (overlapping)"],
            futureDataNeeded: ["More no-go trials", "Speed–accuracy instruction variant", "Repeated sessions"],
            scientificNote: "Directly observed (responses to no-go digits), but rates from 18 trials move by ~5.6 percentage points per trial. Bias (c) and sensitivity (d′) must be read together; neither direction of c is better per se."),

        FunctionalProfileDefinition(
            profileType: .stateInstabilityFastLapse, displayName: "State Instability / Lapse Pattern", status: .conceptDefined,
            functionalDefinition: "Short-term fluctuations with distinct individual performance drops: high variability TOGETHER with lapses, not high variability alone.",
            relevantSubdimensions: [.attentionStability, .lapseControl],
            evidenceLines: [
                line(.responseVariability, .behavior, .primary, "RT CV / SD / IQR / MAD (one signal)"),
                line(.lapseSlowTail, .behavior, .primary, "Lapse rate, clustering, slow tail"),
                line(.vigilanceErrors, .behavior, .secondary, "Omissions"),
                line(.timeOnTask, .behavior, .secondary, "Instability in all segments rather than a trend"),
                line(.responseSpeed, .behavior, .contextual, "Median RT"),
                line(.readinessContext, .selfReport, .contextual, "Readiness"),
                line(.responseVariability, .behavior, .conflicting, "Low variability"),
                line(.lapseSlowTail, .behavior, .conflicting, "Hardly any lapses"),
            ],
            conflictingIndicators: ["Low variability", "Hardly any lapses", "Variability concentrated in one segment (trend, not instability)"],
            alternativeExplanations: ["Distraction", "Interruptions (probes, notifications)", "Inconsistent response strategy", "Device or touch irregularities", "Low activation"],
            minimumDataRequirements: ProfileDataRequirements(
                requiredFamilies: [.responseVariability, .lapseSlowTail],
                minimums: [minimum(.validReactionTimes, T.stabilityLimitedRTs, T.stabilitySufficientRTs),
                           minimum(.validGoTrials, T.lapseLimitedGoTrials, T.lapseSufficientGoTrials)],
                limitedWhen: "Fewer than 60 valid RTs or 80 go trials.",
                notDerivableWhen: "Fewer than 20 valid RTs or 30 go trials; session incomplete or data invalid."),
            currentMeasurability: .reasonablyMeasurable, evidenceStrength: .direct, futureRuleReadiness: .sufficientForFutureRule,
            limitations: ["Not the same as the Attention Stability subdimension", "Variability and lapse families overlap (slow hits raise SD/CV)", "Lapse threshold is provisional and session-relative", "Single-session pattern; stability over sessions unknown"],
            futureDataNeeded: ["Repeated sessions for within-person reliability", "Self-caught lapse button"],
            scientificNote: "The best-supported pattern in v1 (99 RTs, 102 go trials in the clean part), but its two primary families are not independent; a future rule must require both, not count them twice."),
    ]
}
