import Foundation
import Testing
@testable import FocusCore

/// BREATH-004 4-7-8 Breathing – B4.3: the functional screens' logic (texts, mandatory instructions with an explicit
/// version, screen flow, per-frame session presentation, VoiceOver cues, completion summary) and the core acceptance of
/// the time and cycle data after repeated interruptions. Deterministic: session milliseconds are injected.
@Suite struct FourSevenEightExperienceTests {
    typealias T = FourSevenEightTests

    static func presentation(_ r: BreathSessionRun, _ ms: Double, _ c: FourSevenEightConfiguration = .init(),
                             reduceMotion: Bool = false) -> FourSevenEightPresentation {
        FourSevenEightPresentation(frame: r.frame(atMs: ms), configuration: c, reduceMotion: reduceMotion)
    }

    // MARK: Texts and science wording

    @Test func textsMakeNoClaimsAndCarryTheSafetyRules() {
        let all = FourSevenEightTexts.allUserFacing.joined(separator: "\n")
        for word in ["Vagus", "Parasympath", "Sympath", "Cortisol", "Kortisol", "Nervensystem", "CO2", "CO₂", "Gehirn", "Dopamin",
                     "heilt", "Diagnose", "Therapie", "Score", "Punkte", "Leistung", "Rekord", "Streak", "Schlafstörung", "beweist"] {
            #expect(!all.contains(word), "\(word)")
        }
        // A sleep or physiology statement only as a limit, never as a promise.
        #expect(FourSevenEightTexts.expectation.contains("garantiert kein schnelleres Einschlafen"))
        #expect(FourSevenEightTexts.evidence.contains("nicht nachgewiesen") && FourSevenEightTexts.evidence.contains("wenigen kleinen Studien"))
        #expect(!all.contains("hilft beim Einschlafen") && !all.contains("besser schlafen"))
        // The safety rules of the brief.
        let steps = FourSevenEightInstructions.steps.flatMap(\.paragraphs).joined(separator: " ")
        for rule in ["Nicht bis zum Maximum", "Nicht pressen", "ohne zu pressen", "atme einfach aus und normal weiter", "jederzeit pausieren",
                     "neuer, vollständiger Zyklus", "kein Halten nach"] {
            #expect(steps.contains(rule), "\(rule)")
        }
        let safety = FourSevenEightTexts.safetyItems.joined(separator: " ")
        for word in ["Sitzen oder Liegen", "Autofahren", "Wasser", "Atemdrang", "Schwindel", "beenden", "Schwangerschaft", "ärztlichen Rat"] {
            #expect(safety.contains(word), "\(word)")
        }
        #expect(FourSevenEightTexts.pauseNote.hasPrefix("Atme zunächst ganz normal."))
        #expect(FourSevenEightTexts.phaseHint(.holdFull) == "Locker halten · Nicht pressen")
        #expect(FourSevenEightTexts.phaseHint(.inhale).contains("nicht bis zum Maximum"))
    }

    @Test func readyFactsShowBothTimingsOfTheSameRatio() {
        #expect(FourSevenEightTexts.durationFact(.classic) == "4 Zyklen · 1:16 min")
        #expect(FourSevenEightTexts.durationFact(.gentle) == "4 Zyklen · 57 Sekunden")
        #expect(FourSevenEightTexts.cycleFact(.classic) == "19 s" && FourSevenEightTexts.cycleFact(.gentle) == "14,25 s")
        #expect(FourSevenEightTexts.spokenTiming(.gentle) == "Einatmen 3 Sekunden, Halten 5,25 Sekunden, Ausatmen 6 Sekunden")
        #expect(FourSevenEightTexts.remaining(seconds: 76) == "Restzeit 1:16" && FourSevenEightTexts.spokenRemaining(seconds: 76) == "noch 1 Minute 16 Sekunden")
        #expect(FourSevenEightTexts.spokenRemaining(seconds: 1) == "noch 1 Sekunde" && FourSevenEightTexts.spokenRemaining(seconds: 120) == "noch 2 Minuten")
    }

    // MARK: Mandatory instructions

    @Test func instructionsHaveAnExplicitVersionAndAPinnedText() {
        let i = FourSevenEightInstructions.self
        #expect(i.version == 1 && i.requirement.drillId == FourSevenEight.drillId && i.requirement.mode == "four-seven-eight")
        #expect(i.requirement.version == i.version)
        // A text change fails here: raise `version` when it is safety-relevant, otherwise re-pin the fingerprint.
        #expect(i.fingerprint == i.approvedFingerprint, "instruction texts changed (now \(i.fingerprint)) – decide: raise version or re-pin")
        #expect(i.steps.map(\.phase) == [nil, .inhale, .holdFull, .exhale, nil, nil] && i.steps.last?.isSafety == true)
        #expect(i.steps.filter(\.isSafety).count == 1 && i.steps[4].paragraphs.first == FourSevenEightTexts.coreRule)
        #expect(!i.isCompleted(completedVersion: nil) && !i.isCompleted(completedVersion: 0))
        #expect(i.isCompleted(completedVersion: 1) && i.isCompleted(completedVersion: 2))
    }

    @Test func instructionStatusIsStoredAsVersionNeverOnSkipAndNeverLowered() throws {
        let suite = "478-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = InstructionStatusStore(defaults: defaults)
        let req = FourSevenEightInstructions.requirement
        #expect(store.completedVersion(drillId: req.drillId, mode: req.mode) == nil)
        var flow = FourSevenEightFlow(completedInstructionVersion: nil)
        flow.prepare()
        flow.skipInstructions()                                                               // not allowed the first time
        #expect(flow.step == .instructions && store.completedVersion(drillId: req.drillId, mode: req.mode) == nil)
        if let r = flow.finishInstructions() { store.markCompleted(r) }
        #expect(store.completedVersion(drillId: req.drillId, mode: req.mode) == 1)
        store.markCompleted(InstructionRequirement(drillId: req.drillId, mode: req.mode, version: 3))
        store.markCompleted(req)
        #expect(store.completedVersion(drillId: req.drillId, mode: req.mode) == 3)
        // Other drills' keys are untouched.
        #expect(store.completedVersion(drillId: BoxBreathing.drillId, mode: BreathMode.classicBox.rawValue) == nil)
    }

    // MARK: Flow

    @Test func firstTimeFlowRequiresTheInstructionsAndKeepsTheOptionsOff() {
        var f = FourSevenEightFlow(completedInstructionVersion: nil)
        #expect(f.step == .introduction && !f.instructionsCompleted && !f.canSkipInstructions)
        f.prepare()
        #expect(f.step == .instructions)
        f.back()
        #expect(f.step == .introduction)
        f.prepare()
        #expect(f.finishInstructions() == FourSevenEightInstructions.requirement && f.step == .ready && f.instructionsCompleted)
        #expect(f.configuration == FourSevenEightConfiguration() && !f.hapticCues && !f.completionSound && f.variant == .classic)
        f.select(.gentle); f.setHapticCues(true); f.setCompletionSound(true)
        #expect(f.configuration == FourSevenEightConfiguration(variant: .gentle, hapticCues: true, completionSound: true))
        f.setCompletionSound(false)
        #expect(f.configuration.hapticCues && !f.configuration.completionSound)                // switchable on their own
        // Instructions again from the ready screen: the options stay, back leads to the ready screen.
        f.openInstructions()
        #expect(f.step == .instructions && f.canSkipInstructions)
        f.skipInstructions()
        #expect(f.step == .ready && f.variant == .gentle && f.hapticCues)
        #expect(f.start() && f.step == .session && f.sessionNumber == 1)
        // No option changes during the session, no second start.
        f.select(.classic); f.setHapticCues(false)
        #expect(!f.start() && f.variant == .gentle && f.hapticCues && f.sessionNumber == 1)
        f.sessionEnded()
        #expect(f.step == .completion)
        f.done()
        #expect(f.step == .introduction)
        f.prepare()
        #expect(f.step == .ready)                                                             // completed before: straight to ready
    }

    @Test func startIsGatedByTheCurrentInstructionVersion() {
        var outdated = FourSevenEightFlow(completedInstructionVersion: 0)
        outdated.prepare()
        #expect(outdated.step == .instructions)
        var done = FourSevenEightFlow(completedInstructionVersion: 1)
        done.prepare()
        #expect(done.step == .ready && done.start() && done.step == .session)
        done.sessionEnded(); done.sessionEnded()                                               // idempotent
        #expect(done.step == .completion)
        done.prepare(); done.openInstructions(); done.back()                                  // nothing from the completion screen
        #expect(done.step == .completion)
    }

    // MARK: Session presentation

    @Test func presentationFollowsTheEngineFrameExactly() throws {
        var r = T.newRun()
        try r.start(at: Fixtures.t0)
        let prep = Self.presentation(r, 500)
        #expect(prep.countdown == 3 && prep.phase == nil && prep.phaseWord == nil && prep.remainingSeconds == 76)
        #expect(prep.accessibilityLabel == "Vorbereitung, noch 3 Sekunden")
        T.drive(&r, from: 0, to: T.prep + 30_000)
        let checks: [(Double, BreathPhase, Int, Int)] = [(0, .inhale, 4, 1), (3999, .inhale, 1, 1), (4000, .holdFull, 7, 1), (10_500, .holdFull, 1, 1),
                                                       (11_000, .exhale, 8, 1), (18_999, .exhale, 1, 1), (19_000, .inhale, 4, 2), (24_000, .holdFull, 6, 2)]
        for (ms, phase, left, cycle) in checks {
            let p = Self.presentation(r, T.prep + ms)
            #expect(p.phase == phase && p.phaseSecondsLeft == left && p.cycle == cycle, "\(ms)")
            #expect(p.phaseWord == FourSevenEightTexts.spokenCue(phase) && p.cycleText == "Zyklus \(cycle) von 4", "\(ms)")
        }
        let hold = Self.presentation(r, T.prep + 6000)
        #expect(hold.accessibilityLabel == "Halten, noch 5 Sekunden" && hold.phaseHint == "Locker halten · Nicht pressen")
        #expect(hold.remainingSeconds == 70 && hold.accessibilityProgress == "Zyklus 1 von 4, noch 1 Minute 10 Sekunden")
    }

    @Test func theFigureNeverFillsToTheEdgeAndStaysStillWithReduceMotion() throws {
        for v in FourSevenEightVariant.allCases {
            let c = FourSevenEightConfiguration(variant: v)
            var r = T.newRun(.fourSevenEight(c))
            try r.start(at: Fixtures.t0)
            var t = 0.0, maxFill = 0.0, minFill = 1.0
            while t <= T.prep + c.plannedTrainingMs + 100 {
                _ = r.advance(toMs: t, at: Fixtures.t0)
                let p = Self.presentation(r, t, c)
                if p.phase != nil { maxFill = max(maxFill, p.fill); minFill = min(minFill, p.fill) }
                #expect(Self.presentation(r, t, c, reduceMotion: true).fill == FourSevenEightPresentation.staticFill)
                t += 25
            }
            #expect(maxFill <= FourSevenEightPresentation.maxFill + 1e-9 && maxFill > 0.79, "\(v)")
            #expect(minFill >= FourSevenEightPresentation.minFill - 1e-9, "\(v)")
        }
        #expect(FourSevenEightPresentation.maxFill == 0.8)
    }

    @Test func pausedShowsNoHoldPromptAndResumeShowsTheRestartedCycle() throws {
        var r = T.newRun()
        try r.start(at: Fixtures.t0)
        let at = T.prep + 19_000 + 7000                                                       // cycle 2, hold
        T.drive(&r, from: 0, to: at)
        #expect(Self.presentation(r, at).phaseWord == "Halten")
        r.pause(atMs: at, reason: .userPaused, at: Fixtures.t0)
        let paused = Self.presentation(r, at + 5000)
        #expect(paused.style == .paused && paused.phaseWord == nil && paused.phaseHint == nil && paused.accessibilityLabel == "Pausiert")
        #expect(paused.phase == .holdFull && paused.level == 1)                                // the figure stays exactly where it stopped
        r.resume(atMs: at + 20_000, at: Fixtures.t0)
        _ = r.advance(toMs: at + 20_000, at: Fixtures.t0)
        let resumed = Self.presentation(r, at + 20_000)
        #expect(resumed.style == .animated && resumed.phase == .inhale && resumed.cycle == 2 && resumed.phaseSecondsLeft == 4)
        #expect(resumed.remainingSeconds == 57)                                               // the restarted cycle is planned again
    }

    // MARK: VoiceOver cues

    @Test func voiceOverSpeaksOneCalmWordPerPhaseNeverWhilePausedAndNeverOverlapping() throws {
        for v in FourSevenEightVariant.allCases {
            let c = FourSevenEightConfiguration(variant: v)
            let mode = BreathModeConfiguration.fourSevenEight(c)
            var r = T.newRun(mode)
            try r.start(at: Fixtures.t0)
            var spoken: [(Double, String)] = []
            func run(_ from: Double, _ to: Double) {
                var t = from
                while t <= to + 1e-9 {
                    for e in r.advance(toMs: t, at: Fixtures.t0) {
                        for case .announcement(let s) in mode.cues(for: e, isForeground: true) { spoken.append((t, s)) }
                    }
                    t += 20
                }
            }
            let pauseAt = T.prep + v.inhaleMs + v.holdMs / 2                                   // middle of the first hold
            run(0, pauseAt)
            r.pause(atMs: pauseAt, reason: .userPaused, at: Fixtures.t0)
            run(pauseAt, pauseAt + 30_000)
            let silent = spoken.count
            r.resume(atMs: pauseAt + 30_000, at: Fixtures.t0)
            run(pauseAt + 30_000, pauseAt + 30_000 + c.plannedTrainingMs + 1000)
            #expect(silent == 2, "\(v)")                                                       // Einatmen, Halten – nothing while paused
            #expect(spoken.map(\.1) == ["Einatmen", "Halten"] + Array(repeating: ["Einatmen", "Halten", "Ausatmen"], count: 4).flatMap { $0 }, "\(v)")
            let gaps = zip(spoken.dropFirst(), spoken).map { $0.0 - $1.0 }
            #expect(gaps.allSatisfy { $0 >= v.inhaleMs - 20 }, "\(v)")                          // ≥ 3 s apart, never stacked
        }
        // No cue in the background, no countdown announcement.
        let mode = BreathModeConfiguration.fourSevenEight(.init())
        #expect(mode.cues(for: .phaseStarted(BreathPhaseMark(cycle: 1, phase: .inhale, plannedTrainingMs: 0)), isForeground: false).isEmpty)
        #expect(mode.cues(for: .preparationCountdown(2), isForeground: true).isEmpty && mode.cues(for: .cycleCompleted(1), isForeground: true).isEmpty)
    }

    // MARK: Completion summary and core acceptance

    @Test func summaryOfAnUninterruptedSessionShowsTheStoredData() throws {
        var r = T.newRun()
        try r.start(at: Fixtures.t0)
        T.drive(&r, from: 0, to: 90_000, step: 100)
        let s = try #require(FourSevenEightSummary(session: r.session))
        #expect(s.completed && s.title == "Atemübung abgeschlossen" && s.completedCycles == 4 && s.interruptedCycles == 0)
        #expect(s.facts.map(\.title) == ["Tempo", "Vollständige Zyklen", "Geplante Atemzeit", "Angeleitete Atemzeit"])
        #expect(s.facts.map(\.value) == ["Klassisch · 4 s · 7 s · 8 s", "4 von 4", "1:16 min", "1:16 min"] && s.timeNote == nil)
        // Other drills have no 4-7-8 summary.
        let box = BreathSessionRun(configuration: .classicBox(.classic()), userId: Fixtures.userId, appVersion: "t", device: Fixtures.device,
                                   createdAt: Fixtures.t0)
        #expect(FourSevenEightSummary(session: box.session) == nil)
    }

    @Test func repeatedInterruptionsKeepEveryTotalHonest() throws {
        for v in FourSevenEightVariant.allCases {
            let c = FourSevenEightConfiguration(variant: v)
            var r = T.newRun(.fourSevenEight(c))
            try r.start(at: Fixtures.t0)
            // One pause in each phase: inhale of cycle 1, hold of cycle 2, exhale of cycle 3 (each restarted).
            let offsets = [v.inhaleMs / 2, v.cycleMs + v.inhaleMs + v.holdMs / 2, 2 * v.cycleMs + v.inhaleMs + v.holdMs + v.exhaleMs / 2]
            var t = 0.0, program = 0.0, maxCompletedSeen = 0
            var expectedInterrupted: [Double] = []
            for (i, target) in offsets.enumerated() {
                let run = target - program
                let end = t + (i == 0 ? T.prep : 0) + run
                var x = t
                while x <= end + 1e-9 {
                    _ = r.advance(toMs: x, at: Fixtures.t0)
                    let f = r.frame(atMs: x)
                    // Never more completed cycles than fully guided program cycles.
                    #expect(f.completedCycles <= Int((f.trainingMs / v.cycleMs + 1e-9).rounded(.down)))
                    maxCompletedSeen = max(maxCompletedSeen, f.completedCycles)
                    x += 10
                }
                t = end
                r.pause(atMs: t, reason: .userPaused, at: Fixtures.t0)
                expectedInterrupted.append(target - Double(Int(target / v.cycleMs)) * v.cycleMs)
                program = Double(Int(target / v.cycleMs)) * v.cycleMs                          // restart at the cycle start
                t += 4000
                r.resume(atMs: t, at: Fixtures.t0)
            }
            T.drive(&r, from: t, to: t + c.plannedTrainingMs, step: 10)
            let rec = try #require(r.record)
            let interrupted = expectedInterrupted.reduce(0, +)
            #expect(rec.interruptedCycles?.map(\.phase) == [.inhale, .holdFull, .exhale] && rec.interruptedCycles?.map(\.cycle) == [1, 2, 3], "\(v)")
            #expect(zip(rec.interruptedCycles!.map(\.guidedMs), expectedInterrupted).allSatisfy { abs($0 - $1) < 1e-6 }, "\(v)")
            #expect(rec.completedCycles == 4 && r.session.phase == .completed && rec.plannedTrainingMs == c.plannedTrainingMs, "\(v)")
            #expect(abs(rec.activeTrainingMs - (c.plannedTrainingMs + interrupted)) < 1e-6 && abs(rec.interruptedGuidedMs - interrupted) < 1e-6, "\(v)")
            // Wall time of the training = guided time + pauses (the minimum would be exactly the planned time).
            let wall = try #require(rec.sessionDurationMs)
            #expect(abs(wall - (rec.activeTrainingMs + 3 * 4000)) < 1e-6 && wall > c.plannedTrainingMs, "\(v)")
            let s = try #require(FourSevenEightSummary(session: r.session))
            #expect(s.interruptedCycles == 3 && s.pauseCount == 3 && s.pausedMs == 12_000 && s.unfinishedCycleMs < 1e-6, "\(v)")
            #expect(s.facts.contains(FourSevenEightSummary.Fact(title: "Unterbrochene Zyklen", value: "3 · neu begonnen")), "\(v)")
            #expect(s.timeNote?.contains("länger als geplant") == true, "\(v)")
        }
    }

    @Test func anAbortedSessionNeverLooksCompleted() throws {
        var r = T.newRun()
        try r.start(at: Fixtures.t0)
        let at = T.prep + 19_000 + 6000                                                       // cycle 2, hold
        T.drive(&r, from: 0, to: at)
        r.pause(atMs: at, reason: .userPaused, at: Fixtures.t0)
        r.abort(atMs: at + 2000, at: Fixtures.t0)
        let s = try #require(FourSevenEightSummary(session: r.session))
        #expect(!s.completed && s.title == "Atemübung beendet" && s.completedCycles == 1 && s.interruptedCycles == 0)
        #expect(s.guidedTrainingMs == 25_000 && s.unfinishedCycleMs == 6000 && s.pauseCount == 1)
        #expect(s.facts[1].value == "1 von 4" && s.facts[3].value == "25 Sekunden" && s.timeNote == "Die Übung wurde vor dem Ende beendet.")
        #expect(r.record?.audioCues.isEmpty == true)
    }
}
