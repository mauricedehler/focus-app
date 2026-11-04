import Foundation
import Observation
import FocusCore

/// App-wide state for the UI. Owns no domain logic: it loads data through `SessionRepository`
/// and exposes it to views.
@MainActor
@Observable
public final class AppModel {
    public private(set) var sessions: [SessionRecord] = [] {
        didSet { weekActivityCache = nil; periodActivityCache = [:]; firstActivityCache = nil }   // new or changed sessions recompute
    }
    /// Stored sessions of retired drills (hidden everywhere else, kept on disk). Read only by the Progress tab's attention-test
    /// card, so earlier measurements are never shown as missing (04.11.2026). Never counted as training activity.
    public private(set) var retiredSessions: [SessionRecord] = []
    public private(set) var unreadableFiles: [URL] = []
    public private(set) var loadError: String?
    public private(set) var userId: UUID?
    public let drillRegistry: DrillRegistry
    /// Sessions found unfinished at app start (process ended while they were active). Resolved by the user.
    public private(set) var recoverableSessions: [SessionRecord] = []
    /// Last background-save failure, if any (shown, never hidden).
    public private(set) var autosaveError: String?
    /// Session Data Safety V1: discarded sessions (moved unchanged into `FocusData/trash/`).
    public private(set) var trash: [TrashEntry] = []
    public private(set) var trashUnreadable: [String] = []
    /// Last event-log write failure (data operations are never blocked by it).
    public private(set) var eventLogError: String?

    private let repository: (any SessionRepository)?
    /// All writes go through one serial queue, so a queued autosave can never overwrite a later final save.
    private let persistQueue = DispatchQueue(label: "focus.session-persistence", qos: .userInitiated)
    private var didCheckRecovery = false
    private var recoveryDetectedAt = Date.now
    private let events: SessionEventRecorder?

    public init(repository: (any SessionRepository)?, drillRegistry: DrillRegistry = DrillRegistry()) {
        self.repository = repository
        self.drillRegistry = drillRegistry
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
        events = repository.map { SessionEventRecorder(log: $0.eventLog, appVersion: version) }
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
        #if DEBUG
        // Visual QC only (`FOCUS_QC_FIXTURE=v5-home`): an isolated temporary data directory seeded with synthetic
        // sessions. The real repository is never created in this mode, so real data is neither read nor written.
        if let name = QCFixture.requestedName() {
            do {
                guard let fixture = QCFixture(rawValue: name) else { throw QCFixtureError.unknown(name) }
                repository = try fixture.seededRepository(referenceDay: .now)
            } catch {
                errors.append("QC-Fixture: \(error)")
            }
            let model = AppModel(repository: repository, drillRegistry: registry)
            model.loadError = errors.isEmpty ? nil : errors.joined(separator: "\n")
            return model
        }
        #endif
        do {
            repository = try FileSessionRepository.applicationSupport()
        } catch {
            errors.append(error.localizedDescription)
        }
        let model = AppModel(repository: repository, drillRegistry: registry)
        model.loadError = errors.isEmpty ? nil : errors.joined(separator: "\n")
        return model
    }

    /// Training drills in catalog order (drills outside the catalog last, by id). Breathwork is not part of it.
    public var drills: [DrillDefinition] {
        let order = Dictionary(uniqueKeysWithValues: DrillCatalog.all.enumerated().map { ($1.id, $0) })
        return drillRegistry.drills.values.filter { !DrillCatalog.breathworkDrillIds.contains($0.id) }
            .sorted { (order[$0.id] ?? .max, $0.id) < (order[$1.id] ?? .max, $1.id) }
    }

    /// Breathwork drills (Breathwork tab only).
    public var breathworkDrills: [DrillDefinition] { DrillCatalog.breathworkDrills(in: drillRegistry) }

    public func load() {
        guard let repository else { return }
        do {
            userId = try repository.localUserId()
            let result = try repository.allSessions()
            // Only sessions of active drills are shown; retired sessions stay on disk untouched.
            sessions = SessionVisibility.visible(result.sessions, activeDrills: drillRegistry).reversed() // newest first
            let visibleIds = Set(sessions.map(\.id))
            retiredSessions = result.sessions.filter { !visibleIds.contains($0.id) }
            unreadableFiles = result.unreadable
            loadError = nil
            if !didCheckRecovery {
                // Only at app start: nothing of this process is active yet.
                didCheckRecovery = true
                recoveryDetectedAt = .now
                recoverableSessions = SessionRecoveryPolicy.unfinished(sessions)
                let counts = repository.fileCounts()
                events?.appStarted(sessions: result.sessions, activeFiles: counts.active, trash: counts.trash,
                                   location: { repository.location(of: $0) })
                eventLogError = events?.writeError
            }
            loadTrash()
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func loadTrash() {
        guard let repository else { return }
        if let result = try? repository.trashedSessions() {
            trash = result.entries
            trashUnreadable = result.unreadable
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
            events?.sessionSaved(session)
            eventLogError = events?.writeError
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
        let events = events
        persistQueue.async { [weak self] in
            do {
                try repository.save(session)
                events?.sessionSaved(session)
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

    // MARK: Trash (Session Data Safety V1)
    //
    // Order of every operation: log the start → do the file operation → only on success change the visible state and
    // log the result. A crash in between is reconciled at the next start (`SessionEventDerivation.reconcile`).

    /// "In den Papierkorb": moves the unfinished session file unchanged into the trash (no permanent deletion).
    @discardableResult
    public func discardRecoveredSession(id: UUID) -> String? {
        guard let repository, let session = recoverableSessions.first(where: { $0.id == id }) else { return nil }
        let op = UUID()
        events?.operation(.operationStarted, .discard, id: id, operationId: op, drillId: session.drill?.drillId)
        do {
            try persistQueue.sync { _ = try repository.moveToTrash(id: id) }
        } catch {
            events?.operation(.operationFailed, .discard, id: id, operationId: op, drillId: session.drill?.drillId)
            eventLogError = events?.writeError
            return error.localizedDescription
        }
        recoverableSessions.removeAll { $0.id == id }
        events?.operation(.sessionDiscarded, .discard, id: id, operationId: op, drillId: session.drill?.drillId)
        eventLogError = events?.writeError
        load()
        return nil
    }

    /// Moves a trash entry back. An unfinished session is offered again as "Nicht abgeschlossen"; a completed one
    /// appears in the history as before.
    @discardableResult
    public func restoreFromTrash(_ entry: TrashEntry) -> String? {
        guard let repository else { return "Kein lokaler Speicher verfügbar." }
        let id = entry.session.id
        let op = UUID()
        events?.operation(.operationStarted, .restore, id: id, operationId: op, drillId: entry.session.drill?.drillId)
        do {
            try persistQueue.sync { _ = try repository.restoreFromTrash(fileName: entry.fileName) }
        } catch {
            events?.operation(.operationFailed, .restore, id: id, operationId: op, drillId: entry.session.drill?.drillId)
            eventLogError = events?.writeError
            return error.localizedDescription
        }
        events?.markLogged(entry.session)
        events?.operation(.sessionRestored, .restore, id: id, operationId: op, drillId: entry.session.drill?.drillId)
        eventLogError = events?.writeError
        load()
        if let restored = sessions.first(where: { $0.id == id }), !restored.phase.isTerminal,
           !recoverableSessions.contains(where: { $0.id == id }) {
            recoverableSessions.append(restored)
        }
        return nil
    }

    /// Permanently deletes one trash entry (explicitly confirmed in the UI). The only permanent deletion.
    @discardableResult
    public func deletePermanently(_ entry: TrashEntry) -> String? {
        guard let repository else { return "Kein lokaler Speicher verfügbar." }
        let id = entry.session.id
        let op = UUID()
        events?.operation(.operationStarted, .deletePermanently, id: id, operationId: op, drillId: entry.session.drill?.drillId)
        do {
            try persistQueue.sync { try repository.deleteFromTrash(fileName: entry.fileName) }
        } catch {
            events?.operation(.operationFailed, .deletePermanently, id: id, operationId: op, drillId: entry.session.drill?.drillId)
            eventLogError = events?.writeError
            return error.localizedDescription
        }
        events?.operation(.sessionDeletedPermanently, .deletePermanently, id: id, operationId: op, drillId: entry.session.drill?.drillId)
        eventLogError = events?.writeError
        loadTrash()
        return nil
    }

    public var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    public func session(id: UUID) -> SessionRecord? {
        sessions.first { $0.id == id }
    }

    // MARK: Home V7.4 activity

    /// Aggregated once per set of sessions, local day and time zone (not on every SwiftUI render). Any change of
    /// `sessions` clears it; a new day, a new week or a time-zone change gives a different key.
    @ObservationIgnored private var weekActivityCache: (day: Date, timeZone: TimeZone, value: WeekActivity)?

    public func weekActivity(now: Date = .now, calendar: Calendar = .current) -> WeekActivity {
        let day = calendar.startOfDay(for: now)
        if let cache = weekActivityCache, cache.day == day, cache.timeZone == calendar.timeZone { return cache.value }
        let value = WeekActivity(sessions, now: now, calendar: calendar)
        weekActivityCache = (day, calendar.timeZone, value)
        return value
    }

    // MARK: V8 calendar periods (Progress tab)

    private struct PeriodKey: Hashable { let period: CalendarPeriod; let day: Date; let timeZone: TimeZone }
    /// Per period, local day and time zone; cleared with every change of `sessions`. Bounded: periods are few.
    @ObservationIgnored private var periodActivityCache: [PeriodKey: PeriodActivity] = [:]
    @ObservationIgnored private var firstActivityCache: Date??

    public func periodActivity(_ period: CalendarPeriod, now: Date = .now, calendar: Calendar = .current) -> PeriodActivity {
        let key = PeriodKey(period: period, day: calendar.startOfDay(for: now), timeZone: calendar.timeZone)
        if let cached = periodActivityCache[key] { return cached }
        if periodActivityCache.count > 48 { periodActivityCache.removeAll() }
        let value = PeriodActivity(sessions, period: period, now: now, calendar: calendar)
        periodActivityCache[key] = value
        return value
    }

    /// Lower bound of the period navigation (first stored session with time or a regular completion).
    public var firstActivity: Date? {
        if let cached = firstActivityCache { return cached }
        let value = PeriodActivity.firstActivity(sessions)
        firstActivityCache = .some(value)
        return value
    }
}

#if DEBUG
/// A requested QC fixture that does not exist: the app starts without data (and says so) instead of touching real data.
enum QCFixtureError: Error, CustomStringConvertible {
    case unknown(String)
    var description: String { "Unbekannte Fixture „\(self.name)“" }
    private var name: String { switch self { case .unknown(let n): n } }
}
#endif
