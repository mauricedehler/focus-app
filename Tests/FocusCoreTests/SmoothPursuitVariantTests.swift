import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 06 – Smooth Pursuit 2.0: four variants under the unchanged drill id. Paths (smoothness, speed bounds, loop
/// closure), timing per variant, backward compatibility of stored sessions, history per variant, texts, accessibility.
@Suite struct SmoothPursuitVariantTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let phone = (w: 750.0, h: 381.0)

    static func trajectory(_ v: PursuitVariant) throws -> PursuitTrajectory {
        let display = try #require(v.configuration.display)
        return try #require(PursuitTrajectory(width: phone.w, height: phone.h, configuration: display))
    }

    // MARK: Drill id, variants, configuration

    @Test func drillIdAndOriginalModeKeysStayUnchanged() {
        #expect(SmoothPursuit.drillId == "neuro-infinity-thumb")
        #expect(PursuitVariant.allCases.map(\.rawValue) == ["infinity", "variable-speed", "directional", "real-world"])
        #expect(PursuitVariant.allCases.map(\.number) == [1, 2, 3, 4])
        #expect(PursuitVariant.infinity.modeKey == "display" && PursuitVariant.realWorld.modeKey == "real-world")
        #expect(PursuitVariant.of(modeKey: "display") == .infinity && PursuitVariant.of(modeKey: "real-world") == .realWorld)
        #expect(Set(PursuitVariant.allCases.map(\.modeKey)).count == 4)
    }

    @Test func variantConfigurationsMatchTheSpec() throws {
        // 01 is exactly the original eight (40 s, target colour, no path key).
        #expect(PursuitVariant.infinity.configuration == .display(PursuitDisplayConfiguration()))
        #expect(PursuitDisplayConfiguration().path == nil && PursuitDisplayConfiguration().targetColorHex == "#77DD77")
        let v = try #require(PursuitVariant.variableSpeed.configuration.display)
        #expect(v.trainingDurationSeconds == 45 && v.pathKind == .variableSpeedOval && v.targetColorHex == "#77DD77")
        let d = try #require(PursuitVariant.directional.configuration.display)
        #expect(d.trainingDurationSeconds == 45 && d.pathKind == .smoothDirectional && d.targetColorHex == "#77DD77")
        guard case .realWorld(let r) = PursuitVariant.realWorld.configuration else { Issue.record("real world"); return }
        #expect(r.trainingDurationSeconds == 60 && r.target == .thumbOrObject && r.audio == .silent)
        for variant in PursuitVariant.allCases { #expect(variant.configuration.variant == variant) }
    }

    // MARK: Paths

    @Test func infinityPathIsTheOriginalEight() throws {
        let t = try Self.trajectory(.infinity)
        for ms in stride(from: 0.0, through: 40_000, by: 137) {
            let phase = 2 * Double.pi * ms / t.cycleMs
            let p = t.position(atTrainingMs: ms)
            #expect(abs(p.x - (t.centerX + t.amplitudeX * sin(phase))) < 1e-9)
            #expect(abs(p.y - (t.centerY + t.amplitudeY * sin(2 * phase))) < 1e-9)
        }
    }

    /// No jump: the step between two 1 ms samples stays far below the target size, the speed changes only gradually,
    /// the target stays inside the safe rect and the loop closes at the end (position at the end = start).
    @Test(arguments: [PursuitVariant.variableSpeed, .directional, .infinity])
    func pathsAreSmoothBoundedAndClosed(_ variant: PursuitVariant) throws {
        let t = try Self.trajectory(variant)
        let c = try #require(variant.configuration.display)
        let r = c.targetDiameterPoints / 2
        var last = t.position(atTrainingMs: 0)
        var lastSpeed: Double?
        var maxStep = 0.0, maxSpeedChange = 0.0
        for ms in stride(from: 1.0, through: t.trainingDurationMs, by: 1) {
            let p = t.position(atTrainingMs: ms)
            let step = hypot(p.x - last.x, p.y - last.y)          // points per ms
            maxStep = max(maxStep, step)
            if let s = lastSpeed { maxSpeedChange = max(maxSpeedChange, abs(step - s)) }
            lastSpeed = step
            #expect(p.x - r >= c.geometry.edgeMarginPoints - 1e-6 && p.x + r <= Self.phone.w - c.geometry.edgeMarginPoints + 1e-6)
            #expect(p.y - r >= c.geometry.edgeMarginPoints - 1e-6 && p.y + r <= Self.phone.h - c.geometry.edgeMarginPoints + 1e-6)
            last = p
        }
        #expect(maxStep < 1.5, "\(maxStep) pt/ms")                       // < 1.5 pt per ms – no jump at 120 Hz (12 pt/frame)
        #expect(maxSpeedChange < 0.01, "\(maxSpeedChange)")             // speed changes gradually
        let start = t.position(atTrainingMs: 0), end = t.position(atTrainingMs: t.trainingDurationMs)
        #expect(abs(start.x - end.x) < 1e-6 && abs(start.y - end.y) < 1e-6)
    }

    @Test func variableSpeedStaysWithinItsBoundsAndChangesContinuously() throws {
        let t = try Self.trajectory(.variableSpeed)
        let mean = 2 * Double.pi / t.cycleMs
        var minRate = Double.infinity, maxRate = 0.0
        for ms in stride(from: 0.0, to: t.trainingDurationMs, by: 5) {
            let rate = (t.phase(atTrainingMs: ms + 0.5) - t.phase(atTrainingMs: ms - 0.5 < 0 ? 0 : ms - 0.5)) / (ms < 0.5 ? 0.5 : 1)
            minRate = min(minRate, rate)
            maxRate = max(maxRate, rate)
        }
        let m = PursuitPath.speedModulationDepth
        #expect(minRate > 0)                                              // never stops, never reverses
        #expect(minRate >= mean * (1 - m) * 0.999 && maxRate <= mean * (1 + m) * 1.001)
        #expect(maxRate / minRate > 2.5)                                  // the speed really varies (0.5× … 1.5×)
        #expect(t.completedCycles(atTrainingMs: t.trainingDurationMs) == 6)
        // Monotonic phase: the position follows the active time only.
        var prev = -1.0
        for ms in stride(from: 0.0, through: t.trainingDurationMs, by: 10) {
            let p = t.phase(atTrainingMs: ms)
            #expect(p > prev)
            prev = p
        }
    }

    @Test func directionalPathChangesDirectionSmoothly() throws {
        let t = try Self.trajectory(.directional)
        // Direction changes happen (horizontal velocity changes sign) – but through zero, never as a jump.
        var signChanges = 0
        var lastVx: Double?
        for ms in stride(from: 1.0, through: t.trainingDurationMs, by: 1) {
            let vx = t.position(atTrainingMs: ms).x - t.position(atTrainingMs: ms - 1).x
            if let l = lastVx {
                if (l < 0) != (vx < 0) { signChanges += 1 }
                #expect(abs(vx - l) < 0.01)
            }
            lastVx = vx
        }
        #expect(signChanges >= 6)
        #expect(t.completedCycles(atTrainingMs: t.trainingDurationMs) == 3)
    }

    /// Speed (pt/s) and direction per 120 Hz frame over the whole training: no standstill, no cusp (direction reversal
    /// within one frame), speeds within the measured, plausible band. Values for the iPhone landscape rect (750 × 381 pt).
    @Test(arguments: [(PursuitVariant.infinity, 140.0, 300.0), (.variableSpeed, 35.0, 330.0), (.directional, 60.0, 250.0)])
    func speedBandAndTurnRatePerFrame(_ variant: PursuitVariant, _ minSpeed: Double, _ maxSpeed: Double) throws {
        let t = try Self.trajectory(variant)
        let frame = 1000.0 / 120
        var lo = Double.infinity, hi = 0.0, maxTurn = 0.0
        var lastAngle: Double?
        var ms = 0.0
        while ms + frame <= t.trainingDurationMs {
            let a = t.position(atTrainingMs: ms), b = t.position(atTrainingMs: ms + frame)
            let speed = hypot(b.x - a.x, b.y - a.y) / frame * 1000
            lo = min(lo, speed); hi = max(hi, speed)
            let angle = atan2(b.y - a.y, b.x - a.x)
            if let l = lastAngle { maxTurn = max(maxTurn, abs(remainder(angle - l, 2 * Double.pi))) }
            lastAngle = angle
            ms += frame
        }
        #expect(lo >= minSpeed && hi <= maxSpeed, "\(lo)…\(hi) pt/s")
        #expect(maxTurn * 180 / Double.pi < 5, "\(maxTurn * 180 / Double.pi)° per frame")   // a cusp would be ~180°
    }

    @Test func directionalOffsetAvoidsTheCusp() {
        #expect(PursuitPath.directionalPhaseOffset == 0)
        // Both velocity components never vanish together: cos(2φ) = 0 ⇒ |cos(3φ + δ)| stays clearly above 0.
        for k in 0..<4 {
            let phi = Double.pi / 4 + Double(k) * Double.pi / 2
            #expect(abs(cos(3 * phi + PursuitPath.directionalPhaseOffset)) > 0.7)
        }
    }

    // MARK: Timing per variant

    @Test(arguments: PursuitVariant.allCases)
    func everyVariantEndsOnceWithExactlyOneGong(_ variant: PursuitVariant) {
        var e = PursuitSessionEngine(configuration: variant.configuration)
        e.start(atMs: 0)
        var events: [PursuitEngineEvent] = []
        var t = 0.0
        while t < e.preparationMs + e.trainingDurationMs + 2000 { events += e.tick(atMs: t); t += 8.33 }
        #expect(events.filter { $0 == .finished }.count == 1)
        #expect(events.filter { $0 == .audio(.completionGong) }.count == 1)
        #expect(events.filter { $0 == .trainingStarted }.count == 1)
        #expect(events.compactMap { if case .preparationCountdown(let n) = $0 { n } else { nil } } == [3, 2, 1])
        #expect(e.audioCues == [.completionGong])
        #expect(e.trainingDurationMs == variant.configuration.trainingDurationMs)
    }

    @Test(arguments: [PursuitVariant.variableSpeed, .directional, .realWorld])
    func pauseKeepsThePositionAndAbortHasNoGong(_ variant: PursuitVariant) throws {
        var e = PursuitSessionEngine(configuration: variant.configuration)
        e.start(atMs: 0)
        _ = e.tick(atMs: 13_000)
        e.pause(atMs: 13_000)
        #expect(e.tick(atMs: 20_000).isEmpty)
        #expect(e.frame(atMs: 20_000).phase == .paused && e.frame(atMs: 20_000).trainingMs == 10_000)
        e.resume(atMs: 20_000)
        #expect(e.frame(atMs: 20_000).trainingMs == 10_000)              // same position after resume
        if let d = variant.configuration.display {
            let traj = try #require(PursuitTrajectory(width: Self.phone.w, height: Self.phone.h, configuration: d))
            let before = traj.position(atTrainingMs: e.frame(atMs: 13_000 + 7_000).trainingMs), at = traj.position(atTrainingMs: 10_000)
            #expect(before.x == at.x && before.y == at.y)
        }
        // The end moves by exactly the pause.
        let end = e.preparationMs + e.trainingDurationMs + 7_000
        #expect(!e.tick(atMs: end - 1).contains(.finished) && e.tick(atMs: end).contains(.finished))
        var a = PursuitSessionEngine(configuration: variant.configuration)
        a.start(atMs: 0)
        _ = a.tick(atMs: 10_000)
        a.abort(atMs: 10_000)
        #expect(a.tick(atMs: 1_000_000).isEmpty && a.audioCues.isEmpty && a.frame(atMs: 1_000_000).phase == .aborted)
    }

    // MARK: Records, backward compatibility, history

    private func session(_ c: PursuitModeConfiguration, offset: Double, completed: Bool = true) throws -> SessionRecord {
        try Self.completedSession(c, offset: offset, completed: completed)
    }

    static func completedSession(_ c: PursuitModeConfiguration, offset: Double, completed: Bool = true) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: SmoothPursuit.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        var r = PursuitRecord(configuration: c)
        r.activeTrainingMs = c.trainingDurationMs
        if let d = c.display { r.display?.presentedCycles = d.plannedCycles }
        s.smoothPursuit = r
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if completed { try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1) } else {
            try s.lifecycle.abort(at: s.createdAt, sessionTimeMs: 1, reason: .userCancelled)
        }
        return s
    }

    @Test func storedSessionsWithoutTheNewKeysMapToTheOriginalVariants() throws {
        // A display session stored before 2.0 has no "path"; a real-world one has no "target".
        for (old, expected) in [(PursuitModeConfiguration.display(PursuitDisplayConfiguration()), PursuitVariant.infinity),
                                (.realWorld(PursuitRealWorldConfiguration()), .realWorld)] {
            let s = try session(old, offset: 0)
            var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(s)) as! [String: Any]
            var sp = json["smoothPursuit"] as! [String: Any]
            let data = try JSONSerialization.data(withJSONObject: sp["configuration"]!)
            var conf = try JSONSerialization.jsonObject(with: data) as! [String: Any]
            for (k, v) in conf {
                guard var inner = v as? [String: Any] else { continue }
                if var payload = inner["_0"] as? [String: Any] {
                    payload.removeValue(forKey: "path"); payload.removeValue(forKey: "target"); inner["_0"] = payload
                }
                inner.removeValue(forKey: "path"); inner.removeValue(forKey: "target")
                conf[k] = inner
            }
            sp["configuration"] = conf
            json["smoothPursuit"] = sp
            let back = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
            #expect(back.smoothPursuit?.configuration.variant == expected)
            #expect(TrainingExperience.modeKey(of: back) == expected.modeKey)
            #expect(PursuitHistory.entries([back], variant: expected).count == 1)
        }
        // New sessions round-trip with their variant.
        for v in PursuitVariant.allCases {
            let s = try session(v.configuration, offset: 0)
            let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
            #expect(back == s && back.smoothPursuit?.configuration.variant == v && back.drill?.drillId == SmoothPursuit.drillId)
        }
    }

    @Test func historyIsSeparatedPerVariantAndOldModeHistoryStillWorks() throws {
        let sessions = try PursuitVariant.allCases.enumerated().map { try session($1.configuration, offset: Double($0) * 10) }
            + [try session(PursuitVariant.directional.configuration, offset: 100, completed: false)]
        for v in PursuitVariant.allCases {
            let e = PursuitHistory.entries(sessions, variant: v)
            #expect(e.count == (v == .directional ? 2 : 1) && e.allSatisfy { $0.variant == v })
        }
        #expect(PursuitHistory.entries(sessions, mode: .display).count == 4 && PursuitHistory.entries(sessions, mode: .realWorld).count == 1)
        #expect(PursuitHistory.title(variant: .infinity) == "01 Infinity Tracking")
        #expect(PursuitHistory.title(variant: .realWorld) == "04 Real-World Pursuit")
        #expect(PursuitHistory.summary(PursuitHistory.entries(sessions, variant: .variableSpeed)[0]) == "45 Sekunden · 6 vollständige Runden dargestellt")
        #expect(PursuitHistory.summary(PursuitHistory.entries(sessions, variant: .directional)[1]) == "45 Sekunden · 3 vollständige Bahndurchläufe dargestellt")
        #expect(PursuitHistory.summary(PursuitHistory.entries(sessions, variant: .realWorld)[0]) == "60 Sekunden · Selbstgesteuert")
        #expect(!PursuitHistory.entries(sessions, variant: .directional)[0].completed)
        // Completed sessions count per variant (aborted ones do not).
        #expect(TrainingExperience.completedSessions(drillId: SmoothPursuit.drillId, mode: "directional", in: sessions) == 1)
        #expect(TrainingExperience.completedSessions(drillId: SmoothPursuit.drillId, mode: "display", in: sessions) == 1)
        #expect(TrainingActivity.activeSeconds(sessions[3]) == 60)
    }

    @Test func recoveryKeepsTheVariantRecord() throws {
        var u = pursuitBlankSession()
        u.smoothPursuit = PursuitRecord(configuration: PursuitVariant.directional.configuration)
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.smoothPursuit == u.smoothPursuit)
    }

    // MARK: Texts, safety, accessibility

    @Test func scienceAndSafetyTextsAreCarefulAndComplete() {
        #expect(PursuitTexts.scienceTitle == "Was passiert in deinem Gehirn?" && PursuitTexts.whyTitle == "Warum diese Übung?")
        let science = PursuitTexts.scienceSteps.joined(separator: " ")
        for term in ["Bewegung erkennen", "MT/V5", "MST", "Dem Ziel folgen", "Bewegungsinformationen", "So bleibt das Ziel möglichst im Bereich des schärfsten Sehens.", "Stirnhirn", "Motorische Signale", "Augenmuskeln", "Kleinhirn", "Vorhersagen und korrigieren"] { #expect(science.contains(term), "\(term)") }
        #expect(PursuitTexts.scienceLimit.hasPrefix("Nicht belegt ist") && PursuitTexts.whyText.contains("nicht untersucht"))
        #expect(PursuitTexts.scienceLimit.contains("Aus dieser Übung lässt sich nicht ableiten, dass eine bestimmte Hirnregion isoliert trainiert oder gestärkt wird."))
        #expect(!science.contains("Dem Blick folgen") && !PursuitTexts.scienceLimit.contains("gezielt trainieren"))
        #expect(PursuitTexts.complaintsQuestion == "Hast du Beschwerden bemerkt?")
        #expect(PursuitTexts.realWorldPursuitSteps.joined().contains("Kopf"))
        for text in PursuitTexts.variantUserFacing {
            for word in ["ADHS", "Diagnose", "Score", "heilt", "garantiert"] { #expect(!text.contains(word), "\(word): \(text)") }
        }
    }

    @Test func reduceMotionDoesNotSilentlyChangeTheParadigm() throws {
        for f in ["Sources/FocusUI/Pursuit/PursuitSessionController.swift", "Sources/FocusUI/Pursuit/PursuitViews.swift"] {
            let s = try source(f)
            #expect(!s.contains("accessibilityReduceMotion") && !s.contains("isReduceMotionEnabled"), "\(f)")
        }
        #expect(try source("Sources/FocusUI/Pursuit/PursuitIntroViews.swift").contains("PursuitTexts.reduceMotionNote"))
        #expect(!PursuitTexts.reduceMotionNote.isEmpty)
    }

    @Test func variantCardsAreAccessible() throws {
        let v = try source("Sources/FocusUI/Pursuit/PursuitIntroViews.swift")
        #expect(v.contains(".accessibilityLabel(") && v.contains(".accessibilityHint(PursuitTexts.variantDescription(v))"))
        #expect(v.contains("InstructionGate.instructionsRoute(.pursuit(variant))"))
    }
}
