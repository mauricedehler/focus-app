import Foundation
import Testing
@testable import FocusCore

/// BREATH-003 Breath & Focus / Interoceptive Focus – B3.2 core: family and exercise data, the drill definition, the five
/// durations, the phase-free timer engine (preparation, pause, resume, background, cancel, idempotent end with exactly one
/// gong and one haptic), the run (lifecycle and record), the optional two-part reflection, persistence, backward
/// compatibility, recovery, history and the separation from BREATH-001 / BREATH-002. All timing is deterministic: the
/// engine gets session milliseconds injected – no real waiting.
@Suite struct BreathFocusTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let prep = Double(BreathFocusConfiguration.defaultPreparationSeconds) * 1000

    static func config(_ minutes: Int = 17, sound: Bool = true, haptic: Bool = true) -> BreathFocusConfiguration {
        BreathFocusConfiguration(durationMinutes: minutes, completionSound: sound, completionHaptic: haptic)!
    }

    /// Ticks the engine from `from` to `until` in `step` ms and collects the events with their time.
    static func run(_ e: inout BreathFocusEngine, from: Double = 0, until: Double, step: Double = 250) -> [(Double, BreathFocusEngineEvent)] {
        var out: [(Double, BreathFocusEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func newRun(_ c: BreathFocusConfiguration = config()) -> BreathFocusRun {
        BreathFocusRun(configuration: c, userId: Fixtures.userId, appVersion: "t", device: Fixtures.device, createdAt: Fixtures.t0)
    }

    static func drive(_ r: inout BreathFocusRun, from: Double, to: Double, step: Double = 1000) -> [BreathFocusEngineEvent] {
        var out: [BreathFocusEngineEvent] = []
        var t = from
        while t <= to { out += r.advance(toMs: t, at: Fixtures.t0.addingTimeInterval(t / 1000)); t += step }
        return out
    }

    static func signals(_ events: [BreathFocusEngineEvent]) -> [BreathFocusEndSignal] {
        events.compactMap { if case .endSignal(let s) = $0 { s } else { nil } }
    }

    // MARK: Family, exercise, drill

    @Test func familyAndExerciseAreDataWithWorkingTitles() {
        #expect(BreathFocusFamily.id == "breath-focus" && BreathFocusFamily.title == "Breath & Focus")
        #expect(BreathFocusFamily.subtitle == "Trainiere deine Aufmerksamkeit mit deinem Atem.")
        #expect(BreathFocusFamily.exercises == [.interoceptiveFocus] && BreathFocusFamily.isAvailable && BreathFocusFamily.countText == "1 Übung")
        let e = BreathFocusExercise.interoceptiveFocus
        #expect(e.drillId == "breath-interoceptive-focus" && e.drillId == InteroceptiveFocus.drillId && e.drillVersion == 1)
        #expect(e.title == "Interoceptive Focus" && InteroceptiveFocus.code == "BREATH-003" && e.drill == InteroceptiveFocus.drill)
        #expect(e.durationText == "17 Min · 5–20 Min wählbar")
        #expect(e.accessibilitySummary.contains("Standard 17 Minuten") && e.accessibilitySummary.contains("5 bis 20 Minuten"))
    }

    @Test func drillIsValidE1WithoutScoreOrProgressionAndNotYetInTheCatalog() throws {
        let d = InteroceptiveFocus.drill
        #expect(d.validationIssues().isEmpty && d.paradigm == .breathFocusedAttention && !d.paradigm.isTrialBased)
        #expect(d.evidence.tier == .e1Mechanistic && d.scoring == nil && d.progression.allowedVariables.isEmpty && d.difficultyLevels.isEmpty)
        #expect(d.primarySkill == .sustainedAttention && d.secondarySkills == [.focusRecovery] && d.category == .focusedAttention)
        #expect(d.primaryTarget == .internalFocusControl && d.secondaryTargets == [.attentionStability, .focusRecovery])
        #expect(d.transferTargets.isEmpty && d.nominalDurationSeconds == 17 * 60 && d.safety.neverDuring == UnsafeContext.allCases)
        let notes = d.safety.notes ?? ""
        for word in ["no pacing", "no holds", "anxiety", "panic", "unreality", "stop at any time"] { #expect(notes.contains(word), "\(word)") }
        // B3.4 registers it; until then it is neither breathwork nor part of the registry.
        let registry = try DrillCatalog.registry()
        #expect(!DrillCatalog.breathworkDrillIds.contains(d.id) && registry.drill(id: d.id) == nil)
        // The rationale states the limits instead of claims.
        let r = d.evidence.rationale
        #expect(r.contains("no validated optimal duration") && r.contains("design default") && r.contains("Not a treatment"))
    }

    @Test func noClaimsScoresOrPacedBreathingInTheCoreTexts() throws {
        let texts = [BreathFocusFamily.title, BreathFocusFamily.subtitle, BreathFocusExercise.interoceptiveFocus.subtitle,
                     BreathFocusExercise.interoceptiveFocus.durationText, BreathFocusExercise.interoceptiveFocus.accessibilitySummary]
            .joined(separator: " ").lowercased()
        for forbidden in ["score", "level", "prozent", "%", "gehirn", "adhs", "verbessert", "optimal", "zyklus", "atempause"] {
            #expect(!texts.contains(forbidden), "\(forbidden)")
        }
        // No phases, cycles or pacing anywhere in the core session code.
        let core = try source("Sources/FocusCore/Breath/BreathFocusSession.swift")
        for word in ["BreathPhase", "BreathSequence", "BreathSessionEngine", "completedCycles", "phaseTransitions", "Date()"] {
            #expect(!core.contains(word), "\(word)")
        }
    }

    // MARK: Durations

    @Test func allFiveDurationsAndTheDefault() {
        #expect(BreathFocusConfiguration.durationMinutes == [5, 10, 13, 17, 20] && BreathFocusConfiguration.defaultDurationMinutes == 17)
        let standard = BreathFocusConfiguration.standard
        #expect(standard.durationMinutes == 17 && standard.trainingDurationMs == 1_020_000 && standard.preparationMs == 10_000)
        #expect(standard.completionSound && standard.completionHaptic && standard.exercise == .interoceptiveFocus && standard.protocolVersion == 1)
        #expect(BreathFocusConfiguration() == standard)
        for minutes in BreathFocusConfiguration.durationMinutes {
            let c = Self.config(minutes)
            #expect(c.trainingDurationMs == Double(minutes) * 60_000 && c.validationIssues().isEmpty, "\(minutes)")
            #expect(BreathFocusRecord(configuration: c).plannedDurationSeconds == Double(minutes) * 60, "\(minutes)")
        }
        for invalid in [0, 1, 4, 6, 15, 18, 21, 30, -5] { #expect(BreathFocusConfiguration(durationMinutes: invalid) == nil, "\(invalid)") }
    }

    @Test func everyDurationEndsExactlyAtItsTrainingTime() {
        for minutes in BreathFocusConfiguration.durationMinutes {
            var e = BreathFocusEngine(configuration: Self.config(minutes))
            e.start(atMs: 0)
            let end = Self.prep + Double(minutes) * 60_000
            let before = Self.run(&e, until: end - 250)
            #expect(!before.contains { $0.1 == .finished } && !e.isFinished, "\(minutes)")
            #expect(e.tick(atMs: end).contains(.finished) && e.trainingActiveMs(atMs: end) == Double(minutes) * 60_000, "\(minutes)")
        }
    }

    // MARK: Engine – start, preparation, timing

    @Test func preparationCountsDownAndIsNoTrainingTime() {
        var e = BreathFocusEngine(configuration: Self.config())
        #expect(e.frame(atMs: 0).stage == .idle && e.tick(atMs: 0).isEmpty)          // not started: nothing happens
        e.start(atMs: 0)
        e.start(atMs: 5000)                                                          // a second start changes nothing
        #expect(e.timeline.startedAtMs == 0)
        let events = Self.run(&e, until: Self.prep - 1)
        #expect(events.map(\.1) == (1...10).reversed().map { .preparationCountdown($0) })
        #expect(e.frame(atMs: 4000).stage == .preparing && e.frame(atMs: 4000).preparationSecondsLeft == 6 && e.trainingActiveMs(atMs: 9999) == 0)
        #expect(e.tick(atMs: Self.prep) == [.trainingStarted] && e.frame(atMs: Self.prep).stage == .running)
        #expect(e.frame(atMs: Self.prep).remainingSeconds == 1020 && e.frame(atMs: Self.prep + 500).remainingSeconds == 1020)
    }

    @Test func endDoesNotDependOnTheTickRate() {
        // 1 Hz, 15 Hz, 120 Hz and irregular frames: the same end time, the same active time, no drift over 20 minutes.
        for step in [1000.0, 66.7, 8.33] {
            var e = BreathFocusEngine(configuration: Self.config(20))
            e.start(atMs: 0)
            let events = Self.run(&e, until: Self.prep + 1_200_000 + step, step: step)
            let finishedAt = events.first { $0.1 == .finished }?.0 ?? -1
            #expect(finishedAt >= Self.prep + 1_200_000 && finishedAt < Self.prep + 1_200_000 + step + 0.01, "\(step)")
            #expect(e.trainingActiveMs(atMs: finishedAt) == 1_200_000, "\(step)")
        }
        var irregular = BreathFocusEngine(configuration: Self.config(5))
        irregular.start(atMs: 0)
        var t = 0.0
        var gaps = [3.0, 250, 17, 1900, 41]
        var finished: Double?
        while finished == nil {
            if irregular.tick(atMs: t).contains(.finished) { finished = t }
            t += gaps.first!
            gaps.append(gaps.removeFirst())
        }
        #expect(finished! >= Self.prep + 300_000 && irregular.trainingActiveMs(atMs: finished! + 60_000) == 300_000)
    }

    @Test func oneMinuteEventPerFullTrainingMinuteForAutosave() {
        var e = BreathFocusEngine(configuration: Self.config(5))
        e.start(atMs: 0)
        let minutes = Self.run(&e, until: Self.prep + 300_000).compactMap { if case .minuteCompleted(let n) = $0.1 { n } else { nil } }
        #expect(minutes == [1, 2, 3, 4])                                             // the 5th minute is the end itself
        // A long frame gap jumps several minutes: one event with the current minute, none repeated.
        var j = BreathFocusEngine(configuration: Self.config(10))
        j.start(atMs: 0)
        _ = j.tick(atMs: Self.prep)
        #expect(j.tick(atMs: Self.prep + 250_000) == [.minuteCompleted(4)] && j.tick(atMs: Self.prep + 260_000).isEmpty)
    }

    // MARK: Pause, resume, background

    @Test func pauseFreezesTimeAndResumeContinuesExactly() {
        var e = BreathFocusEngine(configuration: Self.config(5))
        e.start(atMs: 0)
        _ = Self.run(&e, until: 70_000)
        e.pause(atMs: 70_000)
        e.pause(atMs: 80_000)                                                        // repeated pause: no effect
        #expect(e.isPaused && e.trainingActiveMs(atMs: 500_000) == 60_000 && e.frame(atMs: 500_000).stage == .paused)
        #expect(e.tick(atMs: 900_000).isEmpty)                                       // paused: no end, however late
        e.resume(atMs: 500_000)
        #expect(!e.isPaused && e.trainingActiveMs(atMs: 510_000) == 70_000)
        // Several pauses: active time = wall time − pauses.
        e.pause(atMs: 600_000)
        e.resume(atMs: 700_000)
        let wall = 750_000.0
        #expect(e.trainingActiveMs(atMs: wall) == wall - (430_000 + 100_000) - Self.prep)
        // The planned end moves by exactly the paused time.
        let end = Self.prep + 300_000 + 430_000 + 100_000
        #expect(Self.run(&e, from: wall, until: end - 250).allSatisfy { $0.1 != .finished } && e.tick(atMs: end).contains(.finished))
    }

    @Test func pauseDuringPreparationResumesThePreparation() {
        var r = Self.newRun()
        try? r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 4000)
        r.pause(atMs: 4000, reason: .userPaused, at: Fixtures.t0)
        #expect(r.state == .paused(.userPaused) && r.frame(atMs: 60_000).preparationSecondsLeft == 6)
        r.resume(atMs: 60_000, at: Fixtures.t0)
        #expect(r.state == .preparing)
        #expect(Self.drive(&r, from: 61_000, to: 66_000).contains(.trainingStarted) && r.state == .running)
        #expect(r.record?.trainingStartedAtSessionMs == 66_000)
    }

    @Test func backgroundPausesNeverCountsAndNeverResumesOnItsOwn() {
        var r = Self.newRun(Self.config(5))
        try? r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 70_000)
        r.appLeftForeground(atMs: 70_000, at: Fixtures.t0)
        #expect(r.state == .paused(.appBackgrounded) && r.record?.activeTrainingMs == 60_000)
        // Ten minutes in the background: frames arriving meanwhile change nothing, no end, no auto resume.
        #expect(Self.drive(&r, from: 70_000, to: 670_000, step: 10_000).isEmpty && r.state == .paused(.appBackgrounded))
        r.appLeftForeground(atMs: 680_000, at: Fixtures.t0)                          // a second background event: no second pause
        #expect(r.record?.pauses.count == 1 && r.frame(atMs: 670_000).trainingMs == 60_000)
        #expect(r.session.lifecycle.phase == .interrupted && r.session.lifecycle.events.last?.interruptionReason == .appBackgrounded)
        // Only a deliberate resume continues; the background time is stored as a pause, not as training.
        r.resume(atMs: 700_000, at: Fixtures.t0)
        #expect(r.state == .running && r.record?.pauses.first?.durationMs == 630_000 && r.record?.backgroundPauseCount == 1)
        _ = Self.drive(&r, from: 701_000, to: 1_000_000)
        #expect(r.state == .completed && r.record?.activeTrainingMs == 300_000)
        #expect(r.record?.trainingEndedAtSessionMs == 940_000)                       // 10 s + 300 s + 630 s pause
    }

    // MARK: Completion (idempotent), cancel

    @Test func completionIsIdempotentWithExactlyOneGongAndOneHaptic() {
        var r = Self.newRun(Self.config(5))
        try? r.start(at: Fixtures.t0)
        var events = Self.drive(&r, from: 0, to: 310_000)
        #expect(r.state == .completed && events.filter { $0 == .finished }.count == 1)
        #expect(Self.signals(events) == [.completionGong, .completionHaptic] && r.record?.endSignals == [.completionGong, .completionHaptic])
        // Late frames, repeated advance, pause, resume or cancel after the end: nothing changes, nothing repeats.
        events = Self.drive(&r, from: 311_000, to: 900_000, step: 7_000)
        r.pause(atMs: 900_000, reason: .userPaused, at: Fixtures.t0)
        r.resume(atMs: 901_000, at: Fixtures.t0)
        r.cancel(atMs: 902_000, at: Fixtures.t0)
        r.appLeftForeground(atMs: 903_000, at: Fixtures.t0)
        try? r.start(at: Fixtures.t0)
        #expect(events.isEmpty && r.state == .completed && r.session.phase == .completed && r.record?.endSignals.count == 2)
        #expect(r.session.lifecycle.events.filter { $0.phase == .completed }.count == 1 && r.record?.activeTrainingMs == 300_000)
        #expect(r.record?.trainingStartedAtSessionMs == 10_000 && r.record?.trainingEndedAtSessionMs == 310_000)
    }

    @Test func endSignalsFollowTheConfiguration() {
        for (sound, haptic, expected) in [(true, true, [BreathFocusEndSignal.completionGong, .completionHaptic]), (true, false, [.completionGong]),
                                          (false, true, [.completionHaptic]), (false, false, [])] {
            var e = BreathFocusEngine(configuration: Self.config(5, sound: sound, haptic: haptic))
            e.start(atMs: 0)
            let events = Self.run(&e, until: 320_000, step: 1000).map(\.1)
            #expect(Self.signals(events) == expected && e.endSignals == expected && events.contains(.finished), "\(sound) \(haptic)")
        }
    }

    @Test func cancelStoresTheTrainedTimeAsAbortedWithoutEndSignal() {
        var r = Self.newRun()
        try? r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 130_000)
        r.pause(atMs: 130_000, reason: .userPaused, at: Fixtures.t0)
        r.cancel(atMs: 145_000, at: Fixtures.t0)                                     // cancel from the pause dialog
        r.cancel(atMs: 150_000, at: Fixtures.t0)                                     // double tap: no second abort
        #expect(r.state == .cancelled && r.session.phase == .aborted && r.session.lifecycle.events.last?.abortReason == .userCancelled)
        #expect(r.record?.activeTrainingMs == 120_000 && r.record?.endSignals.isEmpty == true && r.record?.pauses.first?.durationMs == 15_000)
        #expect(Self.drive(&r, from: 151_000, to: 2_000_000, step: 50_000).isEmpty && r.frame(atMs: 2_000_000).stage == .cancelled)
        // Cancel during the preparation: no training time at all.
        var p = Self.newRun()
        try? p.start(at: Fixtures.t0)
        _ = Self.drive(&p, from: 0, to: 5000)
        p.cancel(atMs: 5000, at: Fixtures.t0)
        #expect(p.state == .cancelled && p.record?.activeTrainingMs == 0 && p.record?.trainingStartedAtSessionMs == nil)
        // Cancel before start: nothing to cancel.
        var idle = Self.newRun()
        idle.cancel(atMs: 0, at: Fixtures.t0)
        #expect(idle.state == .idle && idle.session.phase == .created)
    }

    @Test func runStartsOnceAndCreatesTheSessionRecord() throws {
        var r = Self.newRun(Self.config(13))
        #expect(r.state == .idle && r.advance(toMs: 5000, at: Fixtures.t0).isEmpty)
        try r.start(at: Fixtures.t0)
        try r.start(at: Fixtures.t0)                                                 // second start: ignored
        #expect(r.state == .preparing && r.session.lifecycle.events.filter { $0.phase == .running }.count == 1)
        let s = r.session
        #expect(s.kind == .training && s.drill?.drillId == InteroceptiveFocus.drillId && s.drill?.drillVersion == 1 && s.schemaVersion == 3)
        #expect(s.breathFocus?.configuration.durationMinutes == 13 && s.breathFocus?.plannedDurationSeconds == 780)
        #expect(s.breathwork == nil && s.thumbPinkySwitch == nil && s.trials.isEmpty)
    }

    // MARK: Reflection (E4)

    @Test func reflectionIsOptionalTwoPartAndNeverAScore() throws {
        #expect(BreathFocusReflection.ReturnEase.allCases == [.easy, .medium, .hard])
        #expect(BreathFocusReflection.Feeling.allCases == [.pleasant, .neutral, .unpleasant])
        var r = Self.newRun(Self.config(5))
        r.setReflection(BreathFocusReflection(returnEase: .easy, feeling: nil, recordedAt: Fixtures.t0))
        #expect(r.record?.reflection == nil)                                         // not before the end
        try r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 310_000)
        // Each answer is optional and stored on its own.
        r.setReflection(BreathFocusReflection(returnEase: .hard, feeling: nil, recordedAt: Fixtures.t0))
        #expect(r.record?.reflection?.returnEase == .hard && r.record?.reflection?.feeling == nil && r.record?.reflection?.isSelfReport == true)
        r.setReflection(BreathFocusReflection(returnEase: nil, feeling: .unpleasant, recordedAt: Fixtures.t0))
        #expect(r.record?.reflection?.returnEase == nil && r.record?.reflection?.showsSafetyNotice == true)
        r.setReflection(BreathFocusReflection(returnEase: nil, feeling: nil, recordedAt: Fixtures.t0))
        #expect(r.record?.reflection == nil)                                         // nothing answered: nothing stored
        // Also allowed after a cancelled session.
        var c = Self.newRun()
        try c.start(at: Fixtures.t0)
        c.cancel(atMs: 20_000, at: Fixtures.t0)
        c.setReflection(BreathFocusReflection(returnEase: .medium, feeling: .neutral, recordedAt: Fixtures.t0))
        #expect(c.record?.reflection?.feeling == .neutral && c.record?.reflection?.showsSafetyNotice == false)
        // No numeric value anywhere in the stored reflection.
        let json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(BreathFocusReflection(returnEase: .medium, feeling: .pleasant,
                                                                                                          recordedAt: Fixtures.t0))) as! [String: Any]
        #expect(Set(json.keys) == ["returnEase", "feeling", "recordedAt", "isSelfReport"])
        #expect(json["returnEase"] as? String == "medium" && json["feeling"] as? String == "pleasant")
    }

    // MARK: Persistence, compatibility, recovery

    @Test func sessionPersistsRoundTripsAndRecoveryEndsIncomplete() throws {
        var r = Self.newRun(Self.config(10))
        try r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 200_000)
        r.appLeftForeground(atMs: 200_000, at: Fixtures.t0)
        let saved = r.session
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("bf-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileSessionRepository(directory: dir).save(saved)
        let back = try #require(try FileSessionRepository(directory: dir).session(id: saved.id))
        #expect(back == saved && back.breathFocus == saved.breathFocus && back.breathFocus?.activeTrainingMs == 190_000)
        #expect(TrainingActivity.activeSeconds(back) == 190)
        // Process ended while paused: recovery ends it honestly, the raw record stays untouched.
        #expect(SessionRecoveryPolicy.unfinished([back]).map(\.id) == [back.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(back, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.breathFocus == back.breathFocus && ended.recovery?.lastPersistedPhase == .interrupted)
        let history = BreathFocusHistory.entries([ended], exercise: .interoceptiveFocus)
        #expect(history.count == 1 && history[0].recovered && !history[0].completed && history[0].activeSeconds == 190)
    }

    @Test func olderSessionsDecodeUnchangedAndNoMigrationIsNeeded() throws {
        #expect(focusSchemaVersion == 3)
        // A v3 session written before BREATH-003 (no "breathFocus" key) decodes with nil.
        let sigh = try BreathSessionRunFixtures.completedSigh()
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(sigh)) as! [String: Any]
        #expect(json["breathFocus"] == nil)                                         // nil is not even written
        json.removeValue(forKey: "breathFocus")
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(decoded == sigh && decoded.breathFocus == nil && decoded.breathwork == sigh.breathwork)
        // A BREATH-003 session is one optional block next to the others – nothing else changes.
        var r = Self.newRun()
        try r.start(at: Fixtures.t0)
        let new = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r.session)) as! [String: Any]
        #expect(new["breathFocus"] != nil && new["breathwork"] == nil && (new["schemaVersion"] as? Int) == 3)
        // Unknown future keys inside the block are ignored by the decoder (forward tolerance of Codable).
        var block = new["breathFocus"] as! [String: Any]
        block["futureField"] = 1
        var withFuture = new
        withFuture["breathFocus"] = block
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: withFuture)).breathFocus == r.record)
    }

    @Test func storedRecordHasNoPhasesCyclesOrFocusValue() throws {
        var r = Self.newRun(Self.config(5))
        try r.start(at: Fixtures.t0)
        _ = Self.drive(&r, from: 0, to: 310_000)
        r.setReflection(BreathFocusReflection(returnEase: .easy, feeling: .pleasant, recordedAt: Fixtures.t0))
        let block = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(try #require(r.record))) as! [String: Any]
        #expect(Set(block.keys) == ["exercise", "configuration", "protocolVersion", "plannedDurationSeconds", "activeTrainingMs", "pauses",
                                    "trainingStartedAtSessionMs", "trainingEndedAtSessionMs", "endSignals", "audioUnavailable", "reflection"])
        let all = String(decoding: try FocusJSON.encoder().encode(try #require(r.record)), as: UTF8.self).lowercased()
        for word in ["cycle", "phasetransition", "score", "focuslevel", "improvement"] { #expect(!all.contains(word), "\(word)") }
        r.markAudioUnavailable()
        #expect(r.record?.audioUnavailable == true)
    }

    // MARK: History, activity

    @Test func historyIsPerExerciseNewestFirstAndOnlyEndedSessions() throws {
        func ended(_ minutes: Int, offset: Double, complete: Bool) throws -> SessionRecord {
            var r = BreathFocusRun(configuration: Self.config(minutes), userId: Fixtures.userId, appVersion: "t", device: Fixtures.device,
                                   createdAt: Fixtures.t0.addingTimeInterval(offset))
            try r.start(at: Fixtures.t0)
            if complete { _ = Self.drive(&r, from: 0, to: Self.prep + Double(minutes) * 60_000, step: 5000) } else {
                _ = Self.drive(&r, from: 0, to: 70_000)
                r.cancel(atMs: 70_000, at: Fixtures.t0)
            }
            return r.session
        }
        var running = Self.newRun()
        try running.start(at: Fixtures.t0)
        let sessions = [try ended(5, offset: 0, complete: true), try ended(17, offset: 60, complete: false), running.session,
                        try BreathSessionRunFixtures.completedSigh()]
        let h = BreathFocusHistory.entries(sessions, exercise: .interoceptiveFocus)
        #expect(h.count == 2 && h[0].durationMinutes == 17 && !h[0].completed && h[0].activeSeconds == 60)
        #expect(h[1].durationMinutes == 5 && h[1].completed && h[1].activeSeconds == 300 && h[0].comparabilityKey != h[1].comparabilityKey)
        #expect(h[1].comparabilityKey == "breath-interoceptive-focus|v1|p1|5min")
        // Training activity counts the real minutes – completed and ended early alike – and nothing for the running one.
        #expect(sessions.map(TrainingActivity.activeSeconds) == [300, 60, 0, 8.8])
    }

    // MARK: BREATH-001 / BREATH-002 untouched

    @Test func breathEnginesAndCatalogStayUnchanged() throws {
        #expect(DrillCatalog.breathwork.map(\.id) == [PhysiologicalSigh.drillId, BoxBreathing.drillId, FourSevenEight.drillId])
        // BREATH-004 adds the phase-based 4-7-8 mode; BREATH-003 never uses the phase engine.
        #expect(BreathMode.allCases == [.quickReset, .dailyRegulation, .classicBox, .customBox, .fourSevenEight])
        #expect(BreathworkCategory.allCases.map(\.modes) == [[.quickReset], [.dailyRegulation, .classicBox, .customBox], [.fourSevenEight], []])
        // The cyclic engine files do not know BREATH-003.
        for path in ["Sources/FocusCore/Breath/BreathSessionRun.swift", "Sources/FocusCore/Breath/PhysiologicalSigh.swift",
                     "Sources/FocusCore/Breath/BreathSequence.swift", "Sources/FocusCore/Breath/BoxBreathing.swift",
                     "Sources/FocusCore/Breath/BreathworkLibrary.swift"] {
            #expect(!(try source(path)).contains("BreathFocus"), "\(path)")
        }
        // A BREATH-001 run still stores exactly its own block.
        let sigh = try BreathSessionRunFixtures.completedSigh()
        #expect(sigh.breathwork != nil && sigh.breathFocus == nil && BreathworkActivity.isBreathwork(sigh))
    }
}

/// A completed BREATH-001 Quick Reset (1 cycle) through the real run – shared by the compatibility and regression tests.
enum BreathSessionRunFixtures {
    static func completedSigh() throws -> SessionRecord {
        var r = BreathSessionRun(configuration: .quickReset(BreathQuickResetConfiguration(cycles: 1)), userId: Fixtures.userId,
                                 appVersion: "t", device: Fixtures.device, createdAt: Fixtures.t0)
        try r.start(at: Fixtures.t0)
        var t = 0.0
        while !r.isEnded && t < 60_000 { _ = r.advance(toMs: t, at: Fixtures.t0); t += 100 }
        return r.session
    }
}
