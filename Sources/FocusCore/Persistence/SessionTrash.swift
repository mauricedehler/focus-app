import Foundation

// Session Data Safety V1 – trash for discarded unfinished sessions.
//
// A discarded session file is moved unchanged (byte-identical) from `FocusData/sessions/` to `FocusData/trash/`.
// The move is a single rename on the same volume: after a crash the file is either still in `sessions/` or already
// in `trash/`, never in both and never half-written. Nothing is ever overwritten and nothing is deleted automatically.
// Only a file that is in the trash can be deleted permanently (explicit user confirmation in the UI).

public enum SessionTrashError: Error, Equatable, Sendable {
    /// No file for this session in the expected folder.
    case notFound(UUID)
    /// The file could not be decoded, so its identity cannot be verified – it is left untouched.
    case unreadable(UUID)
    /// The file's content belongs to another session id – it is left untouched.
    case idMismatch(expected: UUID, found: UUID)
    /// Restoring would overwrite an active session file with the same id.
    case activeFileExists(UUID)
    /// Not a plain file name inside the trash folder.
    case invalidEntry(String)
    /// The underlying file operation failed; the file is unchanged in its previous place.
    case fileOperationFailed(String)
}

extension SessionTrashError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .notFound: "Die Session-Datei wurde nicht gefunden. Es wurde nichts verändert."
        case .unreadable: "Die Session-Datei ist nicht lesbar und wurde nicht verschoben."
        case .idMismatch: "Die Datei gehört zu einer anderen Session und wurde nicht verschoben."
        case .activeFileExists: "Eine Session mit derselben Kennung ist bereits vorhanden. Es wurde nichts überschrieben."
        case .invalidEntry: "Ungültiger Papierkorb-Eintrag. Es wurde nichts verändert."
        case .fileOperationFailed(let message): "Die Datei konnte nicht verschoben werden (\(message)). Sie ist unverändert an ihrem bisherigen Ort."
        }
    }
}

/// One file in the trash. `fileName` is the entry's identity (usually `<id>.json`; a later discard of the same id gets
/// a suffix instead of overwriting).
public struct TrashEntry: Sendable, Hashable, Identifiable {
    public let fileName: String
    public let session: SessionRecord
    public var id: String { fileName }
}

public struct TrashLoadResult: Sendable {
    public var entries: [TrashEntry]
    /// Files in the trash that could not be decoded (listed, never removed automatically).
    public var unreadable: [String]
}

extension FileSessionRepository {
    var trashDirectory: URL { directory.appendingPathComponent("trash", isDirectory: true) }
    var activeDirectory: URL { directory.appendingPathComponent("sessions", isDirectory: true) }

    /// Moves `sessions/<id>.json` unchanged into the trash. Checks first that the file exists, decodes and belongs to
    /// `id`. Returns the trash file name.
    @discardableResult
    public func moveToTrash(id: UUID) throws -> String {
        let source = activeDirectory.appendingPathComponent("\(id.uuidString).json")
        guard FileManager.default.fileExists(atPath: source.path) else { throw SessionTrashError.notFound(id) }
        try verify(source, belongsTo: id)
        do {
            try FileManager.default.createDirectory(at: trashDirectory, withIntermediateDirectories: true)
        } catch {
            throw SessionTrashError.fileOperationFailed(error.localizedDescription)
        }
        let name = freeTrashName(for: id)
        do {
            // rename(2): atomic, and it fails instead of replacing an existing destination.
            try FileManager.default.moveItem(at: source, to: trashDirectory.appendingPathComponent(name))
        } catch {
            throw SessionTrashError.fileOperationFailed(error.localizedDescription)
        }
        return name
    }

    /// All sessions in the trash, newest first (by session creation).
    public func trashedSessions() throws -> TrashLoadResult {
        guard FileManager.default.fileExists(atPath: trashDirectory.path) else { return TrashLoadResult(entries: [], unreadable: []) }
        let names = try FileManager.default.contentsOfDirectory(atPath: trashDirectory.path).filter { $0.hasSuffix(".json") }.sorted()
        let decoder = FocusJSON.decoder()
        var entries: [TrashEntry] = []
        var unreadable: [String] = []
        for name in names {
            let url = trashDirectory.appendingPathComponent(name)
            if let data = try? Data(contentsOf: url), let s = try? decoder.decode(SessionRecord.self, from: data) {
                entries.append(TrashEntry(fileName: name, session: s))
            } else {
                unreadable.append(name)
            }
        }
        entries.sort { $0.session.createdAt > $1.session.createdAt }
        return TrashLoadResult(entries: entries, unreadable: unreadable)
    }

    /// Moves a trash entry back to `sessions/<id>.json`. Never overwrites an active file.
    @discardableResult
    public func restoreFromTrash(fileName: String) throws -> UUID {
        let source = try trashURL(fileName)
        guard let data = try? Data(contentsOf: source),
              let session = try? FocusJSON.decoder().decode(SessionRecord.self, from: data) else {
            throw SessionTrashError.unreadable(Self.idPrefix(fileName) ?? Self.unknownId)
        }
        if let expected = Self.idPrefix(fileName), expected != session.id {
            throw SessionTrashError.idMismatch(expected: expected, found: session.id)
        }
        let destination = activeDirectory.appendingPathComponent("\(session.id.uuidString).json")
        guard !FileManager.default.fileExists(atPath: destination.path) else { throw SessionTrashError.activeFileExists(session.id) }
        do {
            try FileManager.default.createDirectory(at: activeDirectory, withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: source, to: destination)
        } catch {
            throw SessionTrashError.fileOperationFailed(error.localizedDescription)
        }
        return session.id
    }

    /// Permanently removes one trash entry – the only way a session file is ever deleted.
    public func deleteFromTrash(fileName: String) throws {
        let url = try trashURL(fileName)
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw SessionTrashError.fileOperationFailed(error.localizedDescription)
        }
    }

    /// Number of session files in `sessions/` and `trash/` (all files, readable or not).
    public func fileCounts() -> (active: Int, trash: Int) {
        func count(_ dir: URL) -> Int {
            ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).filter { $0.hasSuffix(".json") }.count
        }
        return (count(activeDirectory), count(trashDirectory))
    }

    /// Where a session file currently is (for reconciling an operation interrupted by a crash).
    public func location(of id: UUID) -> (active: Bool, inTrash: Bool) {
        let active = FileManager.default.fileExists(atPath: activeDirectory.appendingPathComponent("\(id.uuidString).json").path)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: trashDirectory.path)) ?? []
        return (active, names.contains { Self.idPrefix($0) == id })
    }

    // MARK: Helpers

    private func verify(_ url: URL, belongsTo id: UUID) throws {
        guard let data = try? Data(contentsOf: url), let s = try? FocusJSON.decoder().decode(SessionRecord.self, from: data) else {
            throw SessionTrashError.unreadable(id)
        }
        guard s.id == id else { throw SessionTrashError.idMismatch(expected: id, found: s.id) }
    }

    /// `<id>.json`, or `<id>~2.json`, `<id>~3.json` … if that name is taken (no overwrite).
    private func freeTrashName(for id: UUID) -> String {
        var name = "\(id.uuidString).json"
        var n = 2
        while FileManager.default.fileExists(atPath: trashDirectory.appendingPathComponent(name).path) {
            name = "\(id.uuidString)~\(n).json"
            n += 1
        }
        return name
    }

    private func trashURL(_ fileName: String) throws -> URL {
        guard !fileName.isEmpty, !fileName.contains("/"), !fileName.hasPrefix("."), fileName.hasSuffix(".json") else {
            throw SessionTrashError.invalidEntry(fileName)
        }
        let url = trashDirectory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw SessionTrashError.notFound(Self.idPrefix(fileName) ?? Self.unknownId)
        }
        return url
    }

    static let unknownId = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    /// Session id encoded in a trash file name (`<id>.json` or `<id>~n.json`).
    static func idPrefix(_ fileName: String) -> UUID? {
        UUID(uuidString: String(fileName.prefix(36)))
    }
}
