import Foundation
import Testing
@testable import FocusCore

/// BREATH-002 Phase B1: one breathwork engine for different phase sequences. BREATH-001 must stay bit-identical; its
/// golden values were generated from the unchanged code of commit f8690cd (same scripted sessions, FNV-1a 64 hashes of
/// the stored record, phase starts, curve samples, labels and texts; two full stored sessions as JSON).
@Suite struct BreathSequenceTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    static let userId = UUID(uuidString: "00000000-0000-0000-0000-0000000000AA")!
    static let device = DeviceContext(model: "iPhone", osVersion: "26.0", inputMethod: .touch, displayRefreshRateHz: 120)

    private func run(_ c: BreathModeConfiguration) -> BreathSessionRun {
        BreathSessionRun(configuration: c, userId: Self.userId, appVersion: "0.1.0", device: Self.device, createdAt: Self.t0)
    }

    private func date(_ ms: Double) -> Date { Self.t0.addingTimeInterval(ms / 1000) }

    /// The scripted session of the golden generator: 120 Hz frames, optional app-background pause of 7.9 s, optional abort.
    private func scripted(_ c: BreathModeConfiguration, pauseAt: Double? = nil, abortAt: Double? = nil) throws -> BreathSessionRun {
        var r = run(c)
        try r.start(at: Self.t0)
        var t = 0.0
        var paused = false
        while !r.isEnded && t < 400_000 {
            if let p = pauseAt, !paused, t >= p {
                r.pause(atMs: t, reason: .appBackgrounded, at: date(t)); paused = true; t += 7900
                r.resume(atMs: t, at: date(t))
            }
            if let a = abortAt, t >= a { r.abort(atMs: t, at: date(t)); break }
            _ = r.advance(toMs: t, at: date(t))
            t += 1000.0 / 120
        }
        return r
    }

    /// Drives a run frame by frame (60 Hz) up to `to` and returns the events.
    @discardableResult
    private func drive(_ r: inout BreathSessionRun, from: Double, to: Double, hz: Double = 60) -> [BreathEngineEvent] {
        var events: [BreathEngineEvent] = []
        var t = from
        while t <= to + 1e-9 {
            events += r.advance(toMs: t, at: date(t))
            if r.isEnded { break }
            t += 1000 / hz
        }
        return events
    }

    private static func fnv(_ s: String) -> String {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in s.utf8 { h ^= UInt64(b); h = h &* 0x0000_0100_0000_01b3 }
        return String(h, radix: 16)
    }

    // MARK: BREATH-001 unchanged (golden values of f8690cd)

    struct Golden { let key, state, record, marks, samples, labels, title, timing, flow: String }

    static let golden: [String: Golden] = [
        "quick3": Golden(key: "breath-physiological-sigh|v1|quick-reset|c1|8d65d729ab244b89", state: "completed", record: "8c07be9d08d08f4e", marks: "15139b6f74642f71",
                       samples: "34e1f21351085fe6", labels: "c27b42afb3319c21", title: "4d2fc7a0dc2b2906",
                       timing: "9b267619aa5a1c6", flow: "2c823bbc26abcd0"),
        "daily": Golden(key: "breath-physiological-sigh|v1|daily-regulation|c1|37c65daeb6cdb81", state: "completed", record: "31747b89dde01280", marks: "e5f1a1e1b4362651",
                       samples: "34e1f21351085fe6", labels: "3f18bdc53dd986ca", title: "bc85cbf612882749",
                       timing: "9b267619aa5a1c6", flow: "43716d8cccaddce1"),
        "dailyAbort": Golden(key: "breath-physiological-sigh|v1|daily-regulation|c1|9f792781b162d373", state: "aborted", record: "59cb50e315086b38", marks: "e5f1a1e1b4362651",
                       samples: "34e1f21351085fe6", labels: "2070afb8bd71052c", title: "bc85cbf612882749",
                       timing: "9b267619aa5a1c6", flow: "43716d8cccaddce1"),
        "customSigh": Golden(key: "breath-physiological-sigh|v1|daily-regulation|c1|c9b101401ccf3d02", state: "completed", record: "eacc039cf52bcf25", marks: "57f7d5a33c2c05f1",
                       samples: "fee790feed172ca7", labels: "3168555c7aa6366e", title: "bc85cbf612882749",
                       timing: "e0df749cf2f48b80", flow: "43716d8cccaddce1"),
    ]

    static let sighCases: [(String, BreathModeConfiguration, Double?, Double?)] = [
        ("quick3", .quickReset(.init(cycles: 3)), nil, nil),
        ("daily", .dailyRegulation(.init()), 50_000, nil),
        ("dailyAbort", .dailyRegulation(.init(hapticCues: true, completionSound: true)), 20_000, 61_234),
        ("customSigh", .dailyRegulation(.init(targetDurationSeconds: 60,
                                              pattern: BreathPattern(inhaleMs: 1800, topUpMs: 700, exhaleMs: 6400, inhaleLevel: 0.75))), nil, nil),
    ]

    @Test(arguments: sighCases.map(\.0))
    func physiologicalSighIsBitIdenticalToTheGoldenValues(_ name: String) throws {
        let (_, c, pauseAt, abortAt) = try #require(Self.sighCases.first { $0.0 == name })
        let g = try #require(Self.golden[name])
        let r = try scripted(c, pauseAt: pauseAt, abortAt: abortAt)
        let record = try #require(r.session.breathwork)
        // Stored record (phase transitions, cycles, active time, pauses, configuration) and its comparability key.
        #expect(Self.fnv(String(decoding: try FocusJSON.encoder().encode(record), as: UTF8.self)) == g.record)
        #expect(record.comparabilityKey == g.key && "\(r.state)" == g.state)
        #expect(r.session.drill?.drillId == PhysiologicalSigh.drillId && r.session.drill?.drillVersion == PhysiologicalSigh.version)
        // Three phases per cycle, same planned starts.
        let engine = BreathSessionEngine(configuration: c)
        #expect(engine.phasesPerCycle == 3)
        let marks = (0..<(engine.plannedCycles * engine.phasesPerCycle)).map { i -> String in
            let m = engine.mark(i)
            return "\(m.cycle),\(m.phase.rawValue),\(m.plannedTrainingMs)"
        }
        #expect(Self.fnv(marks.joined(separator: ";")) == g.marks)
        // The sequence the engine now samples gives the former curve values bit for bit.
        let pattern = try #require(c.pattern)
        let samples = stride(from: -10.0, through: pattern.cycleMs * 2 + 10, by: 7.3).map { ms -> String in
            let s = c.sequence.sample(atMs: ms)
            return "\(s.phase.rawValue),\(s.phaseProgress.bitPattern),\(s.level.bitPattern)"
        }
        #expect(Self.fnv(samples.joined(separator: ";")) == g.samples)
        // Display of existing sessions: labels, history title, timing and flow texts.
        var labels: [String] = []
        for ms in stride(from: 0.0, through: 70_000, by: 997) {
            let l = BreathSessionLabels(frame: r.frame(atMs: ms), configuration: c)
            labels.append("\(l.phaseWord ?? "-")|\(l.cycleText ?? "-")|\(l.targetText ?? "-")|"
                          + "\(l.targetProgress.map { String($0.bitPattern) } ?? "-")|\(l.finishingNote ?? "-")")
        }
        #expect(Self.fnv(labels.joined(separator: ";")) == g.labels)
        #expect(Self.fnv(BreathHistory.title(c.mode)) == g.title)
        #expect(Self.fnv(BreathTexts.timing(c)) == g.timing && BreathTexts.timing(c) == BreathTexts.timing(pattern))
        #expect(Self.fnv(BreathTexts.flowNote(c)) == g.flow)
    }

    @Test func sighTextsAndInstructionFingerprintsAreUnchanged() {
        #expect(Self.fnv(BreathTexts.allUserFacing.joined(separator: "\n")) == "b8eb300d74222b42")
        let protocols = BreathMode.modes(forDrill: PhysiologicalSigh.drillId).map { "\(BreathInstructions.instructionProtocol($0))" }
        #expect(protocols == [
            #"InstructionProtocol(drillId: "breath-physiological-sigh", mode: "quick-reset", drillVersion: 1, fingerprint: "57de96dbad7af440")"#,
            #"InstructionProtocol(drillId: "breath-physiological-sigh", mode: "daily-regulation", drillVersion: 1, fingerprint: "490d5c99942c1cbd")"#,
        ])
        #expect(BreathMode.modes(forDrill: PhysiologicalSigh.drillId) == [.quickReset, .dailyRegulation])
    }

    /// Old SessionRecords (written by f8690cd) are read and written back exactly as f8690cd does – no migration. (The
    /// repository's date format can round a millisecond on a decode/encode round trip; f8690cd behaves identically, so the
    /// reference is f8690cd's own re-encoding of the stored JSON.)
    @Test(arguments: [(Self.storedQuickReset, "7ff380a58ce82bdc"), (Self.storedDailyAborted, "505f644cd55359a3")])
    func oldSessionRecordsDecodeAndReencodeUnchanged(_ json: String, headReencoded: String) throws {
        let s = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(s.schemaVersion == 3 && focusSchemaVersion == 3 && s.drill?.drillId == PhysiologicalSigh.drillId)
        let once = try FocusJSON.encoder().encode(s)
        #expect(Self.fnv(String(decoding: once, as: UTF8.self)) == headReencoded)
        let r = try #require(s.breathwork)
        #expect(r.configuration.sequence.phases == PhysiologicalSigh.phases)
        #expect(r.phaseTransitions.allSatisfy { PhysiologicalSigh.phases.contains($0.phase) })
        // History and progress read them as before.
        #expect(BreathHistory.entries([s], mode: r.modeId).count == 1 && BreathworkActivity.isBreathwork(s))
    }

    // MARK: BREATH-002 – four phases on the same engine

    @Test func classicBoxHasFourEqualPhasesAndEndsAfterTheFullCycle() {
        let c = BreathModeConfiguration.classicBox(.classic())
        #expect(c.mode == .classicBox && c.drillId == BoxBreathing.drillId && c.pattern == nil)
        #expect(c.sequence.phases == [.inhale, .holdFull, .exhale, .holdEmpty] && c.sequence.cycleMs == 16_000)
        let engine = BreathSessionEngine(configuration: c)
        #expect(engine.phasesPerCycle == 4)
        #expect((0..<5).map { engine.mark($0).plannedTrainingMs } == [0, 4000, 8000, 12_000, 16_000])
        #expect((0..<5).map { engine.mark($0).phase } == [.inhale, .holdFull, .exhale, .holdEmpty, .inhale])
        // 3 min target → 12 full cycles = 192 s (the end lies 12 s after the target, never inside a cycle).
        #expect(c.targetDurationSeconds == 180 && c.plannedCycles == 12 && c.plannedTrainingMs == 192_000)
        #expect(BoxPattern.classic.isEqualSided && BoxPattern.classic.validationIssues().isEmpty)
    }

    @Test func holdsAreFlatAndTheFigureIsContinuous() {
        let s = BoxPattern.classic.sequence
        for ms in stride(from: 4000.0, to: 8000, by: 250) { #expect(s.sample(atMs: ms).phase == .holdFull && s.sample(atMs: ms).level == 1) }
        for ms in stride(from: 12_000.0, to: 16_000, by: 250) { #expect(s.sample(atMs: ms).phase == .holdEmpty && s.sample(atMs: ms).level == 0) }
        // Linear progress inside a hold (the square's dot moves evenly along the side).
        #expect(abs(s.sample(atMs: 5000).phaseProgress - 0.25) < 1e-12 && abs(s.sample(atMs: 14_000).phaseProgress - 0.5) < 1e-12)
        var last = s.sample(atMs: 0).level
        for i in 1...16_000 {
            let v = s.sample(atMs: Double(i)).level
            #expect(abs(v - last) < 0.001) // no jump at any boundary
            last = v
        }
    }

    @Test func zeroSecondHoldsAreSkipped() throws {
        let noHolds = BreathModeConfiguration.customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 0, durationMinutes: 1))
        #expect(noHolds.sequence.phases == [.inhale, .exhale] && noHolds.sequence.cycleMs == 10_000)
        let oneHold = BreathModeConfiguration.customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 2, exhaleSeconds: 6, holdEmptySeconds: 0, durationMinutes: 1))
        #expect(oneHold.sequence.phases == [.inhale, .holdFull, .exhale] && BreathSessionEngine(configuration: oneHold).phasesPerCycle == 3)
        // A whole session: no hold transition is recorded, no hold is ever shown.
        var r = run(noHolds)
        try r.start(at: Self.t0)
        let events = drive(&r, from: 0, to: 70_000)
        let record = try #require(r.record)
        #expect(r.state == .completed && record.completedCycles == 6 && record.activeTrainingMs == 60_000)
        #expect(record.phaseTransitions.count == 12 && !record.phaseTransitions.contains { $0.phase == .holdFull || $0.phase == .holdEmpty })
        #expect(!events.contains { if case .phaseStarted(let m) = $0 { m.phase == .holdFull || m.phase == .holdEmpty } else { false } })
        for ms in stride(from: 0.0, through: 10_000, by: 50) { #expect(noHolds.sequence.sample(atMs: ms).phase != .holdFull) }
    }

    @Test func cyclesCountOnlyAfterTheEmptyHoldEnds() throws {
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        let events = drive(&r, from: 0, to: 3000 + 15_990)
        #expect(r.frame(atMs: 3000 + 15_990).completedCycles == 0 && r.record?.completedCycles == 0)
        #expect(!events.contains(.cycleCompleted(1)))
        let next = r.advance(toMs: 3000 + 16_000, at: date(19_000))
        #expect(next.contains(.cycleCompleted(1)) && r.record?.completedCycles == 1)
        #expect(r.record?.activeTrainingMs == 16_000) // kept current for the per-cycle autosave (C4)
        // Order of the recorded transitions: cycle-major, four per cycle.
        #expect(r.record?.phaseTransitions.map(\.phase) == [.inhale, .holdFull, .exhale, .holdEmpty, .inhale])
    }

    @Test func classicBoxCompletesAfterTheLastCycle() throws {
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        let events = drive(&r, from: 0, to: 3000 + 200_000, hz: 120)
        let record = try #require(r.record)
        #expect(r.state == .completed && r.session.phase == .completed)
        #expect(record.completedCycles == 12 && record.plannedCycles == 12 && record.activeTrainingMs == 192_000)
        #expect(record.phaseTransitions.count == 48 && record.trainingEndedAtSessionMs.map { abs($0 - 195_000) < 10 } == true)
        #expect(events.filter { if case .cycleCompleted = $0 { true } else { false } }.count == 12 && events.last == .finished)
        // Detected within one 120 Hz frame (the engine's existing 1e-6 ms tolerance allows float noise below 0).
        #expect(record.phaseTransitions.allSatisfy { $0.detectionLagMs >= -1e-6 && $0.detectionLagMs < 1000.0 / 120 + 1e-6 })
        #expect(r.session.drill?.drillId == BoxBreathing.drillId && r.session.drill?.drillVersion == BoxBreathing.version)
        #expect(record.comparabilityKey.hasPrefix("breath-box-breathing|v1|classic-box|c1|"))
    }

    @Test func pauseAndResumeStopTheBoxClock() throws {
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 5000)                                  // inside the first full hold
        r.pause(atMs: 8000, reason: .userPaused, at: date(8000))
        let during = r.frame(atMs: 20_000)
        #expect(r.isPaused && during.stage == .paused && abs(during.trainingMs - 5000) < 20 && during.sample?.phase == .holdFull)
        #expect(r.advance(toMs: 20_000, at: date(20_000)).isEmpty)          // nothing happens while paused
        r.resume(atMs: 20_000, at: date(20_000))
        drive(&r, from: 20_000, to: 20_000 + 11_100)
        #expect(abs(r.frame(atMs: 31_100).trainingMs - 16_100) < 20 && r.record?.completedCycles == 1)
        #expect(r.record?.pauses.count == 1 && r.record?.pauses.first?.reason == .userPaused)
    }

    @Test func backgroundInterruptionIsRecordedAndTheSessionStillCompletes() throws {
        var r = run(.customBox(.custom(inhaleSeconds: 3, holdFullSeconds: 3, exhaleSeconds: 3, holdEmptySeconds: 3, durationMinutes: 1)))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 30_000)
        r.pause(atMs: 33_000, reason: .appBackgrounded, at: date(33_000))
        r.resume(atMs: 45_000, at: date(45_000))
        drive(&r, from: 45_000, to: 45_000 + 40_000)
        let record = try #require(r.record)
        #expect(r.state == .completed && record.completedCycles == 5 && record.activeTrainingMs == 60_000)
        #expect(record.pauses.count == 1 && record.pauses.first?.reason == .appBackgrounded)
        #expect(record.sessionDurationMs.map { $0 > record.activeTrainingMs + 11_000 } == true) // wall time includes the pause
    }

    @Test func boxSessionsAutosaveWithoutDuplicatesAndRoundTripInFormatV3() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("breath-b1-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        try repo.save(r.session)
        var t = 0.0
        while !r.isEnded && t < 300_000 {
            if r.advance(toMs: t, at: date(t)).contains(where: { if case .cycleCompleted = $0 { true } else { false } }) { try repo.save(r.session) }
            t += 1000.0 / 60
        }
        try repo.save(r.session)
        let loaded = try repo.allSessions()
        #expect(loaded.sessions.count == 1 && loaded.unreadable.isEmpty)
        let back = try #require(loaded.sessions.first)
        #expect(back == r.session && back.schemaVersion == 3 && back.breathwork?.configuration == .classicBox(.classic()))
        #expect(BreathHistory.entries([back], mode: .classicBox).count == 1 && BreathHistory.entries([back], mode: .quickReset).isEmpty)
        // B5.2A: counted as breathwork (progress card, history symbol) like BREATH-001.
        #expect(BreathHistory.title(.classicBox) == "Box Breathing – Classic Box" && BreathworkActivity.isBreathwork(back))
    }

    // MARK: BREATH-002 data

    @Test func customValuesAreClampedToTheSafeLimits() {
        let c = BoxBreathingConfiguration.custom(inhaleSeconds: 1, holdFullSeconds: 12, exhaleSeconds: 20, holdEmptySeconds: -3, durationMinutes: 9)
        #expect(c.pattern == BoxPattern(inhaleMs: 3000, holdFullMs: 6000, exhaleMs: 8000, holdEmptyMs: 0))
        #expect(c.pattern.validationIssues().isEmpty && !c.pattern.isEqualSided && c.targetDurationSeconds == 300)
        #expect(BoxBreathingConfiguration.custom(durationMinutes: 0).targetDurationSeconds == 60)
        #expect(BoxBreathingConfiguration.custom() == { var x = BoxBreathingConfiguration.classic(); x.hapticCues = false; return x }())
        // Slow breathing only: at most 10 breaths per minute, holds never longer than 6 s.
        #expect(BoxPattern.custom(inhaleSeconds: 0, holdFullSeconds: 0, exhaleSeconds: 0, holdEmptySeconds: 0).cycleMs == 6000)
        #expect(BoxPattern.holdFullSeconds.upperBound == 6 && BoxPattern.holdEmptySeconds.upperBound == 6)
        // 2.5 s inhale: not whole seconds and below 3 s; 7 s hold: above 6 s.
        #expect(BoxPattern(inhaleMs: 2500, holdFullMs: 7000, exhaleMs: 4000, holdEmptyMs: 4000).validationIssues().count == 3)
        // Defaults: haptics and sound off, 3 s preparation.
        let classic = BoxBreathingConfiguration.classic()
        #expect(!classic.hapticCues && !classic.completionSound && classic.preparationSeconds == 3)
    }

    @Test func plannedCyclesNeverCutACycle() {
        for (pattern, minutes, cycles) in [((3, 3, 3, 3), 1, 5), ((4, 4, 4, 4), 5, 19), ((5, 5, 5, 5), 3, 9), ((6, 6, 8, 6), 5, 12), ((3, 0, 3, 0), 1, 10)] {
            let c = BoxBreathingConfiguration.custom(inhaleSeconds: pattern.0, holdFullSeconds: pattern.1, exhaleSeconds: pattern.2,
                                                     holdEmptySeconds: pattern.3, durationMinutes: minutes)
            #expect(c.plannedCycles == cycles, "\(pattern) \(minutes) min")
            #expect(Double(c.plannedCycles) * c.pattern.cycleMs >= c.targetDurationSeconds * 1000)
            #expect(Double(c.plannedCycles - 1) * c.pattern.cycleMs < c.targetDurationSeconds * 1000)
        }
    }

    @Test func boxDrillIsValidE1AndRegisteredOnce() throws {
        let d = BoxBreathing.drill
        #expect(d.validationIssues().isEmpty && d.id == "breath-box-breathing" && BoxBreathing.code == "BREATH-002")
        #expect(d.evidence.tier == .e1Mechanistic && d.scoring == nil && d.progression.allowedVariables.isEmpty && d.paradigm == .pacedBreathing)
        #expect(d.safety.neverDuring == UnsafeContext.allCases && (d.safety.notes ?? "").contains("water") && (d.safety.notes ?? "").contains("shortened or skipped"))
        // B5.2A: registered exactly once through the breathwork catalog – a second registration is refused.
        var registry = try DrillCatalog.registry()
        #expect(registry.drill(id: BoxBreathing.drillId) == d && DrillCatalog.breathworkDrillIds.contains(BoxBreathing.drillId))
        #expect(throws: DrillRegistryError.duplicateId(BoxBreathing.drillId)) { try registry.register(d) }
        #expect(DrillCatalog.breathwork.map(\.id).filter { $0 == BoxBreathing.drillId }.count == 1 && !DrillCatalog.all.contains(d))
        #expect(BreathMode.modes(forDrill: BoxBreathing.drillId) == [.classicBox, .customBox])
        #expect(BreathInstructions.steps(.classicBox).count == 6) // B2: the four-phase instructions (classic pattern)
    }

    @Test func boxTextsStayFunctional() {
        // The words may appear only in the two approved negations ("nicht nachgewiesen", "keine Rekorde").
        let negations = [BoxBreathingTexts.evidenceNote, BoxBreathingTexts.noScoreNote]
        let lower = BoxBreathingTexts.allUserFacing.filter { !negations.contains($0) }.joined(separator: " ").lowercased()
        #expect(BoxBreathingTexts.evidenceNote.contains("nicht nachgewiesen") && BoxBreathingTexts.noScoreNote.hasPrefix("Keine Bewertung und keine Rekorde"))
        for phrase in ["nervensystem", "vagus", "co2", "co₂", "zwerchfell", "adrenalin", "nachweislich", "konzentration", "fokus",
                       "leistung", "schlaf", "herzfrequenz", "heilt", "therapie", "garantiert", "maximal ein", "so lange wie möglich",
                       "durchhalten", "rekord", "score", "aktiviert", "gehirn"] {
            #expect(!lower.contains(phrase), "forbidden: \(phrase)")
        }
        #expect(BoxBreathingTexts.timing(.classic) == "Einatmen 4 s · Halten 4 s · Ausatmen 4 s · Halten 4 s")
        #expect(BoxBreathingTexts.safetyItems.contains { $0.contains("jederzeit verkürzen oder auslassen") })
        #expect([BreathPhase.holdFull, .holdEmpty].allSatisfy { BreathTexts.spokenCue($0) == "Halten" })
        #expect(BoxBreathingTexts.phaseTitle(.holdFull) != BoxBreathingTexts.phaseTitle(.holdEmpty))
    }

    // MARK: Fixtures – stored by f8690cd

    static let storedQuickReset = #"""
{
  "appVersion" : "0.1.0",
  "breathwork" : {
    "activeTrainingMs" : 26400,
    "audioCues" : [

    ],
    "completedCycles" : 3,
    "configuration" : {
      "quickReset" : {
        "_0" : {
          "completionSound" : false,
          "cycles" : 3,
          "hapticCues" : false,
          "pattern" : {
            "exhaleMs" : 6000,
            "inhaleLevel" : 0.8,
            "inhaleMs" : 2000,
            "topUpMs" : 800,
            "version" : 1
          },
          "preparationSeconds" : 3
        }
      }
    },
    "configurationVersion" : 1,
    "modeId" : "quick-reset",
    "pauses" : [

    ],
    "phaseTransitions" : [
      {
        "cycle" : 1,
        "detectedTrainingMs" : 1.000444171950221e-11,
        "phase" : "inhale",
        "plannedTrainingMs" : 0
      },
      {
        "cycle" : 1,
        "detectedTrainingMs" : 1999.9999999999973,
        "phase" : "top-up",
        "plannedTrainingMs" : 2000
      },
      {
        "cycle" : 1,
        "detectedTrainingMs" : 2799.999999999968,
        "phase" : "exhale",
        "plannedTrainingMs" : 2800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 8800.000000000144,
        "phase" : "inhale",
        "plannedTrainingMs" : 8800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 10800.00000000029,
        "phase" : "top-up",
        "plannedTrainingMs" : 10800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 11600.000000000347,
        "phase" : "exhale",
        "plannedTrainingMs" : 11600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 17599.999999999865,
        "phase" : "inhale",
        "plannedTrainingMs" : 17600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 19599.999999999574,
        "phase" : "top-up",
        "plannedTrainingMs" : 19600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 20399.999999999458,
        "phase" : "exhale",
        "plannedTrainingMs" : 20400
      }
    ],
    "plannedCycles" : 3,
    "plannedTrainingMs" : 26400,
    "trainingEndedAtSessionMs" : 29399.999999998585,
    "trainingStartedAtSessionMs" : 3000.00000000001
  },
  "device" : {
    "displayRefreshRateHz" : 120,
    "inputMethod" : "touch",
    "isSimulator" : false,
    "model" : "iPhone",
    "osVersion" : "26.0"
  },
  "drill" : {
    "drillId" : "breath-physiological-sigh",
    "drillVersion" : 1
  },
  "id" : "0D546BC9-0BBA-4DD3-8610-496E7D1B714E",
  "kind" : "training",
  "lifecycle" : {
    "events" : [
      {
        "at" : "2027-01-15T08:00:00.000Z",
        "phase" : "created"
      },
      {
        "at" : "2027-01-15T08:00:00.000Z",
        "phase" : "running",
        "sessionTimeMs" : 0
      },
      {
        "at" : "2027-01-15T08:00:29.399Z",
        "phase" : "completed",
        "sessionTimeMs" : 29399.999999998585
      }
    ]
  },
  "schemaVersion" : 3,
  "timingClock" : "machAbsoluteTime",
  "trials" : [

  ],
  "userId" : "00000000-0000-0000-0000-0000000000AA"
}
"""#

    static let storedDailyAborted = #"""
{
  "appVersion" : "0.1.0",
  "breathwork" : {
    "activeTrainingMs" : 50341.666666674195,
    "audioCues" : [

    ],
    "completedCycles" : 5,
    "configuration" : {
      "dailyRegulation" : {
        "_0" : {
          "completionSound" : true,
          "hapticCues" : true,
          "pattern" : {
            "exhaleMs" : 6000,
            "inhaleLevel" : 0.8,
            "inhaleMs" : 2000,
            "topUpMs" : 800,
            "version" : 1
          },
          "preparationSeconds" : 3,
          "targetDurationSeconds" : 300
        }
      }
    },
    "configurationVersion" : 1,
    "modeId" : "daily-regulation",
    "pauses" : [
      {
        "atActiveMs" : 20008.333333333285,
        "durationMs" : 7900,
        "reason" : "appBackgrounded",
        "startedAtSessionMs" : 20008.333333333285
      }
    ],
    "phaseTransitions" : [
      {
        "cycle" : 1,
        "detectedTrainingMs" : 1.000444171950221e-11,
        "phase" : "inhale",
        "plannedTrainingMs" : 0
      },
      {
        "cycle" : 1,
        "detectedTrainingMs" : 1999.9999999999973,
        "phase" : "top-up",
        "plannedTrainingMs" : 2000
      },
      {
        "cycle" : 1,
        "detectedTrainingMs" : 2799.999999999968,
        "phase" : "exhale",
        "plannedTrainingMs" : 2800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 8800.000000000144,
        "phase" : "inhale",
        "plannedTrainingMs" : 8800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 10800.00000000029,
        "phase" : "top-up",
        "plannedTrainingMs" : 10800
      },
      {
        "cycle" : 2,
        "detectedTrainingMs" : 11600.000000000347,
        "phase" : "exhale",
        "plannedTrainingMs" : 11600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 17599.999999999865,
        "phase" : "inhale",
        "plannedTrainingMs" : 17600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 19599.999999999574,
        "phase" : "top-up",
        "plannedTrainingMs" : 19600
      },
      {
        "cycle" : 3,
        "detectedTrainingMs" : 20399.999999999458,
        "phase" : "exhale",
        "plannedTrainingMs" : 20400
      },
      {
        "cycle" : 4,
        "detectedTrainingMs" : 26400.00000000056,
        "phase" : "inhale",
        "plannedTrainingMs" : 26400
      },
      {
        "cycle" : 4,
        "detectedTrainingMs" : 28400.000000001142,
        "phase" : "top-up",
        "plannedTrainingMs" : 28400
      },
      {
        "cycle" : 4,
        "detectedTrainingMs" : 29200.000000001375,
        "phase" : "exhale",
        "plannedTrainingMs" : 29200
      },
      {
        "cycle" : 5,
        "detectedTrainingMs" : 35200.00000000312,
        "phase" : "inhale",
        "plannedTrainingMs" : 35200
      },
      {
        "cycle" : 5,
        "detectedTrainingMs" : 37200.0000000037,
        "phase" : "top-up",
        "plannedTrainingMs" : 37200
      },
      {
        "cycle" : 5,
        "detectedTrainingMs" : 38000.000000003936,
        "phase" : "exhale",
        "plannedTrainingMs" : 38000
      },
      {
        "cycle" : 6,
        "detectedTrainingMs" : 44000.00000000568,
        "phase" : "inhale",
        "plannedTrainingMs" : 44000
      },
      {
        "cycle" : 6,
        "detectedTrainingMs" : 46000.000000006265,
        "phase" : "top-up",
        "plannedTrainingMs" : 46000
      },
      {
        "cycle" : 6,
        "detectedTrainingMs" : 46800.0000000065,
        "phase" : "exhale",
        "plannedTrainingMs" : 46800
      }
    ],
    "plannedCycles" : 35,
    "plannedTrainingMs" : 308000,
    "targetDurationSeconds" : 300,
    "trainingEndedAtSessionMs" : 61241.666666674195,
    "trainingStartedAtSessionMs" : 3000.00000000001
  },
  "device" : {
    "displayRefreshRateHz" : 120,
    "inputMethod" : "touch",
    "isSimulator" : false,
    "model" : "iPhone",
    "osVersion" : "26.0"
  },
  "drill" : {
    "drillId" : "breath-physiological-sigh",
    "drillVersion" : 1
  },
  "id" : "0C69BC0B-6018-4CEE-88D4-638C06DB4887",
  "kind" : "training",
  "lifecycle" : {
    "events" : [
      {
        "at" : "2027-01-15T08:00:00.000Z",
        "phase" : "created"
      },
      {
        "at" : "2027-01-15T08:00:00.000Z",
        "phase" : "running",
        "sessionTimeMs" : 0
      },
      {
        "at" : "2027-01-15T08:00:20.008Z",
        "interruptionReason" : "appBackgrounded",
        "phase" : "interrupted",
        "sessionTimeMs" : 20008.333333333285
      },
      {
        "at" : "2027-01-15T08:00:27.908Z",
        "phase" : "running",
        "sessionTimeMs" : 27908.333333333285
      },
      {
        "abortReason" : "userCancelled",
        "at" : "2027-01-15T08:01:01.241Z",
        "phase" : "aborted",
        "sessionTimeMs" : 61241.666666674195
      }
    ]
  },
  "schemaVersion" : 3,
  "timingClock" : "machAbsoluteTime",
  "trials" : [

  ],
  "userId" : "00000000-0000-0000-0000-0000000000AA"
}
"""#
}
