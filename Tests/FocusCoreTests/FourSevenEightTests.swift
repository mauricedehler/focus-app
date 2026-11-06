import Foundation
import Testing
@testable import FocusCore

/// BREATH-004 4-7-8 Breathing – B4.2 core: both timings of the ratio 4 : 7 : 8, exact phases, four full cycles, cycle
/// boundaries, pause in every phase with a restart at a new full cycle, interrupted cycles, guided vs. planned time,
/// background, abort, idempotent end, end-cue configuration, persistence, backward compatibility, unknown modes, the
/// unchanged Box Custom hold limit and the regression of BREATH-001/-002/-003. Deterministic: the engine gets session
/// milliseconds injected – no real waiting.
@Suite struct FourSevenEightTests {
    static let prep = 3000.0

    static func config(_ v: FourSevenEightVariant = .classic, sound: Bool = false, haptic: Bool = false) -> BreathModeConfiguration {
        .fourSevenEight(FourSevenEightConfiguration(variant: v, hapticCues: haptic, completionSound: sound))
    }

    static func newRun(_ c: BreathModeConfiguration = config()) -> BreathSessionRun {
        BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "t", device: Fixtures.device, createdAt: Fixtures.t0)
    }

    @discardableResult
    static func drive(_ r: inout BreathSessionRun, from: Double, to: Double, step: Double = 50) -> [BreathEngineEvent] {
        var out: [BreathEngineEvent] = []
        var t = from
        while t <= to + 1e-9 { out += r.advance(toMs: t, at: Fixtures.t0); t += step }
        return out
    }

    static func starts(_ events: [BreathEngineEvent]) -> [BreathPhaseMark] {
        events.compactMap { if case .phaseStarted(let m) = $0 { m } else { nil } }
    }

    static func completions(_ events: [BreathEngineEvent]) -> [Int] {
        events.compactMap { if case .cycleCompleted(let n) = $0 { n } else { nil } }
    }

    // MARK: Drill, variants, configuration

    @Test func drillIsValidE1NotYetVisibleAndModeBelongsToIt() throws {
        let d = FourSevenEight.drill
        #expect(d.validationIssues().isEmpty && d.id == "breath-four-seven-eight" && FourSevenEight.code == "BREATH-004")
        #expect(d.evidence.tier == .e1Mechanistic && d.scoring == nil && d.progression.allowedVariables.isEmpty && d.paradigm == .pacedBreathing)
        #expect(d.category == .breathRegulation && d.safety.neverDuring == UnsafeContext.allCases && d.nominalDurationSeconds == 76)
        let notes = d.safety.notes ?? ""
        for word in ["No maximal inhale", "never forced", "without pressing", "air hunger", "water", "doctor", "middle of a hold"] {
            #expect(notes.contains(word), "\(word)")
        }
        #expect(BreathMode.fourSevenEight.drillId == d.id && BreathMode.modes(forDrill: d.id) == [.fourSevenEight])
        // B4.4: registered once in the breathwork catalog, the only exercise of Sleep & Recovery, nowhere else.
        let registry = try DrillCatalog.registry()
        #expect(registry.drill(id: d.id) == d && DrillCatalog.breathworkDrillIds.contains(d.id) && !DrillCatalog.all.contains(d))
        #expect(DrillCatalog.breathwork.filter { $0.id == d.id }.count == 1)
        #expect(BreathworkCategory.sleepRecovery.modes == [.fourSevenEight] && BreathworkCategory.sleepRecovery.upcoming == nil)
        #expect(BreathworkCategory.allCases.filter { $0.modes.contains(.fourSevenEight) } == [.sleepRecovery])
        // No claims in the rationale.
        #expect(d.evidence.rationale.contains("not established") && d.evidence.rationale.contains("not known to be optimal"))
    }

    @Test func bothVariantsAreTheSameRatioOnTwoTimeScales() {
        let c = FourSevenEightVariant.classic, g = FourSevenEightVariant.gentle
        #expect(c.inhaleMs == 4000 && c.holdMs == 7000 && c.exhaleMs == 8000 && c.cycleMs == 19_000)
        #expect(g.inhaleMs == 3000 && g.holdMs == 5250 && g.exhaleMs == 6000 && g.cycleMs == 14_250)
        for v in FourSevenEightVariant.allCases {
            let unit = v.secondsPerCount * 1000
            #expect(v.inhaleMs / unit == 4 && v.holdMs / unit == 7 && v.exhaleMs / unit == 8, "\(v)")
            #expect(v.sequence.phases == [.inhale, .holdFull, .exhale] && v.sequence.segments[1].isHold, "\(v)")
        }
        #expect(FourSevenEightVariant.allCases == [.classic, .gentle])                       // no further variants
        let classic = FourSevenEightConfiguration(), gentle = FourSevenEightConfiguration(variant: .gentle)
        #expect(classic.cycles == 4 && gentle.cycles == 4 && classic.plannedTrainingMs == 76_000 && gentle.plannedTrainingMs == 57_000)
        #expect(classic.validationIssues().isEmpty && classic.protocolVersion == 1 && classic.preparationSeconds == 3)
        #expect(FourSevenEightTexts.timing(.classic) == "4 s · 7 s · 8 s" && FourSevenEightTexts.timing(.gentle) == "3 s · 5,25 s · 6 s")
        #expect(FourSevenEightTexts.variantDescription(.gentle).contains("Dasselbe Verhältnis 4 : 7 : 8"))
    }

    @Test func endCuesAreOffByDefaultAndSwitchableOnTheirOwn() {
        let off = FourSevenEightConfiguration()
        #expect(!off.hapticCues && !off.completionSound)
        let c = Self.config()
        #expect(!c.hapticCues && !c.completionSound && c.restartsInterruptedCycle && c.targetDurationSeconds == nil && c.pattern == nil)
        let mark = BreathPhaseMark(cycle: 1, phase: .holdFull, plannedTrainingMs: 4000)
        #expect(c.cues(for: .phaseStarted(mark), isForeground: true) == [.announcement("Halten")])
        let h = Self.config(haptic: true)
        #expect(h.cues(for: .phaseStarted(mark), isForeground: true) == [.haptic, .announcement("Halten")])
        #expect(h.cues(for: .phaseStarted(mark), isForeground: false).isEmpty)                // never in the background
        // Gong: none when off; exactly one when on, however late and often the engine is ticked afterwards.
        for sound in [false, true] {
            var e = BreathSessionEngine(configuration: Self.config(sound: sound))
            e.start(atMs: 0)
            var events: [BreathEngineEvent] = []
            var t = 0.0
            while t <= 200_000 { events += e.tick(atMs: t); t += 250 }
            #expect(events.filter { $0 == .audio(.completionSound) }.count == (sound ? 1 : 0) && events.filter { $0 == .finished }.count == 1)
        }
    }

    // MARK: Exact phases, four cycles, boundaries

    @Test func phasesStartExactlyAndFourFullCyclesEndTheSession() {
        for v in FourSevenEightVariant.allCases {
            var r = Self.newRun(Self.config(v))
            try? r.start(at: Fixtures.t0)
            let events = Self.drive(&r, from: 0, to: Self.prep + v.cycleMs * 4 + 2000, step: 10)
            let s = Self.starts(events)
            #expect(s.count == 12 && s.map(\.phase) == Array(repeating: [BreathPhase.inhale, .holdFull, .exhale], count: 4).flatMap { $0 }, "\(v)")
            for (i, m) in s.enumerated() {
                let cycle = Double(i / 3), offset = [0, v.inhaleMs, v.inhaleMs + v.holdMs][i % 3]
                #expect(m.cycle == i / 3 + 1 && m.plannedTrainingMs == cycle * v.cycleMs + offset, "\(v) \(i)")
            }
            #expect(Self.completions(events) == [1, 2, 3, 4] && events.filter { $0 == .finished }.count == 1, "\(v)")
            let rec = r.record
            #expect(r.state == .completed && rec?.completedCycles == 4 && rec?.plannedTrainingMs == v.cycleMs * 4, "\(v)")
            #expect(rec?.activeTrainingMs == v.cycleMs * 4 && rec?.interruptedCycles == [] && rec?.pauses.isEmpty == true, "\(v)")
            #expect(rec?.trainingStartedAtSessionMs == Self.prep && rec?.trainingEndedAtSessionMs.map { abs($0 - (Self.prep + v.cycleMs * 4)) < 10 } == true, "\(v)")
        }
    }

    @Test func cycleBoundariesAndPhaseCountdowns() {
        var e = BreathSessionEngine(configuration: Self.config())
        e.start(atMs: 0)
        _ = e.tick(atMs: Self.prep)
        #expect(e.completedCycles(atMs: Self.prep + 18_999) == 0 && e.completedCycles(atMs: Self.prep + 19_000) == 1)
        #expect(e.completedCycles(atMs: Self.prep + 75_999) == 3)
        let c = Self.config()
        let hold = e.frame(atMs: Self.prep + 4000 + 1)
        #expect(hold.sample?.phase == .holdFull && c.phaseSecondsLeft(hold) == 7)
        #expect(c.phaseSecondsLeft(e.frame(atMs: Self.prep + 10_500)) == 1)
        #expect(c.phaseSecondsLeft(e.frame(atMs: Self.prep + 11_000 + 1)) == 8)            // exhale 8 → 1
        #expect(c.phaseSecondsLeft(e.frame(atMs: Self.prep + 1)) == 4)
        #expect(FourSevenEightTexts.secondsLeft(phase: .holdFull, progress: 0, variant: .gentle) == 6)   // 5.25 s → 6, 5, …
    }

    // MARK: Pause in every phase → restart at a new full cycle

    @Test func pauseInInhaleHoldOrExhaleRestartsTheCycleAndKeepsCompletedOnes() throws {
        // Pause in cycle 2: inhale (+1.5 s), hold (+9 s) and exhale (+15 s) into the cycle.
        for (into, phase) in [(1500.0, BreathPhase.inhale), (9000, .holdFull), (15_000, .exhale)] {
            var r = Self.newRun()
            try r.start(at: Fixtures.t0)
            let pauseAt = Self.prep + 19_000 + into
            Self.drive(&r, from: 0, to: pauseAt)
            r.pause(atMs: pauseAt, reason: .userPaused, at: Fixtures.t0)
            #expect(r.record?.completedCycles == 1 && r.frame(atMs: pauseAt + 50_000).stage == .paused, "\(phase)")
            // Paused: no further phase start, no hold cue.
            #expect(Self.drive(&r, from: pauseAt, to: pauseAt + 30_000, step: 500).isEmpty, "\(phase)")
            let resumeAt = pauseAt + 30_000
            r.resume(atMs: resumeAt, at: Fixtures.t0)
            let rec = try #require(r.record)
            #expect(rec.interruptedCycles == [BreathInterruptedCycle(cycle: 2, phase: phase, guidedMs: into, pausedAtSessionMs: pauseAt)], "\(phase)")
            #expect(rec.completedCycles == 1 && rec.activeTrainingMs == 19_000 + into, "\(phase)")   // guided time kept
            // Continues with a new, full cycle 2 from its inhale – never in the middle of the hold.
            let after = Self.drive(&r, from: resumeAt, to: resumeAt + 200_000, step: 10)
            let s = Self.starts(after)
            #expect(s.first == BreathPhaseMark(cycle: 2, phase: .inhale, plannedTrainingMs: 19_000), "\(phase)")
            #expect(s.count == 9 && Self.completions(after) == [2, 3, 4], "\(phase)")              // cycles 2–4 complete
            let end = try #require(r.record)
            #expect(r.state == .completed && end.completedCycles == 4 && end.plannedTrainingMs == 76_000, "\(phase)")
            #expect(end.activeTrainingMs == 76_000 + into && end.interruptedGuidedMs == into, "\(phase)")
            #expect(end.pauses.count == 1 && end.pauses[0].durationMs == 30_000, "\(phase)")
            // The stored record shows the interruption: never an uninterrupted 76-s session.
            #expect(end.activeTrainingMs != end.plannedTrainingMs && !end.pauses.isEmpty, "\(phase)")
        }
    }

    @Test func pauseInPreparationOrOnABoundaryContinuesWithoutAnInterruptedCycle() throws {
        var p = Self.newRun()
        try p.start(at: Fixtures.t0)
        Self.drive(&p, from: 0, to: 1500)
        p.pause(atMs: 1500, reason: .userPaused, at: Fixtures.t0)
        p.resume(atMs: 9000, at: Fixtures.t0)
        Self.drive(&p, from: 9000, to: 200_000, step: 25)
        #expect(p.state == .completed && p.record?.interruptedCycles == [] && p.record?.activeTrainingMs == 76_000)
        // Exactly on a cycle boundary (after cycle 1): nothing is interrupted, nothing repeated.
        var b = Self.newRun()
        try b.start(at: Fixtures.t0)
        let boundary = Self.prep + 19_000
        Self.drive(&b, from: 0, to: boundary, step: 1000)
        b.pause(atMs: boundary, reason: .userPaused, at: Fixtures.t0)
        b.resume(atMs: boundary + 5000, at: Fixtures.t0)
        let after = Self.drive(&b, from: boundary + 5000, to: boundary + 200_000, step: 10)
        #expect(Self.starts(after).first?.cycle == 2 && Self.starts(after).count == 9 && b.record?.interruptedCycles == [])
        #expect(b.record?.activeTrainingMs == 76_000 && b.record?.completedCycles == 4)
    }

    @Test func repeatedInterruptionsAreAllKeptAndEachCycleCountsOnce() throws {
        var r = Self.newRun(Self.config(.gentle))
        try r.start(at: Fixtures.t0)
        var t = Self.prep + 5000                                                              // cycle 1, hold (3 – 8.25 s)
        Self.drive(&r, from: 0, to: t)
        r.pause(atMs: t, reason: .userPaused, at: Fixtures.t0)
        t += 10_000; r.resume(atMs: t, at: Fixtures.t0)
        Self.drive(&r, from: t, to: t + 12_000)                                               // cycle 1 again, exhale
        t += 12_000; r.pause(atMs: t, reason: .appBackgrounded, at: Fixtures.t0)
        t += 60_000; r.resume(atMs: t, at: Fixtures.t0)
        let rest = Self.drive(&r, from: t, to: t + 100_000, step: 10)
        let rec = try #require(r.record)
        #expect(rec.interruptedCycles?.map(\.cycle) == [1, 1] && rec.interruptedCycles?.map(\.phase) == [.holdFull, .exhale])
        #expect(rec.interruptedCycles?.map(\.guidedMs) == [5000, 12_000] && rec.interruptedGuidedMs == 17_000)
        #expect(Self.completions(rest) == [1, 2, 3, 4] && rec.completedCycles == 4 && rec.activeTrainingMs == 57_000 + 17_000)
        #expect(rec.pauses.map(\.reason) == [.userPaused, .appBackgrounded] && rec.pauses.map(\.durationMs) == [10_000, 60_000])
    }

    // MARK: Background, abort, double completion, restart of the app

    @Test func backgroundPausesNeverCountsAndRestartsTheCycleOnResume() throws {
        var r = Self.newRun()
        try r.start(at: Fixtures.t0)
        let at = Self.prep + 6000                                                             // hold of cycle 1
        Self.drive(&r, from: 0, to: at)
        r.pause(atMs: at, reason: .appBackgrounded, at: Fixtures.t0)
        #expect(r.state == .paused(.appBackgrounded) && Self.drive(&r, from: at, to: at + 600_000, step: 10_000).isEmpty)
        #expect(r.record?.activeTrainingMs == 6000 && r.session.lifecycle.phase == .interrupted)
        r.resume(atMs: at + 600_000, at: Fixtures.t0)
        #expect(r.record?.interruptedCycles?.first?.phase == .holdFull && r.frame(atMs: at + 600_001).sample?.phase == .inhale)
    }

    @Test func abortKeepsFullCyclesGuidedTimeAndNoEndCue() throws {
        var r = Self.newRun(Self.config(sound: true))
        try r.start(at: Fixtures.t0)
        let at = Self.prep + 19_000 + 2000
        Self.drive(&r, from: 0, to: at)
        r.pause(atMs: at, reason: .userPaused, at: Fixtures.t0)
        r.resume(atMs: at + 1000, at: Fixtures.t0)
        Self.drive(&r, from: at + 1000, to: at + 1000 + 10_000)
        r.abort(atMs: at + 11_000, at: Fixtures.t0)
        r.abort(atMs: at + 12_000, at: Fixtures.t0)                                           // double tap
        let rec = try #require(r.record)
        #expect(r.state == .aborted && r.session.phase == .aborted && rec.completedCycles == 1)
        #expect(rec.activeTrainingMs == 19_000 + 2000 + 10_000 && rec.audioCues.isEmpty && rec.interruptedCycles?.count == 1)
        #expect(Self.drive(&r, from: at + 12_000, to: at + 300_000, step: 5000).isEmpty)
    }

    @Test func completionIsIdempotent() throws {
        var r = Self.newRun(Self.config(sound: true))
        try r.start(at: Fixtures.t0)
        var events = Self.drive(&r, from: 0, to: 80_000, step: 100)
        events += Self.drive(&r, from: 80_000, to: 500_000, step: 7000)
        r.pause(atMs: 500_000, reason: .userPaused, at: Fixtures.t0)
        r.resume(atMs: 501_000, at: Fixtures.t0)
        r.abort(atMs: 502_000, at: Fixtures.t0)
        events += Self.drive(&r, from: 502_000, to: 600_000, step: 7000)
        #expect(events.filter { $0 == .finished }.count == 1 && events.filter { $0 == .audio(.completionSound) }.count == 1)
        #expect(r.state == .completed && r.session.lifecycle.events.filter { $0.phase == .completed }.count == 1)
        #expect(r.record?.activeTrainingMs == 76_000 && r.record?.audioCues == [.completionSound] && r.record?.interruptedCycles == [])
    }

    // MARK: Persistence, compatibility, unknown modes

    @Test func sessionPersistsAndRecoveryEndsItHonestly() throws {
        var r = Self.newRun(Self.config(.gentle))
        try r.start(at: Fixtures.t0)
        Self.drive(&r, from: 0, to: Self.prep + 20_000)
        r.pause(atMs: Self.prep + 20_000, reason: .appBackgrounded, at: Fixtures.t0)
        let saved = r.session
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("478-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileSessionRepository(directory: dir).save(saved)
        let back = try #require(try FileSessionRepository(directory: dir).session(id: saved.id))
        #expect(back == saved && back.breathwork?.modeId == .fourSevenEight && back.drill?.drillId == FourSevenEight.drillId)
        #expect(back.breathwork?.configuration == Self.config(.gentle) && back.schemaVersion == 3 && back.breathFocus == nil)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(back, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.breathwork == back.breathwork)
        #expect(BreathHistory.entries([ended], mode: .fourSevenEight).count == 1 && BreathHistory.entries([ended], mode: .quickReset).isEmpty)
        #expect(BreathworkActivity.isBreathwork(back) && TrainingActivity.activeSeconds(back) == 20)
    }

    @Test func olderRecordsStayReadableAndUnchanged() throws {
        // BREATH-001: the record carries no new key (nil is not written) and decodes as before.
        let sigh = try BreathSessionRunFixtures.completedSigh()
        let json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(sigh)) as! [String: Any]
        let block = json["breathwork"] as! [String: Any]
        #expect(block["interruptedCycles"] == nil && sigh.breathwork?.interruptedCycles == nil)
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(sigh)) == sigh)
        // BREATH-002: a Classic Box record written before BREATH-004 (no key) decodes; resume is still exact.
        var box = BreathSessionRun(configuration: .classicBox(.classic()), userId: Fixtures.userId, appVersion: "t",
                                   device: Fixtures.device, createdAt: Fixtures.t0)
        try box.start(at: Fixtures.t0)
        _ = box.advance(toMs: 9000, at: Fixtures.t0)
        box.pause(atMs: 9000, reason: .userPaused, at: Fixtures.t0)
        box.resume(atMs: 20_000, at: Fixtures.t0)
        #expect(box.record?.interruptedCycles == nil && box.frame(atMs: 20_000).trainingMs == 6000 && box.record?.activeTrainingMs == 6000)
        var boxJSON = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(box.session)) as! [String: Any]
        var boxBlock = boxJSON["breathwork"] as! [String: Any]
        boxBlock.removeValue(forKey: "interruptedCycles")
        boxJSON["breathwork"] = boxBlock
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: boxJSON)).breathwork?.modeId == .classicBox)
        // BREATH-003 sessions are untouched (their own block).
        var focus = BreathFocusRun(configuration: .standard, userId: Fixtures.userId, appVersion: "t", device: Fixtures.device, createdAt: Fixtures.t0)
        try focus.start(at: Fixtures.t0)
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(focus.session)) == focus.session)
    }

    @Test func anUnknownModeIsReportedUnreadableNeverReinterpretedAndOthersStillLoad() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("478u-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        let sigh = try BreathSessionRunFixtures.completedSigh()
        try repo.save(sigh)
        // A session of a mode this app does not know (as an older app would see a BREATH-004 session).
        var r = Self.newRun()
        try r.start(at: Fixtures.t0)
        try repo.save(r.session)
        let file = dir.appendingPathComponent("sessions").appendingPathComponent("\(r.session.id.uuidString).json")
        let fileURL = FileManager.default.fileExists(atPath: file.path) ? file
            : try #require(FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL }
                .first { $0.lastPathComponent == "\(r.session.id.uuidString).json" })
        var text = try String(contentsOf: fileURL, encoding: .utf8)
        text = text.replacingOccurrences(of: "four-seven-eight", with: "unknown-future-mode")
            .replacingOccurrences(of: "\"fourSevenEight\"", with: "\"unknownFutureMode\"")
        try text.write(to: fileURL, atomically: true, encoding: .utf8)
        let loaded = try repo.allSessions()
        #expect(loaded.sessions.map(\.id) == [sigh.id] && loaded.unreadable.count == 1)    // the others are not lost
        #expect(loaded.sessions.allSatisfy { $0.breathwork?.modeId != .quickReset || $0.id == sigh.id })   // no reinterpretation
        #expect(FileManager.default.fileExists(atPath: fileURL.path))                       // the unreadable file is kept, not deleted
        #expect(BreathMode(rawValue: "unknown-future-mode") == nil)
    }

    // MARK: Limits and regression

    @Test func boxCustomHoldLimitStaysSixSeconds() {
        #expect(BoxPattern.holdFullSeconds == 0...6 && BoxPattern.holdEmptySeconds == 0...6)
        let p = BoxPattern.custom(inhaleSeconds: 4, holdFullSeconds: 7, exhaleSeconds: 8, holdEmptySeconds: 0)
        #expect(p.holdFullMs == 6000)                                                        // clamped – no 7-s hold in Box
        #expect(!BoxPattern(inhaleMs: 4000, holdFullMs: 7000, exhaleMs: 8000, holdEmptyMs: 0).validationIssues().isEmpty)
        #expect(BreathModeConfiguration.customBox(.custom(holdFullSeconds: 7)).sequence.segments.allSatisfy { !$0.isHold || $0.durationMs <= 6000 })
        // The 7-s hold exists only in the explicit 4-7-8 mode.
        #expect(Self.config().sequence.segments[1].durationMs == 7000)
    }

    @Test func breath001And002EnginesKeepExactResume() {
        for c in [BreathModeConfiguration.quickReset(BreathQuickResetConfiguration(cycles: 3)), .dailyRegulation(BreathDailyConfiguration()),
                  .classicBox(.classic()), .customBox(.custom())] {
            #expect(!c.restartsInterruptedCycle, "\(c.mode)")
            var e = BreathSessionEngine(configuration: c)
            e.start(atMs: 0)
            var t = 0.0
            while t <= 7000 { _ = e.tick(atMs: t); t += 50 }
            e.pause(atMs: 7000)
            e.resume(atMs: 30_000)
            #expect(e.discardedMs == 0 && e.interruptedCycles.isEmpty && e.trainingActiveMs(atMs: 30_000) == 4000, "\(c.mode)")
            #expect(e.guidedTrainingMs(atMs: 31_000) == e.trainingActiveMs(atMs: 31_000), "\(c.mode)")
        }
        #expect(BreathMode.allCases == [.quickReset, .dailyRegulation, .classicBox, .customBox, .fourSevenEight])
        #expect(BreathMode.modes(forDrill: PhysiologicalSigh.drillId) == [.quickReset, .dailyRegulation])
        #expect(BreathMode.modes(forDrill: BoxBreathing.drillId) == [.classicBox, .customBox])
        #expect(DrillCatalog.breathwork.map(\.id) == [PhysiologicalSigh.drillId, BoxBreathing.drillId, FourSevenEight.drillId])
    }
}
