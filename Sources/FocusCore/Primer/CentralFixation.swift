import Foundation

/// Which primer preceded a training session. Stored on every new Stable Response session so that
/// "no primer" vs. "central fixation" can later be compared (N-of-1). No effect is inferred here.
public enum PrimerCondition: String, Codable, Sendable, CaseIterable {
    case none
    case centralFixation
}

/// Settings of one Central Fixation run. All values are provisional prototype values.
public struct FixationConfiguration: Codable, Sendable, Hashable {
    /// Allowed durations in v1. No automatic progression.
    public static let allowedDurationsSeconds = [30, 45, 60]
    public static let defaultDurationSeconds = 45
    /// Prototype default, not a validated visual angle (it depends on screen size and viewing distance).
    public static let defaultTargetDiameterPoints: Double = 12

    public var durationSeconds: Int
    public var targetDiameterPoints: Double
    /// DEBUG only: duration outside the allowed set (shortened test runs). Never comparable data.
    public var isDebugOverride: Bool

    public init(durationSeconds: Int = defaultDurationSeconds,
                targetDiameterPoints: Double = defaultTargetDiameterPoints) throws {
        guard Self.allowedDurationsSeconds.contains(durationSeconds) else {
            throw FixationConfigurationError.durationNotAllowed(durationSeconds)
        }
        guard targetDiameterPoints > 0 else { throw FixationConfigurationError.invalidTargetSize(targetDiameterPoints) }
        self.durationSeconds = durationSeconds
        self.targetDiameterPoints = targetDiameterPoints
        self.isDebugOverride = false
    }

    /// DEBUG test runs only (e.g. a few seconds). Marked so they never count as normal data.
    public static func debugOverride(durationSeconds: Int, targetDiameterPoints: Double = defaultTargetDiameterPoints) -> FixationConfiguration {
        var config = FixationConfiguration.standard
        config.durationSeconds = max(1, durationSeconds)
        config.targetDiameterPoints = targetDiameterPoints
        config.isDebugOverride = true
        return config
    }

    // swiftlint:disable:next force_try
    public static let standard = try! FixationConfiguration()
}

public enum FixationConfigurationError: Error, Equatable {
    case durationNotAllowed(Int)
    case invalidTargetSize(Double)
}

/// How a primer run ended.
public enum PrimerOutcome: String, Codable, Sendable {
    case completed
    /// Ended because discomfort was reported. Training must not start automatically.
    case stoppedForSymptoms
    /// Ended early by the user without reported discomfort.
    case cancelled
    /// The app ended during the primer; found and ended on the next start. Not completed.
    case incomplete
}

/// Discomfort options of the optional post-primer question. Not a diagnosis.
public enum PrimerSymptom: String, Codable, Sendable, CaseIterable {
    case eyeStrain
    case dizziness
    case headache
    case nausea
    case doubleVision
    case other

    /// Stop criterion recorded in the session lifecycle when the primer is stopped for this symptom.
    public var stopCriterion: SafetyStopCriterion {
        switch self {
        case .eyeStrain: .significantVisualDiscomfort
        case .dizziness: .meaningfulDizziness
        case .headache: .strongHeadache
        case .nausea: .nausea
        case .doubleVision: .doubleVision
        case .other: .worseningWellbeing
        }
    }
}

/// Optional self-report after the primer. Raw answers only.
public struct PrimerSelfReport: Codable, Sendable, Hashable {
    public static let easeScale = 1...5

    /// "Wie leicht konntest du den Blick auf dem Punkt halten?" 1 = sehr schwer … 5 = sehr leicht. Optional.
    public var easeOfHoldingGaze: Int?
    /// nil = not answered.
    public var discomfortReported: Bool?
    public var symptoms: [PrimerSymptom]

    public init(easeOfHoldingGaze: Int? = nil, discomfortReported: Bool? = nil, symptoms: [PrimerSymptom] = []) throws {
        if let ease = easeOfHoldingGaze, !Self.easeScale.contains(ease) { throw PrimerSelfReportError.easeOutOfScale(ease) }
        if discomfortReported != true, !symptoms.isEmpty { throw PrimerSelfReportError.symptomsWithoutDiscomfort }
        self.easeOfHoldingGaze = easeOfHoldingGaze
        self.discomfortReported = discomfortReported
        self.symptoms = symptoms
    }

    /// Safety first: any reported discomfort stops the flow (no automatic training start).
    public var requiresSafetyStop: Bool { discomfortReported == true }
}

public enum PrimerSelfReportError: Error, Equatable {
    case easeOutOfScale(Int)
    case symptomsWithoutDiscomfort
}

/// Data of one Central Fixation run, stored on the primer's own `SessionRecord`.
/// Deliberately contains **no** objective fixation metrics: without eye tracking, gaze stability,
/// saccades, microsaccades or fixation error cannot be measured.
public struct FixationRecord: Codable, Sendable, Hashable {
    public var configuration: FixationConfiguration
    public var startedAt: Date?
    public var endedAt: Date?
    /// Time the fixation screen was actually shown (interruptions excluded), ms.
    public var completedDurationMs: Double
    public var outcome: PrimerOutcome?
    public var selfReport: PrimerSelfReport?

    public init(configuration: FixationConfiguration) {
        self.configuration = configuration
        self.completedDurationMs = 0
    }

    public var plannedDurationMs: Double { Double(configuration.durationSeconds) * 1000 }
}

/// Reference from a training session to the primer that preceded it (or to "no primer").
/// Both sessions keep their own data; they share `SessionRecord.flowId`.
public struct PrimerLink: Codable, Sendable, Hashable {
    public var condition: PrimerCondition
    public var primerSessionId: UUID?
    public var primerDrillId: String?
    public var primerDrillVersion: Int?
    public var plannedDurationSeconds: Int?
    public var completedDurationSeconds: Double?
    public var completed: Bool
    public var stoppedForSymptoms: Bool
    public var selfReport: PrimerSelfReport?
    /// The primer ran with a DEBUG override (e.g. shortened). Such sessions are not comparable.
    public var isDebugPrimer: Bool

    public static let noPrimer = PrimerLink(condition: .none, completed: false, stoppedForSymptoms: false, isDebugPrimer: false)

    public init(condition: PrimerCondition, primerSessionId: UUID? = nil, primerDrillId: String? = nil,
                primerDrillVersion: Int? = nil, plannedDurationSeconds: Int? = nil, completedDurationSeconds: Double? = nil,
                completed: Bool, stoppedForSymptoms: Bool, selfReport: PrimerSelfReport? = nil, isDebugPrimer: Bool) {
        self.condition = condition
        self.primerSessionId = primerSessionId
        self.primerDrillId = primerDrillId
        self.primerDrillVersion = primerDrillVersion
        self.plannedDurationSeconds = plannedDurationSeconds
        self.completedDurationSeconds = completedDurationSeconds
        self.completed = completed
        self.stoppedForSymptoms = stoppedForSymptoms
        self.selfReport = selfReport
        self.isDebugPrimer = isDebugPrimer
    }

    /// Link for a finished Central Fixation primer session.
    public init(primerSession: SessionRecord) {
        let fixation = primerSession.fixation
        self.init(
            condition: .centralFixation, primerSessionId: primerSession.id,
            primerDrillId: primerSession.drill?.drillId, primerDrillVersion: primerSession.drill?.drillVersion,
            plannedDurationSeconds: fixation?.configuration.durationSeconds,
            completedDurationSeconds: fixation.map { $0.completedDurationMs / 1000 },
            completed: fixation?.outcome == .completed,
            stoppedForSymptoms: fixation?.outcome == .stoppedForSymptoms,
            selfReport: fixation?.selfReport,
            isDebugPrimer: fixation?.configuration.isDebugOverride ?? false
        )
    }

    /// A training session may start automatically after the primer only if no discomfort was reported.
    public var allowsAutomaticContinuation: Bool { !stoppedForSymptoms && !(selfReport?.requiresSafetyStop ?? false) }
}

/// Builds and finishes a Central Fixation primer session. Pure logic; the UI only drives it.
public enum CentralFixationSession {
    public static func make(
        userId: UUID, flowId: UUID, configuration: FixationConfiguration, createdAt: Date,
        appVersion: String, device: DeviceContext, readiness: ReadinessResponse?
    ) throws -> SessionRecord {
        let drill = DrillCatalog.centralFixationStability
        var session = SessionRecord(
            userId: userId, kind: .primer,
            drill: DrillReference(drillId: drill.id, drillVersion: drill.version, difficultyLevel: nil, stimulusSeed: nil),
            createdAt: createdAt, appVersion: appVersion, device: device, timingClock: .machAbsoluteTime,
            readiness: readiness
        )
        session.flowId = flowId
        session.fixation = FixationRecord(configuration: configuration)
        if readiness != nil { try session.lifecycle.beginReadiness(at: createdAt) }
        return session
    }

    /// Ends the run and applies the self-report. Any reported discomfort turns the outcome into
    /// `stoppedForSymptoms` and records a safety stop in the lifecycle.
    public static func finish(
        _ session: inout SessionRecord, at date: Date, completedDurationMs: Double, sessionTimeMs: Double?,
        reachedPlannedDuration: Bool, selfReport: PrimerSelfReport?
    ) throws {
        guard var fixation = session.fixation else { throw CentralFixationError.notAFixationSession }
        fixation.completedDurationMs = completedDurationMs
        fixation.endedAt = date
        fixation.selfReport = selfReport
        if let report = selfReport, report.requiresSafetyStop {
            fixation.outcome = .stoppedForSymptoms
            let criterion = report.symptoms.first?.stopCriterion ?? .worseningWellbeing
            try session.lifecycle.abort(at: date, sessionTimeMs: sessionTimeMs, reason: .safetyStop, safetyCriterion: criterion)
        } else if reachedPlannedDuration {
            fixation.outcome = .completed
            try session.lifecycle.complete(at: date, sessionTimeMs: sessionTimeMs)
        } else {
            fixation.outcome = .cancelled
            try session.lifecycle.abort(at: date, sessionTimeMs: sessionTimeMs, reason: .userCancelled)
        }
        session.fixation = fixation
    }
}

public enum CentralFixationError: Error, Equatable {
    case notAFixationSession
}
