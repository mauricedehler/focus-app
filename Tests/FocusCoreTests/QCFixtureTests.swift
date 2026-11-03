import Foundation
import Testing
@testable import FocusCore

/// DEBUG fixture mode (`FOCUS_QC_FIXTURE=v5-home`): release-excluded, isolated from real data, synthetic, reproducible.
@Suite struct QCFixtureTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private let reference = Date(timeIntervalSince1970: 1_800_000_000)

    private func temporaryRoot() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("qc-fixture-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Every line that mentions the fixture outside its own file sits inside `#if DEBUG`; the file itself is wrapped.
    @Test func fixtureModeIsNotAvailableInRelease() throws {
        let fixture = try text("Sources/FocusCore/QC/QCFixture.swift").trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(fixture.hasPrefix("#if DEBUG") && fixture.hasSuffix("#endif"))
        #expect(fixture.components(separatedBy: "#if").count - 1 == 1)          // one block, nothing escapes it
        for file in ["Sources/FocusUI/AppModel.swift", "Sources/FocusUI/Support/InstructionGate.swift", "App/FocusApp/FocusApp.swift",
                     "Sources/FocusUI/Navigation/RootView.swift", "Sources/FocusUI/Screens/TabScreens.swift",
                     "Sources/FocusCore/Persistence/DiagnosticRunStore.swift"] {
            var debugDepth: [Bool] = []
            for line in try text(file).components(separatedBy: "\n") {
                let t = line.trimmingCharacters(in: .whitespaces)
                if t.hasPrefix("#if") { debugDepth.append(t.contains("DEBUG")) } else if t.hasPrefix("#endif") { _ = debugDepth.popLast() }
                if t.contains("QCFixture") || t.contains("FOCUS_QC_FIXTURE") { #expect(debugDepth.contains(true), "\(file): \(t)") }
            }
        }
    }

    /// In fixture mode the real repository is never created: the fixture branch returns before `applicationSupport()`.
    @Test func fixtureBranchNeverOpensRealData() throws {
        let live = try text("Sources/FocusUI/AppModel.swift").components(separatedBy: "public static func live() -> AppModel {")[1]
            .components(separatedBy: "\n    }\n")[0]
        let branch = live.components(separatedBy: "if let name = QCFixture.requestedName() {")[1].components(separatedBy: "#endif")[0]
        #expect(branch.contains("fixture.seededRepository(referenceDay: .now)") && branch.contains("return model"))
        #expect(!branch.contains("applicationSupport()"))
        #expect(live.range(of: "QCFixture.requestedName()")!.lowerBound < live.range(of: "FileSessionRepository.applicationSupport()")!.lowerBound)
    }

    /// Seeding writes only into the isolated temporary directory; Application Support (real data) is unchanged.
    @Test func realDataStaysUntouched() throws {
        let appSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
        let realData = appSupport.appendingPathComponent("FocusData", isDirectory: true)
        func snapshot() -> [String: Date] {
            guard let e = FileManager.default.enumerator(at: realData, includingPropertiesForKeys: [.contentModificationDateKey]) else { return [:] }
            var result: [String: Date] = [:]
            for case let url as URL in e {
                result[url.path] = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            }
            return result
        }
        let before = snapshot()
        let tmp = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let repository = try QCFixture.v5Home.seededRepository(referenceDay: reference, temporaryRoot: tmp)
        _ = try repository.localUserId()
        #expect(snapshot() == before)
        #expect(repository.directory.path.hasPrefix(tmp.path) && repository.directory.path.contains("FocusQCFixture/v5-home"))
        #expect(!repository.directory.standardizedFileURL.path.hasPrefix(appSupport.standardizedFileURL.path))
    }

    /// Timing diagnostics never write into the real diagnostics directory in fixture mode: the store refuses (backstop),
    /// the tool is hidden and its route and autorun are disabled.
    @Test func fixtureModeNeverWritesRealDiagnostics() throws {
        let appSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
        let realDiagnostics = appSupport.appendingPathComponent("FocusData/diagnostics", isDirectory: true)
        let before = (try? FileManager.default.contentsOfDirectory(atPath: realDiagnostics.path)) ?? []
        #expect(throws: DiagnosticRunStoreError.disabledInQCFixture) {
            try DiagnosticRunStore.applicationSupport(environment: ["FOCUS_QC_FIXTURE": "v5-home"])
        }
        #expect(throws: DiagnosticRunStoreError.disabledInQCFixture) {     // also for unknown fixture names
            try DiagnosticRunStore.applicationSupport(environment: ["FOCUS_QC_FIXTURE": "nope"])
        }
        // Normal runs are unchanged: same location as before (nothing is written here).
        let normal = try DiagnosticRunStore.applicationSupport(environment: [:])
        #expect(normal.directory.standardizedFileURL == realDiagnostics.standardizedFileURL)
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: realDiagnostics.path)) ?? []) == before)

        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("router.path.isEmpty, QCFixture.requestedName() == nil {"))
        #expect(root.contains("if QCFixture.requestedName() == nil { TimingDiagnosticsView() }"))
        let tabs = try text("Sources/FocusUI/Screens/TabScreens.swift")
        let entry = tabs.components(separatedBy: "row(\"Timing-Diagnose\"")[0].components(separatedBy: "\n").suffix(3).joined()
        #expect(entry.contains("if QCFixture.requestedName() == nil {"))
        // The diagnostics controller still saves only through the guarded store (timing engine untouched).
        let controller = try text("Sources/FocusUI/Diagnostics/TimingDiagnosticsController.swift")
        #expect(controller.contains("try DiagnosticRunStore.applicationSupport().save(finished)") && !controller.contains("QCFixture"))
    }

    /// The fixture repository holds exactly the synthetic sessions (fixture user, fixture device, fixture ids).
    @Test func fixtureContainsOnlySyntheticData() throws {
        let tmp = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: tmp) }
        let repository = try QCFixture.v5Home.seededRepository(referenceDay: reference, temporaryRoot: tmp)
        let loaded = try repository.allSessions()
        #expect(loaded.unreadable.isEmpty)
        #expect(loaded.sessions.count == QCFixture.v5Home.entries.count)
        for s in loaded.sessions {
            #expect(s.userId == QCFixture.userId && s.device == QCFixture.device && s.appVersion == "qc-fixture")
            #expect(s.id.uuidString.hasPrefix("0C0C0C0C-0000-4000-8000-"))
            #expect(s.schemaVersion == focusSchemaVersion)
            #expect(s.trials.isEmpty)
        }
        // Real FocusCore semantics on synthetic data: last completed session is yesterday evening, one ended early.
        let calendar = Calendar.current
        let last = try #require(TrainingActivity.lastCompleted(loaded.sessions))
        #expect(calendar.isDate(last.createdAt, inSameDayAs: calendar.date(byAdding: .day, value: -1, to: reference)!))
        #expect(loaded.sessions.filter { $0.phase != .completed }.count == 1)
        // Every run starts in a new, empty directory (no leftovers from earlier runs, nothing deleted).
        try "stale".write(to: repository.directory.appendingPathComponent("sessions/stale.json"), atomically: true, encoding: .utf8)
        let again = try QCFixture.v5Home.seededRepository(referenceDay: reference, temporaryRoot: tmp)
        #expect(again.directory != repository.directory)
        #expect(try again.allSessions().unreadable.isEmpty && again.allSessions().sessions.count == QCFixture.v5Home.entries.count)
    }

    /// The variants drive the real Today's Focus logic to different suggestions (short and longest drill title).
    @Test func fixtureVariantsSuggestDifferentDrills() throws {
        let drills = DrillCatalog.all.filter { !DrillCatalog.breathworkDrillIds.contains($0.id) }
        func suggested(_ f: QCFixture) throws -> String? { TodaysFocus.suggestion(drills: drills, sessions: try f.sessions(referenceDay: reference))?.id }
        #expect(try suggested(.v5Home) == StroopClap.drillId)
        #expect(try suggested(.v5HomeLongTitle) == PeripheralAttention.drillId)
        #expect(try suggested(.v5HomeVOR) == VORCancellation.drillId)
        // V6/V7: together the fixtures cover all eleven possible suggestions; the empty history suggests the first drill.
        #expect(try suggested(.v6Saccades) == PreciseSaccades.drillId)
        #expect(try suggested(.v6Convergence) == Convergence.drillId)
        #expect(try suggested(.v6Stroop) == StroopClap.drillId)
        #expect(try suggested(.v6Pursuit) == SmoothPursuit.drillId)
        #expect(try suggested(.v7GazeStab) == GazeStabilization.drillId)
        #expect(try suggested(.v8Tongue) == TongueCircles.drillId)
        #expect(try suggested(.v9AntiSaccade) == AntiSaccades.drillId)
        #expect(try suggested(.v10BallControl) == NeuroBallControl.drillId)
        #expect(try suggested(.v11ThumbPinky) == ThumbPinkySwitch.drillId)
        #expect(try QCFixture.v6Empty.sessions(referenceDay: reference).isEmpty && suggested(.v6Empty) == PreciseSaccades.drillId)
        let covered = try Set([QCFixture.v6Saccades, .v6Convergence, .v5HomeLongTitle, .v6Stroop, .v5HomeVOR, .v6Pursuit,
                                .v7GazeStab, .v8Tongue, .v9AntiSaccade, .v10BallControl, .v11ThumbPinky].compactMap(suggested))
        #expect(covered == Set(drills.map(\.id)))
        for f in QCFixture.allCases {
            let s = try f.sessions(referenceDay: reference)
            #expect(s.allSatisfy { $0.userId == QCFixture.userId && $0.schemaVersion == focusSchemaVersion }, "\(f)")
            #expect(try FocusJSON.encoder().encode(s) == FocusJSON.encoder().encode(f.sessions(referenceDay: reference)), "\(f)")
        }
    }

    /// Same reference day → byte-identical session files; ids and dates never depend on the run.
    @Test func repeatedRunsAreReproducible() throws {
        let a = try QCFixture.v5Home.sessions(referenceDay: reference)
        let b = try QCFixture.v5Home.sessions(referenceDay: reference.addingTimeInterval(3600))   // later the same day
        #expect(try FocusJSON.encoder().encode(a) == FocusJSON.encoder().encode(b))

        let tmp1 = try temporaryRoot(), tmp2 = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: tmp1); try? FileManager.default.removeItem(at: tmp2) }
        let r1 = try QCFixture.v5Home.seededRepository(referenceDay: reference, temporaryRoot: tmp1)
        let r2 = try QCFixture.v5Home.seededRepository(referenceDay: reference, temporaryRoot: tmp2)
        for s in a {
            let f1 = r1.directory.appendingPathComponent("sessions/\(s.id.uuidString).json")
            let f2 = r2.directory.appendingPathComponent("sessions/\(s.id.uuidString).json")
            #expect(try Data(contentsOf: f1) == Data(contentsOf: f2))
        }
        // Buckets of the activity card are identical across runs.
        let bucketsA = TrainingActivity.buckets(a, range: .week, now: reference)
        let bucketsB = TrainingActivity.buckets(b, range: .week, now: reference)
        #expect(bucketsA == bucketsB && TrainingActivity.total(bucketsA) == 950)
    }
}
