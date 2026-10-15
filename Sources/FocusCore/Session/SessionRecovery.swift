import Foundation

/// Set when a session that was still active at its last save is found after an app restart and then ended.
/// Optional on `SessionRecord`, so older files decode unchanged.
public struct SessionRecovery: Codable, Sendable, Hashable {
    /// When the unfinished session was found (app start).
    public var detectedAt: Date
    /// Lifecycle phase at the last save before the process ended.
    public var lastPersistedPhase: SessionPhase
    /// When the user ended it ("Beenden und speichern" / "Neu starten").
    public var endedAt: Date

    public init(detectedAt: Date, lastPersistedPhase: SessionPhase, endedAt: Date) {
        self.detectedAt = detectedAt
        self.lastPersistedPhase = lastPersistedPhase
        self.endedAt = endedAt
    }
}

/// Recovery rules for sessions that did not end normally (process ended while active).
/// No resume in V1: timing and trial state cannot be restored reliably after a process restart.
public enum SessionRecoveryPolicy {
    /// Sessions whose last saved phase is not terminal (created / readiness / running / interrupted).
    public static func unfinished(_ sessions: [SessionRecord], excluding active: Set<UUID> = []) -> [SessionRecord] {
        sessions.filter { !$0.phase.isTerminal && !active.contains($0.id) }
    }

    /// Ends a recovered session without touching its raw data: no trial is added, changed or removed,
    /// no analysis is computed. The lifecycle gets `aborted(appTerminated)`; a primer gets outcome `.incomplete`.
    public static func endAsIncomplete(_ session: SessionRecord, detectedAt: Date, now: Date) throws -> SessionRecord {
        guard !session.phase.isTerminal else { throw SessionRecoveryError.alreadyEnded(session.phase) }
        var ended = session
        let lastPhase = session.phase
        try ended.lifecycle.abort(at: now, sessionTimeMs: nil, reason: .appTerminated)
        if var fixation = ended.fixation, fixation.outcome == nil {
            fixation.outcome = .incomplete
            ended.fixation = fixation
        }
        ended.recovery = SessionRecovery(detectedAt: detectedAt, lastPersistedPhase: lastPhase, endedAt: now)
        return ended
    }
}

public enum SessionRecoveryError: Error, Equatable {
    case alreadyEnded(SessionPhase)
}
