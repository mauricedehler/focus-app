import Foundation

/// Storage boundary for sessions. The app talks only to this protocol, so a sync/backend
/// implementation can be added later without touching domain or UI code.
public protocol SessionRepository: Sendable {
    func save(_ session: SessionRecord) throws
    func session(id: UUID) throws -> SessionRecord?
    /// All sessions, oldest first, plus files that could not be decoded (never silently dropped).
    func allSessions() throws -> SessionLoadResult
    /// Stable anonymous local user id, created on first use. No account.
    func localUserId() throws -> UUID
    /// Permanently removes one session file (user-confirmed "Verwerfen" of an unfinished session).
    func delete(id: UUID) throws
}

public struct SessionLoadResult: Sendable {
    public var sessions: [SessionRecord]
    public var unreadable: [URL]

    public init(sessions: [SessionRecord], unreadable: [URL]) {
        self.sessions = sessions
        self.unreadable = unreadable
    }
}
