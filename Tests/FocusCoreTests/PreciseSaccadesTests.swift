import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 01 — Präzise Sakkaden: registration, both modes, timing engine, session data, audio, history.
@Suite struct PreciseSaccadesTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func engine(_ c: SaccadeModeConfiguration) -> SaccadeSessionEngine {
        var e = SaccadeSessionEngine(configuration: c)
        e.start(atMs: 0)
        return e
    }

    /// Ticks every `step` ms up to `until` and collects all events with their time.
    private func run(_ e: inout SaccadeSessionEngine, until: Double, step: Double = 1, from: Double = 0) -> [(Double, SaccadeEngineEvent)] {
        var out: [(Double, SaccadeEngineEvent)] = []
        var t = from
        while t <= until {
            for ev in e.tick(atMs: t) { out.append((t, ev)) }
            t += step
        }
        return out
    }

    private func session(_ c: SaccadeModeConfiguration, complete: Bool = true) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: PreciseSaccades.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var record = PreciseSaccadesRecord(configuration: c)
        record.activeTrainingMs = complete ? c.trainingDurationMs : 12_000
        record.audioCues = complete ? [.completionGong] : []
        s.preciseSaccades = record
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(33), sessionTimeMs: 33_000) }
        return s
    }

    private func uiLiterals() throws -> [String] {
        let dir = root.appendingPathComponent("Sources/FocusUI/Neuro")
        return try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).flatMap { f in
            try String(contentsOf: f, encoding: .utf8).split(separator: "\"", omittingEmptySubsequences: false)
                .enumerated().filter { $0.offset % 2 == 1 }.map { String($0.element) }
        }
    }

    // 1
    @Test func drillIsRegisteredInTheActiveCatalog() throws {
        let d = try #require(try DrillCatalog.registry().drill(id: "neuro-precise-saccades"))
        #expect(d.name == "Präzise Sakkaden" && d.version == 1 && d.category == .oculomotorControl && d.paradigm == .guidedSaccades)
        #expect(d.validationIssues().isEmpty && d.scoring == nil && d.difficultyLevels.isEmpty)
        #expect(!DrillCatalog.assessmentDrillIds.contains(d.id))
    }

    // 2
    @Test func twoEqualModesWithOwnIds() throws {
        #expect(SaccadeMode.allCases == [.display, .realWorld])
        #expect(SaccadeMode.allCases.map(\.rawValue) == ["display", "real-world"])
        let source = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift"), encoding: .utf8)
        let selection = source.components(separatedBy: "struct PreciseSaccadesModeSelectionView")[1].components(separatedBy: "// MARK: Preparation")[0]
        for text in ["Display-Modus", "Trainiere kontrollierte Blickwechsel zwischen zwei Punkten auf deinem Bildschirm.",
                     "Display-Modus starten", "Realitätsmodus",
                     "Trainiere mit deinen Daumen als Blickziele. Du bestimmst selbst den Rhythmus.", "Realitätsmodus starten"] {
            #expect(selection.contains(text), "\(text)")
        }
        #expect(!selection.contains("@State"))                         // nothing preselected
        // Since the UX optimisation each mode card goes through the instruction gate (instructions or ready screen).
        #expect(selection.contains("flow: .saccades(.display)") && selection.contains("flow: .saccades(.realWorld)"))
    }

    // 3
    @Test func displayConfigurationDefaults() {
        let c = DisplaySaccadeConfiguration()
        #expect(c.trainingDurationSeconds == 30 && c.preparationSeconds == 3 && c.orientation == .landscape && c.legacyPacing == nil)
        #expect(c.targetSizePoints == 20 && c.leftXFraction == 0.05 && c.rightXFraction == 0.95 && c.yFraction == 0.5)
        #expect(c.color == .brightGreen && c.color.hex == "#9BF59B" && SaccadeTargetColor.brightOrange.hex == "#FFC870")
        // Earlier colours stay decodable with their original values.
        #expect(SaccadeTargetColor.pastelGreen.hex == "#77DD77" && SaccadeTargetColor.pastelOrange.hex == "#FFB347")
        #expect(c.targetOpacity == 1 && c.isValid && !DisplaySaccadeConfiguration(targetOpacity: 0).isValid)
        // No tempo, beat or highlight API exists any more.
        let labels = Set(Mirror(reflecting: c).children.compactMap(\.label))
        #expect(labels == ["trainingDurationSeconds", "preparationSeconds", "targetSizePoints", "leftXFraction", "rightXFraction",
                           "yFraction", "color", "targetOpacity", "orientation", "legacyPacing"])
    }

    // 7, 8, 15
    @Test func preparationThenThirtySecondsThenEnd() {
        var e = engine(.display(DisplaySaccadeConfiguration()))
        let events = run(&e, until: 33_100, step: 1)
        let countdown = events.compactMap { t, ev in if case .preparationCountdown(let n) = ev { (t, n) } else { nil } }
        #expect(countdown.map(\.1) == [3, 2, 1] && countdown.map(\.0) == [0, 1000, 2000])
        let started = events.first { $0.1 == .trainingStarted }?.0
        #expect(started == 3000)
        let finished = events.filter { $0.1 == .finished }.map(\.0)
        #expect(finished == [33_000])
        #expect(e.trainingActiveMs(atMs: 40_000) == 30_000 && e.isFinished)
        #expect(e.frame(atMs: 50_000).phase == .finished)
        let fresh = engine(.display(DisplaySaccadeConfiguration()))
        #expect(fresh.frame(atMs: 1500).countdown == 2 && fresh.frame(atMs: 1500).phase == .preparation)
        #expect(fresh.frame(atMs: 3000).remainingSeconds == 30 && fresh.frame(atMs: 3000).phase == .training)
    }

    // 11, 30
    @Test func bothTargetsStayVisibleAndInsideTheTrainingAreaOnIPhone16Pro() {
        let c = DisplaySaccadeConfiguration()
        // Both targets permanently at the configured opacity; there is no highlight state at all.
        #expect(Set(Mirror(reflecting: SaccadeFrame(phase: .training)).children.compactMap(\.label)) == ["phase", "countdown", "remainingSeconds"])
        // iPhone 16 Pro (402 × 874 pt): portrait usable area below the Dynamic Island, above the home indicator; landscape too.
        for (w, h) in [(402.0, 874.0 - 62 - 34), (874.0 - 62 - 62, 402.0 - 21)] {
            let t = SaccadeLayout.targets(x: 0, y: 0, width: w, height: h, configuration: c)
            #expect(t.map(\.side) == [.left, .right])
            #expect(abs(t[0].centerX - w * 0.05) < 1e-9 && abs(t[1].centerX - w * 0.95) < 1e-9 && t[0].centerY == h / 2)
            for target in t {
                #expect(target.diameter == 20)
                #expect(target.centerX - target.diameter / 2 >= 0 && target.centerX + target.diameter / 2 <= w)
                #expect(target.centerY - target.diameter / 2 >= 0 && target.centerY + target.diameter / 2 <= h)
            }
        }
        // Larger screens scale the base size (capped); a narrow area keeps both targets inside.
        #expect(SaccadeLayout.targets(x: 0, y: 0, width: 1024, height: 768, configuration: c)[0].diameter == 32)
        let narrow = SaccadeLayout.targets(x: 0, y: 0, width: 100, height: 200, configuration: DisplaySaccadeConfiguration(targetSizePoints: 40))
        #expect(narrow[0].centerX - narrow[0].diameter / 2 >= 0 && narrow[1].centerX + narrow[1].diameter / 2 <= 100)
        // Display training emits only countdown, start, end and the gong.
        var e = engine(.display(c))
        let events = run(&e, until: 34_000, step: 7)
        #expect(events.map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1), .trainingStarted,
                                    .finished, .audio(.completionGong)])
    }

    // 12, 13
    @Test func pauseFreezesTimeAndResumesWithoutDrift() {
        var e = engine(.display(DisplaySaccadeConfiguration()))
        var events = run(&e, until: 10_000, step: 1)
        let before = e.frame(atMs: 10_000)
        e.pause(atMs: 10_000)
        #expect(e.tick(atMs: 12_000).isEmpty && e.tick(atMs: 14_321).isEmpty)
        #expect(e.frame(atMs: 14_321).remainingSeconds == before.remainingSeconds && e.frame(atMs: 14_321).phase == .paused)
        #expect(e.trainingActiveMs(atMs: 14_321) == 7000)
        e.resume(atMs: 14_321)
        events += run(&e, until: 40_000, step: 1, from: 14_321)
        // The 30 s training ends exactly 4321 ms later than without the pause; nothing is caught up.
        #expect(events.filter { $0.1 == .finished }.map(\.0) == [33_000 + 4321])
        #expect(e.trainingActiveMs(atMs: 40_000) == 30_000)
    }

    // 14
    @Test func appInterruptionPausesAndIsRecorded() throws {
        var e = engine(.realWorld(RealWorldSaccadeConfiguration()))
        _ = run(&e, until: 8000, step: 5)
        e.pause(atMs: 8000)
        var s = try session(.realWorld(RealWorldSaccadeConfiguration()), complete: false)
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(8), sessionTimeMs: 8000, reason: .appBackgrounded)
        s.preciseSaccades?.pauses.append(SaccadePause(reason: .appBackgrounded, atActiveMs: e.timeline.activeMs(atMs: 8000),
                                                      startedAtSessionMs: 8000, durationMs: 2500))
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(10.5), sessionTimeMs: 10_500)
        e.resume(atMs: 10_500)
        #expect(s.lifecycle.interruptionCount == 1 && s.preciseSaccades?.pauses.first?.reason == .appBackgrounded)
        #expect(e.trainingActiveMs(atMs: 10_500) == 5000)
    }

    // 16, 19
    @Test func completionGongExactlyOnceAndNoOtherAudio() {
        var e = engine(.display(DisplaySaccadeConfiguration()))
        let events = run(&e, until: 60_000, step: 0.5)
        let audio = events.filter { if case .audio = $0.1 { true } else { false } }
        #expect(audio.count == 1 && audio[0].0 == 33_000 && e.audioCues == [.completionGong])
        #expect(events.last?.1 == .audio(.completionGong))
        // Aborted sessions end without a gong.
        var aborted = engine(.display(DisplaySaccadeConfiguration()))
        _ = run(&aborted, until: 9000, step: 1)
        aborted.abort(atMs: 9000)
        #expect(aborted.tick(atMs: 40_000).isEmpty && aborted.audioCues.isEmpty && aborted.frame(atMs: 40_000).phase == .aborted)
    }

    // 17, 18, 20
    @Test func realWorldModeHasNoPacingOfAnyKind() {
        let c = RealWorldSaccadeConfiguration()
        #expect(c.trainingDurationSeconds == 30 && c.preparationSeconds == 3)
        #expect(SaccadeModeConfiguration.realWorld(c).display == nil)
        var e = engine(.realWorld(c))
        var remaining: [Int] = []
        var t = 0.0
        var events: [SaccadeEngineEvent] = []
        while t <= 34_000 {
            events += e.tick(atMs: t)
            if let r = e.frame(atMs: t).remainingSeconds, remaining.last != r { remaining.append(r) }
            t += 10
        }
        #expect(events.allSatisfy { if case .audio(.completionGong) = $0 { true } else if case .audio = $0 { false } else { true } })
        #expect(events.filter { if case .audio = $0 { true } else { false } } == [.audio(.completionGong)])
        #expect(events.compactMap { if case .preparationCountdown(let n) = $0 { n } else { nil } } == [3, 2, 1])
        #expect(remaining == Array((0...30).reversed()))
        // UI: no metronome, haptics or speech in the drill's code.
        let code = try? FileManager.default.contentsOfDirectory(at: root.appendingPathComponent("Sources/FocusUI/Neuro"), includingPropertiesForKeys: nil)
            .map { try String(contentsOf: $0, encoding: .utf8) }.joined()
        for api in ["UIImpactFeedbackGenerator", "UINotificationFeedbackGenerator", "AVSpeechSynthesizer", "AudioServicesPlaySystemSound",
                    "Timer.scheduledTimer"] {
            #expect(!(code ?? "").contains(api), "\(api)")
        }
        #expect((code ?? "").components(separatedBy: "playOnce()").count == 3)   // defined once, called once (completion only)
    }

    // 21, 22, 23
    @Test func feedbackAndSessionPersist() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("saccades-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        var s = try session(.display(DisplaySaccadeConfiguration()))
        s.preciseSaccades?.feedback = SaccadeFeedback(fixationClarity: .mostly, symptoms: [.eyeStrain, .headache],
                                                      symptomsAnswered: true, recordedAt: Fixtures.t0)
        try repo.save(s)
        let loaded = try #require(try FileSessionRepository(directory: dir).allSessions().sessions.first)
        #expect(loaded == s && loaded.preciseSaccades?.feedback?.fixationClarity == .mostly)
        #expect(loaded.preciseSaccades?.legacyBeats == nil && loaded.preciseSaccades?.legacyTiming == nil)
        let f = try #require(loaded.preciseSaccades?.feedback)
        #expect(f.reportedSymptoms && !f.allowsProgression)
        #expect(SaccadeFeedback(fixationClarity: .yesThroughout, symptoms: [], symptomsAnswered: true, recordedAt: Fixtures.t0).allowsProgression)
        #expect(!SaccadeFeedback(fixationClarity: .no, symptoms: [], symptomsAnswered: false, recordedAt: Fixtures.t0).allowsProgression)
        #expect(FixationClarityAnswer.allCases.count == 4 && SaccadeSymptom.allCases.count == 4)
    }

    // 24, 25
    @Test func autosaveAndRecoveryKeepTheSessionVisible() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("saccades-rec-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        let partial = try session(.realWorld(RealWorldSaccadeConfiguration()), complete: false)
        try repo.save(partial)
        let visible = SessionVisibility.visible(try repo.allSessions().sessions, activeDrills: try DrillCatalog.registry())
        #expect(visible.map(\.id) == [partial.id])
        let unfinished = SessionRecoveryPolicy.unfinished(visible)
        #expect(unfinished.map(\.id) == [partial.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(unfinished[0], detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.preciseSaccades == partial.preciseSaccades && ended.phase == .aborted)
    }

    // 26, 17
    @Test func historyIsSeparatedByMode() throws {
        var a = try session(.display(DisplaySaccadeConfiguration()))
        a = SessionRecord(id: UUID(), userId: a.userId, kind: a.kind, drill: a.drill, createdAt: a.createdAt, appVersion: a.appVersion,
                          device: a.device, timingClock: a.timingClock)
        a.preciseSaccades = PreciseSaccadesRecord(configuration: .display(DisplaySaccadeConfiguration()))
        a.preciseSaccades?.activeTrainingMs = 30_000
        var b = a
        b = SessionRecord(id: UUID(), userId: a.userId, kind: a.kind, drill: a.drill, createdAt: a.createdAt.addingTimeInterval(60),
                          appVersion: a.appVersion, device: a.device, timingClock: a.timingClock)
        b.preciseSaccades = PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration()))
        b.preciseSaccades?.activeTrainingMs = 30_000
        let display = PreciseSaccadesHistory.entries([a, b], mode: .display)
        let real = PreciseSaccadesHistory.entries([a, b], mode: .realWorld)
        #expect(display.map(\.id) == [a.id] && display[0].legacyBPM == nil && display[0].activeSeconds == 30)
        #expect(real.map(\.id) == [b.id] && real[0].legacyBPM == nil)
    }

    // 27
    @Test func noObjectiveSaccadeMeasurementIsStoredOrClaimed() throws {
        let labels = Set(Mirror(reflecting: PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration())))
            .children.compactMap(\.label).map { $0.lowercased() })
        for word in ["saccadecount", "saccades", "accuracy", "precision", "eyemovement", "gaze", "score", "quality"] {
            #expect(!labels.contains { $0.contains(word) }, "\(word)")
        }
        for literal in try uiLiterals() {
            for claim in ["Sakkadenpräzision", "Sakkadengenauigkeit", "verbessert", "Score", "gemessen", "Konzentrationsfähigkeit",
                          "Diagnose", "Prozent"] {
                #expect(!literal.contains(claim), "\"\(literal)\" contains \(claim)")
            }
        }
    }

    // 29
    @Test func drillIsPartOfReleaseBuilds() throws {
        for file in ["PreciseSaccadesViews.swift", "SaccadeSessionController.swift", "CompletionGongPlayer.swift"] {
            let text = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Neuro/\(file)"), encoding: .utf8)
            #expect(!text.contains("#if DEBUG"), "\(file)")
        }
        #expect(!(try String(contentsOf: root.appendingPathComponent("Sources/FocusCore/Neuro/PreciseSaccades.swift"), encoding: .utf8)).contains("#if DEBUG"))
    }

    // Landscape display training (wider target distance).
    @Test func displayTrainingIsLandscapeWithWiderTargetDistance() throws {
        let c = DisplaySaccadeConfiguration()
        #expect(c.orientation == .landscape)
        // iPhone 16 Pro usable training area: portrait 402 × 778 pt, landscape 750 × 381 pt (safe areas excluded).
        let portrait = SaccadeLayout.targets(x: 0, y: 0, width: 402, height: 778, configuration: c)
        let landscape = SaccadeLayout.targets(x: 0, y: 0, width: 750, height: 381, configuration: c)
        let distance = { (t: [SaccadeLayout.Target]) in t[1].centerX - t[0].centerX }
        #expect(abs(distance(landscape) - 675) < 1e-9 && abs(distance(portrait) - 361.8) < 1e-9)
        #expect(abs(landscape[0].centerX - 37.5) < 1e-9 && abs(landscape[1].centerX - 712.5) < 1e-9)
        // Every offered target size stays completely inside the usable landscape area, radius included.
        for size in [20.0, 28.0] {
            for (w, h) in [(750.0, 381.0), (600.0, 300.0), (1024.0, 700.0)] {
                for t in SaccadeLayout.targets(x: 0, y: 0, width: w, height: h, configuration: DisplaySaccadeConfiguration(targetSizePoints: size)) {
                    #expect(t.centerX - t.diameter / 2 >= 0 && t.centerX + t.diameter / 2 <= w, "\(size) \(w)")
                    #expect(t.centerY - t.diameter / 2 >= 0 && t.centerY + t.diameter / 2 <= h && t.centerY == h / 2)
                }
            }
        }
        for t in landscape {
            #expect(t.centerX - t.diameter / 2 >= 0 && t.centerX + t.diameter / 2 <= 750 && t.centerY == 190.5)
        }
        // Records stored before the orientation field existed still decode (orientation nil).
        var json = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(c)) as! [String: Any]
        json.removeValue(forKey: "orientation")
        json["bpm"] = 75                                                     // earlier paced record
        let old = try FocusJSON.decoder().decode(DisplaySaccadeConfiguration.self, from: try JSONSerialization.data(withJSONObject: json))
        #expect(old.orientation == nil && old.legacyPacing?.bpm == 75)
        // The app allows landscape; the rest of the app stays portrait via the orientation lock.
        let project = try String(contentsOf: root.appendingPathComponent("App/FocusApp.xcodeproj/project.pbxproj"), encoding: .utf8)
        #expect(project.components(separatedBy: "UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight").count == 3)
        let lock = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Support/OrientationLock.swift"), encoding: .utf8)
        #expect(lock.contains("static var mask: UIInterfaceOrientationMask = .portrait"))
        let app = try String(contentsOf: root.appendingPathComponent("App/FocusApp/FocusApp.swift"), encoding: .utf8)
        #expect(app.contains("@UIApplicationDelegateAdaptor(FocusAppDelegate.self)"))
        let views = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift"), encoding: .utf8)
        #expect(views.contains("OrientationLock.set(.landscape)") && views.contains("OrientationLock.set(.portrait)"))
    }

    @Test func displayModeIsSelfPacedInTheApp() throws {
        let views = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift"), encoding: .utf8)
        let prep = views.components(separatedBy: "struct DisplaySaccadePreparationView")[1].components(separatedBy: "struct RealWorldSaccadePreparationView")[0]
        #expect(!prep.contains("BPM") && !prep.contains("bpm") && !prep.contains("hervorgehoben"))
        #expect(prep.contains("scharf und sauber") && prep.contains("Selbstgesteuert"))
        #expect(prep.contains("DisplaySaccadeConfiguration(targetSizePoints:"))
    }

    // Data compatibility: real records written by the earlier builds (paced 90 BPM with 45 beats; self-paced interim).
    @Test(arguments: ["saccades-v1-paced-90bpm.json", "saccades-v1-selfpaced-interim.json"])
    func historicalSessionsStayReadableAndLoseNothingWhenResaved(file: String) throws {
        let url = root.appendingPathComponent("Tests/FocusCoreTests/Fixtures/\(file)")
        let original = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        let s = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(contentsOf: url))
        let r = try #require(s.preciseSaccades)
        #expect(s.phase == .completed && r.modeId == .display && r.activeTrainingMs == 30_000 && r.audioCues == [.completionGong])
        let entry = try #require(PreciseSaccadesHistory.entries([s], mode: .display).first)
        if file.contains("90bpm") {
            #expect(r.configuration.display?.legacyPacing?.bpm == 90 && r.legacyBeats?.count == 45 && r.legacyTiming?.plannedBeats == 45)
            #expect(entry.legacyBPM == 90 && r.feedback?.fixationClarity == .mostly)
        } else {
            #expect(r.configuration.display?.legacyPacing?.bpm == nil && r.legacyBeats == [] && entry.legacyBPM == nil)
        }
        // Re-saving (e.g. recovery, feedback) writes every original saccade field back unchanged.
        let resaved = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(s)) as! [String: Any]
        let a = original["preciseSaccades"] as! NSDictionary, b = resaved["preciseSaccades"] as! NSDictionary
        #expect(a.isEqual(to: b as! [AnyHashable: Any]))
        let visible = SessionVisibility.visible([s], activeDrills: try DrillCatalog.registry())
        #expect(visible.count == 1)
    }

    @Test func pacedSchedulingCodeIsGone() throws {
        let files = ["Sources/FocusCore/Neuro/PreciseSaccades.swift", "Sources/FocusUI/Neuro/SaccadeSessionController.swift",
                     "Sources/FocusUI/Neuro/PreciseSaccadesViews.swift"]
        let code = try files.map { try String(contentsOf: root.appendingPathComponent($0), encoding: .utf8) }.joined()
        for symbol in ["beatIntervalMs", "plannedBeats: Int {", "plannedTargetChanges", "targetChanged", "beatsSkipped", "allowedBPM", "defaultBPM", "isPaced",
                       "side(ofBeat", "setActive", "activeSide", "SaccadeBeatRecord", "SaccadeTimingSummary.of", "Picker(\"Tempo\""] {
            #expect(!code.contains(symbol), "\(symbol)")
        }
    }
}
