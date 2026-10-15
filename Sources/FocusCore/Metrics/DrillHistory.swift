import Foundation

/// Refresh-rate class. Sessions of different classes have a different timing grid and are kept apart.
public enum RefreshRateClass: String, Codable, Sendable {
    case hz60
    case hz120
    case other
    case unknown

    public static func classify(_ hz: Double?) -> RefreshRateClass {
        guard let hz, hz > 0 else { return .unknown }
        if abs(hz - 60) <= 5 { return .hz60 }
        if abs(hz - 120) <= 10 { return .hz120 }
        return .other
    }
}

/// Why a session is shown in the history but not used as a normal comparison session.
public enum HistoryExclusionReason: String, Codable, Sendable, Hashable {
    case notCompleted
    case interrupted
    case syntheticResponses
    case simulator
    case dataInvalid
    case noAnalysis
    /// Preceded by a DEBUG-shortened primer.
    case debugPrimer
}

/// One session of a drill, reduced to the values the history compares. Descriptive only.
public struct HistoryEntry: Sendable, Hashable, Identifiable {
    public let id: UUID
    public let date: Date
    public let deviceModel: String
    public let drillVersion: Int?
    /// `DrillReference.configurationFingerprint`; sessions are only compared within one configuration.
    public let configurationFingerprint: String?
    /// Measured rate if available (session-level observed rate, else the median frame duration stored with
    /// the stimulus presentations), otherwise the display maximum (see `refreshRateIsObserved`).
    public let refreshRateHz: Double?
    public let refreshRateIsObserved: Bool
    public let refreshClass: RefreshRateClass
    public let qualityStatus: DataQualityStatus?
    public let medianRTMs: Double?
    public let coefficientOfVariation: Double?
    public let iqrMs: Double?
    public let lapseRate: Double?
    /// Go/no-go drills only (nil when there are no non-target trials).
    public let accuracy: Double?
    public let hitRate: Double?
    public let falseAlarmRate: Double?
    public let dPrime: Double?
    public let omissions: Int?
    public let commissions: Int?
    /// Assessment (F-CPT) only: distractor − clean, and thought-probe summary. Descriptive.
    public let distractorCost: DistractorCost?
    public let probesAnswered: Int?
    public let probesNotFullyOnTask: Int?
    public let hasReadiness: Bool
    /// `nil` = session recorded before primer conditions were stored. Metadata only, no effect analysis.
    public let primerCondition: PrimerCondition?
    /// Short summary of the primer that preceded the session, if any.
    public let primer: PrimerLink?
    public let exclusionReasons: [HistoryExclusionReason]
    /// Relative to the reference (most recent comparable session).
    public internal(set) var differsFromReferenceDevice = false
    /// Different drill version or task parameters than the reference ("Andere Konfiguration").
    public internal(set) var differsFromReferenceConfiguration = false
    public internal(set) var differsFromReferenceRefreshClass = false

    public var isComparable: Bool { exclusionReasons.isEmpty }

    init(session: SessionRecord) {
        let analysis = session.analysis
        // Sessions recorded before `observedRefreshRateHz` existed still carry measured frame durations per
        // presentation — far more reliable than the display maximum (e.g. 60 Hz runs on a 120 Hz screen).
        let observed = session.device.observedRefreshRateHz ?? Self.presentationRefreshRate(session.trials)
        let rate = observed ?? session.device.displayRefreshRateHz.map(Double.init)
        var reasons: [HistoryExclusionReason] = []
        if session.phase != .completed { reasons.append(.notCompleted) }
        if session.lifecycle.interruptionCount > 0 { reasons.append(.interrupted) }
        if session.device.inputMethod == .synthetic { reasons.append(.syntheticResponses) }
        if session.device.isSimulator { reasons.append(.simulator) }
        if analysis == nil { reasons.append(.noAnalysis) }
        if analysis?.quality.status == .invalid { reasons.append(.dataInvalid) }
        if session.primer?.isDebugPrimer == true { reasons.append(.debugPrimer) }

        id = session.id
        date = session.createdAt
        deviceModel = session.device.model
        drillVersion = session.drill?.drillVersion
        configurationFingerprint = session.drill?.configurationFingerprint
        refreshRateHz = rate
        refreshRateIsObserved = observed != nil
        refreshClass = RefreshRateClass.classify(rate)
        qualityStatus = analysis?.quality.status
        medianRTMs = analysis?.metrics.reactionTime?.medianMs
        coefficientOfVariation = analysis?.metrics.reactionTime?.coefficientOfVariation
        iqrMs = analysis?.metrics.reactionTime?.iqrMs
        lapseRate = analysis?.metrics.lapses?.rate
        let goNoGo = (analysis?.metrics.counts.nonTargets ?? 0) > 0
        accuracy = goNoGo ? analysis?.metrics.accuracy : nil
        hitRate = goNoGo ? analysis?.metrics.hitRate : nil
        falseAlarmRate = goNoGo ? analysis?.metrics.falseAlarmRate : nil
        dPrime = goNoGo ? analysis?.metrics.signalDetection?.dPrime : nil
        omissions = analysis?.metrics.counts.omissions
        commissions = goNoGo ? analysis?.metrics.counts.commissions : nil
        distractorCost = analysis?.assessment?.distractorCost
        probesAnswered = analysis?.assessment?.probes.answered
        probesNotFullyOnTask = analysis?.assessment?.probes.notFullyOnTask
        hasReadiness = session.readiness != nil
        primerCondition = session.primer?.condition
        primer = session.primer
        exclusionReasons = reasons
    }

    /// Minimum presentations with a frame duration before a rate is derived from them.
    static let minimumPresentationsForRate = 10

    static func presentationRefreshRate(_ trials: [TrialRecord]) -> Double? {
        let durations = trials.compactMap { $0.onsetPresentation?.frameDurationMs }.filter { $0 > 0 }
        guard durations.count >= minimumPresentationsForRate, let median = Statistics.median(durations) else { return nil }
        return (1000 / median * 10).rounded() / 10
    }
}

/// History of one drill for one person. Comparisons are meant within the same device and refresh class;
/// no norms, no "improved" claims — `hasEnoughForTrend` gates any trend display.
public struct DrillHistory: Sendable {
    /// Below this many comparable sessions no trend is shown (provisional, not validated).
    public static let minimumSessionsForTrend = 5

    public let drillId: String
    /// Newest first.
    public let entries: [HistoryEntry]
    /// Device, refresh class and task configuration of the most recent comparable session.
    public let referenceDeviceModel: String?
    public let referenceRefreshClass: RefreshRateClass?
    public let referenceDrillVersion: Int?

    /// Comparable sessions with the reference device, refresh class and configuration, oldest first.
    public var comparableSeries: [HistoryEntry] {
        entries.filter {
            $0.isComparable && !$0.differsFromReferenceDevice && !$0.differsFromReferenceRefreshClass
                && !$0.differsFromReferenceConfiguration
        }
        .reversed()
    }

    public var hasEnoughForTrend: Bool { comparableSeries.count >= Self.minimumSessionsForTrend }

    public static func build(sessions: [SessionRecord], drillId: String, userId: UUID?) -> DrillHistory {
        var entries = sessions
            .filter { $0.drill?.drillId == drillId && (userId == nil || $0.userId == userId) }
            .sorted { $0.createdAt > $1.createdAt }
            .map(HistoryEntry.init(session:))
        let reference = entries.first(where: \.isComparable)
        if let reference {
            for i in entries.indices {
                entries[i].differsFromReferenceDevice = entries[i].deviceModel != reference.deviceModel
                entries[i].differsFromReferenceRefreshClass = entries[i].refreshClass != reference.refreshClass
                entries[i].differsFromReferenceConfiguration =
                    entries[i].configurationFingerprint != reference.configurationFingerprint
            }
        }
        return DrillHistory(drillId: drillId, entries: entries,
                            referenceDeviceModel: reference?.deviceModel, referenceRefreshClass: reference?.refreshClass,
                            referenceDrillVersion: reference?.drillVersion)
    }
}
