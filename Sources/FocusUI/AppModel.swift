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

    private let repository: (any SessionRepository)?

    public init(repository: (any SessionRepository)?, drillRegistry: DrillRegistry = DrillRegistry()) {
        self.repository = repository
        self.drillRegistry = drillRegistry
    }

    /// Production setup: local files in Application Support. Storage failure is shown, not hidden.
    /// Drills come from the shared `DrillCatalog`; an invalid catalog is a programming error and shown.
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

    /// Catalog drills in stable display order.
    public var drills: [DrillDefinition] {
        drillRegistry.drills.values.sorted { $0.id < $1.id }
    }

    public func load() {
        guard let repository else { return }
        do {
            userId = try repository.localUserId()
            let result = try repository.allSessions()
            sessions = result.sessions.reversed() // newest first for display
            unreadableFiles = result.unreadable
            loadError = nil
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
            try repository.save(session)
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
