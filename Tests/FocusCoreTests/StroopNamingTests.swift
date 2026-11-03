import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 04 – Stroop module, variants Classic and Movement. Behaviour tests of the configuration (45 s, 30 words,
/// 1 500 ms, 60/40), the sequence (seeded, balanced, no repetitions), the paced engine as used here (practice separate,
/// pause / resume / abort, one gong), records, history, recovery and compatibility with Stroop-Klatschen (Reaction).
@Suite struct StroopNamingTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let classic = StroopNamingConfiguration(selection: .classic)
    static let movement = StroopNamingConfiguration(selection: StroopNamingSelection(variant: .movement))

    static func engine(_ c: StroopNamingConfiguration, seed: UInt64 = StroopNamingSequence.fixtureSeed) -> StroopPacedEngine {
        StroopPacedEngine(plan: StroopNamingSequence.main(seed: seed, configuration: c).trials, intervalMs: c.stimulusIntervalMs,
                          preparationMs: Double(c.preparationSeconds) * 1000, neutralTailMs: 0, playsCompletionGong: true)
    }

    /// Runs the engine and "draws" every pending word in the same frame (like the controller).
    static func run(_ e: inout StroopPacedEngine, from: Double = 0, until: Double, step: Double = 8.33) -> [(Double, StroopEngineEvent)] {
        var out: [(Double, StroopEngineEvent)] = []
        var t = from
        while t <= until {
            for ev in e.tick(atMs: t) { out.append((t, ev)) }
            if let p = e.pendingTrial {
                e.markPresented(trialId: p.id, timing: PresentationTiming(callbackMs: t, targetTimestampMs: t + 4, frameDurationMs: 8.33))
            }
            t += step
        }
        return out
    }

    // MARK: 1–4 Module structure, Reaction unchanged

    @Test func threeVariantsSameDrillIdAndReactionUnchanged() throws {
        #expect(StroopClap.drillId == "neuro-stroop-clap" && StroopClap.version == 1 && StroopClap.name == "Stroop-Klatschen")
        #expect(StroopNamingVariant.allCases.map(\.rawValue) == ["classic", "movement"])
        #expect([StroopNamingTexts.classicTitle, StroopNamingTexts.reactionTitle, StroopNamingTexts.movementTitle]
                == ["Stroop Classic", "Stroop Reaction", "Stroop Movement"])
        #expect([StroopNamingTexts.classicSubtitle, StroopNamingTexts.reactionSubtitle, StroopNamingTexts.movementSubtitle]
                == ["Farbkontrolle", "Reaktionshemmung", "Denken & Bewegung"])
        // Reaction (Stroop-Klatschen) keeps its modes, pacing and record.
        #expect(StroopMode.allCases.map(\.rawValue) == ["display", "real-world"])
        let rw = StroopRealWorldConfiguration()
        #expect(rw.stimulusIntervalMs == 1400 && rw.trialCount == 28 && rw.timingVersion == 2 && StroopSequence.generatorVersion == 1)
        #expect(try DrillCatalog.registry().drill(id: StroopClap.drillId) == StroopClap.drill)
        #expect(DrillCatalog.all.filter { $0.id == StroopClap.drillId }.count == 1 && DrillCatalog.all.firstIndex { $0.id == StroopClap.drillId } == 3)   // still drill 04
    }

    // MARK: 5–9 Protocol and sequence

    @Test func protocolIs45SecondsWith30WordsAt1500Ms() {
        for c in [Self.classic, Self.movement] {
            #expect(c.trainingDurationSeconds == 45 && c.preparationSeconds == 3 && c.trialCount == 30 && c.stimulusIntervalMs == 1500)
            #expect(c.incongruentTrials == 18 && c.congruentTrials == 12 && c.practiceTrials == 4 && c.isConsistent)
            #expect(c.protocolVersion == 1 && c.sequenceVersion == 1 && StroopNamingSequence.version == 1)
        }
        #expect(Self.movement.selection.movement == .seatedMarching && Self.classic.selection.movement == nil)
        #expect(StroopNamingSelection(variant: .classic, movement: .shoulderCircles).movement == nil)
    }

    @Test func sequencesAre60_40BalancedWithoutRepetitionsAndSeedReproducible() {
        let a = StroopNamingSequence.main(seed: StroopNamingSequence.fixtureSeed, configuration: Self.classic)
        let b = StroopNamingSequence.main(seed: StroopNamingSequence.fixtureSeed, configuration: Self.classic)
        #expect(a == b)
        var distinct = Set<[StroopStimulus]>()
        for seed in UInt64(1)...200 {
            let r = StroopNamingSequence.main(seed: seed, configuration: Self.classic)
            let t = r.trials
            distinct.insert(t.map(\.stimulus))
            #expect(!r.rulesRelaxed && t.count == 30, "seed \(seed)")
            #expect(t.filter { $0.condition == .incongruent }.count == 18 && t.filter { $0.condition == .congruent }.count == 12)
            for color in StroopColor.allCases {
                let inks = t.filter { $0.ink == color }.count, words = t.filter { $0.word == color }.count
                #expect((7...8).contains(inks) && (7...8).contains(words), "seed \(seed) \(color)")
            }
            for (x, y) in zip(t, t.dropFirst()) { #expect(x.word != y.word && x.ink != y.ink, "seed \(seed)") }
            #expect(StroopSequence.runsValid(t.map(\.condition), rules: Self.classic.rules), "seed \(seed)")
            // Correct colour assignment: the answer is the ink; congruent means word == ink.
            #expect(t.allSatisfy { ($0.condition == .congruent) == ($0.word == $0.ink) })
        }
        #expect(distinct.count > 150)                                       // many different sequences
    }

    @Test func practiceIsSeparateFourWordsWithoutGong() {
        let p = StroopNamingSequence.practice(seed: 9)
        #expect(p.count == 4 && p.filter { $0.condition == .congruent }.count == 2)
        #expect(StroopNamingSequence.practice(seed: 9) == p)
        var e = StroopPacedEngine(plan: p, intervalMs: Self.classic.practiceIntervalMs, preparationMs: 3000, neutralTailMs: 0, playsCompletionGong: false)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 20_000)
        #expect(events.contains { $0.1 == .finished } && !events.contains { $0.1 == .audio(.completionGong) } && e.presentedCount == 4)
        #expect(StroopNamingTexts.practiceHint(.red) == "Sag: Rot")
    }

    // MARK: Timing, pause, abort, gong

    @Test func wordsFollowTheActiveTimeAndOneGongEndsAt45Seconds() throws {
        var e = Self.engine(Self.classic)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 60_000, step: 1)                  // 1 ms frames: every word drawn on time
        let activations = events.compactMap { if case .trialActivated(let i) = $0.1 { ($0.0, i) } else { nil } }
        #expect(activations.map(\.1) == Array(0..<30))
        for (t, i) in activations { #expect(t >= 3000 + Double(i) * 1500 && t < 3000 + Double(i) * 1500 + 2, "\(i)") }
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(end >= 48_000 && end < 48_002)
        #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1 && e.regularPresentedCount == 30 && e.skippedCount == 0)
        #expect(Self.run(&e, from: 60_000, until: 80_000).isEmpty)
        let log = e.trials.map(StroopNamingTrialLog.init)
        let timing = StroopNamingTiming(log)
        #expect(timing.presented == 30 && timing.regular == 30 && timing.isReliable)
    }

    @Test func pauseWithdrawsTheWordAndResumeContinuesWithoutDoubleCounting() throws {
        var e = Self.engine(Self.movement)
        e.start(atMs: 0)
        var events = Self.run(&e, until: 3000 + 10 * 1500 + 700)          // word 10 on screen
        e.pause(atMs: 3000 + 10 * 1500 + 700)
        #expect(e.visibleTrial == nil && e.frame(atMs: 30_000).phase == .paused)
        #expect(Self.run(&e, from: 18_700, until: 78_700, step: 50).isEmpty)   // background: nothing
        e.resume(atMs: 78_700)
        events += Self.run(&e, from: 78_700, until: 200_000)
        #expect(e.trials[10].pausedDuringPresentation && e.pauseInterruptedCount == 1)
        #expect(e.presentedCount == 30 && e.regularPresentedCount == 29)    // word 10 not shown again, not skipped silently
        let activations = events.compactMap { if case .trialActivated(let i) = $0.1 { i } else { nil } }
        #expect(activations.filter { $0 == 10 }.count == 1)                 // never counted twice
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(abs(end - (48_000 + 60_000)) < 9)                           // pause time excluded
    }

    @Test func stallSkipsWordsAndMarksTimingUnreliable() {
        var e = Self.engine(Self.classic)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 3000 + 2 * 1500 + 10)
        _ = e.tick(atMs: 3000 + 6 * 1500 + 10)                              // 4.5 s frame stall
        let log = e.trials.map(StroopNamingTrialLog.init)
        #expect(log.filter(\.skipped).count >= 3)
        #expect(!StroopNamingTiming(log).isReliable)
    }

    @Test func abortEndsWithoutGong() {
        var e = Self.engine(Self.classic)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 20_000)
        e.abort(atMs: 20_000)
        #expect(Self.run(&e, from: 20_000, until: 80_000).isEmpty && e.audioCues.isEmpty && e.isAborted)
    }

    // MARK: Records, feedback, history, recovery, compatibility

    @Test func recordsHoldShownWordsOnlyAndFeedbackIsOptional() throws {
        let seq = StroopNamingSequence.main(seed: 4, configuration: Self.movement)
        var r = StroopNamingRecord(configuration: Self.movement, seed: 4, sequence: seq)
        #expect(r.plannedCount == 30 && r.plannedIncongruent == 18 && r.plannedCongruent == 12 && r.movement == .seatedMarching)
        r.feedback = StroopNamingFeedback(naming: .good, movement: nil, exertion: 12, errors: .notSure, recordedAt: Fixtures.t0)
        #expect(r.feedback?.exertion == 10 && r.feedback?.movement == nil && r.feedback?.isSelfReport == true)
        func keys(_ v: Any) -> [String] {
            if let d = v as? [String: Any] { return d.keys.map { $0.lowercased() } + d.values.flatMap(keys) }
            if let a = v as? [Any] { return a.flatMap(keys) }
            return []
        }
        let all = keys(try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r)))
        for word in ["response", "answer", "correct", "accuracy", "reactiontime", "rt", "speech", "transcript", "hit", "score",
                     "inhibition", "dualtask", "steps", "cadence"] {
            #expect(!all.contains(word) && !all.contains { $0.hasPrefix(word) && word.count > 3 }, "\(word)")
        }
        let empty = StroopNamingFeedback(naming: nil, movement: nil, exertion: nil, errors: nil, recordedAt: Fixtures.t0)
        #expect(!String(decoding: try FocusJSON.encoder().encode(empty), as: UTF8.self).contains("\"exertion\""))
        #expect(StroopNamingAnswer.allCases.map(StroopNamingTexts.name) == ["Sehr gut", "Gut", "Teilweise schwierig", "Häufig schwierig"])
        #expect(StroopNamingErrorEstimate.allCases.map(StroopNamingTexts.name) == ["Keine", "1–2", "3–4", "5 oder mehr", "Nicht sicher"])
    }

    @Test func historySeparatesVariantsAndKeepsStroopKlatschenEntries() throws {
        func naming(_ c: StroopNamingConfiguration, at offset: Double) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 1),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = StroopNamingRecord(configuration: c, seed: 1, sequence: StroopNamingSequence.main(seed: 1, configuration: c))
            r.activeTrainingMs = 45_000
            var e = Self.engine(c, seed: 1)
            e.start(atMs: 0)
            _ = Self.run(&e, until: 60_000)
            r.trials = e.trials.map(StroopNamingTrialLog.init)
            r.timing = StroopNamingTiming(r.trials)
            s.stroopNaming = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        var clap = SessionRecord(userId: Fixtures.userId, kind: .training,
                                 drill: DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 2),
                                 createdAt: Fixtures.t0, appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        clap.stroopClap = StroopClapRecord(configuration: .realWorld(.init()), seed: 2, plannedSequence: [], sequenceRulesRelaxed: false)
        let shoulder = StroopNamingConfiguration(selection: StroopNamingSelection(variant: .movement, movement: .shoulderCircles))
        let sessions = [try naming(Self.classic, at: 10), try naming(Self.movement, at: 20), try naming(shoulder, at: 5), clap]
        let c = StroopNamingHistory.entries(sessions, variant: .classic), m = StroopNamingHistory.entries(sessions, variant: .movement)
        #expect(c.count == 1 && m.count == 2)
        #expect(StroopHistory.entries(sessions, mode: .realWorld).count == 1)                 // Stroop-Klatschen entry kept
        #expect(StroopNamingHistory.title(.classic) == "Stroop Classic" && StroopNamingHistory.title(.movement) == "Stroop Movement")
        #expect(StroopNamingHistory.summary(c[0]) == "45 Sekunden · 30 von 30 Wörtern vollständig gezeigt")
        #expect(StroopNamingHistory.summary(m[0]).hasSuffix("· Sitzendes Marschieren"))
        #expect(StroopNamingHistory.differsFromLatest(m[1], in: m))                         // other movement: not comparable
        // Practice on/off does not change comparability; the seed neither.
        #expect(StroopNamingRecord(configuration: StroopNamingConfiguration(selection: .classic, practice: false), seed: 1,
                                   sequence: StroopNamingSequence.main(seed: 1, configuration: Self.classic)).comparabilityKey
                == StroopNamingRecord(configuration: Self.classic, seed: 99, sequence: StroopNamingSequence.main(seed: 99, configuration: Self.classic)).comparabilityKey)
        #expect(TrainingActivity.activeSeconds(sessions[0]) == 45)
        // Modes for "Weitertrainieren": Classic / Movement sessions have their own key, Reaction sessions keep theirs.
        #expect(TrainingExperience.modeKey(of: sessions[0]) == "classic" && TrainingExperience.modeKey(of: clap) == "real-world")
    }

    @Test func persistenceRecoveryAndBackwardCompatibility() throws {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 3),
                              createdAt: Fixtures.t0, appVersion: "t", device: Fixtures.device, timingClock: .simulated)
        s.stroopNaming = StroopNamingRecord(configuration: Self.movement, seed: 3, sequence: StroopNamingSequence.main(seed: 3, configuration: Self.movement))
        s.stroopNaming?.pauses = [ConvergencePause(reason: .appBackgrounded, atActiveMs: 9_000, startedAtSessionMs: 9_000, durationMs: 2_000)]
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s)
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(s, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.stroopNaming == s.stroopNaming)
        // Existing Stroop-Klatschen session files (without the new key) decode unchanged.
        var clap = s
        clap.stroopNaming = nil
        clap.stroopClap = StroopClapRecord(configuration: .display(.init()), seed: 5, plannedSequence: [], sequenceRulesRelaxed: false)
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(clap)) as! [String: Any]
        json.removeValue(forKey: "stroopNaming")
        let old = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.stroopNaming == nil && old.stroopClap == clap.stroopClap)
    }

    // MARK: Texts, safety, no speech recognition

    @Test func textsSafetyAndNoSpeechRecognition() throws {
        #expect(StroopNamingTexts.explanation.hasPrefix("Bei der Stroop-Aufgabe musst du die Schriftfarbe beachten"))
        #expect(StroopNamingTexts.understand == "Benenne die Farbe, in der das Wort geschrieben ist. Ignoriere die Bedeutung des Wortes.")
        #expect(StroopNamingTexts.scienceNote.contains("nicht garantiert"))
        #expect(StroopMovement.allCases.map(StroopNamingTexts.movementName) == ["Sitzendes Marschieren", "Stehendes Marschieren", "Schulterkreise"])
        let movementSafety = StroopNamingTexts.safetyItems(StroopNamingSelection(variant: .movement, movement: .standingMarching))
        #expect(movementSafety.contains(StroopNamingTexts.standingNote) && movementSafety.contains { $0.contains("Autofahren") })
        #expect(movementSafety.contains { $0.contains("Schwindel, Schmerzen, Gleichgewichtsproblemen") })
        #expect(!StroopNamingTexts.safetyItems(.classic).contains(StroopNamingTexts.standingNote))
        let text = StroopNamingTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["aktiviert", "präfrontal", "adhs", "heilt", "neuronale energie", "trefferquote von", "garantiert deine", "schneller"] {
            #expect(!text.contains(banned), "\(banned)")
        }
        for file in ["Sources/FocusUI/Stroop/StroopNamingSessionController.swift", "Sources/FocusUI/Stroop/StroopNamingViews.swift"] {
            let s = try source(file)
            for api in ["SFSpeechRecognizer", "import Speech", "AVAudioRecorder", "requestRecordPermission", "CMMotionManager"] {
                #expect(!s.contains(api), "\(file): \(api)")
            }
        }
        #expect(try source("Sources/FocusUI/Stroop/StroopNamingSessionController.swift").contains("wordLabel.isAccessibilityElement = false"))
    }

    // MARK: Quality pass – classification, colour check, compatibility, Reaction unchanged

    @Test func moduleIsClassifiedAsInhibitoryControlAtDrillAndVariantLevel() throws {
        #expect(StroopClap.drill.primarySkill == .inhibitoryControl && StroopClap.drill.secondarySkills == [.selectiveAttention])
        #expect(StroopClap.drill.validationIssues().isEmpty)
        #expect(try DrillCatalog.registry().drills(for: .inhibitoryControl).map(\.id).contains(StroopClap.drillId))
        for v in StroopModuleVariant.allCases {
            #expect(v.primarySkill == .inhibitoryControl && v.secondarySkills == [.selectiveAttention] && v.demands.count >= 3, "\(v)")
            #expect(v.demands.contains("Regelbeibehaltung"))
        }
        #expect(StroopModuleVariant.movement.demands.contains("Kognitiv-motorische Koordination"))
        #expect(StroopModuleVariant.reaction.demands.contains("Reaktionshemmung"))
        // Several control processes stay named; no brain-area or score claims.
        let ev = (StroopClap.drill.evidence.functionalTarget + StroopClap.drill.evidence.rationale).lowercased()
        #expect(ev.contains("several control processes") && ev.contains("task-rule maintenance") && ev.contains("no inhibition index"))
        // Variant of stored sessions: Reaction (stroopClap) vs. Classic / Movement (stroopNaming).
        var clap = tongueBlankSession()
        clap.drill = DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 1)
        clap.stroopClap = StroopClapRecord(configuration: .display(.init()), seed: 1, plannedSequence: [], sequenceRulesRelaxed: false)
        #expect(StroopModuleVariant.of(clap) == .reaction)
        var naming = clap
        naming.stroopClap = nil
        naming.stroopNaming = StroopNamingRecord(configuration: Self.movement, seed: 1, sequence: StroopNamingSequence.main(seed: 1, configuration: Self.movement))
        #expect(StroopModuleVariant.of(naming) == .movement && StroopModuleVariant.of(tongueBlankSession()) == nil)
    }

    @Test func classificationChangeLeavesStoredSessionsUntouched() throws {
        // A stored Stroop-Klatschen session carries only drill id and version – the classification is not part of it.
        var s = tongueBlankSession()
        s.drill = DrillReference(drillId: StroopClap.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: 7)
        s.stroopClap = StroopClapRecord(configuration: .realWorld(.init()), seed: 7, plannedSequence: [], sequenceRulesRelaxed: false)
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        for word in ["primarySkill", "secondarySkills", "inhibitoryControl", "selectiveAttention"] { #expect(!json.contains(word), "\(word)") }
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: Data(json.utf8))
        #expect(back.stroopClap == s.stroopClap && back.stroopNaming == nil && StroopHistory.entries([back], mode: .realWorld).count == 1)
        // Classic / Movement records written before the colour check existed decode with colorCheck == nil.
        var n = s
        n.stroopClap = nil
        n.stroopNaming = StroopNamingRecord(configuration: Self.classic, seed: 7, sequence: StroopNamingSequence.main(seed: 7, configuration: Self.classic))
        var obj = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(n)) as! [String: Any]
        var rec = obj["stroopNaming"] as! [String: Any]
        rec.removeValue(forKey: "colorCheck"); rec.removeValue(forKey: "colorContext")
        obj["stroopNaming"] = rec
        let old = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: obj))
        #expect(old.stroopNaming?.colorCheck == nil && old.stroopNaming?.plannedCount == 30)
    }

    @Test func colorCheckIsTheSharedModelForClassicAndMovement() throws {
        // Same model as Stroop Reaction: all four task colours in random order, answers recorded, no diagnosis.
        for c in [Self.classic, Self.movement] {
            var check = StroopColorCheck.make(seed: 11)
            #expect(Set(check.order) == Set(StroopColor.allCases) && check.order.count == 4)
            for color in check.order { check.answer(color) }
            #expect(check.isComplete && check.allDistinguished && check.mismatches == 0)
            var wrong = StroopColorCheck.make(seed: 11)
            for _ in wrong.order { wrong.answer(.red) }
            #expect(wrong.isComplete && !wrong.allDistinguished)
            // The colours checked are exactly the ink colours of the training (same palette as Stroop Reaction).
            #expect(c.palette == StroopPalette() && StroopColor.allCases.allSatisfy { c.palette.hex($0).hasPrefix("#") })
            var r = StroopNamingRecord(configuration: c, seed: 11, sequence: StroopNamingSequence.main(seed: 11, configuration: c))
            r.colorCheck = check
            r.colorContext = StroopColorContext(invertColors: false, grayscale: false, differentiateWithoutColor: false, darkerSystemColors: false)
            let back = try FocusJSON.decoder().decode(StroopNamingRecord.self, from: FocusJSON.encoder().encode(r))
            #expect(back.colorCheck == check && back.colorContext?.altersInkColors == false)
        }
        // Both variants go through the one shared view and protocol (no second colour-check architecture).
        let views = try source("Sources/FocusUI/Stroop/StroopNamingViews.swift")
        let controller = try source("Sources/FocusUI/Stroop/StroopNamingSessionController.swift")
        let shared = try source("Sources/FocusUI/Stroop/StroopViews.swift")
        #expect(views.contains("StroopColorCheckView(controller: c,") && controller.contains("final class StroopNamingSessionController: StroopColorCheckDriving"))
        #expect(controller.contains("stage = .colorCheck") && !controller.contains("struct StroopColorCheck"))
        #expect(shared.components(separatedBy: "struct StroopColorCheckView").count == 2)
        #expect(shared.contains("extension StroopSessionController: StroopColorCheckDriving"))
    }

    @Test func stroopReactionLogicIsUnchanged() {
        // Reaction configurations, sequences and engines are the existing ones (fixture of pacing v2 unchanged).
        let rw = StroopRealWorldConfiguration(), d = StroopDisplayConfiguration()
        #expect(rw.isConsistent && rw.trialCount == 28 && rw.conflictTrials == 21 && rw.matchTrials == 7 && rw.neutralTailMs == 800)
        #expect(d.trainingDurationSeconds == 45 && StroopSequence.generatorVersion == 1)
        let a = StroopSequence.realWorld(seed: 3_239_611_036, configuration: rw), b = StroopSequence.realWorld(seed: 3_239_611_036, configuration: rw)
        #expect(a == b && a.trials.count == 28 && a.trials.allSatisfy { $0.expected == ($0.condition == .incongruent ? .clap : .withhold) })
        // Reaction still begins with the colour check and leads to its practice ("Weiter zur Übung").
        #expect(StroopMode.allCases.count == 2)
    }

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/StroopNamingTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}
