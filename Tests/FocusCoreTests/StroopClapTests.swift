import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 04 — Stroop-Klatschen. Behaviour tests of the seeded sequence generator, the clock-free display and paced
/// engines, the metrics, the records and the history; numbers refer to the test list of the spec.
@Suite struct StroopClapTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    // MARK: Helpers

    private func displayEngine(seed: UInt64 = 7, _ c: StroopDisplayConfiguration = .init()) -> StroopDisplayEngine {
        var e = StroopDisplayEngine(configuration: c, seed: seed)
        e.start(atMs: 0)
        return e
    }

    /// One display frame at `t`: advance, then draw a due word (simulated display at `t`).
    @discardableResult
    private func frame(_ e: inout StroopDisplayEngine, _ t: Double) -> [StroopEngineEvent] {
        let events = e.tick(atMs: t)
        if let p = e.pendingTrial { e.markPresented(trialId: p.id, timing: .simulated(displayAtMs: t)) }
        return events
    }

    @discardableResult
    private func frame(_ e: inout StroopPacedEngine, _ t: Double) -> [StroopEngineEvent] {
        let events = e.tick(atMs: t)
        if let p = e.pendingTrial { e.markPresented(trialId: p.id, timing: .simulated(displayAtMs: t)) }
        return events
    }

    private func realWorldEngine(seed: UInt64 = 7, _ c: StroopRealWorldConfiguration = .init()) -> StroopPacedEngine {
        let plan = StroopSequence.realWorld(seed: seed, configuration: c).trials
        var e = StroopPacedEngine(plan: plan, intervalMs: c.stimulusIntervalMs, preparationMs: Double(c.preparationSeconds) * 1000,
                                  neutralTailMs: c.neutralTailMs, playsCompletionGong: true)
        e.start(atMs: 0)
        return e
    }

    /// Runs a display session answering every visible word correctly `rt` ms after it appeared (frames every `step` ms).
    private func runDisplay(_ e: inout StroopDisplayEngine, until: Double, step: Double = 4, rt: Double = 400,
                            wrongEvery: Int = 0) -> [StroopEngineEvent] {
        var events: [StroopEngineEvent] = []
        var t = 0.0
        while t <= until {
            events += frame(&e, t)
            if let v = e.visibleTrial, let shown = v.presentation?.estimatedDisplayMs, t - shown >= rt {
                let wrong = wrongEvery > 0 && v.id % wrongEvery == wrongEvery - 1
                let answer: StroopResponse = (v.expected == .match) != wrong ? .match : .conflict
                _ = e.respond(answer, atMs: shown + rt, processedAtMs: t)
            }
            t += step
        }
        return events
    }

    // MARK: 1–3 Registration

    // 1, 2, 3, 47
    @Test func drillIsRegisteredAsFourthWithTwoModesAndTheOtherDrillsUnchanged() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-stroop-clap"))
        #expect(d.name == "Stroop-Klatschen" && d.version == 1 && d.category == .focusedAttention)
        // Stroop module (Classic / Reaction / Movement): inhibitory control first (classification only, no session change).
        #expect(d.primarySkill == .inhibitoryControl && d.secondarySkills == [.selectiveAttention])
        #expect(d.paradigm == .stroopCongruency && !d.paradigm.isTrialBased && d.scoring == nil && d.validationIssues().isEmpty)
        #expect(Array(DrillCatalog.all.map(\.id).prefix(4)) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId, StroopClap.drillId])
        #expect(StroopMode.allCases.map(\.rawValue) == ["display", "real-world"])
        // Drills 01–03: definitions and the defaults of their training parameters unchanged.
        #expect(registry.drill(id: PreciseSaccades.drillId) == PreciseSaccades.drill)
        #expect(registry.drill(id: Convergence.drillId) == Convergence.drill)
        #expect(registry.drill(id: PeripheralAttention.drillId) == PeripheralAttention.drill)
        #expect(PreciseSaccades.version == 1 && Convergence.version == 1 && PeripheralAttention.version == 1)
        #expect(ConvergenceConfiguration().trainingDurationSeconds == 30 && PeripheralDisplayConfiguration().trainingDurationSeconds == 40)
        #expect(PeripheralDisplayConfiguration().targetTimeoutSeconds == 3 && PeripheralRealWorldConfiguration().trainingDurationSeconds == 40)
        #expect(DisplaySaccadeConfiguration().leftXFraction == 0.05)
    }

    @Test func noClaimsAboutBrainAreasConcentrationOrAnInhibitionIndex() {
        let text = (StroopClap.drill.evidence.functionalTarget + StroopClap.drill.evidence.rationale).lowercased()
        #expect(text.contains("not the classic colour-naming test") && text.contains("no inhibition index"))
        #expect(StroopClap.drill.evidence.tier == .e1Mechanistic)
        let ui = StroopTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["amygdala", "frontallappen", "präfrontal", "dopamin", "inhibitionsindex", "konzentrationsscore",
                       "inhibitionsscore", "stroop-interferenz", "interferenzwert", "adhs", "diagnose stellt"] {
            #expect(!ui.contains(banned), "\(banned)")
        }
    }

    // MARK: 4–7 Stimuli

    // 4, 5
    @Test func fourWordsAndFourDistinctSaturatedInkColours() {
        #expect(StroopColor.allCases.map(\.word) == ["ROT", "BLAU", "GRÜN", "GELB"])
        let p = StroopPalette()
        let hexes = StroopColor.allCases.map { p.hex($0) }
        #expect(Set(hexes).count == 4 && hexes.allSatisfy { $0.hasPrefix("#") && $0.count == 7 })
        // Readable on #000000 (WCAG ≥ 4.5 : 1) and clearly different from each other.
        for c in StroopColor.allCases { #expect(p.contrastOnBlack(c) >= 4.5, "\(c)") }
        for a in StroopColor.allCases {
            for b in StroopColor.allCases where a != b {
                let (x, y) = (p.rgb(a), p.rgb(b))
                let distance = ((x.r - y.r) * (x.r - y.r) + (x.g - y.g) * (x.g - y.g) + (x.b - y.b) * (x.b - y.b)).squareRoot()
                #expect(distance > 0.5, "\(a)–\(b)")
            }
        }
        // No pastel: every colour has one strongly dominant channel and one low channel.
        for c in StroopColor.allCases {
            let (r, g, b) = p.rgb(c)
            #expect(max(r, g, b) >= 0.8 && min(r, g, b) <= 0.35, "\(c)")
        }
        // The palette is part of the versioned configuration of both modes.
        #expect(StroopDisplayConfiguration().palette == p && StroopRealWorldConfiguration().palette == p)
    }

    // 6, 7
    @Test func congruencyAndExpectedReactions() {
        for w in StroopColor.allCases {
            for i in StroopColor.allCases {
                let s = StroopStimulus(word: w, ink: i)
                #expect((s.condition == .congruent) == (w == i))
                #expect(s.expected(for: .display) == (w == i ? .match : .conflict))
                #expect(s.expected(for: .realWorld) == (w == i ? .withhold : .clap))
            }
        }
        #expect(StroopStimulus.congruentPairs.count == 4 && StroopStimulus.incongruentPairs.count == 12)
        #expect(StroopStimulus.incongruentPairs.allSatisfy { $0.condition == .incongruent })
    }

    // MARK: 8–11 Display generator

    // 8
    @Test func displaySequenceIsReproducibleFromTheSeed() {
        let a = StroopSequence.display(seed: 123, configuration: .init())
        let b = StroopSequence.display(seed: 123, configuration: .init())
        let c = StroopSequence.display(seed: 124, configuration: .init())
        #expect(a == b && a.trials != c.trials)
        #expect(!a.rulesRelaxed)
        // Long enough that even answers at 0 ms (ITI only) cannot exhaust it within 45 s.
        #expect(a.trials.count >= Int(45_000 / 200))
    }

    // 9, 10
    @Test func everyBlockOfTenHasFourMatchSixConflictAndOnlyValidPairs() {
        for seed in UInt64(1)...200 {
            let s = StroopSequence.display(seed: seed, configuration: .init())
            #expect(!s.rulesRelaxed)
            let blocks = Dictionary(grouping: s.trials, by: { $0.block ?? -1 })
            for (_, block) in blocks {
                #expect(block.count == 10)
                #expect(block.filter { $0.condition == .congruent }.count == 4)
                #expect(block.filter { $0.condition == .incongruent }.count == 6)
                // The four congruent pairs once each; conflicts: every word and every ink at most twice.
                #expect(Set(block.filter { $0.condition == .congruent }.map(\.word)).count == 4)
                let conflicts = block.filter { $0.condition == .incongruent }
                for c in StroopColor.allCases {
                    #expect(conflicts.filter { $0.word == c }.count <= 2 && conflicts.filter { $0.ink == c }.count <= 2)
                }
            }
            for t in s.trials {
                #expect(StroopColor.allCases.contains(t.word) && StroopColor.allCases.contains(t.ink))
                #expect(t.condition == (t.word == t.ink ? .congruent : .incongruent))
                #expect(t.expected == (t.word == t.ink ? .match : .conflict))
            }
            #expect(s.trials.map(\.id) == Array(0..<s.trials.count))
        }
    }

    // 11
    @Test func noTrivialPredictabilityInTheDisplaySequence() {
        var pairCounts: [StroopStimulus: Int] = [:]
        for seed in UInt64(1)...200 {
            let t = StroopSequence.display(seed: seed, configuration: .init()).trials
            for (a, b) in zip(t, t.dropFirst()) {
                #expect(a.word != b.word && a.ink != b.ink)       // every new word visibly changes
            }
            // Same answer at most 3 times in a row (also across block borders).
            var run = 1
            for (a, b) in zip(t, t.dropFirst()) {
                run = a.condition == b.condition ? run + 1 : 1
                #expect(run <= 3)
            }
            // The 12 incongruent pairs are dealt equally often (deck halves over two blocks).
            let firstTwo = t.filter { ($0.block ?? 99) < 2 && $0.condition == .incongruent }
            #expect(Set(firstTwo.map(\.stimulus)).count == 12)
            for x in t { pairCounts[x.stimulus, default: 0] += 1 }
        }
        // Over many sessions every one of the 16 pairs occurs; congruent pairs equally often.
        #expect(pairCounts.count == 16)
        let congruent = StroopStimulus.congruentPairs.map { pairCounts[$0] ?? 0 }
        #expect(Set(congruent).count == 1)
        // Block orders differ (not a fixed cycle).
        let orders = Set((UInt64(1)...50).map { StroopSequence.display(seed: $0, configuration: .init()).trials.prefix(10).map(\.condition) })
        #expect(orders.count > 20)
    }

    // MARK: 12–21 Display engine

    // 12, 13
    @Test func buttonsMapToMatchAndConflictAndHitsAndErrorsAreStored() throws {
        var e = displayEngine()
        frame(&e, 0)
        frame(&e, 3000)                                         // training starts, word 0 due and drawn
        let v = try #require(e.visibleTrial)
        let wrong: StroopResponse = v.expected == .match ? .conflict : .match
        #expect(e.respond(wrong, atMs: 3450, processedAtMs: 3452) == .answered(trialId: 0, correct: false, reactionTimeMs: 450))
        #expect(e.trials[0].response == wrong && e.trials[0].correct == false && e.trials[0].outcome == .answered)
        #expect(e.trials[0].responseAtSessionMs == 3450 && e.trials[0].reactionTimeMs == 450)
        frame(&e, 3652)                                         // ITI ends at 3452 + 200
        let next = try #require(e.visibleTrial)
        #expect(next.id == 1)
        let right = next.expected
        #expect(e.respond(right, atMs: 3952, processedAtMs: 3953) == .answered(trialId: 1, correct: true, reactionTimeMs: 300))
        #expect(e.trials[1].correct == true)
        // The rule: MATCH exactly when word = ink.
        for t in e.trials { #expect((t.expected == .match) == (t.word == t.ink)) }
    }

    // 14, 15
    @Test func oneAnswerPerTrialAndTouchesDuringTheIntervalAreIgnored() throws {
        var e = displayEngine()
        frame(&e, 0)
        frame(&e, 3000)
        let v = try #require(e.visibleTrial)
        _ = e.respond(v.expected, atMs: 3300, processedAtMs: 3301)
        // Second finger on the same word / touch during the 200 ms interval: ignored, not given to the next word.
        #expect(e.respond(.match, atMs: 3302, processedAtMs: 3303) == .ignored(.interTrialInterval))
        #expect(e.respond(.conflict, atMs: 3450, processedAtMs: 3451) == .ignored(.interTrialInterval))
        frame(&e, 3480)
        #expect(e.visibleTrial == nil)                         // still in the interval (ends at 3501)
        frame(&e, 3504)
        let next = try #require(e.visibleTrial)
        // A touch stamped in the interval but delivered after the next word appeared is not assigned to it.
        #expect(e.respond(.match, atMs: 3490, processedAtMs: 3506) == .ignored(.beforeOnset))
        #expect(e.trials[next.id].response == nil)
        #expect(e.trials.filter { $0.response != nil }.count == 1)
        #expect(e.invalidTouches.map(\.reason) == [.interTrialInterval, .interTrialInterval, .beforeOnset])
        // During the preparation nothing is accepted.
        var p = displayEngine()
        frame(&p, 0)
        #expect(p.respond(.match, atMs: 1000, processedAtMs: 1000) == .ignored(.notInTraining))
    }

    // 16
    @Test func practiceIsSeparateFromTheMainSession() {
        var practice = StroopDisplayPractice(seed: 9, configuration: .init())
        #expect(practice.plan.count == 6)
        #expect(practice.plan.filter { $0.condition == .congruent }.count == 3 && practice.plan.filter { $0.condition == .incongruent }.count == 3)
        for (a, b) in zip(practice.plan, practice.plan.dropFirst()) { #expect(a.word != b.word && a.ink != b.ink) }
        let first = practice.current!
        let wrong: StroopResponse = first.condition == .congruent ? .conflict : .match
        #expect(practice.answer(wrong) == false)
        #expect(StroopDisplayPractice.feedback(for: first, correct: false).contains(first.condition == .congruent ? "MATCH" : "KONFLIKT"))
        while let p = practice.current { practice.answer(p.condition == .congruent ? .match : .conflict) }
        #expect(practice.isComplete && practice.correctCount == 5)
        // The main session has its own sequence and starts with zero trials; practice never enters the metrics.
        let e = displayEngine()
        #expect(e.trials.isEmpty)
        let record = StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: e.plan, sequenceRulesRelaxed: false)
        #expect(record.display?.trials.isEmpty == true && record.practice == nil)
        let m = StroopDisplayMetrics(trials: [], anticipationThresholdMs: 100)
        #expect(m.answered == 0 && m.accuracy == nil)
        // Real-world practice: 6 slow words at 1 800 ms, no gong.
        let c = StroopRealWorldConfiguration()
        let plan = StroopSequence.practice(seed: 3, mode: .realWorld)
        #expect(plan.count == 6 && plan.filter { $0.expected == .clap }.count == 3 && plan.filter { $0.expected == .withhold }.count == 3)
        var rp = StroopPacedEngine(plan: plan, intervalMs: c.practiceIntervalMs, preparationMs: 3000, neutralTailMs: 0, playsCompletionGong: false)
        rp.start(atMs: 0)
        var events: [StroopEngineEvent] = []
        var t = 0.0
        while t <= 3000 + 6 * 1800 + 50 { events += frame(&rp, t); t += 5 }
        #expect(rp.isFinished && rp.presentedCount == 6 && rp.audioCues.isEmpty && !events.contains(.audio(.completionGong)))
        #expect(c.practiceIntervalMs == 1800)
    }

    // 17, 18, 34
    @Test func displayRunsExactly45SecondsWith200msIntervalAndOneGong() throws {
        var e = displayEngine()
        let events = runDisplay(&e, until: 50_000, step: 2, rt: 500)
        #expect(e.isFinished)
        #expect(events.filter { $0 == .finished }.count == 1 && events.filter { $0 == .audio(.completionGong) }.count == 1)
        #expect(e.audioCues == [.completionGong])
        #expect(e.trainingActiveMs(atMs: 60_000) == 45_000)
        #expect(StroopDisplayConfiguration().trainingDurationSeconds == 45 && StroopDisplayConfiguration().interTrialIntervalMs == 200)
        // Every next word appears 200 ms (+ < 1 frame step) after the previous answer was processed.
        let answered = e.trials.filter { $0.outcome == .answered }
        for (a, b) in zip(answered, answered.dropFirst()) {
            let gap = b.plannedSessionMs - a.resolvedAtSessionMs!
            #expect(abs(gap - 200) < 0.001, "\(gap)")
        }
        // ≈ 45 000 / (500 + 200 + frame rounding) words; the interval belongs to the active time.
        #expect(answered.count >= 62 && answered.count <= 65)
        // No word after the end; the last one was still visible and is marked unanswered (or was never drawn).
        #expect(e.trials.allSatisfy { $0.plannedActiveMs < 3000 + 45_000 })
        let last = try #require(e.trials.last)
        #expect(last.outcome == .unansweredAtEnd || last.outcome == .answered || last.outcome == .notPresentedAtEnd)
        #expect(e.tick(atMs: 60_000).isEmpty)                  // nothing after the end, no second gong
    }

    @Test func runningWordIsMarkedUnansweredAtTheEnd() throws {
        var e = displayEngine()
        frame(&e, 0)
        frame(&e, 3000)
        // Never answer: the first word stays visible until the 45 s end and is then marked, not dropped.
        var t = 3000.0
        while t <= 48_100 { frame(&e, t); t += 8 }
        #expect(e.isFinished && e.trials.count == 1 && e.trials[0].outcome == .unansweredAtEnd && e.trials[0].correct == nil)
        let m = StroopDisplayMetrics(trials: e.trials, anticipationThresholdMs: 100)
        #expect(m.unansweredAtEnd == 1 && m.answered == 0 && m.presented == 1)
    }

    // 19, 20
    @Test func reactionTimeComesFromMonotonicTimestampsAndUncertainOnsetsAreFlagged() throws {
        var e = displayEngine()
        frame(&e, 0)
        _ = e.tick(atMs: 3000)
        let p = try #require(e.pendingTrial)
        // Late display-link callback (callback after its target time): estimate extrapolated → flagged.
        e.markPresented(trialId: p.id, timing: PresentationTiming(callbackMs: 3021, targetTimestampMs: 3016.6, frameDurationMs: 8.33))
        let v = try #require(e.visibleTrial)
        #expect(v.onsetIssue == .lateCallback && v.onsetUncertain)
        let shown = v.presentation!.estimatedDisplayMs
        let result = e.respond(v.expected, atMs: shown + 512, processedAtMs: shown + 520)
        #expect(result == .answered(trialId: 0, correct: true, reactionTimeMs: 512))
        #expect(e.trials[0].reactionTimeMs == 512 && e.trials[0].responseAtSessionMs == shown + 512)
        // Delay of the display against the planned onset is stored (more than one frame = delayed frame).
        #expect(e.trials[0].presentationDelayMs! > 8.33 && e.trials[0].frameDelayed)
        // Uncertain onsets never enter the RT metrics.
        let m = StroopDisplayMetrics(trials: e.trials, anticipationThresholdMs: 100)
        #expect(m.uncertainOnset == 1 && m.match.rtCount + m.conflict.rtCount == 0 && m.correct == 1)
        // A regular frame (callback before target) is reliable.
        var r = displayEngine()
        frame(&r, 0)
        _ = r.tick(atMs: 3000)
        r.markPresented(trialId: 0, timing: PresentationTiming(callbackMs: 3001, targetTimestampMs: 3008.3, frameDurationMs: 8.33))
        #expect(r.visibleTrial?.onsetUncertain == false && r.visibleTrial?.frameDelayed == false)
        // The engine never reads a clock: no Date() in the engine, timestamps come from UITouch / CADisplayLink.
        let core = try source("Sources/FocusCore/Neuro/StroopClap.swift")
        #expect(!core.contains("Date()") && !core.contains("CACurrentMediaTime"))
    }

    // 21
    @Test func pauseWithdrawsTheVisibleWordAndResumeKeepsTimingConsistent() throws {
        var e = displayEngine()
        frame(&e, 0)
        frame(&e, 3000)
        #expect(e.visibleTrial?.id == 0)
        e.pause(atMs: 5000)
        #expect(e.trials[0].outcome == .cancelledByPause && e.visibleTrial == nil)
        #expect(e.tick(atMs: 9000).isEmpty)                    // paused: no time, no words
        #expect(e.respond(.match, atMs: 6000, processedAtMs: 9500) == .ignored(.notInTraining))
        e.resume(atMs: 10_000)
        #expect(e.respond(.match, atMs: 9900, processedAtMs: 10_001) == .ignored(.duringPause))
        frame(&e, 10_150)
        #expect(e.visibleTrial == nil)                         // regular 200 ms interval after the pause
        frame(&e, 10_200)
        let next = try #require(e.visibleTrial)
        #expect(next.id == 1)
        // Active time: 5 s paused does not count; RT of the next word is not affected by the pause.
        #expect(e.timeline.activeMs(atMs: 10_200) == 5200)
        let res = e.respond(next.expected, atMs: 10_600, processedAtMs: 10_601)
        #expect(res == .answered(trialId: 1, correct: true, reactionTimeMs: 400))
        #expect(e.trials.compactMap(\.reactionTimeMs).allSatisfy { $0 >= 0 })
        let m = StroopDisplayMetrics(trials: e.trials, anticipationThresholdMs: 100)
        #expect(m.cancelledByPause == 1 && m.answered == 1)
        // Training still ends after 45 s of active time.
        var t = 10_600.0
        while t <= 60_000 && !e.isFinished { frame(&e, t); t += 4 }
        #expect(abs(t - 4 - (5000 + 45_000 + 3000)) <= 4)
    }

    // 35
    @Test func abortMarksTheVisibleWordAndHasNoGong() throws {
        var e = displayEngine()
        frame(&e, 0)
        frame(&e, 3000)
        e.abort(atMs: 4000)
        #expect(e.isAborted && e.trials[0].outcome == .aborted && e.audioCues.isEmpty && e.tick(atMs: 60_000).isEmpty)
        var r = realWorldEngine()
        frame(&r, 0)
        frame(&r, 5000)
        r.abort(atMs: 6000)
        #expect(r.isAborted && r.audioCues.isEmpty && r.tick(atMs: 50_000).isEmpty)
    }

    // MARK: 22–30 Real world

    /// Pacing v1 (initial test version, 1 200 ms) – kept to show that stored sessions stay reproducible and separate.
    static let pacingV1 = StroopRealWorldConfiguration(stimulusIntervalMs: 1200, trialCount: 33, conflictTrials: 25, matchTrials: 8,
                                                       neutralTailMs: 400, timingVersion: 1)

    // 22, 23, 24
    @Test func realWorldHas28TrialsWith21ConflictAnd7MatchAt1400ms() {
        let c = StroopRealWorldConfiguration()
        #expect(c.trialCount == 28 && c.conflictTrials == 21 && c.matchTrials == 7 && c.stimulusIntervalMs == 1400)
        #expect(c.timingVersion == 2 && Double(c.conflictTrials) / Double(c.trialCount) == 0.75)
        for seed in UInt64(1)...300 {
            let s = StroopSequence.realWorld(seed: seed, configuration: c)
            #expect(!s.rulesRelaxed)
            #expect(s.trials.count == 28)
            #expect(s.trials.filter { $0.expected == .clap }.count == 21 && s.trials.filter { $0.expected == .withhold }.count == 7)
            for (a, b) in zip(s.trials, s.trials.dropFirst()) {
                #expect(a.word != b.word && a.ink != b.ink)
                #expect(!(a.condition == .congruent && b.condition == .congruent))   // no two no-go in a row
            }
            var run = 1
            for (a, b) in zip(s.trials, s.trials.dropFirst()) {
                run = a.condition == b.condition ? run + 1 : 1
                if b.condition == .incongruent { #expect(run <= 5) }
            }
            // Congruent pairs once or twice (7 = 4 + 3 random), incongruent pairs once or twice (21 = 12 + 9 random).
            for p in StroopStimulus.congruentPairs { #expect((1...2).contains(s.trials.filter { $0.stimulus == p }.count)) }
            for p in StroopStimulus.incongruentPairs { #expect((1...2).contains(s.trials.filter { $0.stimulus == p }.count)) }
        }
        // Reproducible from the seed, different for another seed; which congruent pair occurs once is not fixed.
        #expect(StroopSequence.realWorld(seed: 5, configuration: c) == StroopSequence.realWorld(seed: 5, configuration: c))
        #expect(StroopSequence.realWorld(seed: 5, configuration: c).trials != StroopSequence.realWorld(seed: 6, configuration: c).trials)
        let singles = Set((UInt64(1)...60).compactMap { seed -> StroopStimulus? in
            let t = StroopSequence.realWorld(seed: seed, configuration: c).trials
            return StroopStimulus.congruentPairs.first { p in t.filter { $0.stimulus == p }.count == 1 }
        })
        #expect(singles.count == 4)
    }

    /// 1 200 ms sessions stay unchanged: same sequence for their stored seed, separate comparability key.
    @Test func pacingV1SessionsStayReproducibleAndAreNotComparedWithV2() throws {
        let v1 = Self.pacingV1
        #expect(v1.isConsistent && v1.presentationPhaseMs == 39_600)
        // Seed and planned sequence of a 1 200 ms session recorded with the previous generator (simulator, synthetic).
        let letters: [Character: StroopColor] = ["r": .red, "b": .blue, "g": .green, "y": .yellow]
        let stored = Array("rygrbbrggbyyrgyybrygrbbyggbrgyrrybbgyrryggbyygbbgyybbgrrgbyrrbgryg")
        let expected = stride(from: 0, to: stored.count, by: 2).map { StroopStimulus(word: letters[stored[$0]]!, ink: letters[stored[$0 + 1]]!) }
        #expect(StroopSequence.realWorld(seed: 3_239_611_036, configuration: v1).trials.map(\.stimulus) == expected)
        // A stored v1 record decodes unchanged and keeps its own key.
        let old = StroopClapRecord(configuration: .realWorld(v1), seed: 3_239_611_036, plannedSequence: [], sequenceRulesRelaxed: false)
        let decoded = try FocusJSON.decoder().decode(StroopClapRecord.self, from: FocusJSON.encoder().encode(old))
        #expect(decoded.configuration.realWorld?.stimulusIntervalMs == 1200 && decoded.configuration.realWorld?.timingVersion == 1)
        let new = StroopClapRecord(configuration: .realWorld(.init()), seed: 3_239_611_036, plannedSequence: [], sequenceRulesRelaxed: false)
        #expect(decoded.comparabilityKey != new.comparabilityKey)
        // The display mode is unchanged (same key as before the change: timing version 1, ITI 200 ms, 45 s).
        let d = StroopDisplayConfiguration()
        #expect(d.timingVersion == 1 && d.interTrialIntervalMs == 200 && d.trainingDurationSeconds == 45 && StroopClap.version == 1)
    }

    // 25, 26, 27, 28
    @Test func pacingUsesAbsoluteTargetTimesAndEndsAt40000ms() {
        let c = StroopRealWorldConfiguration()
        #expect(c.presentationPhaseMs == 39_200 && c.neutralTailMs == 800 && c.trainingDurationMs == 40_000 && c.isConsistent)
        #expect((0..<28).map(c.plannedOnsetMs) == (0..<28).map { Double($0) * 1400 } && c.plannedOnsetMs(27) == 37_800)
        var e = realWorldEngine()
        var events: [(Double, StroopEngineEvent)] = []
        // Irregular frame steps (8–17 ms) must not accumulate drift.
        var t = 0.0, k = 0
        while t <= 44_000 {
            for ev in frame(&e, t) { events.append((t, ev)) }
            t += [8.3, 16.7, 8.3, 11.1, 9.0][k % 5]
            k += 1
        }
        let activations = events.compactMap { ev -> (Double, Int)? in if case .trialActivated(let i) = ev.1 { (ev.0, i) } else { nil } }
        #expect(activations.map(\.1) == Array(0..<28))
        for (time, i) in activations {
            let planned = 3000 + Double(i) * 1400
            #expect(time >= planned && time - planned < 17, "trial \(i): \(time - planned)")   // never drifts beyond one frame
        }
        // 800 ms neutral end window without a word, then the end at exactly 40 000 ms active time.
        let neutral = events.first { $0.1 == .neutral }!.0
        #expect(neutral >= 3000 + 39_200 && neutral < 3000 + 39_200 + 17)
        let finished = events.first { $0.1 == .finished }!.0
        #expect(finished >= 43_000 && finished < 43_017)
        #expect(!activations.contains { $0.0 > neutral })
        #expect(e.trainingActiveMs(atMs: 50_000) == 40_000 && e.presentedCount == 28 && e.skippedCount == 0)
        #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1)
        #expect(e.trials.allSatisfy { $0.plannedSessionMs != nil && $0.presentation != nil && $0.intervalMs == 1400 })
    }

    // 29, 30
    @Test func lateFramesSkipTrialsInsteadOfFlashingThem() {
        var e = realWorldEngine()
        frame(&e, 0)
        frame(&e, 3000)                                         // trial 0
        frame(&e, 4410)                                         // trial 1 (10 ms late)
        // A 4.3 s stall: trials 2 and 3 passed entirely – logged as skipped, not caught up.
        let events = frame(&e, 8710)
        #expect(events.contains(.trialsSkipped([2, 3])) && events.contains(.trialActivated(4)))
        #expect(e.trials[2].skipped && e.trials[3].skipped && e.trials[2].presentation == nil)
        #expect(e.trials[4].presentation?.estimatedDisplayMs == 8710)
        #expect(e.trials[4].plannedSessionMs == 8600 && e.trials[4].presentationDelayMs == 110 && e.trials[4].frameDelayed)
        // Only one activation per frame: never several words in quick succession.
        #expect(events.filter { if case .trialActivated = $0 { true } else { false } }.count == 1)
        #expect(e.trials[1].presentationDelayMs == 10)
        var t = 8710.0
        while t <= 44_000 { frame(&e, t); t += 8 }
        #expect(e.presentedCount == 26 && e.skippedCount == 2)
    }

    @Test func realWorldPauseFreezesThePacing() {
        var e = realWorldEngine()
        frame(&e, 0)
        frame(&e, 3000)
        frame(&e, 3700)
        e.pause(atMs: 3800)
        #expect(e.trials[0].pausedDuringPresentation)
        #expect(e.tick(atMs: 20_000).isEmpty)
        e.resume(atMs: 23_800)                                  // 20 s paused
        #expect(frame(&e, 23_900).isEmpty)                     // still trial 0's interval (active 900 ms)
        #expect(frame(&e, 24_400) == [.trialActivated(1)])      // 1 400 ms of active time
        #expect(e.trials[1].plannedSessionMs == 24_400)
        var t = 24_400.0
        while !e.isFinished { frame(&e, t); t += 8 }
        #expect(e.skippedCount == 0 && e.presentedCount == 28 && e.trainingActiveMs(atMs: t) == 40_000)
        // The interrupted trial never counts as a regular presentation.
        #expect(e.regularPresentedCount == 27 && e.pauseInterruptedCount == 1 && !e.trials[0].isRegularPresentation)
    }

    /// Regression (pause fix): no colour word stays visible during a pause, the interrupted word is not shown again after
    /// resuming, the active time is frozen and the next word follows at its planned active time on the monotonic clock.
    @Test func realWorldPauseShowsNoWordAndNeverReshowsTheInterruptedOne() throws {
        var e = realWorldEngine()
        frame(&e, 0)
        frame(&e, 3000)                                         // trial 0 on screen
        frame(&e, 4400)                                         // trial 1 on screen
        #expect(e.visibleTrial?.id == 1)
        e.pause(atMs: 4700)
        #expect(e.visibleTrial == nil && e.trials[1].pausedDuringPresentation && e.pendingTrial == nil)
        #expect(e.timeline.activeMs(atMs: 4700) == 4700 && e.timeline.activeMs(atMs: 30_000) == 4700)   // frozen
        #expect(e.tick(atMs: 30_000).isEmpty)
        e.resume(atMs: 30_000)
        // Rest of trial 1's interval: neutral screen, nothing to draw, a late markPresented is rejected.
        #expect(frame(&e, 30_100).isEmpty)
        #expect(e.visibleTrial == nil && e.pendingTrial == nil)
        let before = e.trials[1].presentation
        e.markPresented(trialId: 1, timing: .simulated(displayAtMs: 30_100))
        #expect(e.trials[1].presentation == before)
        // Trial 2 at active 3000 + 2800 = 5800 → session 30 000 + 1 100.
        #expect(frame(&e, 31_100) == [.trialActivated(2)])
        #expect(e.visibleTrial?.id == 2 && e.trials[2].plannedSessionMs == 31_100 && e.trials[2].isRegularPresentation)
        // A due but not yet drawn word interrupted by a pause is not drawn later and not reported as a skipped frame.
        var p = realWorldEngine()
        frame(&p, 0)
        frame(&p, 3000)
        _ = p.tick(atMs: 4400)                                   // trial 1 due, not drawn yet
        p.pause(atMs: 4401)
        p.resume(atMs: 9000)
        frame(&p, 9001)
        #expect(p.trials[1].presentation == nil && p.trials[1].pausedDuringPresentation)
        frame(&p, 10_400)                                        // trial 2 (active 5800)
        #expect(!p.trials[1].skipped && p.skippedCount == 0 && p.visibleTrial?.id == 2)
        var t = 10_400.0
        while !p.isFinished { frame(&p, t); t += 8 }
        #expect(p.regularPresentedCount == 27 && p.pauseInterruptedCount == 1 && p.presentedCount == 27)
        // The data record reports the same counts; the history counts only regular presentations.
        let d = StroopRealWorldData(trials: p.trials)
        #expect(d.regularPresentedCount == 27 && d.pauseInterruptedCount == 1 && d.plannedCount == 28)
        // UI: on pause the word is hidden in both modes and the pause screen is opaque black.
        let controller = try source("Sources/FocusUI/Stroop/StroopSessionController.swift")
        let pause = try #require(controller.range(of: "func pause(reason:"))
        let resume = try #require(controller.range(of: "func resume()"))
        #expect(controller[pause.upperBound..<resume.lowerBound].contains("stimulusView.hideWord()"))
        let views = try source("Sources/FocusUI/Stroop/StroopViews.swift")
        #expect(views.contains("Color.black.ignoresSafeArea()\n                    TrainingPausedOverlay("))
    }

    // MARK: 31–37 No detection, audio, cool-down

    // 31, 32, 33
    @Test func noClapDetectionNoMicrophoneNoMetronome() throws {
        let record = StroopClapRecord(configuration: .realWorld(.init()), seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
        let json = String(decoding: try FocusJSON.encoder().encode(record), as: UTF8.self).lowercased()
        for key in ["clapcount", "claps", "errorrate", "microphone", "audiolevel", "motion", "accuracy"] { #expect(!json.contains(key), "\(key)") }
        #expect(record.display == nil && record.realWorld != nil)
        let files = ["Sources/FocusUI/Stroop/StroopViews.swift", "Sources/FocusUI/Stroop/StroopSessionController.swift",
                     "Sources/FocusUI/Stroop/StroopIntroViews.swift", "Sources/FocusCore/Neuro/StroopClap.swift"]
        for f in files {
            let s = try source(f)
            for api in ["AVAudioRecorder", "AVAudioEngine", "requestRecordPermission", "AVCaptureDevice", "CMMotionManager",
                        "SFSpeechRecognizer", "inputNode", "AVSpeechSynthesizer", "Timer.scheduledTimer"] {
                #expect(!s.contains(api), "\(f): \(api)")
            }
        }
        let plist = try source("App/Info.plist")
        #expect(!plist.contains("NSMicrophoneUsageDescription") && !plist.contains("NSSpeechRecognitionUsageDescription"))
        // The only sound is the existing completion gong.
        let controller = try source("Sources/FocusUI/Stroop/StroopSessionController.swift")
        #expect(controller.contains("CompletionGongPlayer()") && controller.components(separatedBy: "gong.playOnce()").count == 2)
    }

    // 36, 37
    @Test func optionalFifteenSecondCoolDownCanBeSkipped() throws {
        #expect(StroopDisplayConfiguration().relaxationSeconds == 15 && StroopRealWorldConfiguration().relaxationSeconds == 15)
        var timer = ConvergenceRelaxationTimer(durationMs: 15_000)
        timer.start(atMs: 0)
        #expect(timer.remainingSeconds(atMs: 0) == 15 && !timer.isElapsed(atMs: 14_999) && timer.isElapsed(atMs: 15_000))
        #expect(StroopTexts.coolDownTitle == "Entspanne deinen Blick")
        #expect(StroopTexts.coolDownText.contains("Löse deinen Blick vom Bildschirm."))
        let views = try source("Sources/FocusUI/Stroop/StroopViews.swift")
        #expect(views.contains("Button(\"Überspringen\")") && views.contains("skipRelaxation()"))
        // Not part of the training time: the active time is fixed before the cool-down starts.
        let controller = try source("Sources/FocusUI/Stroop/StroopSessionController.swift")
        let finish = try #require(controller.range(of: "saveFinal(at: ms)"))
        let relax = try #require(controller.range(of: "startRelaxation(atMs: ms)"))
        #expect(finish.lowerBound < relax.lowerBound)
    }

    // MARK: 38–41 Feedback, metrics, persistence

    // 38
    @Test func feedbackIsStoredAsSelfReport() throws {
        #expect(StroopRuleAnswer.allCases.count == 4 && StroopDemandAnswer.allCases.count == 4)
        var record = StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
        record.feedback = StroopFeedback(rule: .partly, demand: .hard, recordedAt: Date(timeIntervalSince1970: 1_800_000_000))
        let decoded = try FocusJSON.decoder().decode(StroopClapRecord.self, from: FocusJSON.encoder().encode(record))
        #expect(decoded.feedback?.rule == .partly && decoded.feedback?.demand == .hard && decoded.feedback?.isSelfReport == true)
        #expect(StroopTexts.ruleQuestion == "Wie gut konntest du die Regel umsetzen?")
        #expect(StroopTexts.demandQuestion == "Wie anspruchsvoll war die Übung?")
    }

    // 39, 40
    @Test func metricsAreComputedFromTheRawTrialsOnly() {
        func trial(_ id: Int, _ c: StroopCondition, correct: Bool?, rt: Double?, outcome: StroopTrialOutcome,
                   uncertain: Bool = false) -> StroopDisplayTrial {
            let s = c == .congruent ? StroopStimulus(word: .red, ink: .red) : StroopStimulus(word: .red, ink: .blue)
            var t = StroopDisplayTrial(plan: StroopTrialPlan(id: id, block: 0, stimulus: s, mode: .display), plannedActiveMs: 0, plannedSessionMs: 0)
            t.presentation = outcome == .notPresentedAtEnd ? nil : .simulated(displayAtMs: 0)
            t.onsetIssue = uncertain ? .lateCallback : nil
            t.correct = correct
            t.reactionTimeMs = rt
            t.response = correct == nil ? nil : ((c == .congruent) == correct! ? .match : .conflict)
            t.outcome = outcome
            return t
        }
        let trials = [
            trial(0, .congruent, correct: true, rt: 500, outcome: .answered),
            trial(1, .congruent, correct: true, rt: 600, outcome: .answered),
            trial(2, .congruent, correct: false, rt: 450, outcome: .answered),
            trial(3, .incongruent, correct: true, rt: 700, outcome: .answered),
            trial(4, .incongruent, correct: true, rt: 800, outcome: .answered),
            trial(5, .incongruent, correct: true, rt: 900, outcome: .answered, uncertain: true),
            trial(6, .incongruent, correct: true, rt: 80, outcome: .answered),
            trial(7, .incongruent, correct: false, rt: 650, outcome: .answered),
            trial(8, .incongruent, correct: nil, rt: nil, outcome: .cancelledByPause),
            trial(9, .congruent, correct: nil, rt: nil, outcome: .unansweredAtEnd),
        ]
        let m = StroopDisplayMetrics(trials: trials, anticipationThresholdMs: 100)
        #expect(m.presented == 10 && m.answered == 8 && m.correct == 6 && m.incorrect == 2)
        #expect(m.unansweredAtEnd == 1 && m.cancelledByPause == 1 && m.uncertainOnset == 1 && m.belowAnticipationThreshold == 1)
        #expect(m.accuracy == 6.0 / 8.0)
        #expect(m.match.answered == 3 && m.match.correct == 2 && m.match.accuracy == 2.0 / 3.0)
        #expect(m.conflict.answered == 5 && m.conflict.correct == 4 && m.conflict.accuracy == 0.8)
        // RTs: correct, reliable onset, ≥ 100 ms only.
        #expect(m.match.rtCount == 2 && m.match.medianRTMs == 550)
        #expect(m.conflict.rtCount == 2 && m.conflict.medianRTMs == 750)
        #expect(m.medianRTDifferenceMs == 200)
        #expect(m.match.sdRTMs != nil && m.conflict.madRTMs == 50)
        #expect(m.presentedConflictShare == 0.6)
        // No global or inhibition score anywhere in the metrics or the record.
        let labels = Mirror(reflecting: m).children.compactMap(\.label).joined(separator: " ").lowercased()
        for banned in ["score", "index", "inhibition", "focus"] { #expect(!labels.contains(banned)) }
        let recordLabels = Mirror(reflecting: StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: [],
                                                               sequenceRulesRelaxed: false)).children.compactMap(\.label).joined(separator: " ").lowercased()
        #expect(!recordLabels.contains("score"))
    }

    @Test func realDistributionOfAnIncompleteBlockIsStoredNotClaimed() {
        var e = displayEngine(seed: 11)
        _ = runDisplay(&e, until: 50_000, step: 4, rt: 620)
        let shown = e.trials.filter { $0.presentation != nil }
        #expect(shown.count % 10 != 0 || shown.count > 0)
        let m = StroopDisplayMetrics(trials: e.trials, anticipationThresholdMs: 100)
        let real = Double(shown.filter { $0.condition == .incongruent }.count) / Double(shown.count)
        #expect(m.presentedConflictShare == real)
        // Full blocks among the shown words are exactly 4/6.
        let full = Dictionary(grouping: shown, by: { $0.block! }).filter { $0.value.count == 10 }
        for (_, b) in full { #expect(b.filter { $0.condition == .congruent }.count == 4) }
        let note = StroopTexts.distributionNote.lowercased()
        #expect(note.contains("vollständige") && note.contains("näherungsweise"))
    }

    // 41
    @Test func sessionDataIsBackwardCompatibleAndRoundTrips() throws {
        // A stored session from before Neurodrill 04 (no `stroopClap` key) decodes unchanged.
        let old = stroopBlankSession()
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(old)) as! [String: Any]
        json.removeValue(forKey: "stroopClap")
        let decodedOld = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(decodedOld.stroopClap == nil && decodedOld.id == old.id && decodedOld.schemaVersion == focusSchemaVersion)
        // A full Stroop session round-trips losslessly (trials, invalid touches, colour check, practice, feedback).
        var e = displayEngine(seed: 3)
        _ = runDisplay(&e, until: 50_000, step: 4, rt: 450, wrongEvery: 5)
        _ = e.respond(.match, atMs: 60_000, processedAtMs: 60_000)
        var s = stroopBlankSession()
        var r = StroopClapRecord(configuration: .display(e.configuration), seed: e.seed, plannedSequence: e.plan, sequenceRulesRelaxed: e.rulesRelaxed)
        r.display?.trials = e.trials
        r.display?.invalidTouches = e.invalidTouches
        r.colorCheck = StroopColorCheck(order: [.red, .blue, .green, .yellow], answers: [.red, .blue, .yellow, .yellow])
        r.colorContext = StroopColorContext(invertColors: false, grayscale: true, differentiateWithoutColor: false, darkerSystemColors: false)
        r.practice = StroopPracticeSummary(runs: 2, trials: [])
        r.feedback = StroopFeedback(rule: .good, demand: .appropriate, recordedAt: Fixtures.t0)
        s.stroopClap = r
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s)
        #expect(back.stroopClap?.colorCheck?.mismatches == 1 && back.stroopClap?.colorContext?.altersInkColors == true)
        #expect(SessionRecord.CodingKeysProbe.hasStroopKey)
    }

    // MARK: 42–46 Autosave, recovery, history, video, fixtures

    // 42, 43
    @Test func autosaveAndRecoveryUseTheExistingMechanisms() throws {
        let controller = try source("Sources/FocusUI/Stroop/StroopSessionController.swift")
        // Session start, training start, every resolved trial, pause, resume, end, abort, relaxation, feedback.
        #expect(controller.contains("model.autosave(s)"))
        for marker in ["case .trainingStarted:", "func pause(", "func resume(", "func abort(", "func saveFeedback(",
                       "private func endRelaxation("] {
            #expect(controller.contains(marker), "\(marker)")
        }
        #expect(controller.components(separatedBy: "persist()").count >= 7)
        #expect(controller.contains("model.save(finished)"))
        // Recovery: an unfinished Stroop session is found and ended as incomplete, raw data untouched, never resumed.
        var s = stroopBlankSession()
        s.stroopClap = StroopClapRecord(configuration: .realWorld(.init()), seed: 4, plannedSequence: [], sequenceRulesRelaxed: false)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        #expect(SessionRecoveryPolicy.unfinished([s]).map(\.id) == [s.id])
        let ended = try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.stroopClap == s.stroopClap && ended.phase != .completed)
    }

    // 44
    @Test func historyIsSeparatedByModeAndFlagsOtherConfigurations() throws {
        func session(_ mode: StroopModeConfiguration, at offset: TimeInterval, completed: Bool = true) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 1),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = StroopClapRecord(configuration: mode, seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
            r.activeTrainingMs = mode.trainingDurationMs
            if case .realWorld = mode {
                r.realWorld?.trials = StroopSequence.realWorld(seed: 1, configuration: .init()).trials.map {
                    var t = StroopPacedTrial(plan: $0, plannedOffsetMs: 0, intervalMs: 1400)
                    t.presentation = .simulated(displayAtMs: 0)
                    return t
                }
            }
            s.stroopClap = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            if completed { try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1) }
            return s
        }
        var slow = StroopDisplayConfiguration()
        slow.interTrialIntervalMs = 500
        let sessions = [try session(.display(.init()), at: 0), try session(.realWorld(.init()), at: 10),
                        try session(.display(slow), at: -100), try session(.display(.init()), at: 20)]
        let display = StroopHistory.entries(sessions, mode: .display)
        let real = StroopHistory.entries(sessions, mode: .realWorld)
        #expect(display.count == 3 && real.count == 1 && display.allSatisfy { $0.mode == .display })
        #expect(StroopHistory.summary(real[0]) == "40 Sekunden · 28 von 28 Reizen vollständig gezeigt")
        #expect(StroopHistory.title(.display) == "Stroop Decision" && StroopHistory.title(.realWorld) == "Stroop Go/No-Go")
        // Different ITI → different comparability key, flagged; display and real world never share a key.
        #expect(display.filter { StroopHistory.differsFromLatest($0, in: display) }.count == 1)
        #expect(Set(display.map(\.comparabilityKey)).count == 2 && !display.map(\.comparabilityKey).contains(real[0].comparabilityKey))
        #expect(display[0].comparabilityKey.contains("neuro-stroop-clap|v1|display|g1|ROT,BLAU,GRÜN,GELB"))
        // Palette, practice, word size … are part of the key as well.
        var other = StroopDisplayConfiguration()
        other.palette.blueHex = "#0000FF"
        let a = StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
        let b = StroopClapRecord(configuration: .display(other), seed: 2, plannedSequence: [], sequenceRulesRelaxed: false)
        #expect(a.comparabilityKey != b.comparabilityKey)
        // Old sessions are never reinterpreted: the key is derived from the stored configuration.
        #expect(StroopClapRecord(configuration: .display(.init()), seed: 9, plannedSequence: [], sequenceRulesRelaxed: false).comparabilityKey
            == a.comparabilityKey)
        // Training time counts for the activity view.
        #expect(TrainingActivity.activeSeconds(sessions[1]) == 40)
    }

    // 45
    @Test func missingVideoIsHandledWithPlaceholderAndFullTextInstructions() throws {
        let views = try source("Sources/FocusUI/Stroop/StroopIntroViews.swift")
        #expect(views.contains("InstructionVideoView(resourceName: \"stroop-clap-real-world-demo\", fileExtension: \"mp4\")"))
        let video = try source("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(video.contains("Demonstrationsvideo noch nicht verfügbar") && video.contains("Bundle.main.url(forResource: resourceName"))
        // Without the video the real-world instructions are complete in text.
        let all = StroopTexts.realWorldInstruction
        for part in ["stabil vor dir auf", "beide Hände frei", "klatsche einmal kontrolliert", "lasse deine Hände ruhig",
                     "nicht laut vorlesen", "präzise"] { #expect(all.contains(part), "\(part)") }
    }

    // 46
    @Test func testFixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/StroopClapTests.swift")
        // Patterns are assembled so this test file does not contain them itself.
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }

    // MARK: Texts

    @Test func modeSelectionAndInstructionTextsAreAsSpecified() {
        #expect(StroopTexts.displayTitle == "Display-Modus" && StroopTexts.displaySubtitle == "Stroop Decision")
        #expect(StroopTexts.displayDescription == "Vergleiche Wort und Schriftfarbe und wähle so schnell und genau wie möglich die passende Antwort.")
        #expect(StroopTexts.realWorldTitle == "Realitätsmodus" && StroopTexts.realWorldSubtitle == "Stroop Go/No-Go")
        #expect(StroopTexts.realWorldDescription == "Erkenne widersprüchliche Farbwörter und reagiere mit einer kontrollierten Klatschbewegung.")
        #expect(StroopTexts.displayInstruction.count == 6 && StroopTexts.displayInstruction[3] == "Wenn Wort und Schriftfarbe übereinstimmen, tippe auf MATCH.")
        #expect(StroopTexts.practiceHint(.clap) == "Einmal klatschen" && StroopTexts.practiceHint(.withhold) == "Hände ruhig lassen")
        #expect(StroopTexts.realWorldSafety.count == 5)
        #expect(StroopTexts.rtNote.contains("keine direkte Messung") || StroopTexts.rtNote.contains("nicht direkt gemessen"))
    }

    @Test func colourCheckIsAShortCheckNotADiagnosis() {
        var check = StroopColorCheck.make(seed: 5)
        #expect(Set(check.order) == Set(StroopColor.allCases) && check.current == check.order[0])
        for c in check.order { check.answer(c) }
        #expect(check.isComplete && check.allDistinguished)
        var bad = StroopColorCheck.make(seed: 5)
        for _ in 0..<4 { bad.answer(.red) }
        #expect(bad.mismatches == 3 && !bad.allDistinguished)
        let hint = StroopTexts.colorCheckHint.lowercased()
        #expect(hint.contains("keine prüfung des farbsehens") && !hint.contains("farbenblind") && !hint.contains("sehstörung hast"))
    }
}

private extension SessionRecord {
    /// The record encodes `stroopClap` under its own key (additive, optional).
    enum CodingKeysProbe {
        static var hasStroopKey: Bool {
            var s = stroopBlankSession()
            s.stroopClap = StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
            let json = (try? FocusJSON.encoder().encode(s)).map { String(decoding: $0, as: UTF8.self) } ?? ""
            return json.contains("\"stroopClap\"")
        }
    }
}

/// A synthetic, empty training session (no device or user data).
func stroopBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training, createdAt: Fixtures.t0, appVersion: "test",
                  device: Fixtures.device, timingClock: .simulated)
}
