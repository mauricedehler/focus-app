import Foundation

public enum SessionPhase: String, Codable, Sendable, CaseIterable {
    case created
    case readiness
    case running
    case interrupted
    case completed
    case aborted

    public var isTerminal: Bool { self == .completed || self == .aborted }
}

public enum InterruptionReason: String, Codable, Sendable {
    case appBackgrounded
    case systemAlert
    case userPaused
}

public enum AbortReason: String, Codable, Sendable {
    case userCancelled
    /// A Green Zone stop criterion was reported.
    case safetyStop
    case appTerminated
    case tooManyInterruptions
}

/// One transition, timestamped on both clocks: wall clock for the calendar,
/// session-relative monotonic ms (when running) for alignment with trial data.
public struct SessionEvent: Codable, Sendable, Hashable {
    public let phase: SessionPhase
    public let at: Date
    public let sessionTimeMs: Double?
    public let interruptionReason: InterruptionReason?
    public let abortReason: AbortReason?
    public let safetyCriterion: SafetyStopCriterion?
}

public enum SessionLifecycleError: Error, Equatable {
    case invalidTransition(from: SessionPhase, to: SessionPhase)
    case missingReason(SessionPhase)
}

/// Explicit state machine for every session kind:
///
///     created ─▶ readiness ─▶ running ⇄ interrupted
///        └──────────────────▶   │            │
///                               ▼            ▼
///                          completed      aborted  (aborted reachable from any non-terminal phase)
///
/// The full event log is persisted, so interruptions and aborts stay analyzable.
public struct SessionLifecycle: Codable, Sendable, Hashable {
    public private(set) var events: [SessionEvent]

    public init(createdAt: Date) {
        events = [SessionEvent(phase: .created, at: createdAt, sessionTimeMs: nil, interruptionReason: nil, abortReason: nil, safetyCriterion: nil)]
    }

    public var phase: SessionPhase { events.last?.phase ?? .created }
    public var createdAt: Date { events.first?.at ?? .distantPast }
    public var startedAt: Date? { events.first { $0.phase == .running }?.at }
    public var endedAt: Date? { phase.isTerminal ? events.last?.at : nil }
    public var interruptionCount: Int { events.filter { $0.phase == .interrupted }.count }
    public var abortReason: AbortReason? { events.last?.abortReason }

    public static func isAllowed(from: SessionPhase, to: SessionPhase) -> Bool {
        switch (from, to) {
        case (.created, .readiness), (.created, .running),
             (.readiness, .running),
             (.running, .interrupted), (.interrupted, .running),
             (.running, .completed):
            true
        case (_, .aborted):
            !from.isTerminal
        default:
            false
        }
    }

    public mutating func beginReadiness(at: Date) throws {
        try append(.readiness, at: at, sessionTimeMs: nil)
    }

    /// Start or resume. `sessionTimeMs` is 0 at first start.
    public mutating func run(at: Date, sessionTimeMs: Double) throws {
        try append(.running, at: at, sessionTimeMs: sessionTimeMs)
    }

    public mutating func interrupt(at: Date, sessionTimeMs: Double?, reason: InterruptionReason) throws {
        try append(.interrupted, at: at, sessionTimeMs: sessionTimeMs, interruptionReason: reason)
    }

    public mutating func complete(at: Date, sessionTimeMs: Double?) throws {
        try append(.completed, at: at, sessionTimeMs: sessionTimeMs)
    }

    public mutating func abort(at: Date, sessionTimeMs: Double?, reason: AbortReason, safetyCriterion: SafetyStopCriterion? = nil) throws {
        if reason == .safetyStop, safetyCriterion == nil { throw SessionLifecycleError.missingReason(.aborted) }
        try append(.aborted, at: at, sessionTimeMs: sessionTimeMs, abortReason: reason, safetyCriterion: safetyCriterion)
    }

    private mutating func append(
        _ to: SessionPhase, at: Date, sessionTimeMs: Double?,
        interruptionReason: InterruptionReason? = nil, abortReason: AbortReason? = nil,
        safetyCriterion: SafetyStopCriterion? = nil
    ) throws {
        guard Self.isAllowed(from: phase, to: to) else {
            throw SessionLifecycleError.invalidTransition(from: phase, to: to)
        }
        events.append(SessionEvent(
            phase: to, at: at, sessionTimeMs: sessionTimeMs,
            interruptionReason: interruptionReason, abortReason: abortReason, safetyCriterion: safetyCriterion
        ))
    }
}
