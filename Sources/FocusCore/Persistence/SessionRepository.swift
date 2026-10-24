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
    // Session Data Safety V1: "Verwerfen" moves a file unchanged into the trash; only trash entries can be deleted
    // permanently. There is no other way to remove a session file.
    @discardableResult func moveToTrash(id: UUID) throws -> String
    func trashedSessions() throws -> TrashLoadResult
    @discardableResult func restoreFromTrash(fileName: String) throws -> UUID
    func deleteFromTrash(fileName: String) throws
    func fileCounts() -> (active: Int, trash: Int)
    func location(of id: UUID) -> (active: Bool, inTrash: Bool)
    /// Local event log next to the sessions (`events.jsonl`).
    var eventLog: SessionEventLog { get }
}

public struct SessionLoadResult: Sendable {
    public var sessions: [SessionRecord]
    public var unreadable: [URL]

    public init(sessions: [SessionRecord], unreadable: [URL]) {
        self.sessions = sessions
        self.unreadable = unreadable
    }
}

/// Which stored sessions the app shows and analyzes: only sessions of drills that are currently active
/// (registered). Sessions of retired drills (e.g. before the full neuro reset) stay on disk unchanged —
/// no migration, no deletion, no re-analysis — and are simply not listed.
public enum SessionVisibility {
    public static func visible(_ sessions: [SessionRecord], activeDrills registry: DrillRegistry) -> [SessionRecord] {
        sessions.filter { session in session.drill.map { registry.drill(id: $0.drillId) != nil } ?? false }
    }
}
