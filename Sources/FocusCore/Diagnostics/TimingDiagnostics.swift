import Foundation

/// One CADisplayLink callback, converted to session ms. Recorded by the production runner's
/// optional frame observer — no separate timing path exists for diagnostics.
public struct FrameSample: Codable, Sendable, Hashable {
    public let index: Int
    /// Host time when the callback actually started running (CACurrentMediaTime).
    public let callbackMs: Double
    /// `CADisplayLink.timestamp`: time associated with the last displayed frame (vsync).
    public let timestampMs: Double
    /// `CADisplayLink.targetTimestamp`: predicted display time of the frame being prepared now.
    public let targetTimestampMs: Double

    public init(index: Int, callbackMs: Double, timestampMs: Double, targetTimestampMs: Double) {
        self.index = index
        self.callbackMs = callbackMs
        self.timestampMs = timestampMs
        self.targetTimestampMs = targetTimestampMs
    }

    /// Nominal frame duration announced for this callback.
    public var nominalFrameMs: Double { targetTimestampMs - timestampMs }
    /// How late the callback ran after the vsync it belongs to.
    public var callbackLatencyMs: Double { callbackMs - timestampMs }
}

public enum DiagnosticEventKind: String, Codable, Sendable {
    case runStarted
    case interruptionBegan
    case interruptionEnded
    case runFinished
    case runCancelled
}

public struct DiagnosticEvent: Codable, Sendable, Hashable {
    public let kind: DiagnosticEventKind
    public let sessionMs: Double
    public let wallClock: Date

    public init(kind: DiagnosticEventKind, sessionMs: Double, wallClock: Date) {
        self.kind = kind
        self.sessionMs = sessionMs
        self.wallClock = wallClock
    }
}

/// Pair of monotonic and wall-clock readings taken at the same instant.
public struct ClockReading: Codable, Sendable, Hashable {
    public let sessionMs: Double
    public let wallClock: Date

    public init(sessionMs: Double, wallClock: Date) {
        self.sessionMs = sessionMs
        self.wallClock = wallClock
    }
}

/// Parameters of a dummy run. Trials are "always target, no response required"; the stimulus
/// is shown for `stimulusDurationMs`, the trial lasts `responseWindowMs` after onset.
public struct TimingDiagnosticConfiguration: Codable, Sendable, Hashable {
    public var trialCount: Int
    /// Inter-stimulus spacing is foreperiod (uniform in this range) + response window.
    public var minForeperiodMs: Double
    public var maxForeperiodMs: Double
    public var stimulusDurationMs: Double
    public var responseWindowMs: Double
    public var seed: UInt64

    public init(trialCount: Int, minForeperiodMs: Double, maxForeperiodMs: Double, stimulusDurationMs: Double, responseWindowMs: Double, seed: UInt64) {
        self.trialCount = trialCount
        self.minForeperiodMs = minForeperiodMs
        self.maxForeperiodMs = maxForeperiodMs
        self.stimulusDurationMs = stimulusDurationMs
        self.responseWindowMs = responseWindowMs
        self.seed = seed
    }

    public static let standard = TimingDiagnosticConfiguration(
        trialCount: 60, minForeperiodMs: 500, maxForeperiodMs: 1_500,
        stimulusDurationMs: 200, responseWindowMs: 400, seed: 20_261_014
    )

    /// Wraps the configuration in a regular (non-catalog) drill so the production state machine runs it.
    public func makeDrill() -> DrillDefinition {
        DrillDefinition(
            id: "debug-timing-diagnostics", version: 1, name: "Timing Diagnostics",
            category: .attentionStability, primarySkill: .sustainedAttention, secondarySkills: [],
            phase: .stabilize, paradigm: .goNoGo,
            evidence: EvidenceMetadata(tier: .e0Experimental, neuroRoles: [.none],
                                       functionalTarget: "Technical timing check, not a training drill.",
                                       rationale: "Debug only."),
            safety: .standard, nominalDurationSeconds: max(1, Int(Double(trialCount) * (maxForeperiodMs + responseWindowMs) / 1000)),
            difficultyLevels: [DifficultyConfiguration(
                level: 1,
                structure: TrialStructure(practiceTrials: 0, blockCount: 1, trialsPerBlock: trialCount),
                timing: TrialTiming(minForeperiodMs: minForeperiodMs, maxForeperiodMs: maxForeperiodMs,
                                    stimulusDurationMs: stimulusDurationMs, responseWindowMs: responseWindowMs,
                                    anticipationThresholdMs: 100, responseEndsTrial: false),
                stimulusSet: StimulusSet(targetStimulus: .square, nonTargetStimulus: nil, targetProbability: 1)
            )],
            progression: ProgressionRules(allowedVariables: []),
            scoring: MetricConfiguration(lapseThreshold: nil, slowTailFraction: nil, signalDetectionCorrection: .none),
            transferTargets: []
        )
    }
}

/// Complete raw record of one diagnostic run, kept for later inspection.
public struct TimingDiagnosticRun: Codable, Sendable, Hashable, Identifiable {
    /// Follows `focusSchemaVersion`, since runs embed `TrialRecord`s.
    public var schemaVersion = focusSchemaVersion
    public let id: UUID
    public let startedAt: Date
    public var device: DeviceContext
    /// `UIScreen.maximumFramesPerSecond` of the screen the canvas was on.
    public var maximumFramesPerSecond: Int?
    public let isSimulator: Bool
    public let configuration: TimingDiagnosticConfiguration
    public var clockStart: ClockReading
    public var clockEnd: ClockReading?
    /// `ProcessInfo.systemUptime − CACurrentMediaTime()` in ms, sampled back-to-back at start.
    /// Checks the documented assumption that both share one time base (expected ≈ 0).
    public var hostClockOffsetMs: Double?
    /// Build, Low Power Mode, thermal state and timing-architecture version (optional; added later).
    public var environment: RuntimeEnvironment?
    public var trials: [TrialRecord]
    public var frames: [FrameSample]
    public var events: [DiagnosticEvent]

    public init(id: UUID = UUID(), startedAt: Date, device: DeviceContext, maximumFramesPerSecond: Int?, isSimulator: Bool,
                configuration: TimingDiagnosticConfiguration, clockStart: ClockReading) {
        self.id = id
        self.startedAt = startedAt
        self.device = device
        self.maximumFramesPerSecond = maximumFramesPerSecond
        self.isSimulator = isSimulator
        self.configuration = configuration
        self.clockStart = clockStart
        self.trials = []
        self.frames = []
        self.events = []
    }
}

/// Standard distribution summary. Percentiles use linear interpolation (R type 7).
public struct DistributionSummary: Codable, Sendable, Hashable {
    public let count: Int
    public let mean: Double
    public let sd: Double?
    public let median: Double
    public let iqr: Double
    public let min: Double
    public let max: Double
    public let p90: Double
    public let p95: Double
    public let p99: Double

    public init?(_ xs: [Double]) {
        guard let mean = Statistics.mean(xs), let median = Statistics.median(xs),
              let iqr = Statistics.interquartileRange(xs), let mn = xs.min(), let mx = xs.max(),
              let p90 = Statistics.percentile(xs, 0.90), let p95 = Statistics.percentile(xs, 0.95),
              let p99 = Statistics.percentile(xs, 0.99) else { return nil }
        self.count = xs.count
        self.mean = mean
        self.sd = Statistics.standardDeviation(xs)
        self.median = median
        self.iqr = iqr
        self.min = mn
        self.max = mx
        self.p90 = p90
        self.p95 = p95
        self.p99 = p99
    }
}

public struct TimingDiagnosticSummary: Codable, Sendable, Hashable {
    /// ESTIMATED − PLANNED onset of presented trials (the value used for RT).
    public let onsetError: DistributionSummary?
    /// SYSTEM-PREDICTED (targetTimestamp) − PLANNED onset, for comparison with the estimate.
    public let predictedOnsetError: DistributionSummary?
    /// MEASURED: targetTimestamp − callback start of each presentation (negative = callback after target).
    public let presentationCallbackLead: DistributionSummary?
    /// Presentations whose callback started after targetTimestamp.
    public let lateCallbackPresentations: Int
    /// Count per estimate method (raw value → count).
    public let estimateMethods: [String: Int]
    /// Reference frame for the categories below (median of observed frame intervals).
    public let referenceFrameMs: Double?
    public let onsetsWithinOneFrame: Int?
    public let onsetsLaterThanOneFrame: Int?
    public let onsetsLaterThanTwoFrames: Int?
    /// Intervals between consecutive `CADisplayLink.timestamp` values.
    public let frameInterval: DistributionSummary?
    /// 1000 / median frame interval.
    public let observedRefreshHz: Double?
    /// Frames missing between callbacks: Σ (round(interval / nominal) − 1) where interval > 1.5 × nominal.
    public let droppedFrames: Int
    public let callbacksWithGap: Int
    public let callbackLatency: DistributionSummary?
    /// (Δ wall clock − Δ session clock) over the run. Positive = wall clock ran faster.
    /// Wall clock may be adjusted by NTP, so this is a plausibility check, not a precise drift rate.
    public let clockDriftMs: Double?
    public let runDurationMs: Double?
    public let presentedTrials: Int
    public let invalidTrials: Int
    public let responses: Int
    public let interruptions: Int

    public static func compute(_ run: TimingDiagnosticRun) -> TimingDiagnosticSummary {
        let errors = run.trials.compactMap(\.estimatedOnsetErrorMs)
        let presentations = run.trials.compactMap { t in t.onsetPresentation.map { (t.plannedStimulusOnsetMs, $0) } }
        let predictedErrors = presentations.map { $1.targetTimestampMs - $0 }
        let methods = Dictionary(grouping: presentations, by: { $0.1.estimateMethod.rawValue }).mapValues(\.count)

        var pauses: [ClosedRange<Double>] = []
        var pauseStart: Double?
        for event in run.events {
            if event.kind == .interruptionBegan { pauseStart = event.sessionMs }
            if event.kind == .interruptionEnded, let start = pauseStart {
                pauses.append(start...event.sessionMs)
                pauseStart = nil
            }
        }
        if let start = pauseStart { pauses.append(start...Double.greatestFiniteMagnitude) }
        let frameStats = FrameStatistics.compute(run.frames, excludingPauses: pauses)
        let intervals = frameStats.intervals
        let dropped = frameStats.droppedFrames
        let gaps = frameStats.callbacksWithGap
        let ordered = frameStats.ordered
        let frame = Statistics.median(intervals)

        var drift: Double?
        var duration: Double?
        if let end = run.clockEnd {
            let mono = end.sessionMs - run.clockStart.sessionMs
            let wall = end.wallClock.timeIntervalSince(run.clockStart.wallClock) * 1000
            drift = wall - mono
            duration = mono
        }

        return TimingDiagnosticSummary(
            onsetError: DistributionSummary(errors),
            predictedOnsetError: DistributionSummary(predictedErrors),
            presentationCallbackLead: DistributionSummary(presentations.map { $0.1.callbackLeadMs }),
            lateCallbackPresentations: presentations.filter { $0.1.callbackAfterTarget }.count,
            estimateMethods: methods,
            referenceFrameMs: frame,
            onsetsWithinOneFrame: frame.map { f in errors.filter { abs($0) <= f + frameComparisonToleranceMs }.count },
            onsetsLaterThanOneFrame: frame.map { f in errors.filter { $0 > f + frameComparisonToleranceMs }.count },
            onsetsLaterThanTwoFrames: frame.map { f in errors.filter { $0 > 2 * f + frameComparisonToleranceMs }.count },
            frameInterval: DistributionSummary(intervals),
            observedRefreshHz: frame.flatMap { $0 > 0 ? 1000 / $0 : nil },
            droppedFrames: dropped,
            callbacksWithGap: gaps,
            callbackLatency: DistributionSummary(ordered.map(\.callbackLatencyMs)),
            clockDriftMs: drift,
            runDurationMs: duration,
            presentedTrials: errors.count,
            invalidTrials: run.trials.filter { !$0.isValid }.count,
            responses: run.trials.reduce(0) { $0 + $1.rawResponseTimestampsMs.count },
            interruptions: run.events.filter { $0.kind == .interruptionBegan }.count
        )
    }
}

/// Frame-interval statistics from display-link samples. Shared by the diagnostics screen and the
/// DEBUG details of drills, so both report frames identically.
public struct FrameStatistics: Sendable {
    public let ordered: [FrameSample]
    /// Intervals between consecutive `timestamp`s, excluding intervals overlapping a pause.
    public let intervals: [Double]
    /// Σ (round(interval / nominal) − 1) for intervals > 1.5 × nominal.
    public let droppedFrames: Int
    public let callbacksWithGap: Int

    public var interval: DistributionSummary? { DistributionSummary(intervals) }
    public var observedRefreshHz: Double? { Statistics.median(intervals).flatMap { $0 > 0 ? 1000 / $0 : nil } }
    /// Minimum number of frame intervals before an observed rate is recorded (~0.5 s at 120 Hz).
    public static let minimumIntervalsForRecordedRate = 60
    /// Observed rate as stored in records: rounded to 0.1 Hz, `nil` with too few intervals.
    public var recordedRefreshRateHz: Double? {
        Self.recordedRefreshRate(medianIntervalMs: Statistics.median(intervals), intervalCount: intervals.count)
    }

    public static func recordedRefreshRate(medianIntervalMs: Double?, intervalCount: Int) -> Double? {
        guard intervalCount >= minimumIntervalsForRecordedRate, let median = medianIntervalMs, median > 0 else { return nil }
        return (1000 / median * 10).rounded() / 10
    }
    public var callbackLatency: DistributionSummary? { DistributionSummary(ordered.map(\.callbackLatencyMs)) }

    /// `pauses`: session-ms ranges during which the display link was paused on purpose.
    public static func compute(_ frames: [FrameSample], excludingPauses pauses: [ClosedRange<Double>]) -> FrameStatistics {
        let ordered = frames.sorted { $0.index < $1.index }
        var intervals: [Double] = []
        var dropped = 0
        var gaps = 0
        for (a, b) in zip(ordered, ordered.dropFirst()) where b.index == a.index + 1 {
            if pauses.contains(where: { $0.overlaps(a.timestampMs...b.timestampMs) }) { continue }
            let interval = b.timestampMs - a.timestampMs
            intervals.append(interval)
            let nominal = a.nominalFrameMs
            if nominal > 0, interval > 1.5 * nominal {
                gaps += 1
                dropped += Int((interval / nominal).rounded()) - 1
            }
        }
        return FrameStatistics(ordered: ordered, intervals: intervals, droppedFrames: dropped, callbacksWithGap: gaps)
    }
}
