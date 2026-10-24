import Foundation
import CryptoKit
import Testing
@testable import FocusCore

/// Session Data Safety V1: trash, local event log, crash and failure handling, reinstall. Synthetic data only.
@Suite struct SessionDataSafetyTests {
    private let dir = FileManager.default.temporaryDirectory.appendingPathComponent("safety-\(UUID().uuidString)")
    /// A new instance per call = an app (re)start: nothing kept in memory.
    private var repo: FileSessionRepository { FileSessionRepository(directory: dir) }
    private var sessionsDir: URL { dir.appendingPathComponent("sessions") }
    private var trashDir: URL { dir.appendingPathComponent("trash") }

    private func session(_ id: UUID = UUID(), phase: SessionPhase, at t: Date = Fixtures.t0) throws -> SessionRecord {
        var s = SessionRecord(id: id, userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: t, appVersion: "test", device: Fixtures.device, timingClock: .machAbsoluteTime)
        if phase != .created { try s.lifecycle.run(at: t, sessionTimeMs: 0) }
        switch phase {
        case .interrupted: try s.lifecycle.interrupt(at: t.addingTimeInterval(5), sessionTimeMs: 5000, reason: .appBackgrounded)
        case .completed: try s.lifecycle.complete(at: t.addingTimeInterval(30), sessionTimeMs: 30000)
        case .aborted: try s.lifecycle.abort(at: t.addingTimeInterval(3), sessionTimeMs: 3000, reason: .userCancelled)
        default: break
        }
        return s
    }

    private func sha(_ url: URL) throws -> String {
        SHA256.hash(data: try Data(contentsOf: url)).map { String(format: "%02x", $0) }.joined()
    }

    /// SHA-256 of every file below `FocusData`, except the event log (which is expected to grow).
    private func snapshot() throws -> [String: String] {
        var result: [String: String] = [:]
        let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.isRegularFileKey])!
        for case let url as URL in e where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
            if url.lastPathComponent == "events.jsonl" { continue }
            result[url.path.replacingOccurrences(of: dir.path, with: "")] = try sha(url)
        }
        return result
    }

    private func file(_ id: UUID) -> URL { sessionsDir.appendingPathComponent("\(id.uuidString).json") }

    // 1 Moving an unfinished session into the trash: unchanged bytes, gone from the active list.
    @Test func discardMovesTheFileUnchanged() throws {
        let s = try session(phase: .interrupted)
        try repo.save(s)
        let before = try sha(file(s.id))
        let name = try repo.moveToTrash(id: s.id)
        #expect(name == "\(s.id.uuidString).json")
        #expect(!FileManager.default.fileExists(atPath: file(s.id).path))
        #expect(try sha(trashDir.appendingPathComponent(name)) == before)
        #expect(try repo.allSessions().sessions.isEmpty)
        #expect(try repo.trashedSessions().entries.map(\.session) == [s])
    }

    // 2 Restoring: unchanged bytes, offered again as unfinished.
    @Test func restoreBringsTheSessionBackUnchanged() throws {
        let s = try session(phase: .interrupted)
        try repo.save(s)
        let before = try sha(file(s.id))
        let name = try repo.moveToTrash(id: s.id)
        #expect(try repo.restoreFromTrash(fileName: name) == s.id)
        #expect(try sha(file(s.id)) == before)
        #expect(try repo.trashedSessions().entries.isEmpty)
        #expect(SessionRecoveryPolicy.unfinished(try repo.allSessions().sessions).map(\.id) == [s.id])
    }

    // 3 Permanent deletion only from the trash; no path outside the trash can be addressed.
    @Test func permanentDeletionOnlyForTrashEntries() throws {
        let keep = try session(phase: .completed)
        let gone = try session(phase: .interrupted)
        try repo.save(keep); try repo.save(gone)
        let name = try repo.moveToTrash(id: gone.id)
        for bad in ["../sessions/\(keep.id.uuidString).json", "", ".hidden.json", "x.txt"] {
            #expect(throws: SessionTrashError.invalidEntry(bad)) { try repo.deleteFromTrash(fileName: bad) }
        }
        try repo.deleteFromTrash(fileName: name)
        #expect(try repo.trashedSessions().entries.isEmpty)
        #expect(try repo.allSessions().sessions.map(\.id) == [keep.id])            // active session untouched
        #expect(throws: SessionTrashError.self) { try repo.deleteFromTrash(fileName: name) }   // already gone
    }

    // 4 Existing target files are never overwritten.
    @Test func existingTargetsAreNeverOverwritten() throws {
        let s = try session(phase: .interrupted)
        try repo.save(s)
        let first = try repo.moveToTrash(id: s.id)
        // The same id is discarded again later (e.g. after a restore elsewhere): kept side by side.
        var again = s
        try again.lifecycle.run(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 6000)
        try repo.save(again)
        let second = try repo.moveToTrash(id: s.id)
        #expect(first != second && second == "\(s.id.uuidString)~2.json")
        #expect(try repo.trashedSessions().entries.count == 2)
        // Restore while an active file with that id exists: refused, nothing changes.
        try repo.save(again)
        let before = try snapshot()
        #expect(throws: SessionTrashError.activeFileExists(s.id)) { try repo.restoreFromTrash(fileName: first) }
        #expect(try snapshot() == before)
    }

    // 5 Failed file operations leave everything where it was; wrong or unreadable files are not moved.
    @Test func failedOperationsChangeNothing() throws {
        let s = try session(phase: .interrupted)
        try repo.save(s)
        // The trash folder cannot be created (a file is in the way).
        try Data("x".utf8).write(to: trashDir)
        let before = try snapshot()
        #expect(throws: SessionTrashError.self) { try repo.moveToTrash(id: s.id) }
        #expect(try snapshot() == before)
        try FileManager.default.removeItem(at: trashDir)
        // A file whose content belongs to another session id is not moved.
        let other = try session(phase: .interrupted)
        try FocusJSON.encoder().encode(other).write(to: file(s.id))
        #expect(throws: SessionTrashError.idMismatch(expected: s.id, found: other.id)) { try repo.moveToTrash(id: s.id) }
        // An unreadable file is not moved either.
        try Data("{ kaputt".utf8).write(to: file(s.id))
        #expect(throws: SessionTrashError.unreadable(s.id)) { try repo.moveToTrash(id: s.id) }
        #expect(FileManager.default.fileExists(atPath: file(s.id).path))
        #expect(throws: SessionTrashError.notFound(UUID(uuidString: "00000000-0000-0000-0000-000000000009")!)) {
            try repo.moveToTrash(id: UUID(uuidString: "00000000-0000-0000-0000-000000000009")!)
        }
    }

    // 6 + 8 Crash during an operation, then restart: the file is in exactly one place, the outcome is reconstructed and
    // marked as reconstructed – never as observed.
    @Test func crashDuringOperationIsReconciledAtRestart() throws {
        let done = try session(phase: .interrupted)
        let notDone = try session(phase: .interrupted)
        try repo.save(done); try repo.save(notDone)
        let log = repo.eventLog
        let opDone = UUID(), opNotDone = UUID()
        try log.append([
            SessionLogEntry(at: Fixtures.t0, kind: .operationStarted, appVersion: "test", sessionId: done.id, operation: .discard, operationId: opDone),
            SessionLogEntry(at: Fixtures.t0, kind: .operationStarted, appVersion: "test", sessionId: notDone.id, operation: .discard, operationId: opNotDone),
        ])
        try repo.moveToTrash(id: done.id)          // the move happened, the app died before logging the result
        // Restart.
        let recorder = SessionEventRecorder(log: log, appVersion: "test")
        let r = repo
        recorder.appStarted(sessions: try r.allSessions().sessions, activeFiles: r.fileCounts().active, trash: r.fileCounts().trash,
                            location: { r.location(of: $0) }, now: Fixtures.t0.addingTimeInterval(100))
        let entries = log.read().entries
        let reconstructed = entries.filter { $0.source == .reconstructed }
        #expect(reconstructed.count == 2)
        #expect(reconstructed.first { $0.operationId == opDone }?.kind == .sessionDiscarded)
        #expect(reconstructed.first { $0.operationId == opNotDone }?.kind == .operationNotCompleted)
        #expect(r.location(of: done.id) == (active: false, inTrash: true))
        #expect(r.location(of: notDone.id) == (active: true, inTrash: false))
        let start = try #require(entries.last { $0.kind == .appStarted })
        #expect(start.counts == SessionLogEntry.Counts(activeFiles: 1, interrupted: 1, completed: 0, trash: 1))
        #expect(start.source == .observed)
        // A second restart does not reconstruct the same operations again.
        recorder.appStarted(sessions: [], activeFiles: 0, trash: 0, location: { r.location(of: $0) })
        #expect(log.read().entries.filter { $0.source == .reconstructed }.count == 2)
    }

    // 7 Event log cannot be written: data is unaffected, entries are kept and written later in order.
    @Test func eventLogFailureIsBufferedAndRetried() throws {
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("events.jsonl"), withIntermediateDirectories: true)
        let recorder = SessionEventRecorder(log: repo.eventLog, appVersion: "test")
        let s = try session(phase: .interrupted)
        try repo.save(s)                                           // data first – unaffected by the log
        recorder.sessionSaved(s)
        #expect(recorder.writeError != nil && recorder.pendingCount == 2)   // created + interrupted
        #expect(try repo.allSessions().sessions.map(\.id) == [s.id])
        try FileManager.default.removeItem(at: dir.appendingPathComponent("events.jsonl"))
        recorder.operation(.operationStarted, .discard, id: s.id, operationId: UUID(), drillId: nil)
        #expect(recorder.writeError == nil && recorder.pendingCount == 0)
        #expect(repo.eventLog.read().entries.map(\.kind) == [.sessionCreated, .sessionInterrupted, .operationStarted])
    }

    // A torn last line (crash while writing) is skipped and never swallows the next entry.
    @Test func tornLogLineDoesNotCorruptLaterEntries() throws {
        let log = repo.eventLog
        try log.append([SessionLogEntry(at: Fixtures.t0, kind: .appStarted, appVersion: "test")])
        let handle = try FileHandle(forWritingTo: log.url)
        try handle.seekToEnd(); try handle.write(contentsOf: Data("{\"at\":\"2026".utf8)); try handle.close()
        try log.append([SessionLogEntry(at: Fixtures.t0, kind: .sessionCreated, appVersion: "test")])
        let read = log.read()
        #expect(read.entries.map(\.kind) == [.appStarted, .sessionCreated] && read.damagedLines == 1)
    }

    // Lifecycle events are logged once: created, interrupted, resumed; no back-fill of sessions that existed at start.
    @Test func lifecycleEventsAreDerivedWithoutDuplicates() throws {
        let recorder = SessionEventRecorder(log: repo.eventLog, appVersion: "test")
        let old = try session(phase: .completed)
        recorder.appStarted(sessions: [old], activeFiles: 1, trash: 0, location: { _ in (true, false) })
        recorder.sessionSaved(old)                                                    // existing session: nothing
        var s = try session(phase: .created)
        recorder.sessionSaved(s)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0); recorder.sessionSaved(s)
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(4), sessionTimeMs: 4000, reason: .appBackgrounded)
        recorder.sessionSaved(s); recorder.sessionSaved(s)                           // repeated autosave
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(9), sessionTimeMs: 4000); recorder.sessionSaved(s)
        let kinds = repo.eventLog.read().entries.map(\.kind)
        #expect(kinds == [.appStarted, .sessionCreated, .sessionInterrupted, .sessionResumed])
        // Only metadata: no session content in the log.
        let text = try String(contentsOf: repo.eventLog.url, encoding: .utf8)
        #expect(!text.contains("userId") && !text.contains("device") && !text.contains("feedback"))
    }

    // 9 Reinstall = fresh instances on the existing folder: completed, unfinished and trashed sessions stay byte-identical.
    @Test func reinstallKeepsActiveAndTrashedSessionsUnchanged() throws {
        let completed = try session(phase: .completed)
        let unfinished = try session(phase: .interrupted)
        let trashed = try session(phase: .interrupted)
        for s in [completed, unfinished, trashed] { try repo.save(s) }
        try repo.moveToTrash(id: trashed.id)
        let before = try snapshot()
        for launch in 0..<3 {                                   // start, reinstall + start, another start
            let r = FileSessionRepository(directory: dir)
            let loaded = try r.allSessions()
            let recorder = SessionEventRecorder(log: r.eventLog, appVersion: "test-\(launch)")
            recorder.appStarted(sessions: loaded.sessions, activeFiles: r.fileCounts().active, trash: r.fileCounts().trash,
                                location: { r.location(of: $0) })
            #expect(Set(loaded.sessions.map(\.id)) == [completed.id, unfinished.id])
            #expect(SessionRecoveryPolicy.unfinished(loaded.sessions).map(\.id) == [unfinished.id])
            #expect(try r.trashedSessions().entries.map(\.session.id) == [trashed.id])
        }
        #expect(try snapshot() == before)
        #expect(repo.eventLog.read().entries.filter { $0.kind == .appStarted }.count == 3)
    }

    // Null-second sessions: never a completed training, also after "Beenden und speichern".
    @Test func zeroSecondSessionsNeverCountAsCompleted() throws {
        let s = try session(phase: .interrupted)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0.addingTimeInterval(60))
        #expect(SessionOutcome(ended) == .endedAfterAppExit && !SessionOutcome(ended).isRegularlyCompleted)
        #expect(SessionOutcome(s) == .unfinished)
        #expect(TrainingActivity.activeSeconds(ended) == 0)
        #expect(TrainingActivity.lastCompleted([s, ended]) == nil)
        let summary = TrainingActivity.summary([s, ended], range: .week, now: Fixtures.t0.addingTimeInterval(120))
        #expect(summary.sessions == 0)
        #expect(SessionOutcome(try session(phase: .aborted)) == .cancelled)
        #expect(SessionOutcome(try session(phase: .completed)).isRegularlyCompleted)
    }

    // UI and code guards: one permanent deletion path (trash entries only), confirmation required, no bulk deletion.
    @Test func noOtherDeletionPathAndNoBulkDeletion() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let files = FileManager.default.enumerator(at: root.appendingPathComponent("Sources"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        for f in files {
            let t = try String(contentsOf: f, encoding: .utf8)
            if f.lastPathComponent != "SessionTrash.swift" { #expect(!t.contains("removeItem("), "\(f.lastPathComponent) removes files") }
            #expect(!t.contains("Papierkorb leeren"), "\(f.lastPathComponent)")
        }
        let trashView = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Screens/TrashView.swift"), encoding: .utf8)
        #expect(trashView.contains(".alert(\"Session endgültig löschen?\"") && trashView.contains("Button(\"Endgültig löschen\", role: .destructive)"))
        let home = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Screens/HomeView.swift"), encoding: .utf8)
        #expect(home.contains("Button(\"In den Papierkorb\")") && !home.contains("Session endgültig löschen"))
        let model = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/AppModel.swift"), encoding: .utf8)
        // Visible state changes only after the file operation succeeded.
        let discard = model.components(separatedBy: "public func discardRecoveredSession")[1].components(separatedBy: "public func restoreFromTrash")[0]
        #expect(discard.range(of: "moveToTrash")!.lowerBound < discard.range(of: "recoverableSessions.removeAll")!.lowerBound)
        let profile = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Screens/TabScreens.swift"), encoding: .utf8)
        #expect(profile.contains("SectionLabel(text: \"Daten & Verlauf\")") && profile.contains("router.show(.trash)"))
    }

    /// The synthetic fixtures of `tools/reinstall-test.sh` decode with the current schema and have the expected phases.
    @Test func reinstallFixturesAreValidSyntheticSessions() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/reinstall")
        let r = FileSessionRepository(directory: root)
        let active = try r.allSessions()
        #expect(active.unreadable.isEmpty && active.sessions.count == 3)
        #expect(active.sessions.filter { $0.phase == .completed }.count == 1)
        #expect(SessionRecoveryPolicy.unfinished(active.sessions).count == 2)
        #expect(try r.trashedSessions().entries.count == 1)
        #expect(active.sessions.allSatisfy { $0.device.model == "synthetic" && $0.appVersion == "synthetic" })
    }
}

