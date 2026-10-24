import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 02 — Konvergenz & Divergenz: registration, single real-world mode, instructions, timing engine,
/// relaxation, audio, session data, autosave/recovery and separate history. Numbers refer to the test list of the spec.
@Suite struct ConvergenceTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func text(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// All UI code of the drill (its own folder).
    private func uiCode() throws -> String {
        let dir = root.appendingPathComponent("Sources/FocusUI/Convergence")
        return try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }.sorted { $0.path < $1.path }
            .map { try String(contentsOf: $0, encoding: .utf8) }.joined(separator: "\n")
    }

    /// String literals of the drill's UI code and of its core file (UI copy lives in `ConvergenceInstructions`).
    private func literals() throws -> [String] {
        (try uiCode() + text("Sources/FocusCore/Neuro/Convergence.swift"))
            .split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset % 2 == 1 }.map { String($0.element) }
    }

    private func engine(_ c: ConvergenceConfiguration = ConvergenceConfiguration()) -> ConvergenceSessionEngine {
        var e = ConvergenceSessionEngine(configuration: c)
        e.start(atMs: 0)
        return e
    }

    private func run(_ e: inout ConvergenceSessionEngine, until: Double, step: Double = 1, from: Double = 0) -> [(Double, ConvergenceEngineEvent)] {
        var out: [(Double, ConvergenceEngineEvent)] = []
        var t = from
        while t <= until {
            for ev in e.tick(atMs: t) { out.append((t, ev)) }
            t += step
        }
        return out
    }

    private func session(complete: Bool = true, at date: Date = Fixtures.t0) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var record = ConvergenceRecord(configuration: ConvergenceConfiguration())
        record.activeTrainingMs = complete ? 30_000 : 12_000
        record.audioCues = complete ? [.completionGong] : []
        s.convergence = record
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: date.addingTimeInterval(33), sessionTimeMs: 33_000) }
        return s
    }

    // 1, 2
    @Test func drillIsRegisteredAsSecondNeuroDrillNextToSaccades() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-convergence"))
        #expect(d.name == "Konvergenz & Divergenz" && d.version == 1 && Convergence.alternativeTitle == "Augenliegestütze")
        #expect(d.category == .visualControl && d.paradigm == .vergence && !d.paradigm.isTrialBased)
        #expect(d.validationIssues().isEmpty && d.scoring == nil && d.difficultyLevels.isEmpty && d.nominalDurationSeconds == 30)
        #expect(!DrillCatalog.assessmentDrillIds.contains(d.id))
        // Neurodrill 01 stays registered and unchanged; Konvergenz is the second drill in catalog order.
        #expect(Array(DrillCatalog.all.map(\.id).prefix(2)) == [PreciseSaccades.drillId, Convergence.drillId])
        let saccades = try #require(registry.drill(id: PreciseSaccades.drillId))
        #expect(saccades == PreciseSaccades.drill && saccades.name == "Präzise Sakkaden" && saccades.category == .oculomotorControl)
        let model = try text("Sources/FocusUI/AppModel.swift")
        #expect(model.contains("DrillCatalog.all.enumerated()"))
        #expect(try text("Sources/FocusUI/Support/DisplayNames.swift").contains("Neuroathletik · Visuelle Kontrolle"))
    }

    // 3, 4
    @Test func onlyTheRealWorldModeWithoutModeSelection() throws {
        #expect(ConvergenceMode.allCases == [.realWorld] && ConvergenceConfiguration().mode == .realWorld)
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .neuroDrill(Convergence.drillId): ConvergencePreparationView()"))
        let ui = try uiCode()
        #expect(!ui.contains("Picker") && !ui.contains("Display-Modus") && !ui.contains("ModeSelection"))
        #expect(ui.contains("router.show(.convergenceSession(configuration))"))
    }

    // 5, 20
    @Test func noDigitalFixationTargetAndNothingMovesOnScreen() throws {
        let ui = try uiCode()
        for api in ["CAShapeLayer", "UIBezierPath", "Circle()", "Ellipse()", ".offset(", ".scaleEffect", "withAnimation",
                    ".animation(", "TimelineView", "Canvas", "matchedGeometryEffect", "OrientationLock",
                    "UIImpactFeedbackGenerator", "UINotificationFeedbackGenerator", "AVSpeechSynthesizer",
                    "AudioServicesPlaySystemSound", "Timer.scheduledTimer", "bpm", "BPM", "Metronom"] {
            #expect(!ui.contains(api), "\(api)")
        }
        #expect(ui.components(separatedBy: "playOnce()").count == 2)   // called once: completion only
    }

    // 6, 7, 8, 9, 10, 11
    @Test func preparationTextsAreComplete() throws {
        let p = ConvergenceInstructions.positioning, x = ConvergenceInstructions.execution
        #expect(ConvergenceInstructions.subtitle == "Trainiere die kontrollierte Nahfixation deiner Augen.")
        for part in ["Setze oder stelle dich aufrecht hin.", "Halte deinen Kopf entspannt und möglichst ruhig.",
                     "Strecke einen Arm bequem nach vorne aus und richte deinen Zeigefinger ungefähr auf Augenhöhe aus.",
                     "Fixiere die Fingerkuppe mit beiden Augen.", "Alternativ kannst du einen Stift verwenden."] {
            #expect(p.contains(part), "\(part)")
        }
        for part in ["Führe deinen Zeigefinger langsam zur Nase und halte deinen Blick auf der Fingerkuppe.",
                     "Sobald die Fingerkuppe beginnt, unscharf oder doppelt zu erscheinen, stoppe.",
                     "Bewege sie etwas zurück, bis du sie wieder klar und einfach wahrnehmen kannst.",
                     "Führe den Finger anschließend langsam in die Ausgangsposition zurück.",
                     "Wiederhole die Bewegung in deinem eigenen Tempo."] {
            #expect(x.contains(part), "\(part)")
        }
        #expect(ConvergenceInstructions.trainingHint == "Präzision vor Geschwindigkeit.")
        #expect(ConvergenceInstructions.safety.contains("Erzwinge keine Annäherung.")
            && ConvergenceInstructions.safety.contains("Beende die Übung bei Schmerzen, deutlichem Schwindel, Kopfschmerzen oder anhaltenden Doppelbildern."))
        #expect(ConvergenceInstructions.penSafety.contains("spitze Seite"))
        // 7–9: index fingertip is the standard target, a pen the alternative; no marking on the finger required.
        #expect(ConvergenceFixationTarget.standard == .indexFingertip && ConvergenceFixationTarget.allCases == [.indexFingertip, .pen])
        #expect(!(p + x).contains("Markierung") && !(p + x).contains("markier"))
        // 10, 11: individual near limit, no fixed distance, speed or repetition count.
        #expect(x.contains("Sobald die Fingerkuppe beginnt") && x.contains("eigenen Tempo"))
        for fixed in ["cm", "Zentimeter", "Wiederholungen", "mal ", "Sekunden pro", "schnell"] {
            #expect(!(p + x).contains(fixed), "\(fixed)")
        }
        let config = Set(Mirror(reflecting: ConvergenceConfiguration()).children.compactMap(\.label))
        #expect(config == ["mode", "trainingDurationSeconds", "preparationSeconds", "relaxationSeconds"])
        // Every section of the preparation screen is shown.
        let ui = try uiCode()
        for ref in ["ConvergenceInstructions.subtitle", "ConvergenceInstructions.positioning", "ConvergenceInstructions.execution",
                    "ConvergenceInstructions.trainingHint", "ConvergenceInstructions.safetyItems", "\"Selbstgesteuert\"", "DrillReadyLayout("] {
            #expect(ui.contains(ref), "\(ref)")
        }
        // Pen safety and recurring complaints are part of the complete safety notice (instructions and ready screen).
        #expect(ConvergenceInstructions.safetyItems.contains(ConvergenceInstructions.penSafety)
            && ConvergenceInstructions.safetyItems.contains(ConvergenceInstructions.recurringComplaints))
        // The shared ready layout (Neuro Design V3) carries the start button.
        #expect(try text("Sources/FocusUI/Design/DrillIntroComponents.swift").contains("Button(\"Training starten\", action: onStart)"))
    }

    // 12, 13, 14, 15
    @Test func threeSecondPreparationThenThirtySecondsWithoutAnyPacing() {
        var e = engine()
        var remaining: [Int] = []
        var events: [(Double, ConvergenceEngineEvent)] = []
        var t = 0.0
        while t <= 40_000 {
            for ev in e.tick(atMs: t) { events.append((t, ev)) }
            if let r = e.frame(atMs: t).remainingSeconds, remaining.last != r { remaining.append(r) }
            t += 10
        }
        #expect(events.compactMap { if case .preparationCountdown(let n) = $0.1 { n } else { nil } } == [3, 2, 1])
        #expect(events.first { $0.1 == .trainingStarted }?.0 == 3000)
        #expect(events.first { $0.1 == .finished }?.0 == 33_000)
        #expect(remaining == Array((0...30).reversed()))
        #expect(e.trainingActiveMs(atMs: 40_000) == 30_000 && e.isFinished)
        // Only four kinds of events exist; nothing in between preparation and end (no beats, no cues).
        #expect(events.count == 3 + 1 + 1 + 1)
    }

    // 16
    @Test func pausesDoNotCountAsTrainingTime() {
        var e = engine()
        _ = run(&e, until: 10_000)
        e.pause(atMs: 10_000)
        #expect(e.tick(atMs: 20_000).isEmpty && e.frame(atMs: 20_000).phase == .paused)
        #expect(e.frame(atMs: 25_000).remainingSeconds == 23)                // frozen at 7 s training
        e.resume(atMs: 25_000)
        let events = run(&e, until: 60_000, from: 25_001)
        #expect(events.first { $0.1 == .finished }?.0 == 48_000)            // 33 s + 15 s pause
        #expect(e.trainingActiveMs(atMs: 60_000) == 30_000)
        // A pause during the preparation keeps the countdown.
        var p = engine()
        _ = run(&p, until: 1500)
        p.pause(atMs: 1500)
        #expect(p.frame(atMs: 9000).countdown == 2)
    }

    // 17
    @Test func noTimerDriftWithIrregularFrames() {
        var e = engine()
        var t = 0.0, i = 0
        var finishedAt: Double?
        while t <= 40_000 {
            if e.tick(atMs: t).contains(.finished) { finishedAt = t }
            // Jittered display callbacks (8.3–33 ms, occasional long stall) — the end depends only on active time.
            t += [16.7, 8.3, 25, 33.4, 16.6, 250][i % 6]
            i += 1
        }
        let f = try! #require(finishedAt)
        #expect(f >= 33_000 && f < 33_000 + 250)
        #expect(e.trainingActiveMs(atMs: f) == 30_000)
    }

    // 18, 19
    @Test func exactlyOneGongOnlyForACompletedSession() {
        var e = engine()
        let audio = run(&e, until: 70_000, step: 0.5).filter { if case .audio = $0.1 { true } else { false } }
        #expect(audio.count == 1 && audio[0].0 == 33_000 && audio[0].1 == .audio(.completionGong) && e.audioCues == [.completionGong])
        var aborted = engine()
        _ = run(&aborted, until: 12_000)
        aborted.abort(atMs: 12_000)
        #expect(aborted.tick(atMs: 50_000).isEmpty && aborted.audioCues.isEmpty && aborted.frame(atMs: 50_000).phase == .aborted)
        var paused = engine()
        _ = run(&paused, until: 12_000)
        paused.pause(atMs: 12_000)
        #expect(paused.tick(atMs: 90_000).isEmpty && paused.audioCues.isEmpty)
        // The existing gong player of Neurodrill 01 is reused (ambient session = silent switch respected).
        let gong = (try? text("Sources/FocusUI/Neuro/CompletionGongPlayer.swift")) ?? ""
        #expect(gong.contains(".ambient") && (try? uiCode())?.contains("CompletionGongPlayer()") == true)
    }

    // 21, 22, 23, 24
    @Test func relaxationIsOptionalTenSecondsSkippableAndSeparate() throws {
        let c = ConvergenceConfiguration()
        #expect(c.relaxationSeconds == 10)
        var r = ConvergenceRelaxationTimer(durationMs: c.relaxationMs)
        #expect(!r.isElapsed(atMs: 0))
        r.start(atMs: 33_000)
        #expect(r.remainingSeconds(atMs: 33_000) == 10 && !r.isElapsed(atMs: 42_999) && r.isElapsed(atMs: 43_000))
        r.pause(atMs: 35_000)
        #expect(r.remainingSeconds(atMs: 60_000) == 8)
        r.resume(atMs: 60_000)
        #expect(r.isElapsed(atMs: 68_000) && r.elapsedMs(atMs: 99_000) == 10_000)
        // The training time is final before the relaxation starts and never grows during it.
        var e = engine()
        _ = run(&e, until: 33_000)
        #expect(e.isFinished && e.trainingActiveMs(atMs: 43_000) == 30_000 && e.tick(atMs: 43_000).isEmpty)
        // Skippable, only after a completed session, no extra gong.
        let ui = try uiCode()
        #expect(ui.contains("Button(\"Überspringen\") { controller.skipRelaxation() }"))
        #expect(ui.contains("\"Entspanne deinen Blick\"") || ConvergenceInstructions.relaxationTitle == "Entspanne deinen Blick")
        #expect(ConvergenceInstructions.relaxationText.contains("Lass deinen Arm sinken.")
            && ConvergenceInstructions.relaxationText.contains("Schließe deine Augen oder richte deinen Blick entspannt in die Ferne."))
        let controller = try text("Sources/FocusUI/Convergence/ConvergenceSessionController.swift")
        let abort = controller.components(separatedBy: "func abort()")[1].components(separatedBy: "func skipRelaxation")[0]
        #expect(!abort.contains("startRelaxation"))
        let relax = controller.components(separatedBy: "// MARK: Relaxation")[1].components(separatedBy: "// MARK: Private")[0]
        #expect(!relax.contains("gong") && !relax.contains("activeTrainingMs"))
        // Stored separately from the training time.
        var s = try session()
        s.convergence?.relaxation = ConvergenceRelaxation(plannedSeconds: 10, outcome: .skipped, elapsedMs: 4200)
        #expect(s.convergence?.activeTrainingMs == 30_000 && s.convergence?.relaxation?.outcome == .skipped)
    }

    // 25, 26, 27
    @Test func feedbackAndSafetyAndPersistence() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("convergence-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        var s = try session()
        s.convergence?.relaxation = ConvergenceRelaxation(plannedSeconds: 10, outcome: .completed, elapsedMs: 10_000)
        s.convergence?.feedback = ConvergenceFeedback(fixation: .partlyDifficult, symptoms: [.doubleVisionOrVisualDisturbance],
                                                      symptomsAnswered: true, recordedAt: Fixtures.t0)
        try repo.save(s)
        let loaded = try #require(try FileSessionRepository(directory: dir).allSessions().sessions.first)
        #expect(loaded == s && loaded.convergence?.feedback?.fixation == .partlyDifficult && loaded.preciseSaccades == nil)
        #expect(loaded.convergence?.feedback?.showsSafetyNotice == true)
        #expect(!ConvergenceFeedback(fixation: .clearThroughout, symptoms: [], symptomsAnswered: true, recordedAt: Fixtures.t0).showsSafetyNotice)
        #expect(ConvergenceFixationAnswer.allCases.count == 4 && ConvergenceSymptom.allCases.count == 4)
        let ui = try uiCode()
        for label in ["Durchgehend klar", "Meistens klar", "Teilweise schwierig", "Nicht zuverlässig möglich", "\"Keine\"",
                      "Augenbeschwerden", "Kopfschmerzen", "Schwindel", "Doppelbilder / andere Sehstörungen",
                      "Wie gut konntest du die Fingerkuppe während der Bewegung fixieren?", "Sind Beschwerden aufgetreten?",
                      "\"Sicherheitshinweis\"", "Training abgeschlossen", "Button(\"Training beenden\")", "\"Realitätsmodus\""] {
            #expect(ui.contains(label), "\(label)")
        }
        // No automatic progression anywhere.
        #expect(!ui.contains("steigere das Training jetzt") && !ui.contains("nächste Stufe"))
    }

    // 28, 29
    @Test func autosaveAndRecovery() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("convergence-rec-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        var partial = try session(complete: false)
        try partial.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(8), sessionTimeMs: 8000, reason: .appBackgrounded)
        partial.convergence?.pauses.append(ConvergencePause(reason: .appBackgrounded, atActiveMs: 8000, startedAtSessionMs: 8000, durationMs: nil))
        try repo.save(partial)                                                 // autosave path (same atomic write)
        let visible = SessionVisibility.visible(try repo.allSessions().sessions, activeDrills: try DrillCatalog.registry())
        let unfinished = SessionRecoveryPolicy.unfinished(visible)
        #expect(unfinished.map(\.id) == [partial.id])                          // detected as incomplete, not resumed
        let ended = try SessionRecoveryPolicy.endAsIncomplete(unfinished[0], detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.convergence == partial.convergence && ended.phase == .aborted && ended.recovery != nil)
        // Autosave points in the controller: start, training start, pause, resume, end/abort, relaxation, feedback.
        let controller = try text("Sources/FocusUI/Convergence/ConvergenceSessionController.swift")
        #expect(controller.components(separatedBy: "model.autosave(").count == 3)  // start + persist()
        #expect(controller.components(separatedBy: "persist()").count >= 5)        // training start, pause, resume (+ def.)
        #expect(controller.components(separatedBy: "model.save(").count == 4)      // end/abort, relaxation, feedback
        #expect(controller.contains("pause(reason: .appBackgrounded)"))
    }

    // 30, 31
    @Test func historyIsSeparateAndOldSaccadeSessionsStayReadable() throws {
        let convergence = try session()
        var saccade = SessionRecord(userId: Fixtures.userId, kind: .training,
                                    drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                    createdAt: Fixtures.t0.addingTimeInterval(120), appVersion: "0.1.0", device: Fixtures.device,
                                    timingClock: .machAbsoluteTime)
        saccade.preciseSaccades = PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration()))
        let all = [convergence, saccade]
        #expect(ConvergenceHistory.entries(all).map(\.id) == [convergence.id])
        #expect(PreciseSaccadesHistory.entries(all, mode: .realWorld).map(\.id) == [saccade.id])
        #expect(PreciseSaccadesHistory.entries(all, mode: .display).isEmpty)
        #expect(ConvergenceHistory.summary(activeSeconds: 30) == "30 Sekunden · Selbstgesteuert")
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .neuroDrillHistory(Convergence.drillId): ConvergenceHistoryView()"))
        // Stored saccade sessions (earlier builds) still decode, carry no convergence data and re-encode without it.
        for file in ["saccades-v1-paced-90bpm.json", "saccades-v1-selfpaced-interim.json"] {
            let data = try Data(contentsOf: root_(file))
            let s = try FocusJSON.decoder().decode(SessionRecord.self, from: data)
            #expect(s.preciseSaccades != nil && s.convergence == nil)
            let json = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(s)) as! [String: Any]
            #expect(json["convergence"] == nil)
            #expect(SessionVisibility.visible([s], activeDrills: try DrillCatalog.registry()).count == 1)
        }
    }

    private func root_(_ fixture: String) -> URL { root.appendingPathComponent("Tests/FocusCoreTests/Fixtures/\(fixture)") }

    // 32
    @Test func noObjectiveMeasurementIsStoredOrClaimed() throws {
        var record = ConvergenceRecord(configuration: ConvergenceConfiguration())
        record.relaxation = ConvergenceRelaxation(plannedSeconds: 10, outcome: .completed, elapsedMs: 10_000)
        record.feedback = ConvergenceFeedback(fixation: .mostlyClear, symptoms: [], symptomsAnswered: true, recordedAt: Fixtures.t0)
        let keys = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(record)) as! [String: Any]
        let flat = try String(decoding: FocusJSON.encoder().encode(record), as: UTF8.self).lowercased()
        #expect(Set(keys.keys) == ["modeId", "configuration", "plannedDurationSeconds", "activeTrainingMs", "pauses", "audioCues",
                                   "relaxation", "feedback"])
        for word in ["count", "repetition", "distance", "nearpoint", "npc", "speed", "velocity", "score", "vergence", "accuracy",
                     "activation", "quality", "fixationtarget"] {
            #expect(!flat.contains(word), "\(word)")
        }
        for literal in try literals() {
            for claim in ["verbessert", "Verbesserung", "Score", "Diagnose", "Prozent", "Konzentrationsfähigkeit", "heilt", "aktiviert",
                          "Gehirnareal", "Nahpunkt:", "Wiederholungen"] {
                #expect(!literal.contains(claim), "\"\(literal)\" contains \(claim)")
            }
        }
        #expect(ConvergenceInstructions.noMeasurement.contains("misst weder Augenbewegungen noch Nahdistanz oder Konvergenznahpunkt"))
    }

    // 33
    @Test func missingVideoIsAnnouncedNotFaked() throws {
        let ui = try uiCode()
        #expect(ui.contains("InstructionVideoView(resourceName: \"convergence-real-world-demo\", fileExtension: \"mp4\")"))
        let player = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(player.contains("Bundle.main.url(forResource: resourceName") && player.contains("Demonstrationsvideo noch nicht verfügbar"))
        #expect(!ui.contains("http") && !ui.contains("URL(string"))
        // The asset is not part of the app yet, so the notice is shown (written instructions stay complete; start works).
        let found = FileManager.default.enumerator(at: root.appendingPathComponent("App"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.contains { $0.lastPathComponent == "convergence-real-world-demo.mp4" }
        #expect(!found)
    }

    // 34, 35
    @Test func drillIsPartOfDebugAndReleaseBuilds() throws {
        for file in ["Sources/FocusUI/Convergence/ConvergenceViews.swift", "Sources/FocusUI/Convergence/ConvergenceSessionController.swift",
                     "Sources/FocusCore/Neuro/Convergence.swift"] {
            #expect(!(try text(file)).contains("#if DEBUG"), "\(file)")
        }
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        let line = try #require(router.components(separatedBy: "\n").firstIndex { $0.contains("case convergenceSession") })
        let before = router.components(separatedBy: "\n")[..<line].filter { $0.contains("#if DEBUG") }.count
        let closed = router.components(separatedBy: "\n")[..<line].filter { $0.contains("#endif") }.count
        #expect(before == closed)
    }
}
