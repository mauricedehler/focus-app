import Foundation
import Testing
@testable import FocusCore

/// BREATH-001 Phase C1: session logic on the single time base, persistence, instruction gate and history.
@Suite struct BreathSessionRunTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func run(_ c: BreathModeConfiguration) -> BreathSessionRun {
        BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: Self.t0)
    }

    /// Drives the run like the display link: one call per frame at `hz`, from `from` to `to` (session ms).
    @discardableResult
    private func drive(_ r: inout BreathSessionRun, from: Double, to: Double, hz: Double = 60) -> [BreathEngineEvent] {
        let step = 1000 / hz
        var events: [BreathEngineEvent] = []
        var t = from
        while t <= to + 1e-9 {
            events += r.advance(toMs: t, at: Self.t0.addingTimeInterval(t / 1000))
            if r.isEnded { break }
            t += step
        }
        return events
    }

    private func date(_ ms: Double) -> Date { Self.t0.addingTimeInterval(ms / 1000) }

    // MARK: Preparation and start

    @Test func startRunsThePreparationFirst() throws {
        var r = run(.quickReset(.init()))
        #expect(r.state == .ready && r.session.phase == .created)
        try r.start(at: Self.t0)
        #expect(r.state == .running && r.session.phase == .running)
        let prep = drive(&r, from: 0, to: 2990)
        #expect(prep == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        #expect(r.record?.trainingStartedAtSessionMs == nil && r.record?.phaseTransitions.isEmpty == true)
        let start = r.advance(toMs: 3000, at: date(3000))
        #expect(start.first == .trainingStarted && r.record?.trainingStartedAtSessionMs == 3000)
        #expect(r.record?.phaseTransitions.map(\.phase) == [.inhale])
        try r.start(at: Self.t0)                                              // a second start changes nothing
        #expect(r.state == .running)
    }

    @Test func sessionIsATrainingOfBreath001() {
        let r = run(.dailyRegulation(.init()))
        #expect(r.session.kind == .training && r.session.drill?.drillId == PhysiologicalSigh.drillId && r.session.drill?.drillVersion == 1)
        #expect(r.record?.modeId == .dailyRegulation && r.record?.plannedCycles == 35)
    }

    // MARK: Mode choice and cycle count

    @Test func quickResetRunsExactlyTheChosenFullCycles() throws {
        for cycles in 1...3 {
            var r = run(.quickReset(.init(cycles: cycles)))
            try r.start(at: Self.t0)
            drive(&r, from: 0, to: 3000 + 40_000)
            let rec = try #require(r.record)
            #expect(r.state == .completed && r.session.phase == .completed)
            #expect(rec.completedCycles == cycles && rec.plannedCycles == cycles)
            #expect(rec.phaseTransitions.count == cycles * 3)
            #expect(rec.activeTrainingMs == Double(cycles) * 8800)
            #expect(rec.trainingEndedAtSessionMs.map { $0 >= 3000 + Double(cycles) * 8800 - 1e-3 } == true)
        }
        #expect(BreathModeConfiguration.quickReset(.init()).plannedCycles == 1)       // default 1
    }

    @Test func dailyRegulationEndsOnlyAfterAFullExhale() throws {
        var r = run(.dailyRegulation(.init()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 300_000)
        #expect(r.state == .running)                                          // 5 min reached, cycle 35 still running
        #expect(r.frame(atMs: 3000 + 300_000).cycle == 35)
        drive(&r, from: 3000 + 300_000, to: 3000 + 310_000)
        let rec = try #require(r.record)
        #expect(r.state == .completed && rec.completedCycles == 35 && rec.activeTrainingMs == 308_000)
        #expect(rec.phaseTransitions.last?.phase == .exhale && rec.phaseTransitions.count == 105)
        #expect(rec.targetDurationSeconds == 300)
    }

    // MARK: Pause, resume and interruptions

    @Test func pauseFreezesTheCurveAndResumeContinuesAtTheSamePoint() throws {
        var r = run(.quickReset(.init(cycles: 1)))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 4000)                                          // 1 s into the inhale
        let before = r.frame(atMs: 4000)
        r.pause(atMs: 4000, reason: .userPaused, at: date(4000))
        #expect(r.state == .paused(.userPaused) && r.session.phase == .interrupted)
        #expect(r.advance(toMs: 9000, at: date(9000)).isEmpty)                // no ticks while paused
        #expect(r.frame(atMs: 9000).sample == before.sample && r.frame(atMs: 9000).stage == .paused)
        #expect(r.record?.pauses.first?.durationMs == nil && r.record?.activeTrainingMs == 1000)
        r.resume(atMs: 14_000, at: date(14_000))
        #expect(r.state == .running && r.session.phase == .running)
        #expect(r.record?.pauses.first?.durationMs == 10_000 && r.record?.pauses.first?.atActiveMs == 4000)
        #expect(r.frame(atMs: 14_000).sample == before.sample)                // same point of the curve
        drive(&r, from: 14_000, to: 14_000 + 7800 + 100)
        #expect(r.state == .completed && r.record?.activeTrainingMs == 8800)
        // Wall time incl. the 10 s pause; start and end are detected on 60 Hz frames (± one frame).
        #expect(abs((r.record.map { $0.trainingEndedAtSessionMs! - $0.trainingStartedAtSessionMs! } ?? 0) - 18_800) < 1000.0 / 60 + 1e-6)
    }

    @Test func appInterruptionsAreRecordedWithTheirReason() throws {
        var r = run(.dailyRegulation(.init()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 20_000)
        r.pause(atMs: 20_000, reason: .appBackgrounded, at: date(20_000))
        r.pause(atMs: 21_000, reason: .systemAlert, at: date(21_000))          // already paused: ignored
        r.resume(atMs: 50_000, at: date(50_000))
        drive(&r, from: 50_000, to: 52_000)
        r.pause(atMs: 52_000, reason: .systemAlert, at: date(52_000))
        let rec = try #require(r.record)
        #expect(rec.pauses.map(\.reason) == [.appBackgrounded, .systemAlert])
        #expect(r.session.lifecycle.interruptionCount == 2)
        #expect(rec.activeTrainingMs == 17_000 + 2000)
    }

    // MARK: Abort

    @Test func abortIsNeverACompletedSession() throws {
        var r = run(.quickReset(.init(cycles: 3)))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 12_000)                                  // 1 full cycle + 3.2 s
        r.abort(atMs: 15_000, at: date(15_000))
        let rec = try #require(r.record)
        #expect(r.state == .aborted && r.session.phase == .aborted && r.session.lifecycle.abortReason == .userCancelled)
        #expect(rec.completedCycles == 1 && rec.activeTrainingMs == 12_000 && rec.trainingEndedAtSessionMs == 15_000)
        #expect(r.advance(toMs: 60_000, at: date(60_000)).isEmpty && r.state == .aborted)
        #expect(SessionOutcome(r.session).isRegularlyCompleted == false)
    }

    @Test func abortWhilePausedOrDuringPreparation() throws {
        var paused = run(.dailyRegulation(.init()))
        try paused.start(at: Self.t0)
        drive(&paused, from: 0, to: 10_000)
        paused.pause(atMs: 10_000, reason: .userPaused, at: date(10_000))
        paused.abort(atMs: 30_000, at: date(30_000))
        #expect(paused.state == .aborted && paused.record?.pauses.first?.durationMs == 20_000 && paused.record?.activeTrainingMs == 7000)

        var early = run(.quickReset(.init()))
        try early.start(at: Self.t0)
        drive(&early, from: 0, to: 1500)
        early.abort(atMs: 1500, at: date(1500))
        #expect(early.state == .aborted && early.record?.completedCycles == 0 && early.record?.activeTrainingMs == 0)
        #expect(early.record?.trainingStartedAtSessionMs == nil && early.record?.trainingEndedAtSessionMs == nil)
    }

    @Test func regularEndRecordsTheOptionalSoundOnlyWhenChosen() throws {
        var silent = run(.quickReset(.init()))
        try silent.start(at: Self.t0)
        let e1 = drive(&silent, from: 0, to: 12_000)
        #expect(e1.contains(.finished) && !e1.contains(.audio(.completionSound)) && silent.record?.audioCues.isEmpty == true)
        var withSound = run(.quickReset(.init(completionSound: true)))
        try withSound.start(at: Self.t0)
        let e2 = drive(&withSound, from: 0, to: 12_000)
        #expect(e2.filter { $0 == .audio(.completionSound) }.count == 1 && withSound.record?.audioCues == [.completionSound])
        var aborted = run(.quickReset(.init(completionSound: true)))
        try aborted.start(at: Self.t0)
        drive(&aborted, from: 0, to: 5000)
        aborted.abort(atMs: 5000, at: date(5000))
        #expect(aborted.record?.audioCues.isEmpty == true)                     // no end sound on abort
    }

    // MARK: Single time base (prepared for the display link in C2)

    @Test func sixtyAndHundredTwentyHertzGiveTheSamePhaseSequence() throws {
        func transitions(_ hz: Double) throws -> [BreathPhaseTransition] {
            var r = run(.quickReset(.init(cycles: 3)))
            try r.start(at: Self.t0)
            drive(&r, from: 0, to: 3000 + 30_000, hz: hz)
            return try #require(r.record?.phaseTransitions)
        }
        let a = try transitions(60), b = try transitions(120)
        #expect(a.map(\.plannedTrainingMs) == b.map(\.plannedTrainingMs) && a.map(\.phase) == b.map(\.phase))
        for (t, frame) in [(a, 1000.0 / 60), (b, 1000.0 / 120)] {
            #expect(t.allSatisfy { $0.detectionLagMs >= -1e-6 && $0.detectionLagMs < frame + 1e-6 })   // within one frame
            #expect(t.allSatisfy { $0.presentation == nil })                   // presentation timing follows in C2
        }
    }

    @Test func droppedFramesAndJitterDoNotLoseOrReorderPhases() throws {
        var r = run(.quickReset(.init(cycles: 2)))
        try r.start(at: Self.t0)
        var t = 0.0, k = 0
        while !r.isEnded && t < 40_000 {
            _ = r.advance(toMs: t, at: date(t))
            k += 1
            t += (k % 17 == 0) ? 250 : (k % 2 == 0 ? 7.9 : 9.1)              // 120 Hz with jitter and long gaps
        }
        let rec = try #require(r.record)
        #expect(rec.phaseTransitions.map(\.phase) == [.inhale, .topUp, .exhale, .inhale, .topUp, .exhale])
        #expect(rec.phaseTransitions.map(\.cycle) == [1, 1, 1, 2, 2, 2] && rec.completedCycles == 2)
        #expect(zip(rec.phaseTransitions, rec.phaseTransitions.dropFirst()).allSatisfy { $0.plannedTrainingMs < $1.plannedTrainingMs })
    }

    @Test func sessionCodeHasNoSecondClock() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["Sources/FocusCore/Breath/BreathSessionRun.swift", "Sources/FocusUI/Breathwork/BreathworkSessionController.swift",
                     "Sources/FocusUI/Breathwork/BreathworkSessionViews.swift"] {
            let code = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            for forbidden in ["Timer.", "Timer(", "DispatchQueue.main.asyncAfter", "Task.sleep", "withAnimation", "Date()"] {
                #expect(!code.contains(forbidden), "\(path) must not contain \(forbidden)")
            }
        }
    }

    // MARK: Persistence

    @Test func sessionPersistsAndStaysCompatible() throws {
        var r = run(.quickReset(.init(cycles: 2, hapticCues: true)))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 25_000)
        let s = r.session
        let data = try FocusJSON.encoder().encode(s)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: data)
        #expect(back == s && back.schemaVersion == 3 && focusSchemaVersion == 3)
        #expect(back.breathwork?.configuration.hapticCues == true && back.breathwork?.configuration.completionSound == false)
        #expect(back.breathwork?.configuration.pattern == .designDefault)
        #expect(TrainingActivity.activeSeconds(back) == 17.6)
        #expect(SessionVisibility.visible([back], activeDrills: try DrillCatalog.registry()) == [back])
        // Older sessions without the breathwork field still decode.
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "breathwork")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).breathwork == nil)
        // No score of any kind.
        let labels = Mirror(reflecting: try #require(back.breathwork)).children.compactMap(\.label)
        #expect(!labels.contains { $0.lowercased().contains("score") })
    }

    @Test func everyFullCycleUpdatesTheRecordForTheAutosave() throws {
        var r = run(.dailyRegulation(.init()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 8800 + 50)                               // first cycle just completed
        #expect(r.record?.completedCycles == 1 && abs((r.record?.activeTrainingMs ?? 0) - 8800) < 1000.0 / 60 + 1e-6)
        drive(&r, from: 3000 + 8800 + 50, to: 3000 + 2 * 8800 + 50)
        #expect(r.record?.completedCycles == 2 && (r.record?.activeTrainingMs ?? 0) >= 17_600 - 1e-6)
        // An app end now leaves an open session with these values (not "keine Trainingszeit").
        #expect(!r.session.phase.isTerminal && TrainingActivity.activeSeconds(r.session) > 17)
        let controller = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/FocusUI/Breathwork/BreathworkSessionController.swift"), encoding: .utf8)
        #expect(controller.contains("case .cycleCompleted:") && controller.contains("if !run.isEnded { persist() }"))
    }

    @Test func autosavesPerCycleNeverDuplicateTheSession() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("breath-c4-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        var r = run(.quickReset(.init(cycles: 3)))
        try r.start(at: Self.t0)
        try repo.save(r.session)                                                // autosave at start
        var t = 0.0
        while !r.isEnded && t < 40_000 {
            if r.advance(toMs: t, at: Self.t0).contains(where: { if case .cycleCompleted = $0 { true } else { false } }) {
                try repo.save(r.session)                                        // autosave per full cycle
            }
            t += 1000.0 / 60
        }
        try repo.save(r.session)                                                // final save
        let stored = try repo.allSessions().sessions
        #expect(stored.count == 1 && stored[0].id == r.session.id)              // one entry, no duplicates
        #expect(stored[0].phase == .completed && stored[0].breathwork?.completedCycles == 3)
        // Interrupted after cycle 1 (app end): the stored open session keeps the cycle and its time.
        var cut = run(.dailyRegulation(.init()))
        try cut.start(at: Self.t0)
        t = 0
        while t < 3000 + 8800 + 100 { _ = cut.advance(toMs: t, at: Self.t0); t += 1000.0 / 60 }
        try repo.save(cut.session)
        let open = try #require(try repo.allSessions().sessions.first { $0.id == cut.session.id })
        #expect(!open.phase.isTerminal && open.breathwork?.completedCycles == 1 && TrainingActivity.activeSeconds(open) >= 8.8 - 0.02)
        #expect(try repo.allSessions().sessions.count == 2)
        // Format v3 unchanged: the fix adds no field; a record without the optional C2 field still decodes.
        #expect(focusSchemaVersion == 3 && open.schemaVersion == 3)
        var json = try #require(JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(open)) as? [String: Any])
        var breath = try #require(json["breathwork"] as? [String: Any])
        breath.removeValue(forKey: "rendering")
        json["breathwork"] = breath
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).breathwork?.completedCycles == 1)
    }

    @Test func pausedSessionIsAutosavableAndRecoverable() throws {
        var r = run(.dailyRegulation(.init()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 10_000)
        r.pause(atMs: 10_000, reason: .appBackgrounded, at: date(10_000))
        let s = r.session
        #expect(!s.phase.isTerminal && s.breathwork?.activeTrainingMs == 7000)    // open session → recovery on next start
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back.breathwork?.pauses.count == 1 && back.phase == .interrupted)
    }

    // MARK: Instruction gate

    @Test func instructionsAreRequiredOnceAndAgainAfterATextChange() throws {
        let defaults = try #require(UserDefaults(suiteName: "breath-gate-\(UUID().uuidString)"))
        let store = InstructionCompletionStore(defaults: defaults)
        let quick = BreathInstructions.instructionProtocol(.quickReset), daily = BreathInstructions.instructionProtocol(.dailyRegulation)
        #expect(!store.isCompleted(quick) && !store.isCompleted(daily))
        store.markCompleted(quick)
        #expect(store.isCompleted(quick) && !store.isCompleted(daily))          // per mode
        #expect(quick.fingerprint != daily.fingerprint && quick.drillId == PhysiologicalSigh.drillId)
        let changed = InstructionProtocol(drillId: PhysiologicalSigh.drillId, mode: BreathMode.quickReset.rawValue, drillVersion: 1,
                                          texts: BreathInstructions.steps(.quickReset).flatMap { [$0.title] + $0.paragraphs } + ["neu"])
        #expect(!store.isCompleted(changed))
        #expect(BreathInstructions.steps(.quickReset).last?.isSafety == true && BreathInstructions.steps(.quickReset).count == 5)
    }

    @Test func uiUsesTheGateAndAllowsSkippingOnlyAfterCompletion() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        func text(_ p: String) throws -> String { try String(contentsOf: root.appendingPathComponent(p), encoding: .utf8) }
        let gate = try text("Sources/FocusUI/Support/InstructionGate.swift")
        #expect(gate.contains("case .breath(let mode): BreathIntro.steps(mode)") && gate.contains("BreathInstructions.instructionProtocol(mode)"))
        #expect(gate.contains("case .breath(let mode): .breathInstructions(mode)") && gate.contains("case .breath(let mode): .breathReady(mode)"))
        let intro = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(intro.contains("router.show(InstructionGate.entryRoute(.breath(mode)))"))
        #expect(intro.contains("InstructionGate.markCompleted(.breath(mode))"))
        let components = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(components.contains("var allowsSkip = true") && components.contains("if allowsSkip {"))
        #expect(intro.contains("allowsSkip: InstructionGate.isCompleted(.breath(mode))"))   // mandatory the first time
    }

    // MARK: History

    @Test func historyIsSeparatedByMode() throws {
        var quick = run(.quickReset(.init(cycles: 2)))
        try quick.start(at: Self.t0)
        drive(&quick, from: 0, to: 25_000)
        var daily = run(.dailyRegulation(.init()))
        try daily.start(at: Self.t0.addingTimeInterval(60))
        drive(&daily, from: 0, to: 20_000)
        daily.abort(atMs: 20_000, at: date(20_000))
        let sessions = [quick.session, daily.session]
        let q = BreathHistory.entries(sessions, mode: .quickReset), d = BreathHistory.entries(sessions, mode: .dailyRegulation)
        #expect(q.count == 1 && d.count == 1 && q[0].completed && !d[0].completed)
        #expect(BreathHistory.summary(q[0]) == "2 Atemzyklen · 18 Sekunden")
        #expect(BreathHistory.summary(d[0]) == "1 Atemzyklus · 17 Sekunden")
        #expect(BreathTexts.duration(308) == "5:08 min" && BreathHistory.title(.quickReset) == "Physiologischer Seufzer – Quick Reset")
    }
}
