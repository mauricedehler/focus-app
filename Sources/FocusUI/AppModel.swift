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
    public static func live() -> AppModel {
        do {
            return AppModel(repository: try FileSessionRepository.applicationSupport())
        } catch {
            let model = AppModel(repository: nil)
            model.loadError = error.localizedDescription
            return model
        }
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

    public func session(id: UUID) -> SessionRecord? {
        sessions.first { $0.id == id }
    }
}
