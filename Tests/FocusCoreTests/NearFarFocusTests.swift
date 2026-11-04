import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 02 – variant Near-Far Focus under the unchanged drill id: protocol, clock-free engine (switches, pauses,
/// abort, exactly one gong, late cues), record, autosave/recovery, backward compatibility, history, texts.
@Suite struct NearFarFocusTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static func run(_ e: inout NearFarEngine, from: Double = 0, until: Double, step: Double = 8.33) -> [NearFarEngineEvent] {
        var out: [NearFarEngineEvent] = []
        var t = from
        while t <= until { out += e.tick(atMs: t); t += step }
        return out
    }

    // MARK: Protocol

    @Test func protocolMatchesTheSpecAndDrillIdIsUnchanged() {
        #expect(Convergence.drillId == "neuro-convergence")
        #expect(ConvergenceVariant.allCases.map(\.rawValue) == ["convergence", "near-far"])
        let c = NearFarConfiguration()
        #expect(c.preparationSeconds == 5 && c.cycles == 6 && c.nearSeconds == 10 && c.farSeconds == 10)
        #expect(c.trainingDurationMs == 120_000 && c.phaseCount == 12 && c.protocolVersion == 1)
        #expect((0..<12).map(c.phase(atIndex:)) == Array(repeating: [NearFarPhase.near, .far], count: 6).flatMap { $0 })
        #expect(c.phaseIndex(atTrainingMs: 0) == 0 && c.phaseIndex(atTrainingMs: 9_999) == 0 && c.phaseIndex(atTrainingMs: 10_000) == 1)
        #expect(c.phaseIndex(atTrainingMs: 119_999) == 11 && c.phaseIndex(atTrainingMs: 500_000) == 11)
        #expect(c.phaseStartMs(5) == 50_000 && c.phaseDurationMs(5) == 10_000)
    }

    // MARK: Engine

    @Test func fullRunHasElevenSwitchesOneGongAndNoDoubleEvents() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        let events = Self.run(&e, until: 130_000)
        #expect(events.compactMap { if case .preparationCountdown(let n) = $0 { n } else { nil } } == [5, 4, 3, 2, 1])
        #expect(events.filter { $0 == .trainingStarted }.count == 1)
        #expect(events.compactMap { if case .phaseChanged(let i) = $0 { i } else { nil } } == Array(1...11))
        #expect(events.filter { $0 == .audio(.switchSignal) }.count == 11 && e.switchSignals == 11 && e.skippedLateSignals == 0)
        #expect(events.filter { $0 == .finished }.count == 1 && events.filter { $0 == .audio(.completionGong) }.count == 1)
        #expect(e.audioCues == [.completionGong] && e.isFinished)
        #expect(Self.run(&e, from: 130_000, until: 200_000).isEmpty)       // nothing after the end
        #expect(e.trainingActiveMs(atMs: 200_000) == 120_000)
    }

    @Test func endIsExactlyAfterPreparationPlusTraining() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        _ = e.tick(atMs: 124_999)
        #expect(!e.isFinished)
        #expect(e.tick(atMs: 125_000).contains(.finished))
    }

    @Test func pauseFreezesThePhaseAndShiftsTheEnd() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        _ = Self.run(&e, until: 22_000)                                      // training 17 s → phase 1 (far)
        e.pause(atMs: 22_000)
        let paused = e.frame(atMs: 40_000)
        #expect(paused.stage == .paused && paused.phaseIndex == 1 && paused.trainingMs == 17_000 && paused.phaseRemainingSeconds == 3)
        #expect(e.tick(atMs: 40_000).isEmpty)
        e.resume(atMs: 40_000)
        #expect(e.frame(atMs: 40_000).phaseIndex == 1 && e.frame(atMs: 40_000).trainingMs == 17_000)
        // The next switch comes 3 s of active time later (no phase shortened), the end 18 s later.
        #expect(!e.tick(atMs: 42_999).contains(.phaseChanged(2)))
        #expect(e.tick(atMs: 43_000).contains(.phaseChanged(2)))
        _ = Self.run(&e, from: 43_000, until: 142_999)
        #expect(!e.isFinished)
        #expect(e.tick(atMs: 143_000).contains(.finished))
        #expect(e.audioCues == [.completionGong])
    }

    @Test func pauseDuringPreparationKeepsTheCountdown() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        _ = e.tick(atMs: 2_500)
        e.pause(atMs: 2_500)
        #expect(e.frame(atMs: 9_000).countdown == 3 && e.frame(atMs: 9_000).stage == .paused)
        e.resume(atMs: 9_000)
        #expect(!e.tick(atMs: 11_400).contains(.trainingStarted))
        #expect(e.tick(atMs: 11_500).contains(.trainingStarted))
    }

    @Test func abortStopsWithoutGongAndIgnoresLaterCalls() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        _ = Self.run(&e, until: 60_000)
        e.abort(atMs: 60_000)
        #expect(Self.run(&e, from: 60_000, until: 300_000).isEmpty)
        #expect(e.audioCues.isEmpty && e.isAborted && !e.isFinished)
        #expect(e.frame(atMs: 300_000).stage == .aborted && e.trainingActiveMs(atMs: 300_000) == 55_000)
        e.resume(atMs: 300_000)                                              // a resume after the abort changes nothing
        #expect(e.tick(atMs: 400_000).isEmpty)
        e.abort(atMs: 400_000)
        #expect(e.trainingActiveMs(atMs: 400_000) == 55_000)
    }

    @Test func lateSwitchIsShownButItsToneIsSkipped() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        _ = Self.run(&e, until: 14_900)
        let stalled = e.tick(atMs: 15_400)                                  // switch due at 15 000, frame 400 ms late
        #expect(stalled.contains(.phaseChanged(1)) && !stalled.contains(.audio(.switchSignal)))
        #expect(e.skippedLateSignals == 1 && e.switchSignals == 0)
        // A frame skipping two phases announces only the newest once.
        let jump = e.tick(atMs: 35_100)
        #expect(jump.filter { if case .phaseChanged = $0 { true } else { false } }.count == 1 && jump.contains(.phaseChanged(3)))
    }

    // MARK: Record, autosave, recovery, compatibility

    private func session(_ record: NearFarRecord?, convergence: Bool = false, offset: Double = 0, completed: Bool = true) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        s.nearFarFocus = record
        if convergence { s.convergence = ConvergenceRecord(configuration: ConvergenceConfiguration()) }
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if completed { try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1) } else {
            try s.lifecycle.abort(at: s.createdAt, sessionTimeMs: 1, reason: .userCancelled)
        }
        return s
    }

    private func finishedRecord(activeMs: Double = 120_000) -> NearFarRecord {
        var r = NearFarRecord(configuration: NearFarConfiguration())
        r.activeTrainingMs = activeMs
        r.switchSignals = 11
        r.audioCues = [.completionGong]
        r.pauses = [ConvergencePause(reason: .userPaused, atActiveMs: 30_000, startedAtSessionMs: 35_000, durationMs: 4_000)]
        r.feedback = NearFarFeedback(comfort: .comfortable, symptoms: [], symptomsAnswered: true, recordedAt: Fixtures.t0)
        return r
    }

    @Test func recordRoundTripsAndStoresTheSessionData() throws {
        let r = finishedRecord()
        #expect(r.variant == .nearFar && r.protocolVersion == 1 && r.plannedDurationSeconds == 120 && r.completedCycles == 6)
        let s = try session(r)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s && back.nearFarFocus == r && back.drill?.drillId == Convergence.drillId)
        #expect(TrainingActivity.activeSeconds(back) == 120)
        #expect(finishedRecord(activeMs: 59_000).completedCycles == 2)
    }

    @Test func oldSessionsWithoutTheKeyStillDecodeAsConvergence() throws {
        let old = try session(nil, convergence: true)
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(old)) as! [String: Any]
        json.removeValue(forKey: "nearFarFocus")
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(back.nearFarFocus == nil && back.convergence != nil)
        #expect(TrainingExperience.modeKey(of: back) == "single")
        #expect(NearFarHistory.entries([back]).isEmpty)
    }

    @Test func feedbackIsOptionalAndPartialAnswersSurvive() throws {
        let empty = NearFarFeedback(comfort: nil, symptoms: [], symptomsAnswered: false, recordedAt: Fixtures.t0)
        #expect(empty.isEmpty && empty.isSelfReport && !empty.reportedSymptoms)
        let symptoms = NearFarFeedback(comfort: nil, symptoms: [.headache], symptomsAnswered: false, recordedAt: Fixtures.t0)
        #expect(symptoms.symptomsAnswered && symptoms.reportedSymptoms && !symptoms.isEmpty)
        let back = try FocusJSON.decoder().decode(NearFarFeedback.self, from: FocusJSON.encoder().encode(symptoms))
        #expect(back == symptoms && back.comfort == nil)
    }

    @Test func recoveryEndsAnUnfinishedSessionAsAbortedWithItsData() throws {
        var u = pursuitBlankSession()
        u.drill = DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version, difficultyLevel: nil, stimulusSeed: nil)
        u.nearFarFocus = finishedRecord(activeMs: 40_000)
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.nearFarFocus == u.nearFarFocus)
    }

    /// Replays the controller's autosaves (start, training start, every switch, every 5 s checkpoint, pause) up to an
    /// unexpected process end; the last autosave is what is on disk. Returns it and the number of autosaves.
    static func persistedAtCrash(crashAtMs: Double, pauseAtMs: Double? = nil) throws -> (saved: SessionRecord, saves: Int) {
        var s = pursuitBlankSession()
        s.drill = DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version, difficultyLevel: nil, stimulusSeed: nil)
        s.nearFarFocus = NearFarRecord(configuration: NearFarConfiguration())
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        var saved = s, saves = 1
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        func sync(_ t: Double) {
            s.nearFarFocus?.activeTrainingMs = e.trainingActiveMs(atMs: t)
            s.nearFarFocus?.lastPhaseIndex = e.currentPhaseIndex
            s.nearFarFocus?.switchSignals = e.switchSignals
        }
        var t = 0.0
        while t < crashAtMs {
            if let p = pauseAtMs, t >= p, !e.timeline.isPaused {
                e.pause(atMs: t); sync(t)
                try s.lifecycle.interrupt(at: Fixtures.t0, sessionTimeMs: t, reason: .appBackgrounded); saved = s; saves += 1
            }
            for ev in e.tick(atMs: t) {
                switch ev {
                case .trainingStarted: saved = s; saves += 1
                case .phaseChanged: sync(t); saved = s; saves += 1
                case .finished:
                    sync(t); s.nearFarFocus?.audioCues = e.audioCues
                    try s.lifecycle.complete(at: Fixtures.t0, sessionTimeMs: t); saved = s; saves += 1
                default: break
                }
            }
            if let ms = e.checkpoint(atMs: t) {
                let stored = s.nearFarFocus?.activeTrainingMs ?? 0
                s.nearFarFocus?.activeTrainingMs = max(stored, ms)
                saved = s; saves += 1
            }
            t += 8.33
        }
        return (saved, saves)
    }

    static func recover(_ s: SessionRecord) throws -> SessionRecord {
        try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
    }

    /// Crash after `seconds` of training (+ 0.3 s): the last 5 s checkpoint (or switch) is kept, never more, no gong.
    @Test(arguments: [(7.0, 5_000.0), (17.0, 15_000.0), (27.0, 25_000.0)])
    func crashKeepsTheLastCheckpoint(_ seconds: Double, _ expectedMs: Double) throws {
        let r = try Self.persistedAtCrash(crashAtMs: 5_000 + seconds * 1000 + 300)
        let ms = try #require(r.saved.nearFarFocus?.activeTrainingMs)
        #expect(ms >= expectedMs && ms < expectedMs + 10, "\(ms)")
        #expect(ms <= seconds * 1000 + 300)                                       // never more than was trained
        #expect(r.saved.phase == .running && r.saved.nearFarFocus?.audioCues.isEmpty == true)
        let ended = try Self.recover(r.saved)
        #expect(SessionOutcome(ended) == .endedAfterAppExit && ended.lifecycle.abortReason == .appTerminated)
        #expect(ended.nearFarFocus == r.saved.nearFarFocus && ended.nearFarFocus?.audioCues.isEmpty == true)
        #expect(abs(TrainingActivity.activeSeconds(ended) - expectedMs / 1000) < 0.01)
    }

    @Test func crashDuringPauseKeepsTheExactTimeAndAddsNothingForThePause() throws {
        // Paused at 33 s of training, then 10 minutes in the background, then the process ends.
        let r = try Self.persistedAtCrash(crashAtMs: 5_000 + 33_000 + 600_000, pauseAtMs: 5_000 + 33_000)
        let ms = try #require(r.saved.nearFarFocus?.activeTrainingMs)
        #expect(abs(ms - 33_000) < 10 && r.saved.phase == .interrupted)
        let ended = try Self.recover(r.saved)
        #expect(ended.recovery?.lastPersistedPhase == .interrupted && abs(TrainingActivity.activeSeconds(ended) - 33) < 0.01)
    }

    @Test func crashJustBeforeTheEndKeepsTheLastCheckpointWithoutGong() throws {
        let r = try Self.persistedAtCrash(crashAtMs: 5_000 + 119_900)
        let ms = try #require(r.saved.nearFarFocus?.activeTrainingMs)
        #expect(ms >= 115_000 && ms < 115_010 && r.saved.phase == .running)
        #expect(r.saved.nearFarFocus?.audioCues.isEmpty == true)
        let ended = try Self.recover(r.saved)
        #expect(SessionOutcome(ended) == .endedAfterAppExit && NearFarHistory.entries([ended]).first?.completedCycles == 5)
        // A regular run still ends after 120 s with one gong and is not touched by the checkpoints.
        let full = try Self.persistedAtCrash(crashAtMs: 130_000)
        #expect(full.saved.phase == .completed && full.saved.nearFarFocus?.activeTrainingMs == 120_000)
        #expect(full.saved.nearFarFocus?.audioCues == [.completionGong])
    }

    @Test func checkpointsAreSparseMonotonicAndStopAtPauseAndEnd() {
        var e = NearFarEngine(configuration: NearFarConfiguration())
        e.start(atMs: 0)
        var points: [Double] = []
        var t = 0.0
        while t < 200_000 {
            _ = e.tick(atMs: t)
            if let ms = e.checkpoint(atMs: t) { #expect(ms <= e.trainingActiveMs(atMs: t)); points.append(ms) }
            t += 8.33
        }
        #expect(points == stride(from: 5_000.0, to: 120_000, by: 5_000).map { $0 })   // 23 writes in 120 s, none at the end
        var p = NearFarEngine(configuration: NearFarConfiguration())
        p.start(atMs: 0)
        _ = p.tick(atMs: 9_000)
        p.pause(atMs: 9_000)
        #expect(p.checkpoint(atMs: 100_000) == nil)
        var a = NearFarEngine(configuration: NearFarConfiguration())
        a.start(atMs: 0)
        _ = a.tick(atMs: 5_000)
        #expect(a.checkpoint(atMs: 4_999) == nil)                                     // nothing during the preparation
        a.abort(atMs: 20_000)
        #expect(a.checkpoint(atMs: 30_000) == nil)
    }

    @Test func repeatedRecoveryIsRefusedAndChangesNothing() throws {
        let r = try Self.persistedAtCrash(crashAtMs: 5_000 + 27_300)
        let ended = try Self.recover(r.saved)
        #expect(throws: SessionRecoveryError.alreadyEnded(.aborted)) { try Self.recover(ended) }
        #expect(SessionRecoveryPolicy.unfinished([ended]).isEmpty && SessionRecoveryPolicy.unfinished([r.saved]).count == 1)
    }

    @Test func autosavesKeepOneSessionFile() throws {
        let r = try Self.persistedAtCrash(crashAtMs: 5_000 + 27_300)
        #expect(r.saves == 1 + 1 + 2 + 5)                                            // start, training start, 2 switches, 5 checkpoints
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("nearfar-recovery-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        try repo.save(r.saved)
        let ended = try Self.recover(r.saved)
        try repo.save(ended)
        let loaded = try repo.allSessions().sessions
        #expect(loaded.count == 1 && loaded[0].id == r.saved.id && loaded[0].phase == .aborted)
        #expect(NearFarHistory.entries(loaded).count == 1 && NearFarHistory.entries(loaded)[0].activeSeconds == 25)
    }

    @Test func controllerAutosavesAtEverySwitchButNeverPerFrameAndPlaysOneGong() throws {
        let c = try source("Sources/FocusUI/NearFar/NearFarSessionController.swift")
        #expect(c.contains("model.autosave(s)") && c.components(separatedBy: "persist()").count >= 6)
        #expect(c.contains("if let checkpointMs = engine.checkpoint(atMs: targetMs) { saveCheckpoint(checkpointMs) }"))
        let checkpoint = try #require(c.components(separatedBy: "private func saveCheckpoint").last?.components(separatedBy: "private func announce").first)
        #expect(checkpoint.contains("max(stored, trainingMs)") && checkpoint.contains("persist()") && !checkpoint.contains("gong"))
        #expect(c.components(separatedBy: "gong.playOnce()").count == 2)
        #expect(!c.contains("Timer.scheduledTimer") && !c.contains("asyncAfter"))
        let phase = try #require(c.components(separatedBy: "case .phaseChanged").last?.components(separatedBy: "case .finished").first)
        #expect(phase.contains("persist()"))
        let tail = try #require(c.components(separatedBy: "guard stage == .running else { return }").last)
        #expect(!tail.components(separatedBy: "private func saveCheckpoint").first!.contains("persist()"))   // no write per frame
        // The abort path saves without a gong.
        let abort = try #require(c.components(separatedBy: "func abort()").last?.components(separatedBy: "func scenePhaseChanged").first)
        #expect(!abort.contains("gong") && abort.contains("saveFinal"))
    }

    // MARK: History, modes

    @Test func historyAndModeKeysSeparateTheVariants() throws {
        let sessions = [try session(finishedRecord(), offset: 20), try session(nil, convergence: true, offset: 10),
                        try session(finishedRecord(activeMs: 45_000), offset: 0, completed: false)]
        let e = NearFarHistory.entries(sessions)
        #expect(e.count == 2 && e[0].completed && !e[1].completed)
        #expect(NearFarHistory.summary(e[0]) == "120 Sekunden · 6 von 6 Zyklen abgeschlossen")
        #expect(NearFarHistory.summary(e[1]) == "45 Sekunden · 2 von 6 Zyklen abgeschlossen")
        #expect(sessions.map(TrainingExperience.modeKey(of:)) == ["near-far", "single", "near-far"])
        #expect(TrainingExperience.completedSessions(drillId: Convergence.drillId, mode: "near-far", in: sessions) == 1)
        #expect(TrainingExperience.completedSessions(drillId: Convergence.drillId, mode: "single", in: sessions) == 1)
    }

    // MARK: Texts, safety, accessibility

    @Test func scienceTextsExplainTheNearResponseWithoutCureClaims() {
        #expect(NearFarTexts.scienceTitle == "Was passiert in deinen Augen?" && NearFarTexts.whyTitle == "Warum diese Übung?")
        #expect(NearFarTexts.accommodation.contains("Ziliarmuskel") && NearFarTexts.accommodation.contains("Linse"))
        #expect(NearFarTexts.convergence.contains("Konvergenz") && NearFarTexts.pupil.contains("Pupille"))
        #expect(NearFarTexts.nearResponse.contains("Naheinstellungsreaktion") || NearFarTexts.nearResponse.contains("Nahreaktion"))
        #expect(NearFarTexts.scienceLimit.hasPrefix("Nicht belegt ist") && NearFarTexts.whyText.contains("nicht untersucht"))
        #expect(NearFarTexts.comfortQuestion == "Wie angenehm war der Wechsel zwischen Nah und Fern?")
        #expect(NearFarTexts.complaintsQuestion == "Hast du Beschwerden bemerkt?")
        #expect(NearFarTexts.safety.count >= 3)
        for text in NearFarTexts.allUserFacing where text != NearFarTexts.scienceLimit {
            for word in ["ADHS", "Diagnose", "Score", "heilt", "garantiert", "Brille überflüssig"] {
                #expect(!text.contains(word), "\(word): \(text)")
            }
        }
    }

    @Test func viewsAreAccessibleAndUseTheSharedLayouts() throws {
        let v = try source("Sources/FocusUI/NearFar/NearFarViews.swift")
        #expect(v.contains(".accessibilityLabel(") && v.contains(".accessibilityHint(NearFarTexts.variantDescription(v))"))
        #expect(v.contains("CountdownTrainingLayout") && v.contains("DrillReadyLayout") && v.contains("TrainingPausedOverlay"))
        let c = try source("Sources/FocusUI/NearFar/NearFarSessionController.swift")
        #expect(c.contains("UIAccessibility.post(notification: .announcement"))
        // The original convergence UI stays free of near-far code (its own no-motion guards still apply).
        let convergence = try source("Sources/FocusUI/Convergence/ConvergenceViews.swift")
        #expect(!convergence.contains("NearFarEngine") && convergence.contains("router.show(.convergenceVariantSelection)"))
    }
}
