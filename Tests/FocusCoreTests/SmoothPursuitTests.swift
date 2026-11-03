import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 06 — Unendlicher Daumen-Kreis. Behaviour tests of the trajectory, the timing engine (pause / phase
/// continuity, end, gong), the rendering summary, records, history and comparability. Numbers refer to the spec list.
@Suite struct SmoothPursuitTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let display = PursuitDisplayConfiguration()
    /// iPhone 16 Pro usable landscape rect.
    static let phone = (w: 750.0, h: 381.0)

    static func trajectory(_ w: Double = phone.w, _ h: Double = phone.h) -> PursuitTrajectory {
        PursuitTrajectory(width: w, height: h, configuration: display)!
    }

    static func runEngine(_ e: inout PursuitSessionEngine, until: Double, step: Double = 8.33) -> [(Double, PursuitEngineEvent)] {
        var out: [(Double, PursuitEngineEvent)] = []
        var t = 0.0
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    // MARK: 1–3

    // 1, 2, 3
    @Test func drillIsRegisteredAsSixthWithTwoModesAndOthersUnchanged() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-infinity-thumb"))
        #expect(d.name == "Unendlicher Daumen-Kreis" && d.version == 1 && d.paradigm == .smoothPursuit && d.scoring == nil)
        #expect(d.validationIssues().isEmpty && !d.paradigm.isTrialBased)
        #expect(DrillCatalog.all.map(\.id) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId,
                                               StroopClap.drillId, VORCancellation.drillId, SmoothPursuit.drillId, GazeStabilization.drillId,
                                               TongueCircles.drillId, AntiSaccades.drillId, NeuroBallControl.drillId, ThumbPinkySwitch.drillId])
        #expect(PursuitMode.allCases.map(\.rawValue) == ["display", "real-world"])
        for drill in [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill, VORCancellation.drill] {
            #expect(registry.drill(id: drill.id) == drill)
        }
        #expect(StroopRealWorldConfiguration().stimulusIntervalMs == 1400 && VORDisplayConfiguration().motion.targetSampleRateHz == 50)
    }

    // MARK: 4–8 Timing

    // 4, 5, 6, 7, 32
    @Test func preparationTrainingCyclesAndOneGong() {
        #expect(Self.display.preparationSeconds == 3 && Self.display.trainingDurationSeconds == 40)
        #expect(abs(Self.display.cycleMs - 40_000.0 / 6) < 1e-9 && Self.display.plannedCycles == 6)
        var e = PursuitSessionEngine(configuration: .display(Self.display))
        e.start(atMs: 0)
        let events = Self.runEngine(&e, until: 50_000)
        #expect(events.prefix(3).map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        let start = events.first { $0.1 == .trainingStarted }!.0, end = events.first { $0.1 == .finished }!.0
        #expect(start >= 3000 && start < 3009 && end >= 43_000 && end < 43_009)
        #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1 && e.audioCues == [.completionGong])
        #expect(e.trainingActiveMs(atMs: 60_000) == 40_000)
        let tr = Self.trajectory()
        #expect(tr.completedCycles(atTrainingMs: 40_000) == 6 && tr.completedCycles(atTrainingMs: 39_999) == 5)
        // One loop (half a cycle) is not a full cycle; every multiple of T counts exactly.
        let T = Self.display.cycleMs
        #expect(tr.completedCycles(atTrainingMs: T / 2) == 0 && tr.completedCycles(atTrainingMs: T) == 1)
        for n in 1...6 { #expect(tr.completedCycles(atTrainingMs: Double(n) * T) == n) }
    }

    @Test func fasterCycleIsVersionedAndFormatted() {
        #expect(PursuitRecord.currentConfigurationVersion == 2)
        #expect(PursuitRecord(configuration: .display(Self.display)).display?.plannedCycles == 6)
        var v1 = Self.display
        v1.cycleSeconds = 8
        #expect(v1.plannedCycles == 5)
        #expect(PursuitRecord(configuration: .display(v1)).comparabilityKey != PursuitRecord(configuration: .display(Self.display)).comparabilityKey)
        #expect(PursuitTexts.seconds(Self.display.cycleSeconds) == "6,7" && PursuitTexts.seconds(8) == "8")
        #expect(PursuitCycles.completed(.nan, cycleMs: 1000) == 0 && PursuitCycles.completed(-5, cycleMs: 1000) == 0)
    }

    // MARK: 8–16 Trajectory

    // 8, 9, 10, 11, 12
    @Test func centreAtZeroFourEightAndFortySecondsAndClosedPath() {
        let tr = Self.trajectory()
        let T = Self.display.cycleMs
        for t in [0.0, T / 2, T, 2 * T, 40_000] {
            let p = tr.position(atTrainingMs: t)
            #expect(abs(p.x - tr.centerX) < 1e-9 && abs(p.y - tr.centerY) < 1e-9, "\(t)")
        }
        // Closed: one full cycle later every point repeats exactly.
        for t in stride(from: 0.0, to: T, by: 137) {
            let a = tr.position(atTrainingMs: t), b = tr.position(atTrainingMs: t + T)
            #expect(abs(a.x - b.x) < 1e-6 && abs(a.y - b.y) < 1e-6)
        }
        // Lying eight: x reaches ±A at T/4 and 3T/4; y has two lobes (sin 2φ) – one loop per half cycle.
        let q = tr.position(atTrainingMs: T / 4), r = tr.position(atTrainingMs: 3 * T / 4)
        #expect(abs(q.x - (tr.centerX + tr.amplitudeX)) < 1e-9 && abs(r.x - (tr.centerX - tr.amplitudeX)) < 1e-9)
        #expect(tr.position(atTrainingMs: T / 8).y > tr.centerY && tr.position(atTrainingMs: 3 * T / 8).y < tr.centerY)
    }

    // 13, 14, 15
    @Test func positionIsContinuousAndFinite() {
        let tr = Self.trajectory()
        // Max speed: |dx/dt| ≤ 2πA/T, |dy/dt| ≤ 4πB/T → bounded step per 1 ms.
        let maxStep = (2 * Double.pi * tr.amplitudeX / tr.cycleMs) + (4 * Double.pi * tr.amplitudeY / tr.cycleMs)
        var prev = tr.position(atTrainingMs: 0)
        for k in 1...40_000 {
            let p = tr.position(atTrainingMs: Double(k))
            #expect(p.x.isFinite && p.y.isFinite)
            let step = abs(p.x - prev.x) + abs(p.y - prev.y)
            if step > maxStep + 1e-9 { Issue.record("jump at \(k) ms: \(step)") }
            prev = p
        }
        // Invalid inputs never produce NaN / ∞.
        for t in [Double.nan, .infinity, -.infinity, -500] {
            let p = tr.position(atTrainingMs: t)
            #expect(p.x.isFinite && p.y.isFinite)
        }
        // Reproducible.
        #expect(tr.position(atTrainingMs: 12_345).x == Self.trajectory().position(atTrainingMs: 12_345).x)
    }

    // 16, 17, 19
    @Test func geometryFitsEveryScreenWithoutClippingAndIsCappedOnTablets() {
        for (w, h) in [(750.0, 381.0), (667, 375), (568, 320), (874, 402), (1024, 748), (1366, 1004), (2000, 1400)] {
            let tr = Self.trajectory(w, h)
            let r = Self.display.targetDiameterPoints / 2
            #expect(tr.amplitudeX <= 320 && tr.amplitudeY <= 200)                          // no unlimited scaling
            #expect(tr.amplitudeX <= w * 0.35 + 1e-9 && tr.amplitudeY <= h * 0.22 + 1e-9)
            // The whole dot (radius + margin) stays inside the rect at every point of the path.
            for k in 0..<400 {
                let p = tr.position(atTrainingMs: Double(k) * 20)
                #expect(p.x - r >= 0 && p.x + r <= w && p.y - r >= 0 && p.y + r <= h, "\(w)×\(h) at \(k)")
            }
        }
        // iPhone landscape: 0.35 × 750 = 262.5, 0.22 × 381 = 83.82.
        let phone = Self.trajectory()
        #expect(abs(phone.amplitudeX - 262.5) < 1e-9 && abs(phone.amplitudeY - 83.82) < 1e-9)
        #expect(Self.display.orientation == .landscape)
        // Too small for the target: no trajectory instead of invalid coordinates.
        #expect(PursuitTrajectory(width: 30, height: 30, configuration: Self.display) == nil)
    }

    // 18, 20, 21, 22, 23, 24
    @Test func targetIsAStaticCircleWithCoreAndNoTrail() throws {
        #expect(Self.display.targetDiameterPoints == 24 && Self.display.coreDiameterPoints == 4)
        #expect(Self.display.targetColorHex == "#77DD77" && Self.display.coreColorHex == "#0B1A0E")
        let v = try source("Sources/FocusUI/Pursuit/PursuitSessionController.swift")
        let view = try #require(v.components(separatedBy: "final class PursuitTargetView").last?.components(separatedBy: "@MainActor").first)
        #expect(view.contains("UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: d, height: d))"))   // round in points
        #expect(view.contains("CATransaction.setDisableActions(true)"))
        for banned in ["CABasicAnimation", "UIView.animate", "withAnimation", "addLine", "strokeEnd", "transform.scale", "opacity ="] {
            #expect(!view.contains(banned), "\(banned)")
        }
    }

    // MARK: 25–31 Display link, pause, lifecycle

    // 25, 26
    @Test func displayLinkUsesTargetTimestampAndTheSingleEngineClock() throws {
        let c = try source("Sources/FocusUI/Pursuit/PursuitSessionController.swift")
        #expect(c.contains("clock.sessionMs(fromHostSeconds: link.targetTimestamp)") && c.contains("engine.tick(atMs: targetMs)"))
        #expect(c.contains("stopDisplayLink()") && c.contains("displayLink?.isPaused = true") && c.contains("displayLink?.invalidate()"))
        for banned in ["Timer.scheduledTimer", "Date()", "+= 1 /", "DispatchQueue.main.asyncAfter"] { #expect(!c.contains(banned), "\(banned)") }
    }

    // 27, 28, 29, 30
    @Test func pauseFreezesThePhaseAndResumeContinuesTheSameEight() {
        let tr = Self.trajectory()
        var e = PursuitSessionEngine(configuration: .display(Self.display))
        e.start(atMs: 0)
        _ = Self.runEngine(&e, until: 13_000)           // training 10 s
        e.pause(atMs: 13_000)
        let atPause = e.frame(atMs: 13_000)
        #expect(atPause.phase == .paused && atPause.trainingMs == 10_000)
        // 20 s paused: no time, no events, same phase.
        #expect(e.tick(atMs: 33_000).isEmpty && e.frame(atMs: 33_000).trainingMs == 10_000)
        e.resume(atMs: 33_000)
        let after = e.frame(atMs: 33_000)
        let p1 = tr.position(atTrainingMs: atPause.trainingMs), p2 = tr.position(atTrainingMs: after.trainingMs)
        #expect(p1.x == p2.x && p1.y == p2.y)           // reappears exactly where it was
        #expect(tr.completedCycles(atTrainingMs: after.trainingMs) == 1)   // no new eight started, no extra cycle
        var t = 33_000.0
        var end: Double?
        while end == nil, t < 80_000 { if e.tick(atMs: t).contains(.finished) { end = t }; t += 8 }
        #expect(abs((end ?? 0) - 63_000) < 9)          // 3 s + 40 s active + 20 s pause
    }

    // 31, 33
    @Test func abortHasNoGongAndKeepsTheRealActiveTime() {
        var e = PursuitSessionEngine(configuration: .realWorld(.init()))
        e.start(atMs: 0)
        _ = Self.runEngine(&e, until: 15_000)
        e.abort(atMs: 15_000)
        #expect(e.isAborted && e.audioCues.isEmpty && e.tick(atMs: 60_000).isEmpty)
        #expect(e.trainingActiveMs(atMs: 60_000) == 12_000)
    }

    @Test func lifecyclePausesOnBackgroundAndHidesTheDot() throws {
        let c = try source("Sources/FocusUI/Pursuit/PursuitSessionController.swift")
        #expect(c.contains("case .running where !isActive: pause(reason: .appBackgrounded)"))
        let pause = try #require(c.range(of: "func pause(reason:")), resume = try #require(c.range(of: "func resume()"))
        #expect(c[pause.upperBound..<resume.lowerBound].contains("visible: false"))
        #expect(c[pause.upperBound..<resume.lowerBound].contains("frames.breakSequence()"))
    }

    // MARK: Rendering diagnostics

    @Test func renderingSummaryDescribesFramesWithoutPerFrameStorage() {
        var r = PursuitFrameRecorder()
        var t = 0.0
        for k in 0..<1200 {
            let interval = k == 600 ? 33.3 : 8.333      // one dropped frame
            t += interval
            r.record(targetMs: t, callbackMs: k % 100 == 0 ? t + 1 : t - 2)
        }
        r.breakSequence()
        r.record(targetMs: t + 20_000, callbackMs: t + 19_990)   // after a pause: the gap is no interval
        let s = r.stats(preferredFramesPerSecond: 120)
        #expect(s.frames == 1199 && s.longIntervals == 1 && s.lateCallbacks == 12)
        #expect(abs((s.observedRateHz ?? 0) - 120) < 0.1 && (s.maxIntervalMs ?? 0) < 34)
        // The record stores only this summary.
        let labels = Mirror(reflecting: PursuitDisplayData(configuration: Self.display, trajectory: nil)).children.compactMap(\.label)
        #expect(!labels.contains("frames") && !labels.contains("samples"))
    }

    // MARK: 34–41 Cool-down, feedback, persistence, history

    // 34
    @Test func coolDownIsOptionalTenSecondsAndSkippable() throws {
        #expect(Self.display.relaxationSeconds == 10 && PursuitRealWorldConfiguration().relaxationSeconds == 10)
        #expect(PursuitTexts.coolDownText.contains("Lass deinen Arm sinken und richte deinen Blick entspannt geradeaus."))
        #expect(!PursuitTexts.coolDownText.lowercased().contains("schließe"))
        let v = try source("Sources/FocusUI/Pursuit/PursuitViews.swift")
        #expect(v.contains("Button(\"Überspringen\") { controller.skipRelaxation() }"))
    }

    // 35, 36
    @Test func feedbackIsOptionalAndUnansweredStaysNil() throws {
        #expect(PursuitTexts.trackingQuestion == "Wie gut konntest du dem Ziel folgen?")
        #expect(PursuitTexts.strainQuestion == "Wie anstrengend war die Übung für deine Augen?")
        #expect(PursuitTexts.complaintsQuestion == "Sind Beschwerden aufgetreten?")
        #expect(PursuitComplaint.allCases.map(PursuitTexts.name) == ["Augenmüdigkeit", "Unscharfes Sehen", "Kopfschmerzen", "Schwindel", "Andere Beschwerden"])
        let partial = PursuitFeedback(tracking: .good, eyeStrain: nil, complaints: [], complaintsAnswered: false, recordedAt: Fixtures.t0)
        let back = try FocusJSON.decoder().decode(PursuitFeedback.self, from: FocusJSON.encoder().encode(partial))
        #expect(back.eyeStrain == nil && back.complaintsAnswered == false && back.isSelfReport)
        #expect(PursuitFeedback(tracking: nil, eyeStrain: 14, complaints: [], complaintsAnswered: false, recordedAt: Fixtures.t0).eyeStrain == 10)
        #expect(PursuitFeedback(tracking: nil, eyeStrain: 0, complaints: [], complaintsAnswered: false, recordedAt: Fixtures.t0).eyeStrain == 0)
    }

    // 37, 38, 39
    @Test func persistenceRoundTripsAndRecoveryEndsIncomplete() throws {
        var s = pursuitBlankSession()
        var r = PursuitRecord(configuration: .display(Self.display), trajectory: Self.trajectory())
        r.activeTrainingMs = 40_000
        r.display?.presentedTrainingMs = 40_000
        r.display?.presentedCycles = 6
        r.display?.rendering = PursuitFrameRecorder().stats(preferredFramesPerSecond: 120)
        s.smoothPursuit = r
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s && back.smoothPursuit?.display?.amplitudeXPoints == 262.5)
        // Old sessions without the key still decode.
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(pursuitBlankSession())) as! [String: Any]
        json.removeValue(forKey: "smoothPursuit")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).smoothPursuit == nil)
        // Recovery: unfinished → ended as aborted, data untouched.
        var u = pursuitBlankSession()
        u.smoothPursuit = PursuitRecord(configuration: .realWorld(.init()))
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.smoothPursuit == u.smoothPursuit)
        let c = try source("Sources/FocusUI/Pursuit/PursuitSessionController.swift")
        #expect(c.contains("model.autosave(s)") && c.components(separatedBy: "persist()").count >= 5)
        let frame = try #require(c.components(separatedBy: "@objc private func frame").last?.components(separatedBy: "private func progress").first)
        #expect(!frame.contains("persist()\n        targetView") && !frame.contains("autosave"))   // never one write per frame
    }

    // 40, 41
    @Test func historyIsSeparatedByModeAndComparesOnlySameConfigurations() throws {
        func session(_ c: PursuitModeConfiguration, cycles: Int?, at offset: Double) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: SmoothPursuit.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = PursuitRecord(configuration: c)
            r.activeTrainingMs = 40_000
            if let cycles { r.display?.presentedCycles = cycles }
            s.smoothPursuit = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        var slow = Self.display
        slow.cycleSeconds = 10
        let sessions = [try session(.display(Self.display), cycles: 6, at: 10), try session(.realWorld(.init()), cycles: nil, at: 20),
                        try session(.display(slow), cycles: 4, at: 0)]
        let d = PursuitHistory.entries(sessions, mode: .display), r = PursuitHistory.entries(sessions, mode: .realWorld)
        #expect(d.count == 2 && r.count == 1)
        #expect(PursuitHistory.title(.display) == "Unendlicher Daumen-Kreis – Display" && PursuitHistory.title(.realWorld) == "Unendlicher Daumen-Kreis – Realität")
        #expect(PursuitHistory.summary(d[0]) == "40 Sekunden · 6 vollständige Achten dargestellt")
        #expect(PursuitHistory.summary(r[0]) == "40 Sekunden · Selbstgesteuert")
        #expect(PursuitHistory.differsFromLatest(d[1], in: d) && !PursuitHistory.differsFromLatest(d[0], in: d))
        #expect(!d.map(\.comparabilityKey).contains(r[0].comparabilityKey))
        var guided = PursuitRealWorldConfiguration()
        guided.audio = .guided
        #expect(PursuitRecord(configuration: .realWorld(guided)).comparabilityKey != r[0].comparabilityKey)
        #expect(TrainingActivity.activeSeconds(sessions[1]) == 40)
    }

    // MARK: 42–47

    // 42, 43, 44
    @Test func missingVideoAndAudioFallBackToTextAndSilence() throws {
        #expect(PursuitRealWorldConfiguration().audio == .silent)
        let v = try source("Sources/FocusUI/Pursuit/PursuitIntroViews.swift")
        #expect(v.contains("InstructionVideoView(resourceName: \"infinity-thumb-real-world-demo\", fileExtension: \"mp4\")"))
        // No guide audio is played or offered while no checked asset exists.
        for f in ["Sources/FocusUI/Pursuit/PursuitSessionController.swift", "Sources/FocusUI/Pursuit/PursuitViews.swift", v] {
            let s = f.hasPrefix("Sources") ? try source(f) : f
            for api in ["AVAudioPlayer(", "AVSpeechSynthesizer", "AVAudioEngine", ".pan", "forResource: \"infinity-thumb-guide"] {
                #expect(!s.contains(api), "\(api)")
            }
        }
        #expect(PursuitTexts.silentNote.contains("Eine Audioführung ist noch nicht verfügbar."))
    }

    // 45, 46
    @Test func noEyeMeasurementsAndNoScores() throws {
        let labels = (Mirror(reflecting: PursuitRecord(configuration: .display(Self.display))).children.compactMap(\.label)
            + Mirror(reflecting: PursuitDisplayData(configuration: Self.display, trajectory: nil)).children.compactMap(\.label))
            .joined(separator: " ").lowercased()
        for banned in ["gain", "saccade", "score", "index", "neural", "cerebell", "fatigue", "eyeposition"] { #expect(!labels.contains(banned), "\(banned)") }
        let text = (PursuitTexts.allUserFacing + [SmoothPursuit.drill.evidence.rationale]).joined(separator: " ").lowercased()
        for banned in ["smooth pursuit score", "neural endurance", "visual performance", "kleinhirn", "dmn-", "heilt", "garantiert"] {
            #expect(!text.contains(banned), "\(banned)")
        }
        #expect(PursuitTexts.introNote.contains("Die App misst keine Augenbewegungen."))
    }

    // 47
    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/SmoothPursuitTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }

    @Test func instructionTextsAreAsSpecified() {
        #expect(PursuitTexts.displaySteps.count == 7 && PursuitTexts.displaySteps[2] == "Folge seiner Bewegung möglichst fließend mit den Augen.")
        #expect(PursuitTexts.displaySteps[6] == "Bei Schwindel, Doppelbildern oder anderen Beschwerden die Übung beenden.")
        #expect(PursuitTexts.realWorldSteps.count == 9 && PursuitTexts.realWorldSteps[4] == "Zeichne langsam eine liegende Acht in die Luft.")
        let all = PursuitTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["50 cm", "maximal", "so schnell", "durchgestreckt sein muss", "fest anspannen"] { #expect(!all.contains(banned), "\(banned)") }
        #expect(PursuitTexts.armNote == "Der Arm muss nicht vollständig durchgestreckt sein.")
    }
}

/// A synthetic, empty training session (no device or user data).
func pursuitBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training, createdAt: Fixtures.t0, appVersion: "test",
                  device: Fixtures.device, timingClock: .simulated)
}
