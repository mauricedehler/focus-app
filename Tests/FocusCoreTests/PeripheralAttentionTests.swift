import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 03 — Peripheres Sehen & Peripheres Tippen. Mostly behaviour tests of the clock-free engine, the layout and
/// the seeded target generator; numbers refer to the test list of the spec.
@Suite struct PeripheralAttentionTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// iPhone 16 Pro usable landscape training rect (safe areas excluded).
    static let phone = (w: 750.0, h: 381.0)
    static let sizes: [(Double, Double)] = [(750, 381), (667, 375), (568, 320), (812, 375), (874, 402), (1024, 748), (1366, 1004)]

    private func layout(_ w: Double = phone.w, _ h: Double = phone.h, _ c: PeripheralDisplayConfiguration = .init()) throws -> PeripheralLayout {
        try #require(PeripheralLayout(width: w, height: h, configuration: c))
    }

    private func displayEngine(seed: UInt64 = 42, _ c: PeripheralDisplayConfiguration = .init()) throws -> PeripheralSessionEngine {
        var e = PeripheralSessionEngine(configuration: .display(c), layout: try layout(Self.phone.w, Self.phone.h, c), seed: seed)
        e.start(atMs: 0)
        return e
    }

    /// One display frame at `t`: advance the engine, then draw a due target (simulated display at `t`).
    @discardableResult
    private func frame(_ e: inout PeripheralSessionEngine, _ t: Double) -> [PeripheralEngineEvent] {
        let events = e.tick(atMs: t)
        if let p = e.pendingTarget { e.markPresented(targetId: p.id, timing: .simulated(displayAtMs: t)) }
        return events
    }

    private func run(_ e: inout PeripheralSessionEngine, from: Double = 0, until: Double, step: Double = 1) -> [(Double, PeripheralEngineEvent)] {
        var out: [(Double, PeripheralEngineEvent)] = []
        var t = from
        while t <= until {
            for ev in frame(&e, t) { out.append((t, ev)) }
            t += step
        }
        return out
    }

    private func tapActive(_ e: inout PeripheralSessionEngine, at t: Double, dx: Double = 0, dy: Double = 0) -> PeripheralTouchResult {
        let target = e.activeTarget!
        return e.touch(atMs: t, x: target.x + dx, y: target.y + dy, processedAtMs: t + 2)
    }

    private func session(_ record: PeripheralAttentionRecord, complete: Bool = true, at date: Date = Fixtures.t0) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: PeripheralAttention.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 42),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        s.peripheralAttention = record
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: date.addingTimeInterval(43), sessionTimeMs: 43_000) }
        return s
    }

    /// A complete simulated display session: hits after 600 ms for every second target, the others time out.
    private func simulatedDisplaySession(seed: UInt64 = 42) throws -> PeripheralSessionEngine {
        var e = try displayEngine(seed: seed)
        var t = 0.0
        while t <= 44_000 && !e.isFinished {
            frame(&e, t)
            if let a = e.activeTarget, let shown = a.presentation?.estimatedDisplayMs, a.id % 2 == 0, t - shown >= 600 {
                _ = tapActive(&e, at: t)
            }
            t += 8
        }
        return e
    }

    // 1, 2, 3, 4
    @Test func drillIsRegisteredWithTwoModesNextToTheOtherDrills() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-peripheral-attention"))
        #expect(d.name == "Peripheres Sehen & Peripheres Tippen" && d.version == 1 && d.category == .visualAttentionControl)
        #expect(d.paradigm == .peripheralTargets && !d.paradigm.isTrialBased && d.scoring == nil && d.validationIssues().isEmpty)
        #expect(Array(DrillCatalog.all.map(\.id).prefix(3)) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId])
        #expect(PeripheralMode.allCases.map(\.rawValue) == ["display", "real-world"])
        // Neurodrill 01 and 02 unchanged (definitions and their defaults).
        #expect(registry.drill(id: PreciseSaccades.drillId) == PreciseSaccades.drill && registry.drill(id: Convergence.drillId) == Convergence.drill)
        #expect(DisplaySaccadeConfiguration().leftXFraction == 0.05 && DisplaySaccadeConfiguration().color == .brightGreen)
        #expect(ConvergenceConfiguration().trainingDurationSeconds == 30 && ConvergenceConfiguration().relaxationSeconds == 10)
        #expect(PeripheralInstructions.displayOptionText.hasPrefix("Fixiere einen Punkt in der Bildschirmmitte"))
        #expect(PeripheralInstructions.realWorldOptionText.hasPrefix("Trainiere die Wahrnehmung deiner Hände"))
    }

    // 5, 6, 7, 26
    @Test func displayDefaultsLandscapeCrossAndPreparation() throws {
        let c = PeripheralDisplayConfiguration()
        #expect(c.orientation == .landscape && c.trainingDurationSeconds == 40 && c.preparationSeconds == 3 && c.targetTimeoutSeconds == 3)
        #expect(c.fixationColorHex == "#FFB347" && c.fixationCrossPoints == 24 && c.targetColorHex == "#77DD77")
        #expect(c.targetDiameterPoints == 20 && c.hitboxPoints == 48 && c.edgeBandFraction == 0.15)
        let l = try layout()
        #expect(l.centerX == 375 && l.centerY == 190.5)                     // exact centre of the usable rect
        // The cross is static: nothing in the engine state moves it (geometry is fixed per session).
        var e = try displayEngine()
        _ = run(&e, until: 20_000, step: 16)
        #expect(e.layout == l)
        let events = PeripheralSessionEngine(configuration: .realWorld(.init())).frame(atMs: 0)
        #expect(events.phase == .notStarted)
        var p = try displayEngine()
        let prep = run(&p, until: 3500, step: 10)
        #expect(prep.compactMap { if case .preparationCountdown(let n) = $0.1 { n } else { nil } } == [3, 2, 1])
        #expect(prep.first { $0.1 == .trainingStarted }?.0 == 3000 && prep.first { $0.1 == .targetActivated(0) }?.0 == 3000)
    }

    // 8, 9, 10, 11
    @Test(arguments: sizes)
    func targetsStayInTheOuterBandWithTheWholeHitboxOnScreen(size: (Double, Double)) throws {
        let l = try layout(size.0, size.1)
        var g = PeripheralTargetGenerator(layout: l, seed: 7)
        for _ in 0..<500 {
            let p = g.next()
            let nx = p.x / l.width, ny = p.y / l.height
            #expect(nx < 0.15 || nx > 0.85 || ny < 0.15 || ny > 0.85, "\(size) \(p)")
            #expect(!(nx > 0.15 && nx < 0.85 && ny > 0.15 && ny < 0.85))                 // never in the centre
            #expect(l.region(x: p.x, y: p.y) == p.region && abs(p.normalizedX - nx) < 1e-12)
            let box = l.hitbox(x: p.x, y: p.y)
            #expect(box.x >= 0 && box.y >= 0 && box.maxX <= l.width && box.maxY <= l.height, "\(size)")
            #expect(!l.reservedRects.contains { $0.intersects(box) }, "\(size) overlaps controls")
            // Region partition: corners belong to left/right only.
            if p.region == .top || p.region == .bottom { #expect(nx >= 0.15 && nx <= 0.85) }
        }
    }

    // Fallback: a screen that cannot hold a valid layout yields none (start prevented), never invalid coordinates.
    @Test func tooSmallScreenHasNoLayout() {
        #expect(PeripheralLayout(width: 120, height: 80, configuration: .init()) == nil)
        #expect(PeripheralLayout(width: 0, height: 381, configuration: .init()) == nil)
        let narrow = PeripheralLayout(width: 400, height: 150, configuration: .init())   // only left/right fit
        #expect(narrow?.availableRegions == [.left, .right])
    }

    // 12
    @Test func sameSeedSameTargetsDifferentSeedDifferentTargets() throws {
        let a = try simulatedDisplaySession(seed: 99).targets.map { [$0.x, $0.y] }
        let b = try simulatedDisplaySession(seed: 99).targets.map { [$0.x, $0.y] }
        let c = try simulatedDisplaySession(seed: 100).targets.map { [$0.x, $0.y] }
        #expect(a == b && a != c && a.count > 10)
    }

    // 13, 14, 15
    @Test(arguments: [1, 2, 3, 42, 2026] as [UInt64])
    func regionsRoughlyBalancedNoRepeatsAndMinimumDistance(seed: UInt64) throws {
        let l = try layout()
        var g = PeripheralTargetGenerator(layout: l, seed: seed)
        let ps = (0..<400).map { _ in g.next() }
        let counts = Dictionary(grouping: ps, by: \.region).mapValues(\.count)
        for r in PeripheralRegion.allCases { #expect((80...120).contains(counts[r] ?? 0), "\(r): \(counts[r] ?? 0)") }
        // Also over a short session (≈ 20 targets) every region occurs.
        #expect(Set(ps.prefix(20).map(\.region)) == Set(PeripheralRegion.allCases))
        for (a, b) in zip(ps, ps.dropFirst()) {
            #expect(a.region != b.region)
            #expect(((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot() >= 120)
        }
        // Not a fixed cycle: the region sequence is not periodic with period 4.
        let seq = ps.map(\.region)
        #expect(zip(seq, seq.dropFirst(4)).contains { $0 != $1 })
        // Configurable distance.
        var far = PeripheralTargetGenerator(layout: try layout(750, 381, .init(minimumTargetDistancePoints: 300)), seed: seed)
        let fps = (0..<100).map { _ in far.next() }
        for (a, b) in zip(fps, fps.dropFirst()) { #expect(((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot() >= 300) }
    }

    // 16, 17, 23
    @Test func oneActiveTargetHitInsideHitboxAndNextTargetAfterAHit() throws {
        var e = try displayEngine()
        _ = run(&e, until: 3000)
        let first = try #require(e.activeTarget)
        #expect(e.targets.count == 1 && first.presentation != nil)
        // Edge of the 48 pt hitbox (not the 20 pt dot) still counts.
        let r = tapActive(&e, at: 3500, dx: 23, dy: -23)
        #expect(r == .hit(targetId: 0, reactionTimeMs: 500))
        #expect(e.targets[0].outcome == .hit && e.targets[0].reactionTimeMs == 500 && e.targets[0].touch?.timestampMs == 3500)
        // The next target is due immediately, shown in the next frame; never two unresolved targets.
        #expect(e.targets.count == 2 && e.pendingTarget?.id == 1 && e.targets.filter { $0.outcome == nil }.count == 1)
        frame(&e, 3510)
        #expect(e.activeTarget?.presentation?.estimatedDisplayMs == 3510 && e.pendingTarget == nil)
    }

    // 18, 19
    @Test func missOutsideHitboxAndNoDoubleCounting() throws {
        var e = try displayEngine()
        _ = run(&e, until: 3000)
        #expect(tapActive(&e, at: 3200, dx: 25) == .ignored(.outsideHitbox))
        #expect(e.activeTarget?.id == 0 && e.invalidTouches.map(\.reason) == [.outsideHitbox] && e.invalidTouches[0].activeTargetId == 0)
        #expect(tapActive(&e, at: 3400) == .hit(targetId: 0, reactionTimeMs: 400))
        // The same touch delivered again (or a second event with that timestamp) is not counted for the next target.
        let next = try #require(e.activeTarget)
        #expect(e.touch(atMs: 3400, x: next.x, y: next.y, processedAtMs: 3405) == .ignored(.noVisibleTarget))
        frame(&e, 3410)
        #expect(e.touch(atMs: 3400, x: next.x, y: next.y, processedAtMs: 3412) == .ignored(.beforeTargetOnset))
        #expect(e.hitCount == 1 && e.activeTarget?.id == 1 && e.activeTarget?.outcome == nil)
    }

    // 20, 22, 44
    @Test func pauseBlocksHitsAndTimeoutsAndKeepsTimersExact() throws {
        var e = try displayEngine()
        _ = run(&e, until: 4000)                                           // target 0 shown at 3000
        e.pause(atMs: 4000)
        #expect(tapActive(&e, at: 4500) == .ignored(.notInTraining))
        #expect(frame(&e, 30_000).isEmpty && e.activeTarget?.id == 0)     // no timeout while paused
        e.resume(atMs: 30_000)
        #expect(tapActive(&e, at: 29_000) == .ignored(.duringPause))      // stamped during the pause, delivered later
        let events = run(&e, from: 30_001, until: 33_000)
        #expect(events.first { $0.1 == .targetTimedOut(0) }?.0 == 32_000) // 1 s before + 2 s after the 26 s pause
        // The training time continues exactly where it stopped.
        let rest = run(&e, from: 33_001, until: 80_000)
        #expect(rest.first { $0.1 == .finished }?.0 == 69_000 && e.trainingActiveMs(atMs: 80_000) == 40_000)
    }

    // 21, 24
    @Test func threeSecondTimeoutThenNextTarget() throws {
        var e = try displayEngine()
        let events = run(&e, until: 9100)
        #expect(events.first { $0.1 == .targetTimedOut(0) }?.0 == 6000)
        #expect(events.first { $0.1 == .targetActivated(1) }?.0 == 6000)
        #expect(events.first { $0.1 == .targetTimedOut(1) }?.0 == 9000 && e.timeoutCount == 2)
        #expect(e.targets[0].outcome == .timeout && e.targets[0].resolvedAtSessionMs == 6000)
        // A touch stamped after the timeout is not given to the expired or the next target.
        var late = try displayEngine()
        _ = run(&late, until: 5999)
        let t0 = try #require(late.activeTarget)
        #expect(late.touch(atMs: 6000.5, x: t0.x, y: t0.y, processedAtMs: 6001) == .ignored(.afterTargetDeadline))
    }

    // 25, 27, 28, 29, 45
    @Test func fortySecondsActiveOneGongAtTheEndNoneOnAbortLateFramesDoNotDrift() throws {
        var e = try displayEngine()
        let events = run(&e, until: 60_000, step: 4)
        let audio = events.filter { if case .audio = $0.1 { true } else { false } }
        #expect(audio.count == 1 && audio[0].0 == 43_000 && e.audioCues == [.completionGong])
        #expect(events.first { $0.1 == .finished }?.0 == 43_000 && e.trainingActiveMs(atMs: 60_000) == 40_000)
        #expect(e.targets.last?.outcome == .sessionEnded && e.activeTarget == nil)
        #expect(tapActive_safe(&e, at: 50_000) == .ignored(.notInTraining))          // no hits after the end
        // Abort: no gong, the active target is closed as aborted.
        var a = try displayEngine()
        _ = run(&a, until: 10_000)
        a.abort(atMs: 10_000)
        #expect(a.tick(atMs: 50_000).isEmpty && a.audioCues.isEmpty && a.targets.last?.outcome == .aborted)
        // Irregular, partly very late frames: the end depends on active time only.
        var j = try displayEngine()
        var t = 0.0, i = 0, finishedAt: Double?
        while t <= 50_000 {
            if frame(&j, t).contains(.finished) { finishedAt = t }
            t += [8.3, 16.7, 33.4, 250, 16.6][i % 5]
            i += 1
        }
        let f = try #require(finishedAt)
        #expect(f >= 43_000 && f < 43_250 && j.trainingActiveMs(atMs: f) == 40_000)
    }

    private func tapActive_safe(_ e: inout PeripheralSessionEngine, at t: Double) -> PeripheralTouchResult {
        let last = e.targets.last!
        return e.touch(atMs: t, x: last.x, y: last.y, processedAtMs: t)
    }

    // 30, 31, 32
    @Test func realWorldModeIsOnlyATimeFrame() throws {
        let c = PeripheralRealWorldConfiguration()
        #expect(c.trainingDurationSeconds == 40 && c.preparationSeconds == 3 && c.relaxationSeconds == 10)
        #expect(Set(Mirror(reflecting: c).children.compactMap(\.label)) == ["trainingDurationSeconds", "preparationSeconds", "relaxationSeconds"])
        var e = PeripheralSessionEngine(configuration: .realWorld(c), layout: try layout(), seed: 5)
        e.start(atMs: 0)
        var events: [PeripheralEngineEvent] = []
        var remaining: [Int] = []
        var t = 0.0
        while t <= 50_000 {
            events += e.tick(atMs: t)
            if let r = e.frame(atMs: t).remainingSeconds, remaining.last != r { remaining.append(r) }
            t += 10
        }
        #expect(events == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1), .trainingStarted,
                           .finished, .audio(.completionGong)])                  // no targets, cues, beats or side signals
        #expect(remaining == Array((0...40).reversed()) && e.targets.isEmpty && e.layout == nil)
        #expect(e.touch(atMs: 10_000, x: 10, y: 10, processedAtMs: 10_000) == .ignored(.notInTraining) && e.invalidTouches.isEmpty)
        let ui = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Peripheral/PeripheralSessionController.swift"), encoding: .utf8)
        for api in ["AVAudioPlayer", "pan", "AVSpeechSynthesizer", "UIImpactFeedbackGenerator", "Metronom", "bpm"] {
            #expect(!ui.contains(api), "\(api)")
        }
    }

    // 33, 34
    @Test func coolDownTenSecondsSkippableAndSeparateFromTrainingTime() throws {
        var r = ConvergenceRelaxationTimer(durationMs: Double(PeripheralModeConfiguration.display(.init()).relaxationSeconds) * 1000)
        r.start(atMs: 43_000)
        #expect(r.remainingSeconds(atMs: 43_000) == 10 && !r.isElapsed(atMs: 52_999) && r.isElapsed(atMs: 53_000))
        var e = try displayEngine()
        _ = run(&e, until: 43_000, step: 5)
        #expect(e.isFinished && e.trainingActiveMs(atMs: 53_000) == 40_000 && e.tick(atMs: 53_000).isEmpty)
        var rec = PeripheralAttentionRecord(configuration: .realWorld(.init()))
        rec.activeTrainingMs = 40_000
        rec.relaxation = ConvergenceRelaxation(plannedSeconds: 10, outcome: .skipped, elapsedMs: 3100)
        let s = try session(rec)
        #expect(s.peripheralAttention?.relaxation?.outcome == .skipped && s.peripheralAttention?.activeTrainingMs == 40_000)
        #expect(PeripheralInstructions.relaxationText.contains("Lass deine Hände sinken."))
    }

    // 35, 36, 40
    @Test func feedbackAndFullDisplayDataPersist() throws {
        let e = try simulatedDisplaySession()
        var rec = PeripheralAttentionRecord(configuration: .display(.init()))
        var data = PeripheralDisplayData(seed: 42, layout: try layout())
        data.targets = e.targets
        data.invalidTouches = e.invalidTouches
        rec.display = data
        rec.activeTrainingMs = 40_000
        rec.audioCues = e.audioCues
        rec.feedback = PeripheralFeedback(fixation: .partly, symptoms: [.eyeStrain], symptomsAnswered: true, recordedAt: Fixtures.t0)
        let s = try session(rec)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("peripheral-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        try repo.save(s)
        let loaded = try #require(try FileSessionRepository(directory: dir).allSessions().sessions.first)
        #expect(loaded == s && loaded.peripheralAttention?.feedback?.showsSafetyNotice == true)
        let d = try #require(loaded.peripheralAttention?.display)
        #expect(d.seed == 42 && d.layoutWidthPoints == 750 && d.layoutHeightPoints == 381 && d.reservedRects.count == 2)
        #expect(d.hitCount > 5 && d.timeoutCount > 5 && d.hitCount + d.timeoutCount + 1 == d.targets.count)
        for t in d.targets {
            #expect(t.presentation != nil && t.diameterPoints == 20 && t.hitboxPoints == 48 && t.plannedSessionMs >= 3000)
            if t.outcome == .hit { #expect(t.reactionTimeMs != nil && t.touch != nil) } else { #expect(t.touch == nil) }
        }
        // No gaze, attention or score values anywhere in the record.
        let json = try String(decoding: FocusJSON.encoder().encode(loaded.peripheralAttention), as: UTF8.self).lowercased()
        for word in ["gaze", "fixationquality", "eyemovement", "score", "attentionlevel", "accuracy", "percent", "rank"] {
            #expect(!json.contains(word), "\(word)")
        }
        #expect(PeripheralFixationAnswer.allCases.count == 4)
    }

    // 37, 38
    @Test func autosaveAndRecoveryKeepIncompleteSessionsIncomplete() throws {
        var rec = PeripheralAttentionRecord(configuration: .display(.init()))
        rec.display = PeripheralDisplayData(seed: 1, layout: try layout())
        var partial = try session(rec, complete: false)
        try partial.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(9), sessionTimeMs: 9000, reason: .appBackgrounded)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("peripheral-rec-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        try repo.save(partial)
        let visible = SessionVisibility.visible(try repo.allSessions().sessions, activeDrills: try DrillCatalog.registry())
        let unfinished = SessionRecoveryPolicy.unfinished(visible)
        #expect(unfinished.map(\.id) == [partial.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(unfinished[0], detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.peripheralAttention == partial.peripheralAttention)
        let entry = try #require(PeripheralHistory.entries([ended], mode: .display).first)
        #expect(!entry.completed)
        // Autosave points in the controller: start, training start, pause, resume, every resolved target, end, feedback.
        let c = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Peripheral/PeripheralSessionController.swift"), encoding: .utf8)
        let timedOut = c.components(separatedBy: "case .targetTimedOut:")[1].components(separatedBy: "case ")[0]
        let hit = c.components(separatedBy: "if case .hit = result {")[1].components(separatedBy: "}")[0]
        #expect(timedOut.contains("persist()") && hit.contains("persist()"))
    }

    // 39, 41
    @Test func historyIsSeparatedByModeAndOldSessionsStayReadable() throws {
        var d = PeripheralAttentionRecord(configuration: .display(.init()))
        d.activeTrainingMs = 40_000
        var data = PeripheralDisplayData(seed: 3, layout: try layout())
        data.targets = try simulatedDisplaySession(seed: 3).targets
        d.display = data
        var r = PeripheralAttentionRecord(configuration: .realWorld(.init()))
        r.activeTrainingMs = 40_000
        let a = try session(d), b = try session(r, at: Fixtures.t0.addingTimeInterval(100))
        let display = PeripheralHistory.entries([a, b], mode: .display), real = PeripheralHistory.entries([a, b], mode: .realWorld)
        #expect(display.map(\.id) == [a.id] && real.map(\.id) == [b.id])
        let de = display[0]
        #expect(PeripheralHistory.summary(de) == "40 Sekunden · \(data.hitCount) Treffer · \(data.timeoutCount) Timeouts")
        #expect(PeripheralHistory.summary(real[0]) == "40 Sekunden · Selbstgesteuert")
        #expect(PeripheralHistory.title(.display) == "Peripheres Sehen" && PeripheralHistory.title(.realWorld) == "Peripheres Tippen")
        #expect(ConvergenceHistory.entries([a, b]).isEmpty && PeripheralHistory.entries([a, b], mode: .display).count == 1)
        // Stored sessions of Neurodrill 01 decode unchanged and carry no peripheral data.
        for file in ["saccades-v1-paced-90bpm.json", "saccades-v1-selfpaced-interim.json"] {
            let url = root.appendingPathComponent("Tests/FocusCoreTests/Fixtures/\(file)")
            let s = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(contentsOf: url))
            #expect(s.preciseSaccades != nil && s.peripheralAttention == nil && PeripheralHistory.entries([s], mode: .display).isEmpty)
            let json = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(s)) as! [String: Any]
            #expect(json["peripheralAttention"] == nil)
        }
    }

    // 6, 40, 43 — texts and UI facts that cannot be expressed as engine behaviour.
    @Test func instructionsVideoAndClaims() throws {
        #expect(PeripheralInstructions.displaySteps.count == 7 && PeripheralInstructions.displaySteps[2].contains("orangefarbene Fadenkreuz"))
        #expect(PeripheralInstructions.displayGaze == "Halte deinen Blick möglichst ruhig auf dem zentralen Fixationspunkt.")
        #expect(PeripheralInstructions.realWorldPositioning.count == 6 && PeripheralInstructions.realWorldTraining.contains("eigenen Tempo"))
        let views = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Peripheral/PeripheralViews.swift"), encoding: .utf8)
        #expect(views.contains("InstructionVideoView(resourceName: \"peripheral-real-world-demo\", fileExtension: \"mp4\")"))
        let bundled = FileManager.default.enumerator(at: root.appendingPathComponent("App"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.contains { $0.lastPathComponent == "peripheral-real-world-demo.mp4" }
        #expect(!bundled)                                                  // so the "not available" notice is shown
        let core = try String(contentsOf: root.appendingPathComponent("Sources/FocusCore/Neuro/PeripheralAttention.swift"), encoding: .utf8)
        let literals = (views + core).split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset % 2 == 1 }.map { String($0.element).replacingOccurrences(of: "Gehirnerschütterung", with: "") }  // medical term of the safety notice
        for literal in literals {
            for claim in ["Millimeter", "Amygdala", "immun", "verbessert", "Score", "Diagnose", "Prozent", "Konzentrationsfähigkeit",
                          "aktiviert", "Gehirn", "optimal"] {
                #expect(!literal.contains(claim), "\"\(literal)\" contains \(claim)")
            }
        }
        #expect(PeripheralInstructions.noMeasurement.contains("Ohne Eye-Tracking kann die App nicht prüfen"))
    }

    // 27, 28 — regression: the shared gong must not use AVAudioPlayerNode, whose play() raised an uncatchable exception
    // ("player did not see an IO cycle") at the end of a session in the simulator.
    @Test func sharedGongCannotCrashTheSessionEnd() throws {
        let gong = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Neuro/CompletionGongPlayer.swift"), encoding: .utf8)
        #expect(!gong.contains("AVAudioPlayerNode()") && !gong.contains("AVAudioEngine()"))
        #expect(gong.contains("AVAudioPlayer(data:") && gong.contains("if !player.play()") && gong.contains(".ambient"))
        #expect(gong.contains("guard playCount == 0 else { return }"))
    }

    // 17 — touches must reach the target view everywhere: no single-touch filtering (a resting finger would block all
    // other taps) and no system edge gestures swallowing taps on the top/bottom band (screen edge in landscape).
    @Test func touchesReachTheTargetViewInEveryRegion() throws {
        let c = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Peripheral/PeripheralSessionController.swift"), encoding: .utf8)
        let v = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Peripheral/PeripheralViews.swift"), encoding: .utf8)
        #expect(c.contains("isMultipleTouchEnabled = true") && !c.contains("isMultipleTouchEnabled = false"))
        #expect(v.contains(".defersSystemGestures(on: .all)"))
        // Two fingers at once: only the one inside the hitbox counts, the other is logged, nothing is counted twice.
        var e = try displayEngine()
        _ = run(&e, until: 3000)
        let t = try #require(e.activeTarget)
        #expect(e.touch(atMs: 3300, x: 375, y: 190, processedAtMs: 3301) == .ignored(.outsideHitbox))
        #expect(e.touch(atMs: 3300, x: t.x, y: t.y, processedAtMs: 3301) == .hit(targetId: t.id, reactionTimeMs: 300))
        #expect(e.touch(atMs: 3300, x: t.x, y: t.y, processedAtMs: 3302) == .ignored(.noVisibleTarget) && e.hitCount == 1)
        // Every region of every tested screen size can be hit at the target centre and at the hitbox edge.
        for size in Self.sizes {
            let l = try layout(size.0, size.1)
            var g = PeripheralTargetGenerator(layout: l, seed: 11)
            for _ in 0..<200 {
                let p = g.next(), half = l.configuration.hitboxPoints / 2
                for (dx, dy) in [(0.0, 0.0), (half, half), (-half, -half), (half, -half), (-half, half)] {
                    #expect(l.hitbox(x: p.x, y: p.y).contains(x: p.x + dx, y: p.y + dy), "\(size) \(p.region)")
                }
            }
        }
    }

    // 42
    @Test func drillIsPartOfDebugAndReleaseBuilds() throws {
        for file in ["Sources/FocusUI/Peripheral/PeripheralViews.swift", "Sources/FocusUI/Peripheral/PeripheralSessionController.swift",
                     "Sources/FocusCore/Neuro/PeripheralAttention.swift"] {
            #expect(!(try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)).contains("#if DEBUG"), "\(file)")
        }
    }
}
