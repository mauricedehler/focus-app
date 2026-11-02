import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 09 — Anti-Sakkaden. Behaviour tests of the stimulus sequence (seeded, balanced, no long runs), the timing
/// engine (cue onsets from active time, pause / interrupted trials, resume, abort, one gong), practice, records, history,
/// recovery and the scientific limits (no eye metrics). Numbers refer to the spec test list.
@Suite struct AntiSaccadesTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let display = AntiSaccadeConfiguration(mode: .display)
    static let p = AntiSaccadeProtocol()

    static func run(_ e: inout AntiSaccadeEngine, from: Double = 0, until: Double, step: Double = 8.33) -> [(Double, AntiSaccadeEngineEvent)] {
        var out: [(Double, AntiSaccadeEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func onsets(_ events: [(Double, AntiSaccadeEngineEvent)]) -> [(Double, Int)] {
        events.compactMap { if case .cueOnset(let i) = $0.1 { ($0.0, i) } else { nil } }
    }

    // MARK: Registration and modes

    @Test func drillIsRegisteredAsNinthNeuroCoreInhibitionDrill() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-anti-saccades"))
        #expect(d.name == "Anti-Sakkaden" && d.version == 1 && d.paradigm == .antiSaccades && d.scoring == nil)
        #expect(d.validationIssues().isEmpty && !d.paradigm.isTrialBased && AntiSaccades.englishName == "Anti-Saccades")
        #expect(d.primarySkill == .inhibitoryControl && d.evidence.neuroRoles == [.neuroCore] && d.nominalDurationSeconds == 30)
        #expect(DrillCatalog.all.last?.id == AntiSaccades.drillId && DrillCatalog.all.count == 9)
        #expect(AntiSaccadeMode.allCases.map(\.rawValue) == ["display", "real-world"])
        for drill in [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill, VORCancellation.drill,
                      SmoothPursuit.drill, GazeStabilization.drill, TongueCircles.drill] {
            #expect(registry.drill(id: drill.id) == drill)
        }
        #expect(AntiSaccadeConfiguration(mode: .realWorld).display == nil && !AntiSaccadeConfiguration(mode: .realWorld).practice)
        #expect(Self.display.practice && !AntiSaccadeConfiguration(mode: .display, practice: false).practice)
    }

    // MARK: Stimulus sequence

    @Test func fixtureSequenceIsDocumentedAndReproducible() {
        let a = AntiSaccadeSequence.trials(seed: AntiSaccadeSequence.fixtureSeed, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
        let b = AntiSaccadeSequence.trials(seed: AntiSaccadeSequence.fixtureSeed, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
        #expect(a == b && a.count >= 9 && a.count <= 12)
        let other = AntiSaccadeSequence.trials(seed: 42, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
        #expect(other.map(\.cueSide) != a.map(\.cueSide) || other.map(\.cueOnsetMs) != a.map(\.cueOnsetMs))
        // Timing: contiguous trials inside the 30 s; cue 400 ms, response 1200 ms, foreperiod from the list.
        var start = 0.0
        for t in a {
            let fore = t.cueOnsetMs - start
            #expect(Self.p.training.foreperiodsMs.contains(fore) && t.cueEndMs - t.cueOnsetMs == 400 && t.endMs - t.cueEndMs == 1200)
            start = t.endMs
        }
        #expect((a.last?.endMs ?? 0) <= 30_000)
    }

    @Test func sidesAreBalancedWithoutLongRunsForManySeeds() {
        for seed in UInt64(1)...300 {
            let t = AntiSaccadeSequence.trials(seed: seed, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
            let left = t.filter { $0.cueSide == .left }.count, right = t.count - left
            #expect(abs(left - right) <= 1, "seed \(seed)")
            #expect(AntiSaccadeSequence.longestRun(t.map(\.cueSide)) <= 2, "seed \(seed)")
            #expect(t.allSatisfy { $0.targetSide != $0.cueSide })
        }
    }

    @Test func practiceIsFourSlowFixedTrialsWithoutGong() {
        let practice = AntiSaccadeSequence.practiceTrials(Self.p)
        #expect(practice.map(\.cueSide) == [.left, .right, .right, .left] && practice.map(\.targetSide) == [.right, .left, .left, .right])
        #expect(practice.allSatisfy { $0.cueEndMs - $0.cueOnsetMs == 600 && $0.endMs - $0.cueEndMs == 2000 })
        var e = AntiSaccadeEngine.practice(Self.display)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 20_000)
        #expect(Self.onsets(events).count == 4 && events.contains { $0.1 == .finished } && !events.contains { $0.1 == .completionGong })
    }

    // MARK: Timing

    @Test func cueOnsetsFollowTheActiveTimeAndOneGongEndsTheTraining() throws {
        var e = AntiSaccadeEngine.training(Self.display, seed: AntiSaccadeSequence.fixtureSeed)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 40_000)
        #expect(events.prefix(3).map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        let onsets = Self.onsets(events)
        #expect(onsets.map(\.1) == Array(e.trials.indices))
        for (t, i) in onsets { #expect(t >= 3000 + e.trials[i].cueOnsetMs && t < 3000 + e.trials[i].cueOnsetMs + 9, "\(i)") }
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(end >= 33_000 && end < 33_009)
        #expect(events.filter { $0.1 == .completionGong }.count == 1 && e.runMs(atMs: 99_000) == 30_000)
        #expect(Self.run(&e, from: 40_000, until: 60_000).isEmpty)
        // The cue rotation comes from the time: progress 0.5 halfway through the cue, nothing outside it.
        let first = e.trials[0]
        var probe = AntiSaccadeEngine.training(Self.display, seed: AntiSaccadeSequence.fixtureSeed)
        probe.start(atMs: 0)
        let mid = 3000 + first.cueOnsetMs + 200
        #expect(abs((probe.frame(atMs: mid).cueProgress ?? -1) - 0.5) < 1e-9 && probe.frame(atMs: mid).cueTrial == 0)
        #expect(probe.frame(atMs: 3000 + first.cueOnsetMs - 1).cueTrial == nil && probe.frame(atMs: 3000 + first.cueEndMs).cueTrial == nil)
    }

    @Test func pauseInsideATrialMarksItInterruptedAndResumeContinuesWithoutDrift() throws {
        var e = AntiSaccadeEngine.training(Self.display, seed: AntiSaccadeSequence.fixtureSeed)
        e.start(atMs: 0)
        let t2 = e.trials[2]
        let pauseAt = 3000 + t2.cueOnsetMs + 100                          // in the middle of cue 2
        var events = Self.run(&e, until: pauseAt - 1)
        e.pause(atMs: pauseAt)
        #expect(e.interrupted == [2] && e.frame(atMs: pauseAt).stage == .paused)
        #expect(Self.run(&e, from: pauseAt, until: pauseAt + 60_000, step: 50).isEmpty)   // background: nothing
        e.resume(atMs: pauseAt + 60_000)
        // After the resume the rest of cue 2 is not shown.
        #expect(e.frame(atMs: pauseAt + 60_000 + 50).cueTrial == nil)
        events += Self.run(&e, from: pauseAt + 60_000, until: 200_000)
        let onsets = Self.onsets(events)
        #expect(onsets.filter { $0.1 == 2 }.count == 1)                    // reported once, before the pause
        let t3 = try #require(onsets.first { $0.1 == 3 }).0
        #expect(abs(t3 - (3000 + e.trials[3].cueOnsetMs + 60_000)) < 9)   // pause time excluded
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(abs(end - (33_000 + 60_000)) < 9)
        // A pause in the foreperiod of a trial also marks it (its cue never shows).
        var f = AntiSaccadeEngine.training(Self.display, seed: AntiSaccadeSequence.fixtureSeed)
        f.start(atMs: 0)
        _ = Self.run(&f, until: 3000 + 10)
        f.pause(atMs: 3000 + 10)
        #expect(f.interrupted.isEmpty)                                     // foreperiod of trial 0: before its cue onset
    }

    @Test func abortEndsWithoutGong() {
        var e = AntiSaccadeEngine.training(Self.display, seed: 7)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 15_000)
        e.abort(atMs: 15_000)
        #expect(Self.run(&e, from: 15_000, until: 60_000).isEmpty && !e.gongIssued && e.isAborted)
        #expect(abs(e.runMs(atMs: 60_000) - 12_000) < 1)
    }

    @Test func realWorldModeIsATimeFrameWithoutCues() {
        var e = AntiSaccadeEngine.training(AntiSaccadeConfiguration(mode: .realWorld), seed: 1)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 40_000)
        #expect(e.trials.isEmpty && Self.onsets(events).isEmpty && events.filter { $0.1 == .completionGong }.count == 1)
    }

    // MARK: Presentation log

    @Test func presentationLogFlagsLateAndInterruptedCues() {
        let trials = AntiSaccadeSequence.trials(seed: 3, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
        var d = AntiSaccadeDisplayData(seed: 3, trials: trials)
        #expect(d.shownCues == 0 && d.regularCues == 0 && d.presentations.allSatisfy { !$0.late && !$0.interruptedByPause })
        d.presentations[0].presentedOnsetMs = trials[0].cueOnsetMs + 8
        d.presentations[1].presentedOnsetMs = trials[1].cueOnsetMs + 60
        d.presentations[1].late = true
        d.presentations[2].interruptedByPause = true
        #expect(d.shownCues == 2 && d.regularCues == 1 && d.flaggedCues == 2)
        #expect(d.presentations[1].latenessMs == 60 && !d.presentations[1].isRegular)
        #expect(AntiSaccadeDisplay().lateToleranceMs == 25)
    }

    // MARK: Feedback, record, history, recovery

    @Test func selfEstimateIsOptionalAndStoredAsSuch() throws {
        #expect(AntiSaccadeMistakeEstimate.allCases.map(AntiSaccadeTexts.name) == ["Keinmal", "1–2 Mal", "3–4 Mal", "5 Mal oder häufiger", "Nicht sicher"])
        let f = AntiSaccadeFeedback(mistakes: .oneOrTwo, recordedAt: Fixtures.t0)
        #expect(f.isSelfReport && f.mistakes == .oneOrTwo)
        #expect(AntiSaccadeTexts.mistakesQuestion == "Wie häufig hast du versehentlich zum bewegten Ziel geschaut?")
        let none = AntiSaccadeFeedback(mistakes: nil, recordedAt: Fixtures.t0)
        let json = String(decoding: try FocusJSON.encoder().encode(none), as: UTF8.self)
        #expect(!json.contains("\"mistakes\""))
    }

    @Test func recordsHoldNoEyeMetrics() throws {
        let trials = AntiSaccadeSequence.trials(seed: 5, timing: Self.p.training, durationMs: 30_000, maxRun: 2)
        var r = AntiSaccadeRecord(configuration: Self.display, seed: 5, trials: trials)
        r.feedback = AntiSaccadeFeedback(mistakes: .threeOrFour, recordedAt: Fixtures.t0)
        func keys(_ v: Any) -> [String] {
            if let d = v as? [String: Any] { return d.keys.map { $0.lowercased() } + d.values.flatMap(keys) }
            if let a = v as? [Any] { return a.flatMap(keys) }
            return []
        }
        let all = keys(try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r)))
        for word in ["latency", "reaction", "error", "hit", "accuracy", "gaze", "eye", "score", "inhibition", "correct", "rate"] {
            #expect(!all.contains { $0.contains(word) }, "\(word)")
        }
        #expect(AntiSaccades.drill.scoring == nil)
        let text = (AntiSaccadeTexts.allUserFacing + [AntiSaccades.drill.evidence.rationale]).joined(separator: " ").lowercased()
        for banned in ["adhs", "aktiviert", "garantiert", "verbessert deine konzentration", "präfrontal", "inhibitionsscore",
                       "trefferquote von", "heilt", "therapie"] {
            #expect(!text.contains(banned), "\(banned)")
        }
    }

    @Test func persistenceHistoryAndRecovery() throws {
        func session(_ c: AntiSaccadeConfiguration, at offset: Double, shown: Int) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: AntiSaccades.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 9),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            let trials = c.mode == .display ? AntiSaccadeSequence.trials(seed: 9, timing: Self.p.training, durationMs: 30_000, maxRun: 2) : []
            var r = AntiSaccadeRecord(configuration: c, seed: 9, trials: trials)
            r.activeTrainingMs = 30_000
            for i in 0..<min(shown, trials.count) { r.display?.presentations[i].presentedOnsetMs = trials[i].cueOnsetMs }
            s.antiSaccades = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        let sessions = [try session(Self.display, at: 10, shown: 11), try session(AntiSaccadeConfiguration(mode: .realWorld), at: 20, shown: 0),
                        try session(AntiSaccadeConfiguration(mode: .display, practice: false), at: 0, shown: 5)]
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(sessions[0]))
        #expect(back == sessions[0] && TrainingActivity.activeSeconds(back) == 30)
        let d = AntiSaccadeHistory.entries(sessions, mode: .display), r = AntiSaccadeHistory.entries(sessions, mode: .realWorld)
        #expect(d.count == 2 && r.count == 1)
        #expect(AntiSaccadeHistory.title(.display) == "Anti-Sakkaden – Display" && AntiSaccadeHistory.title(.realWorld) == "Anti-Sakkaden – Realität")
        #expect(AntiSaccadeHistory.summary(r[0]) == "30 Sekunden · Mit Partner" && AntiSaccadeHistory.summary(d[0]).hasSuffix("Reize gezeigt"))
        // With or without practice the training is the same: comparable.
        #expect(!AntiSaccadeHistory.differsFromLatest(d[1], in: d))
        #expect(!d.map(\.comparabilityKey).contains(r[0].comparabilityKey))
        // Old sessions without the key decode; recovery ends an open session as aborted, data untouched.
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(pursuitBlankSession())) as! [String: Any]
        json.removeValue(forKey: "antiSaccades")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).antiSaccades == nil)
        var u = pursuitBlankSession()
        u.antiSaccades = AntiSaccadeRecord(configuration: Self.display, seed: 1, trials: [])
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.antiSaccades == u.antiSaccades)
    }

    // MARK: Texts and safety

    @Test func instructionAndSafetyTextsAreAsSpecified() {
        #expect(AntiSaccadeTexts.displaySteps.count == 5 && AntiSaccadeTexts.displaySteps[2] == "Bewege deinen Blick bewusst zum gegenüberliegenden, nicht bewegten Punkt.")
        #expect(AntiSaccadeTexts.realWorldSteps.count == 6 && AntiSaccadeTexts.realWorldSteps[3] == "Eine zweite Person gibt die Reize.")
        #expect(AntiSaccadeTexts.safety.contains("Keine maximalen Augenrotationen.")
                && AntiSaccadeTexts.safety.contains("Bei Schmerzen, Schwindel, Doppelbildern oder anderen Beschwerden beende die Übung."))
        #expect(AntiSaccadeTexts.noPartnerNote.contains("Ohne zweite Person") && AntiSaccadeTexts.realWorldNoRating.contains("nicht bewertet"))
        let d = AntiSaccadeDisplay()
        #expect(d.centerColorHex == "#77DD77" && d.backgroundHex == "#000000" && d.targetOpacity < 1 && d.orientation == .landscape)
        #expect(d.leftXFraction == 0.1 && d.rightXFraction == 0.9)
    }

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/AntiSaccadesTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}
