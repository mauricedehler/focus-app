import Foundation

// Session Data Safety V1 – local event log (`FocusData/events.jsonl`, one JSON object per line, append-only).
//
// Only metadata: time, event, session id, drill id, app version, and at app start four file counts. No content, no
// self-report, no measurements, nothing personal beyond the anonymous session id. Never sent anywhere.
//
// Every entry says where it comes from: `observed` (this app saw it happen) or `reconstructed` (inferred afterwards,
// e.g. the outcome of an operation interrupted by a crash). Existing sessions are not back-filled.
//
// Failure behaviour: data operations never depend on the log. If an entry cannot be written it stays in memory, is
// retried with the next write, and the error is shown. A torn last line (crash during a write) is skipped when
// reading and never merged with the next entry.

public struct SessionLogEntry: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable {
        case appStarted
        case sessionCreated, sessionInterrupted, sessionResumed
        case sessionDiscarded, sessionRestored, sessionDeletedPermanently
        /// Written before a trash operation, so a crash in between can be detected and reconciled at the next start.
        case operationStarted
        /// The operation failed and left the file where it was.
        case operationFailed
        /// Reconstructed at start: an operation was started but its end was never logged, and the file is still in
        /// its original place.
        case operationNotCompleted
    }

    public enum Source: String, Codable, Sendable { case observed, reconstructed }
    public enum Operation: String, Codable, Sendable { case discard, restore, deletePermanently }

    public struct Counts: Codable, Sendable, Equatable {
        public var activeFiles: Int
        public var interrupted: Int
        public var completed: Int
        public var trash: Int
        public init(activeFiles: Int, interrupted: Int, completed: Int, trash: Int) {
            self.activeFiles = activeFiles; self.interrupted = interrupted; self.completed = completed; self.trash = trash
        }
    }

    public var at: Date
    public var kind: Kind
    public var source: Source
    public var appVersion: String
    public var sessionId: UUID?
    public var drillId: String?
    public var operation: Operation?
    public var operationId: UUID?
    public var counts: Counts?

    public init(at: Date, kind: Kind, source: Source = .observed, appVersion: String, sessionId: UUID? = nil, drillId: String? = nil,
                operation: Operation? = nil, operationId: UUID? = nil, counts: Counts? = nil) {
        self.at = at; self.kind = kind; self.source = source; self.appVersion = appVersion; self.sessionId = sessionId
        self.drillId = drillId; self.operation = operation; self.operationId = operationId; self.counts = counts
    }
}

/// The log file itself.
public struct SessionEventLog: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public static func inFocusData(_ directory: URL) -> SessionEventLog {
        SessionEventLog(url: directory.appendingPathComponent("events.jsonl"))
    }

    public func append(_ entries: [SessionLogEntry]) throws {
        guard !entries.isEmpty else { return }
        let encoder = FocusJSON.encoder()
        encoder.outputFormatting = [.sortedKeys]                      // one line per entry
        var payload = Data()
        for entry in entries {
            payload.append(try encoder.encode(entry))
            payload.append(0x0A)
        }
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !fm.fileExists(atPath: url.path) {
            try payload.write(to: url, options: Self.createOptions)
            return
        }
        let handle = try FileHandle(forUpdating: url)
        defer { try? handle.close() }
        let end = try handle.seekToEnd()
        if end > 0 {
            // A torn last line (crash during a write) must not swallow the new entry: start on a fresh line.
            try handle.seek(toOffset: end - 1)
            if handle.readData(ofLength: 1) != Data([0x0A]) { payload.insert(0x0A, at: 0) }
            try handle.seekToEnd()
        }
        try handle.write(contentsOf: payload)
        try handle.synchronize()
    }

    /// All readable entries in file order, plus the number of lines that could not be decoded.
    public func read() -> (entries: [SessionLogEntry], damagedLines: Int) {
        guard let data = try? Data(contentsOf: url) else { return ([], 0) }
        let decoder = FocusJSON.decoder()
        var entries: [SessionLogEntry] = []
        var damaged = 0
        for line in data.split(separator: 0x0A, omittingEmptySubsequences: true) {
            if let e = try? decoder.decode(SessionLogEntry.self, from: Data(line)) { entries.append(e) } else { damaged += 1 }
        }
        return (entries, damaged)
    }

    private static var createOptions: Data.WritingOptions {
        #if os(iOS)
        [.atomic, .completeFileProtection]
        #else
        [.atomic]
        #endif
    }
}

/// Derives observed lifecycle events from what a session save contains: only lifecycle events added since the last
/// logged state of this session (no duplicates on repeated autosaves, no back-fill of old sessions).
public enum SessionEventDerivation {
    public static func newEntries(for session: SessionRecord, alreadyLogged: Int, appVersion: String) -> [SessionLogEntry] {
        let events = session.lifecycle.events
        guard alreadyLogged < events.count else { return [] }
        var result: [SessionLogEntry] = []
        for i in alreadyLogged..<events.count {
            let e = events[i]
            let kind: SessionLogEntry.Kind?
            switch e.phase {
            case .created: kind = .sessionCreated
            case .interrupted: kind = .sessionInterrupted
            case .running: kind = (i > 0 && events[i - 1].phase == .interrupted) ? .sessionResumed : nil
            default: kind = nil
            }
            if let kind {
                result.append(SessionLogEntry(at: e.at, kind: kind, appVersion: appVersion, sessionId: session.id,
                                              drillId: session.drill?.drillId))
            }
        }
        return result
    }

    /// Counts for the app-start entry.
    public static func counts(sessions: [SessionRecord], activeFiles: Int, trash: Int) -> SessionLogEntry.Counts {
        SessionLogEntry.Counts(activeFiles: activeFiles,
                               interrupted: sessions.filter { !$0.phase.isTerminal }.count,
                               completed: sessions.filter { $0.phase == .completed }.count,
                               trash: trash)
    }

    /// Operations whose start was logged but whose end was not (crash in between). The outcome is reconstructed from
    /// where the file is now – marked `reconstructed`, never as observed.
    public static func reconcile(_ entries: [SessionLogEntry], location: (UUID) -> (active: Bool, inTrash: Bool),
                                 now: Date, appVersion: String) -> [SessionLogEntry] {
        let finished = Set(entries.filter { $0.kind != .operationStarted }.compactMap(\.operationId))
        return entries.filter { $0.kind == .operationStarted }.compactMap { start in
            guard let opId = start.operationId, !finished.contains(opId), let id = start.sessionId, let op = start.operation else { return nil }
            let where_ = location(id)
            let done: Bool
            switch op {
            case .discard: done = where_.inTrash && !where_.active
            case .restore: done = where_.active
            case .deletePermanently: done = !where_.inTrash
            }
            let kind: SessionLogEntry.Kind = done
                ? (op == .discard ? .sessionDiscarded : op == .restore ? .sessionRestored : .sessionDeletedPermanently)
                : .operationNotCompleted
            return SessionLogEntry(at: now, kind: kind, source: .reconstructed, appVersion: appVersion, sessionId: id,
                                   drillId: start.drillId, operation: op, operationId: opId)
        }
    }
}

/// Thread-safe writer used by the app: remembers per session how many lifecycle events are logged, buffers entries
/// that could not be written and retries them, and exposes the last write error.
public final class SessionEventRecorder: @unchecked Sendable {
    private let log: SessionEventLog
    private let appVersion: String
    private let lock = NSLock()
    private var logged: [UUID: Int] = [:]
    private var pending: [SessionLogEntry] = []
    private var lastError: String?

    public init(log: SessionEventLog, appVersion: String) {
        self.log = log
        self.appVersion = appVersion
    }

    /// Entries not yet written (after a failure).
    public var pendingCount: Int { lock.withLock { pending.count } }
    public var writeError: String? { lock.withLock { lastError } }

    /// At app start: existing sessions count as already logged (no back-fill), reconcile interrupted operations and
    /// write the app-start entry with the file counts.
    public func appStarted(sessions: [SessionRecord], activeFiles: Int, trash: Int,
                           location: (UUID) -> (active: Bool, inTrash: Bool), now: Date = .now) {
        lock.withLock { for s in sessions { logged[s.id] = s.lifecycle.events.count } }
        let existing = log.read().entries
        var entries = SessionEventDerivation.reconcile(existing, location: location, now: now, appVersion: appVersion)
        entries.append(SessionLogEntry(at: now, kind: .appStarted, appVersion: appVersion,
                                       counts: SessionEventDerivation.counts(sessions: sessions, activeFiles: activeFiles, trash: trash)))
        write(entries)
    }

    /// After a session was saved: log new lifecycle events (created / interrupted / resumed).
    public func sessionSaved(_ session: SessionRecord) {
        let entries: [SessionLogEntry] = lock.withLock {
            let done = logged[session.id] ?? 0
            let new = SessionEventDerivation.newEntries(for: session, alreadyLogged: done, appVersion: appVersion)
            logged[session.id] = max(done, session.lifecycle.events.count)
            return new
        }
        write(entries)
    }

    public func operation(_ kind: SessionLogEntry.Kind, _ op: SessionLogEntry.Operation, id: UUID, operationId: UUID,
                          drillId: String?, now: Date = .now) {
        write([SessionLogEntry(at: now, kind: kind, appVersion: appVersion, sessionId: id, drillId: drillId,
                               operation: op, operationId: operationId)])
    }

    /// A restored session's events are already in its file; they are not logged again.
    public func markLogged(_ session: SessionRecord) {
        lock.withLock { logged[session.id] = max(logged[session.id] ?? 0, session.lifecycle.events.count) }
    }

    private func write(_ entries: [SessionLogEntry]) {
        lock.withLock {
            let batch = pending + entries
            guard !batch.isEmpty else { return }
            do {
                try log.append(batch)
                pending = []
                lastError = nil
            } catch {
                pending = batch
                lastError = "Ereignisprotokoll konnte nicht geschrieben werden (\(error.localizedDescription)). "
                    + "Deine Sessions sind davon nicht betroffen; das Protokoll wird beim nächsten Vorgang erneut geschrieben."
            }
        }
    }
}

/// How a session ended, for clear status texts. Derived only from stored fields; changes nothing.
public enum SessionOutcome: Equatable, Sendable {
    case completed
    /// Last saved phase not terminal (app ended during the session) – not completed.
    case unfinished
    /// Ended via "Beenden und speichern" after the app had ended – not regularly completed.
    case endedAfterAppExit
    case cancelled
    case safetyStop
    case aborted

    public init(_ s: SessionRecord) {
        switch s.phase {
        case .completed: self = .completed
        case .aborted:
            if s.recovery != nil { self = .endedAfterAppExit; return }
            switch s.lifecycle.abortReason {
            case .userCancelled: self = .cancelled
            case .safetyStop: self = .safetyStop
            default: self = .aborted
            }
        default: self = .unfinished
        }
    }

    /// Only a regularly completed session counts as a completed training.
    public var isRegularlyCompleted: Bool { self == .completed }
}
