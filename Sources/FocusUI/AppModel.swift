import Foundation
import Observation
import FocusCore

/// App-wide state for the UI. Owns no domain logic: it loads data through `SessionRepository`
/// and exposes it to views.
@MainActor
@Observable
public final class AppModel {
    public private(set) var sessions: [SessionRecord] = []
    public private(set) var unreadableFiles: [URL] = []
    public private(set) var loadError: String?
    public private(set) var userId: UUID?
    public let drillRegistry: DrillRegistry
    /// Sessions found unfinished at app start (process ended while they were active). Resolved by the user.
    public private(set) var recoverableSessions: [SessionRecord] = []
    /// Last background-save failure, if any (shown, never hidden).
    public private(set) var autosaveError: String?

    private let repository: (any SessionRepository)?
    /// All writes go through one serial queue, so a queued autosave can never overwrite a later final save.
    private let persistQueue = DispatchQueue(label: "focus.session-persistence", qos: .userInitiated)
    private var didCheckRecovery = false
    private var recoveryDetectedAt = Date.now

    public init(repository: (any SessionRepository)?, drillRegistry: DrillRegistry = DrillRegistry()) {
        self.repository = repository
        self.drillRegistry = drillRegistry
    }

    /// Production setup: local files in Application Support. Storage failure is shown, not hidden.
    /// Drills come from the active `DrillCatalog` (empty since the full neuro reset); an invalid catalog is a
    /// programming error and shown.
    public static func live() -> AppModel {
        var registry = DrillRegistry()
        var errors: [String] = []
        do {
            registry = try DrillCatalog.registry()
        } catch {
            errors.append("Drill-Katalog ungültig: \(error)")
        }
        var repository: (any SessionRepository)?
        do {
            repository = try FileSessionRepository.applicationSupport()
        } catch {
            errors.append(error.localizedDescription)
        }
        let model = AppModel(repository: repository, drillRegistry: registry)
        model.loadError = errors.isEmpty ? nil : errors.joined(separator: "\n")
        return model
    }

    /// Catalog drills in catalog order (drills outside the catalog last, by id).
    public var drills: [DrillDefinition] {
        let order = Dictionary(uniqueKeysWithValues: DrillCatalog.all.enumerated().map { ($1.id, $0) })
        return drillRegistry.drills.values.sorted { (order[$0.id] ?? .max, $0.id) < (order[$1.id] ?? .max, $1.id) }
    }

    public func load() {
        guard let repository else { return }
        do {
            userId = try repository.localUserId()
            let result = try repository.allSessions()
            // Only sessions of active drills are shown; retired sessions stay on disk untouched.
            sessions = SessionVisibility.visible(result.sessions, activeDrills: drillRegistry).reversed() // newest first
            unreadableFiles = result.unreadable
            loadError = nil
            if !didCheckRecovery {
                // Only at app start: nothing of this process is active yet.
                didCheckRecovery = true
                recoveryDetectedAt = .now
                recoverableSessions = SessionRecoveryPolicy.unfinished(sessions)
            }
        } catch {
            loadError = error.localizedDescription
        }
    }

    /// Persists a session (raw trials + analysis snapshot) and refreshes the list.
    /// Returns an error message instead of throwing so the UI can show it without losing the session.
    @discardableResult
    public func save(_ session: SessionRecord) -> String? {
        guard let repository else { return "Kein lokaler Speicher verfügbar." }
        do {
            // Waits for queued autosaves first, so this (final) state is written last.
            try persistQueue.sync { try repository.save(session) }
            load()
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    /// Persists the current state of an active session in the background (raw data first).
    /// Does not reload the session list. Writes are atomic; order is preserved by the serial queue.
    public func autosave(_ session: SessionRecord) {
        guard let repository else { return }
        persistQueue.async { [weak self] in
            do {
                try repository.save(session)
            } catch {
                let message = "Zwischenspeichern fehlgeschlagen: \(error.localizedDescription)"
                Task { @MainActor in self?.autosaveError = message }
            }
        }
    }

    // MARK: Recovery of unfinished sessions (no resume in V1)

    /// "Beenden und speichern": keeps all raw data, marks the session as not completed.
    @discardableResult
    public func endRecoveredSession(id: UUID) -> String? {
        guard let session = recoverableSessions.first(where: { $0.id == id }) else { return nil }
        do {
            let ended = try SessionRecoveryPolicy.endAsIncomplete(session, detectedAt: recoveryDetectedAt, now: .now)
            if let error = save(ended) { return error }
            recoverableSessions.removeAll { $0.id == id }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    /// "Verwerfen": permanently deletes the unfinished session file (user-confirmed).
    @discardableResult
    public func discardRecoveredSession(id: UUID) -> String? {
        guard let repository, recoverableSessions.contains(where: { $0.id == id }) else { return nil }
        do {
            try persistQueue.sync { try repository.delete(id: id) }
            recoverableSessions.removeAll { $0.id == id }
            load()
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    public var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    public func session(id: UUID) -> SessionRecord? {
        sessions.first { $0.id == id }
    }
}
