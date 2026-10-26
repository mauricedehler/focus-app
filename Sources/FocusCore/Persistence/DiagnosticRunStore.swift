import Foundation

/// Stores raw timing-diagnostic runs as JSON next to the session data (`FocusData/diagnostics`).
/// Kept separate from sessions: diagnostics are technical checks, not user training data.
public struct DiagnosticRunStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public static func applicationSupport(environment: [String: String] = ProcessInfo.processInfo.environment) throws -> DiagnosticRunStore {
        #if DEBUG
        // QC fixture runs never touch the real diagnostics directory (isolation backstop; the UI hides the tool too).
        if QCFixture.requestedName(environment: environment) != nil { throw DiagnosticRunStoreError.disabledInQCFixture }
        #endif
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return DiagnosticRunStore(directory: base.appendingPathComponent("FocusData/diagnostics", isDirectory: true))
    }

    /// Writes the run and returns the file URL (usable for export/sharing).
    @discardableResult
    public func save(_ run: TimingDiagnosticRun) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let stamp = run.startedAt.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false)
            .dateTimeSeparator(.standard).timeSeparator(.omitted))
        let url = directory.appendingPathComponent("timing-\(stamp)-\(run.id.uuidString.prefix(8)).json")
        try FocusJSON.encoder().encode(run).write(to: url, options: .atomic)
        return url
    }

    public func load(_ url: URL) throws -> TimingDiagnosticRun {
        try FocusJSON.decoder().decode(TimingDiagnosticRun.self, from: Data(contentsOf: url))
    }

    public func allRunURLs() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}

#if DEBUG
public enum DiagnosticRunStoreError: Error, Equatable {
    /// DEBUG QC fixture mode (`FOCUS_QC_FIXTURE`): timing diagnostics are disabled, nothing is written.
    case disabledInQCFixture
}
#endif
