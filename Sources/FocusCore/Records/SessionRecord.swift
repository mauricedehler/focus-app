import Foundation

/// Bump when the persisted shape of `SessionRecord` changes.
/// v2: `TrialRecord.isPractice`, `PresentationTiming` (measured callback / system-predicted /
/// estimated display time), `estimated*` instead of `actual*` onset fields, `DeviceContext.isSimulator`.
public let focusSchemaVersion = 2

public enum InputMethod: String, Codable, Sendable {
    case touch
    case hardwareKey
}

/// Clock that produced all session-relative millisecond values.
public enum TimingClock: String, Codable, Sendable {
    /// `CACurrentMediaTime` / `UITouch.timestamp` (mach absolute time, monotonic).
    case machAbsoluteTime
    /// Synthetic times (tests, simulations).
    case simulated
}

public struct DeviceContext: Codable, Sendable, Hashable {
    /// Hardware identifier, e.g. "iPhone16,2". In the simulator: the *simulated* model
    /// (`SIMULATOR_MODEL_IDENTIFIER`), see `isSimulator`.
    public var model: String
    public var osVersion: String
    public var inputMethod: InputMethod
    public var displayRefreshRateHz: Int?
    /// Simulator timing is not evidence of real-device timing.
    public var isSimulator: Bool

    public init(model: String, osVersion: String, inputMethod: InputMethod, displayRefreshRateHz: Int?, isSimulator: Bool = false) {
        self.model = model
        self.osVersion = osVersion
        self.inputMethod = inputMethod
        self.displayRefreshRateHz = displayRefreshRateHz
        self.isSimulator = isSimulator
    }
}

/// Which drill (and exact configuration) a session ran.
public struct DrillReference: Codable, Sendable, Hashable {
    public var drillId: String
    public var drillVersion: Int
    public var difficultyLevel: Int?
    /// RNG seed of the stimulus sequence, so the exact sequence can be reproduced.
    public var stimulusSeed: UInt64?

    public init(drillId: String, drillVersion: Int, difficultyLevel: Int?, stimulusSeed: UInt64?) {
        self.drillId = drillId
        self.drillVersion = drillVersion
        self.difficultyLevel = difficultyLevel
        self.stimulusSeed = stimulusSeed
    }
}

/// Everything about one session. Raw trials are preserved; metrics are always recomputed from them.
public struct SessionRecord: Codable, Sendable, Hashable, Identifiable {
    public var schemaVersion: Int
    public let id: UUID
    public let userId: UUID
    public let kind: SessionKind
    public var drill: DrillReference?
    public var lifecycle: SessionLifecycle
    public var appVersion: String
    public var device: DeviceContext
    public var timingClock: TimingClock
    public var readiness: ReadinessResponse?
    public var trials: [TrialRecord]

    public init(
        id: UUID = UUID(), userId: UUID, kind: SessionKind, drill: DrillReference? = nil,
        createdAt: Date, appVersion: String, device: DeviceContext, timingClock: TimingClock,
        readiness: ReadinessResponse? = nil, trials: [TrialRecord] = []
    ) {
        self.schemaVersion = focusSchemaVersion
        self.id = id
        self.userId = userId
        self.kind = kind
        self.drill = drill
        self.lifecycle = SessionLifecycle(createdAt: createdAt)
        self.appVersion = appVersion
        self.device = device
        self.timingClock = timingClock
        self.readiness = readiness
        self.trials = trials
    }

    public var phase: SessionPhase { lifecycle.phase }
    public var createdAt: Date { lifecycle.createdAt }

    /// Appends a trial after checking it belongs to this session and keeps trial order.
    public mutating func append(_ trial: TrialRecord) throws {
        guard trial.sessionId == id, trial.userId == userId else { throw SessionRecordError.foreignTrial }
        guard phase == .running || phase == .interrupted else { throw SessionRecordError.notRunning(phase) }
        if let last = trials.last, trial.trialIndex <= last.trialIndex {
            throw SessionRecordError.trialOutOfOrder(trial.trialIndex)
        }
        trials.append(trial)
    }
}

public enum SessionRecordError: Error, Equatable {
    case foreignTrial
    case notRunning(SessionPhase)
    case trialOutOfOrder(Int)
}

extension DeviceContext {
    /// Picks the model identifier. In the simulator `uname` only reports the host CPU ("arm64"),
    /// so the simulated model from `SIMULATOR_MODEL_IDENTIFIER` is used and `isSimulator` is set.
    public static func resolveModel(environment: [String: String], hardwareIdentifier: String) -> (model: String, isSimulator: Bool) {
        if let simulated = environment["SIMULATOR_MODEL_IDENTIFIER"], !simulated.isEmpty {
            return (simulated, true)
        }
        return (hardwareIdentifier, false)
    }
}
