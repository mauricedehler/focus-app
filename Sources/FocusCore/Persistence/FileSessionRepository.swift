import Foundation

/// Local-first persistence: one JSON file per session, raw trials included.
/// Plain files keep the data inspectable and exportable for later research analysis.
public struct FileSessionRepository: SessionRepository {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// `Application Support/FocusData` of the current app.
    public static func applicationSupport() throws -> FileSessionRepository {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return FileSessionRepository(directory: base.appendingPathComponent("FocusData", isDirectory: true))
    }

    private var sessionsDirectory: URL { directory.appendingPathComponent("sessions", isDirectory: true) }
    private var profileURL: URL { directory.appendingPathComponent("profile.json") }

    private func url(for id: UUID) -> URL {
        sessionsDirectory.appendingPathComponent("\(id.uuidString).json")
    }

    public func save(_ session: SessionRecord) throws {
        try FileManager.default.createDirectory(at: sessionsDirectory, withIntermediateDirectories: true)
        try FocusJSON.encoder().encode(session).write(to: url(for: session.id), options: Self.writeOptions)
    }

    /// Writes are atomic (temporary file, then rename): a crash mid-write leaves the previous valid file.
    public func delete(id: UUID) throws {
        let url = url(for: id)
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }

    public func session(id: UUID) throws -> SessionRecord? {
        let url = url(for: id)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try FocusJSON.decoder().decode(SessionRecord.self, from: Data(contentsOf: url))
    }

    public func allSessions() throws -> SessionLoadResult {
        guard FileManager.default.fileExists(atPath: sessionsDirectory.path) else {
            return SessionLoadResult(sessions: [], unreadable: [])
        }
        let urls = try FileManager.default.contentsOfDirectory(at: sessionsDirectory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        let decoder = FocusJSON.decoder()
        var sessions: [SessionRecord] = []
        var unreadable: [URL] = []
        for url in urls {
            // Other schema versions are reported as unreadable (no silent migration of raw data).
            if let data = try? Data(contentsOf: url), let s = try? decoder.decode(SessionRecord.self, from: data),
               s.schemaVersion == focusSchemaVersion {
                sessions.append(s)
            } else {
                unreadable.append(url)
            }
        }
        sessions.sort { $0.createdAt < $1.createdAt }
        return SessionLoadResult(sessions: sessions, unreadable: unreadable.sorted { $0.path < $1.path })
    }

    public func localUserId() throws -> UUID {
        if let data = try? Data(contentsOf: profileURL),
           let profile = try? FocusJSON.decoder().decode(LocalProfile.self, from: data) {
            return profile.userId
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let profile = LocalProfile(userId: UUID(), createdAt: .now)
        try FocusJSON.encoder().encode(profile).write(to: profileURL, options: Self.writeOptions)
        return profile.userId
    }

    private static var writeOptions: Data.WritingOptions {
        #if os(iOS)
        [.atomic, .completeFileProtection]
        #else
        [.atomic]
        #endif
    }
}

struct LocalProfile: Codable {
    var userId: UUID
    var createdAt: Date
}

/// Shared JSON settings: sorted keys for stable diffs, ISO 8601 dates with milliseconds
/// (plain `.iso8601` would drop sub-second precision).
public enum FocusJSON {
    static let dateStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    public static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(date.formatted(dateStyle))
        }
        return e
    }

    public static func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            try dateStyle.parse(decoder.singleValueContainer().decode(String.self))
        }
        return d
    }
}
