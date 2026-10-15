import Foundation

// F-CPT v1 — Focus Continuous Performance Task. An assessment of sustained attention (not a training drill,
// not a diagnostic or clinical test). One assessment session with blocks:
// block 0 = practice, blocks 1–3 = clean, blocks 4–5 = visual distractor. All parameters are a provisional
// V1 product compromise (≈ 4 min task, ≈ 5–6 min in total), not a validated protocol.

/// Raw assessment data stored on the session (in addition to the trials). Optional on `SessionRecord`.
public struct AssessmentRecord: Codable, Sendable, Hashable {
    public var protocolId: String
    public var protocolVersion: Int
    /// Trial indices before which a thought probe was planned (seeded).
    public var plannedProbeTrialIndices: [Int]
    public var thoughtProbes: [ThoughtProbeRecord]
    public var selfReport: AssessmentSelfReport?
    /// Session ms when the last trial closed (before the self-report).
    public var taskEndedAtMs: Double?

    public init(protocolId: String, protocolVersion: Int, plannedProbeTrialIndices: [Int]) {
        self.protocolId = protocolId
        self.protocolVersion = protocolVersion
        self.plannedProbeTrialIndices = plannedProbeTrialIndices
        self.thoughtProbes = []
    }
}

/// One answered thought probe. A probe interrupts the trial flow; it is not a trial.
public struct ThoughtProbeRecord: Codable, Sendable, Hashable {
    public var probeIndex: Int
    /// The next trial starts only after the answer.
    public var beforeTrialIndex: Int
    /// Last trial closed before the probe (nil if none).
    public var afterTrialIndex: Int?
    public var condition: TrialCondition?
    public var shownAtMs: Double
    public var answeredAtMs: Double
    public var answer: ThoughtProbeAnswer

    public init(probeIndex: Int, beforeTrialIndex: Int, afterTrialIndex: Int?, condition: TrialCondition?,
                shownAtMs: Double, answeredAtMs: Double, answer: ThoughtProbeAnswer) {
        self.probeIndex = probeIndex
        self.beforeTrialIndex = beforeTrialIndex
        self.afterTrialIndex = afterTrialIndex
        self.condition = condition
        self.shownAtMs = shownAtMs
        self.answeredAtMs = answeredAtMs
        self.answer = answer
    }
}

/// Short self-report after the task (1...5 each, optional). Raw answers only.
public struct AssessmentSelfReport: Codable, Sendable, Hashable {
    public static let scale = 1...5
    /// 1 = sehr leicht … 5 = sehr anstrengend
    public var effort: Int?
    /// 1 = nie … 5 = sehr oft
    public var mindWanderingFrequency: Int?
    /// 1 = gar nicht … 5 = sehr störend
    public var distractorInterference: Int?

    public init(effort: Int? = nil, mindWanderingFrequency: Int? = nil, distractorInterference: Int? = nil) throws {
        for value in [effort, mindWanderingFrequency, distractorInterference].compactMap({ $0 })
        where !Self.scale.contains(value) {
            throw AssessmentSelfReportError.outOfScale(value)
        }
        self.effort = effort
        self.mindWanderingFrequency = mindWanderingFrequency
        self.distractorInterference = distractorInterference
    }
}

public enum AssessmentSelfReportError: Error, Equatable {
    case outOfScale(Int)
}

// MARK: Analysis

/// Descriptive F-CPT analysis. No composite score, no norms, no subscores.
public struct FCPTAnalysis: Codable, Sendable, Hashable {
    /// Clean + distractor scored trials.
    public var overall: TrialMetrics
    public var clean: TrialMetrics
    public var distractor: TrialMetrics
    /// Clean block in thirds (descriptive).
    public var cleanTimeOnTask: TimeOnTaskAnalysis
    /// d′ per clean third, only when the third has ≥ `minimumNoGoTrialsForSegmentDPrime` no-go trials.
    public var cleanSegmentDPrime: [Double?]
    public var distractorTimeOnTask: TimeOnTaskAnalysis
    /// Distractor − clean (positive = higher in the distractor condition). Descriptive, no resistance score.
    public var distractorCost: DistractorCost
    public var probes: ThoughtProbeSummary
    /// First valid hit after each probe (descriptive; no recovery score in V1).
    public var afterProbe: [AfterProbeResponse]
    /// Distractor trials only: metrics of trials with vs. without a shown distractor.
    public var trialsWithDistractor: Int
    public var trialsWithDistractorShown: Int

    public static let minimumNoGoTrialsForSegmentDPrime = 5
}

public struct DistractorCost: Codable, Sendable, Hashable {
    public var accuracy: Double?
    public var medianRTMs: Double?
    public var coefficientOfVariation: Double?
    /// Omissions / go trials.
    public var omissionRate: Double?
    /// Commissions / no-go trials (= false-alarm rate).
    public var commissionRate: Double?
    public var dPrime: Double?

    static func between(clean: TrialMetrics, distractor: TrialMetrics) -> DistractorCost {
        func delta(_ a: Double?, _ b: Double?) -> Double? { a.flatMap { x in b.map { $0 - x } } }
        return DistractorCost(
            accuracy: delta(clean.accuracy, distractor.accuracy),
            medianRTMs: delta(clean.reactionTime?.medianMs, distractor.reactionTime?.medianMs),
            coefficientOfVariation: delta(clean.reactionTime?.coefficientOfVariation, distractor.reactionTime?.coefficientOfVariation),
            omissionRate: delta(omissionRate(clean), omissionRate(distractor)),
            commissionRate: delta(clean.falseAlarmRate, distractor.falseAlarmRate),
            dPrime: delta(clean.signalDetection?.dPrime, distractor.signalDetection?.dPrime)
        )
    }

    static func omissionRate(_ m: TrialMetrics) -> Double? {
        m.counts.targets > 0 ? Double(m.counts.omissions) / Double(m.counts.targets) : nil
    }
}

public struct ThoughtProbeSummary: Codable, Sendable, Hashable {
    public var answered: Int
    public var counts: [ThoughtProbeAnswer: Int]
    /// Answers other than "onTask" — described as "nicht voll bei der Aufgabe", never judged.
    public var notFullyOnTask: Int

    static func of(_ probes: [ThoughtProbeRecord]) -> ThoughtProbeSummary {
        var counts: [ThoughtProbeAnswer: Int] = [:]
        for probe in probes { counts[probe.answer, default: 0] += 1 }
        return ThoughtProbeSummary(answered: probes.count, counts: counts,
                                   notFullyOnTask: probes.filter { $0.answer != .onTask }.count)
    }
}

public struct AfterProbeResponse: Codable, Sendable, Hashable {
    public var probeIndex: Int
    public var answer: ThoughtProbeAnswer
    /// Trials (any outcome) between the probe and the first valid hit after it.
    public var trialsUntilFirstHit: Int?
    public var firstHitRTMs: Double?
}

public enum FCPTAnalyzer {
    public static func analyze(trials: [TrialRecord], probes: [ThoughtProbeRecord], configuration: MetricConfiguration,
                               displayRefreshRateHz: Int?, observedRefreshRateHz: Double?) -> FCPTAnalysis {
        let scored = trials.filter { !$0.isPractice }
        let clean = scored.filter { $0.condition == .clean }
        let distractor = scored.filter { $0.condition == .distractor }
        func metrics(_ t: [TrialRecord]) -> TrialMetrics {
            MetricCalculator.compute(trials: t, configuration: configuration, displayRefreshRateHz: displayRefreshRateHz,
                                     observedRefreshRateHz: observedRefreshRateHz)
        }
        let cleanMetrics = metrics(clean)
        let distractorMetrics = metrics(distractor)
        let cleanToT = TimeOnTaskAnalysis.compute(trials: clean, lapseThresholdMs: cleanMetrics.lapses?.thresholdMs)

        // d′ per clean third, reusing the same signal-detection implementation.
        let ordered = clean.sorted { $0.trialIndex < $1.trialIndex }
        let segmentDPrime: [Double?] = cleanToT.segments.map { segment in
            guard let first = segment.firstTrialIndex, let last = segment.lastTrialIndex else { return nil }
            let valid = ordered.filter { (first...last).contains($0.trialIndex) && $0.isValid }
            let go = valid.filter { $0.targetClass == .target }
            let noGo = valid.filter { $0.targetClass == .nonTarget }
            guard noGo.count >= FCPTAnalysis.minimumNoGoTrialsForSegmentDPrime else { return nil }
            return MetricCalculator.signalDetection(
                hits: go.filter { $0.outcome == .hit }.count, targets: go.count,
                falseAlarms: noGo.filter(\.commission).count, nonTargets: noGo.count,
                correction: configuration.signalDetectionCorrection
            )?.dPrime
        }

        let byIndex = scored.sorted { $0.trialIndex < $1.trialIndex }
        let afterProbe = probes.map { probe -> AfterProbeResponse in
            let following = byIndex.filter { $0.trialIndex >= probe.beforeTrialIndex }
            let firstHit = following.firstIndex { $0.outcome == .hit && $0.reactionTimeMs != nil }
            return AfterProbeResponse(probeIndex: probe.probeIndex, answer: probe.answer,
                                      trialsUntilFirstHit: firstHit, firstHitRTMs: firstHit.flatMap { following[$0].reactionTimeMs })
        }

        return FCPTAnalysis(
            overall: metrics(clean + distractor),
            clean: cleanMetrics,
            distractor: distractorMetrics,
            cleanTimeOnTask: cleanToT,
            cleanSegmentDPrime: segmentDPrime,
            distractorTimeOnTask: TimeOnTaskAnalysis.compute(trials: distractor, lapseThresholdMs: distractorMetrics.lapses?.thresholdMs),
            distractorCost: .between(clean: cleanMetrics, distractor: distractorMetrics),
            probes: .of(probes),
            afterProbe: afterProbe,
            trialsWithDistractor: distractor.filter { $0.distractor != nil }.count,
            trialsWithDistractorShown: distractor.filter { $0.distractor?.presentation != nil }.count
        )
    }
}
