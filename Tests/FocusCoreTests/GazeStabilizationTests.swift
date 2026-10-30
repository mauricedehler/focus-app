import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 07 — Blickstabilisation (VOR × 1). Behaviour tests of the protocol (15 s horizontal, 15 s vertical), the
/// timing engine (pause, resume, abort, phase change, gong), the audio cue plan and sounds, the anchor, cool-down,
/// feedback, records, recovery, history and comparability. Numbers refer to the spec test list.
@Suite struct GazeStabilizationTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static let selfPaced = GazeStabConfiguration(mode: .display)
    static let guided = GazeStabConfiguration(mode: .display, audio: .guided)

    static func run(_ e: inout GazeStabSessionEngine, from: Double = 0, until: Double, step: Double = 8.33)
        -> [(Double, GazeStabEngineEvent)] {
        var out: [(Double, GazeStabEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func cues(_ events: [(Double, GazeStabEngineEvent)]) -> [(Double, GazeStabAudioCue)] {
        events.compactMap { if case .audio(let c) = $0.1 { ($0.0, c) } else { nil } }
    }

    // MARK: 1–3 Registration, modes, no regression

    @Test func drillIsRegisteredAsSeventhWithTwoModesAndOthersUnchanged() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-vor-stabilization"))
        #expect(d.name == "Blickstabilisation" && d.version == 1 && d.paradigm == .vorGazeStabilization && d.scoring == nil)
        #expect(d.validationIssues().isEmpty && !d.paradigm.isTrialBased && d.nominalDurationSeconds == 30)
        #expect(d.category == .vestibuloOcularCoordination && d.safety.loadedModalities.contains(.vestibular))
        #expect(GazeStabilization.englishName == "VOR Gaze Stabilization")
        #expect(DrillCatalog.all.last?.id == GazeStabilization.drillId && DrillCatalog.all.count == 7)
        #expect(GazeStabMode.allCases.map(\.rawValue) == ["display", "real-world"])
        #expect(GazeStabAudioMode.allCases.map(\.rawValue) == ["self-paced", "guided"])
        // Drills 01–06 untouched (definitions as registered before) and distinct from drill 05 (VOR cancellation).
        for drill in [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill, VORCancellation.drill,
                      SmoothPursuit.drill] {
            #expect(registry.drill(id: drill.id) == drill)
        }
        #expect(VORCancellation.drill.paradigm == .vorCancellation && d.paradigm != VORCancellation.drill.paradigm)
        #expect(SmoothPursuit.drill.version == 1 && VORCancellation.drill.version == 1)
    }

    // MARK: 4–8 Protocol

    @Test func protocolIsThreePlusFifteenPlusFifteenWithOptionalCoolDown() {
        let p = GazeStabProtocol()
        #expect(p.version == 1 && p.preparationSeconds == 3 && p.phaseSeconds == 15 && p.relaxationSeconds == 15)
        #expect(p.trainingDurationMs == 30_000 && p.guidedBeatsPerMinute == 60 && p.beatIntervalMs == 1000)
        #expect(p.phase(atTrainingMs: 0) == .horizontal && p.phase(atTrainingMs: 14_999.9) == .horizontal)
        #expect(p.phase(atTrainingMs: 15_000) == .vertical && p.phase(atTrainingMs: 29_999) == .vertical)
    }

    @Test func preparationTrainingPhaseChangeEndAndOneGong() throws {
        var e = GazeStabSessionEngine(configuration: Self.selfPaced)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 40_000)
        #expect(events.prefix(3).map(\.1) == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        let start = try #require(events.first { $0.1 == .trainingStarted }).0
        let pre = try #require(events.first { $0.1 == .preAnnouncement }).0
        let change = try #require(events.first { $0.1 == .phaseChanged(.vertical) }).0
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(start >= 3000 && start < 3009)
        #expect(pre >= 16_000 && pre < 16_009)                           // 13 s active training
        #expect(change >= 18_000 && change < 18_009)                     // exactly 15 s active training
        #expect(end >= 33_000 && end < 33_009)                           // 30 s active training
        #expect(events.filter { $0.1 == .audio(.completionGong) }.count == 1 && e.audioCues == [.completionGong])
        #expect(events.filter { $0.1 == .phaseChanged(.vertical) }.count == 1 && events.filter { $0.1 == .preAnnouncement }.count == 1)
        #expect(e.trainingActiveMs(atMs: 60_000) == 30_000)
        // No events after the end: no audio, no second gong.
        #expect(Self.run(&e, from: 40_000, until: 60_000).isEmpty)
    }

    @Test func framesShowPhaseAndHintsFromTheActiveTimeOnly() {
        var e = GazeStabSessionEngine(configuration: Self.selfPaced)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 3000 + 12_000)
        #expect(e.frame(atMs: 15_000).phase == .horizontal && !e.frame(atMs: 15_000).showsPreAnnouncement)
        _ = Self.run(&e, from: 15_008, until: 3000 + 14_000)
        let f13 = e.frame(atMs: 17_000)
        #expect(f13.phase == .horizontal && f13.showsPreAnnouncement && !f13.showsPhaseHint && f13.remainingSeconds == 16)
        _ = Self.run(&e, from: 17_008, until: 3000 + 16_000)
        let f16 = e.frame(atMs: 19_000)
        #expect(f16.phase == .vertical && f16.showsPhaseHint && !f16.showsPreAnnouncement)
        _ = Self.run(&e, from: 19_008, until: 3000 + 20_000)
        #expect(!e.frame(atMs: 23_000).showsPhaseHint)
    }

    // MARK: 9–14 Pause, resume, background, abort

    @Test func pauseStopsTimePhaseAndCuesAndResumeContinuesWithoutDrift() throws {
        var e = GazeStabSessionEngine(configuration: Self.guided)
        e.start(atMs: 0)
        var events = Self.run(&e, until: 3000 + 10_000)
        e.pause(atMs: 13_000)
        #expect(e.frame(atMs: 13_000).stage == .paused && e.frame(atMs: 13_000).trainingMs == 10_000)
        // 60 s pause (e.g. app in the background): no time, no event, no cue.
        #expect(Self.run(&e, from: 13_000, until: 73_000, step: 50).isEmpty)
        #expect(e.frame(atMs: 73_000).trainingMs == 10_000 && e.frame(atMs: 73_000).phase == .horizontal)
        e.resume(atMs: 73_000)
        events += Self.run(&e, from: 73_000, until: 100_000)
        let change = try #require(events.first { $0.1 == .phaseChanged(.vertical) }).0
        let end = try #require(events.first { $0.1 == .finished }).0
        #expect(abs(change - (3000 + 15_000 + 60_000)) < 9)              // pause time excluded, no drift
        #expect(abs(end - (3000 + 30_000 + 60_000)) < 9)
        // Exactly the planned 30 cues, none inside the pause, each at its planned active time.
        let cues = Self.cues(events).filter { $0.1 != .completionGong }
        #expect(cues.count == 30 && e.skippedLateCues == 0 && e.issuedCues == 30)
        #expect(!cues.contains { $0.0 > 13_000 && $0.0 < 73_000 })
        for (t, _) in cues {
            let active = t < 13_000 ? t - 3000 : t - 3000 - 60_000
            #expect(abs(active - (active / 1000).rounded() * 1000) < 9, "\(t)")
        }
    }

    @Test func abortEndsWithoutGongAndKeepsTheTrainedTime() {
        var e = GazeStabSessionEngine(configuration: Self.guided)
        e.start(atMs: 0)
        let events = Self.run(&e, until: 3000 + 20_000)
        e.abort(atMs: 23_000)
        let after = Self.run(&e, from: 23_000, until: 60_000)
        #expect(after.isEmpty && e.audioCues.isEmpty && e.isAborted && !e.isFinished)
        #expect(!events.contains { $0.1 == .audio(.completionGong) })
        #expect(abs(e.trainingActiveMs(atMs: 60_000) - 20_000) < 1 && e.frame(atMs: 60_000).stage == .aborted)
        // Abort before the training started: 0 s trained.
        var early = GazeStabSessionEngine(configuration: Self.selfPaced)
        early.start(atMs: 0)
        _ = Self.run(&early, until: 1500)
        early.abort(atMs: 1500)
        #expect(early.trainingActiveMs(atMs: 9000) == 0)
    }

    @Test func pauseDuringPreparationKeepsTheCountdown() {
        var e = GazeStabSessionEngine(configuration: Self.selfPaced)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 1200)
        e.pause(atMs: 1200)
        #expect(e.frame(atMs: 30_000).stage == .paused && e.frame(atMs: 30_000).countdown == 2)
        e.resume(atMs: 30_000)
        let events = Self.run(&e, from: 30_000, until: 32_000)
        #expect(events.contains { $0.1 == .trainingStarted && abs($0.0 - 31_800) < 9 })
    }

    // MARK: 15, 19–23 Stationary anchor

    @Test func anchorIsStaticInTheExactCentreWithSpecifiedLook() throws {
        let a = try #require(Self.selfPaced.anchor)
        #expect(a.diameterPoints == 24 && a.coreDiameterPoints == 4 && a.colorHex == "#77DD77" && a.backgroundHex == "#000000")
        #expect(a.coreColorHex == "#0B1A0E" && a.orientation == .portrait)
        for (w, h) in [(402.0, 874.0), (375.0, 667.0), (320.0, 568.0), (440.0, 956.0), (1024.0, 1366.0)] {
            let c = a.center(width: w, height: h)
            #expect(c.x == w / 2 && c.y == h / 2)
        }
        // The engine has no anchor position at all: nothing in a frame can move it.
        let labels = Mirror(reflecting: GazeStabFrame(stage: .training, trainingMs: 0, phase: .horizontal, showsPreAnnouncement: false,
                                                      showsPhaseHint: false)).children.compactMap(\.label)
        #expect(!labels.contains { $0.lowercased().contains("position") || $0.lowercased().contains("offset") })
        #expect(GazeStabConfiguration(mode: .realWorld).anchor == nil)
    }

    // MARK: 16, 24–33 Audio

    @Test func selfPacedPlansOnlyThePhaseChangeTone() {
        let plan = GazeStabCuePlan.cues(Self.selfPaced)
        #expect(plan == [GazeStabScheduledCue(atTrainingMs: 15_000, cue: .phaseChange)])
        var e = GazeStabSessionEngine(configuration: Self.selfPaced)
        e.start(atMs: 0)
        let cues = Self.cues(Self.run(&e, until: 40_000))
        #expect(cues.map(\.1) == [.phaseChange, .completionGong])
    }

    @Test func guidedPlanIs60BPMLeftRightThenUpDown() {
        let plan = GazeStabCuePlan.cues(Self.guided)
        #expect(plan.count == 30)
        #expect(plan.map(\.atTrainingMs) == (0..<30).map { Double($0) * 1000 })
        #expect(plan.prefix(15).map(\.cue) == (0..<15).map { $0 % 2 == 0 ? .left : .right })
        #expect(plan.suffix(15).map(\.cue) == (0..<15).map { $0 % 2 == 0 ? .up : .down })
        #expect(!plan.contains { $0.cue == .phaseChange || $0.cue == .completionGong })
        #expect(GazeStabCuePlan.cues(GazeStabConfiguration(mode: .realWorld, audio: .guided)) == plan)   // same in both modes
    }

    @Test func cuesAreIssuedOnceEvenWithRepeatedOrDenseFrames() {
        var e = GazeStabSessionEngine(configuration: Self.guided)
        e.start(atMs: 0)
        var events: [(Double, GazeStabEngineEvent)] = []
        var t = 0.0
        while t <= 34_000 {
            for _ in 0..<3 { for ev in e.tick(atMs: t) { events.append((t, ev)) } }   // the same frame time three times
            t += 4.17                                                                 // 240 Hz
        }
        let cues = Self.cues(events)
        #expect(cues.filter { $0.1 != .completionGong }.count == 30 && cues.filter { $0.1 == .completionGong }.count == 1)
    }

    @Test func overdueCuesAreSkippedInsteadOfPlayedLate() {
        var e = GazeStabSessionEngine(configuration: Self.guided)
        e.start(atMs: 0)
        _ = Self.run(&e, until: 3000 + 2_500)
        // A 2.6 s frame stall: the beats at 3 s, 4 s and 5 s are overdue; only the one inside the tolerance plays.
        let late = e.tick(atMs: 3000 + 5_100)
        #expect(Self.cues(late.map { (0, $0) }).map(\.1) == [.right])           // beat 5 (odd) = right
        #expect(e.skippedLateCues == 2 && e.issuedCues == 3 + 1)
        #expect(GazeStabSessionEngine.lateCueToleranceMs == 150)
    }

    @Test func cueSoundsAreDistinctAndWorkInMono() throws {
        for cue in GazeStabAudioCue.allCases where cue != .completionGong {
            let s = try #require(GazeStabCueSound.samples(cue))
            #expect(!s.left.isEmpty && s.left.count == s.right.count && s.left.allSatisfy { abs($0) <= 0.2 } && s.left.allSatisfy(\.isFinite))
        }
        #expect(GazeStabCueSound.samples(.completionGong) == nil)
        let l = try #require(GazeStabCueSound.samples(.left)), r = try #require(GazeStabCueSound.samples(.right))
        func energy(_ x: [Float]) -> Float { x.reduce(0) { $0 + $1 * $1 } }
        #expect(energy(l.left) > 20 * energy(l.right) && energy(r.right) > 20 * energy(r.left))
        // Mono sum: left and right sound alike (the beat stays), up and down differ in pitch.
        #expect(zip(l.left, l.right).map { $0 + $1 } == zip(r.left, r.right).map { $0 + $1 })
        let up = try #require(GazeStabCueSound.frequency(.up)), down = try #require(GazeStabCueSound.frequency(.down))
        #expect(up / down > 1.4)                                         // more than a fourth apart
        let u = try #require(GazeStabCueSound.samples(.up))
        #expect(u.left == u.right)
    }

    /// The training never depends on sound: phases, hints, end and timing are the same with and without cues; audio output
    /// that fails only sets a flag in the record.
    @Test func trainingRunsTheSameWithoutAudio() {
        func timeline(_ c: GazeStabConfiguration) -> [String] {
            var e = GazeStabSessionEngine(configuration: c)
            e.start(atMs: 0)
            return Self.run(&e, until: 40_000).compactMap { t, ev in
                if case .audio(let cue) = ev, cue != .completionGong { return nil }
                return "\(Int(t))|\(ev)"
            }
        }
        #expect(timeline(Self.selfPaced) == timeline(Self.guided))
        var r = GazeStabRecord(configuration: Self.guided)
        r.activeTrainingMs = 30_000
        r.audio.outputUnavailable = true
        #expect(TrainingActivity.activeSeconds({ var s = gazeBlankSession(); s.gazeStabilization = r; return s }()) == 30)
    }

    @Test func audioSummaryCountsAndInterruptionFlagRoundTrip() throws {
        var r = GazeStabRecord(configuration: Self.guided)
        #expect(r.audio.mode == .guided && r.audio.plannedCues == 30 && r.audio.issuedCues == 0 && !r.audio.outputUnavailable)
        r.audio.outputUnavailable = true
        r.audio.skippedLateCues = 2
        let back = try FocusJSON.decoder().decode(GazeStabRecord.self, from: FocusJSON.encoder().encode(r))
        #expect(back == r)
        #expect(GazeStabRecord(configuration: Self.selfPaced).audio.plannedCues == 1)
    }

    // MARK: 34–35 Cool-down

    @Test func coolDownHasThreeFiveSecondPartsAndCanBeSkipped() {
        #expect(GazeStabProtocol().relaxationSeconds == 15)
        #expect(GazeStabCoolDownPart.at(elapsedMs: 0) == .stopMovement && GazeStabCoolDownPart.at(elapsedMs: 4_999) == .stopMovement)
        #expect(GazeStabCoolDownPart.at(elapsedMs: 5_000) == .restingGaze && GazeStabCoolDownPart.at(elapsedMs: 9_999) == .restingGaze)
        #expect(GazeStabCoolDownPart.at(elapsedMs: 10_000) == .relaxShoulders && GazeStabCoolDownPart.at(elapsedMs: 15_000) == .relaxShoulders)
        // Per mode: in the display mode the phone stands, so no arm is lowered.
        #expect(GazeStabCoolDownPart.allCases.map { GazeStabTexts.coolDownText($0, mode: .display) }
                == ["Beende die Kopfbewegung und halte deinen Kopf ruhig.",
                    "Richte deinen Blick entspannt auf einen festen Punkt im Raum.", "Lass Schultern und Nacken locker."])
        #expect(GazeStabCoolDownPart.allCases.map { GazeStabTexts.coolDownText($0, mode: .realWorld) }
                == ["Beende die Kopfbewegung und lass deinen Arm langsam sinken.",
                    "Richte deinen Blick entspannt geradeaus.", "Lass Schultern und Nacken locker."])
        #expect(!GazeStabCoolDownPart.allCases.contains { GazeStabTexts.coolDownText($0, mode: .display).contains("Arm") })
        var timer = ConvergenceRelaxationTimer(durationMs: 15_000)
        timer.start(atMs: 100)
        #expect(timer.remainingSeconds(atMs: 100) == 15 && timer.isElapsed(atMs: 15_100))
        // Skipped cool-down is stored as such; it never counts as training time.
        var r = GazeStabRecord(configuration: Self.selfPaced)
        r.activeTrainingMs = 30_000
        r.relaxation = ConvergenceRelaxation(plannedSeconds: 15, outcome: .skipped, elapsedMs: 4_000)
        #expect(r.activeTrainingMs == 30_000 && r.relaxation?.outcome == .skipped)
    }

    // MARK: 36–37 Feedback

    @Test func feedbackIsOptionalAndNeverStoresUnansweredAsZero() throws {
        let empty = GazeStabFeedback(clarity: nil, complaints: [], toleranceAnswered: false, exertion: nil, recordedAt: Fixtures.t0)
        #expect(empty.clarity == nil && empty.exertion == nil && !empty.toleranceAnswered && !empty.reportedComplaints && empty.isSelfReport)
        let json = String(decoding: try FocusJSON.encoder().encode(empty), as: UTF8.self)
        #expect(!json.contains("\"exertion\" : 0") && !json.contains("\"exertion\":0"))
        #expect(GazeStabFeedback(clarity: .mostlyClear, complaints: [], toleranceAnswered: true, exertion: 0, recordedAt: Fixtures.t0).exertion == 0)
        #expect(GazeStabFeedback(clarity: nil, complaints: [], toleranceAnswered: false, exertion: 14, recordedAt: Fixtures.t0).exertion == 10)
        let sick = GazeStabFeedback(clarity: .oftenBlurred, complaints: [.dizziness, .nausea], toleranceAnswered: false, exertion: nil,
                                    recordedAt: Fixtures.t0)
        #expect(sick.reportedComplaints && sick.toleranceAnswered)
        #expect(GazeStabClarity.allCases.map(GazeStabTexts.name) == ["Durchgehend klar", "Überwiegend klar", "Zeitweise unscharf", "Häufig unscharf"])
        #expect([GazeStabTexts.noComplaints] + GazeStabTolerance.allCases.map(GazeStabTexts.name)
                == ["Ohne Beschwerden", "Leicht unangenehm", "Schwindel", "Übelkeit", "Andere Beschwerden"])
        #expect(GazeStabTexts.complaintNotice.contains("steigere das Training nicht") && !GazeStabTexts.complaintNotice.contains("Diagnose"))
    }

    // MARK: 38–40, 48 Persistence, autosave, recovery, backward compatibility

    @Test func persistenceRoundTripsRecoveryEndsIncompleteAndOldSessionsStayReadable() throws {
        var s = gazeBlankSession()
        var r = GazeStabRecord(configuration: Self.guided)
        r.activeTrainingMs = 30_000
        r.pauses = [ConvergencePause(reason: .appBackgrounded, atActiveMs: 9_000, startedAtSessionMs: 9_000, durationMs: 4_000)]
        r.audioCues = [.completionGong]
        r.relaxation = ConvergenceRelaxation(plannedSeconds: 15, outcome: .completed, elapsedMs: 15_000)
        r.feedback = GazeStabFeedback(clarity: .clearThroughout, complaints: [], toleranceAnswered: true, exertion: 3, recordedAt: Fixtures.t0)
        s.gazeStabilization = r
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back == s && back.gazeStabilization?.horizontalActiveMs == 15_000 && back.gazeStabilization?.verticalActiveMs == 15_000)
        #expect(TrainingActivity.activeSeconds(back) == 30)
        // Sessions written before drill 07 (no key) still decode.
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(pursuitBlankSession())) as! [String: Any]
        json.removeValue(forKey: "gazeStabilization")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).gazeStabilization == nil)
        // Recovery: an unfinished session is ended as aborted, its data untouched.
        var u = gazeBlankSession()
        u.gazeStabilization = GazeStabRecord(configuration: GazeStabConfiguration(mode: .realWorld))
        try u.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(u, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.gazeStabilization == u.gazeStabilization)
        // Phase split of a partial session follows the active time.
        var partial = GazeStabRecord(configuration: Self.selfPaced)
        partial.activeTrainingMs = 9_500
        #expect(partial.horizontalActiveMs == 9_500 && partial.verticalActiveMs == 0)
    }

    // MARK: 41–42 History and comparability

    @Test func historyIsSeparatedByModeAndComparesOnlySameConfigurations() throws {
        func session(_ c: GazeStabConfiguration, at offset: Double) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: GazeStabilization.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = GazeStabRecord(configuration: c)
            r.activeTrainingMs = 30_000
            s.gazeStabilization = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1)
            return s
        }
        let sessions = [try session(Self.selfPaced, at: 10), try session(GazeStabConfiguration(mode: .realWorld), at: 20),
                        try session(Self.guided, at: 0)]
        let d = GazeStabHistory.entries(sessions, mode: .display), r = GazeStabHistory.entries(sessions, mode: .realWorld)
        #expect(d.count == 2 && r.count == 1)
        #expect(GazeStabHistory.title(.display) == "Blickstabilisation – Display" && GazeStabHistory.title(.realWorld) == "Blickstabilisation – Realität")
        #expect(GazeStabHistory.summary(d[0]) == "30 Sekunden · Selbstgesteuert" && GazeStabHistory.summary(d[1]) == "30 Sekunden · Geführt, 60 BPM")
        // The audio mode is part of the configuration: guided and self-paced are not directly comparable.
        #expect(GazeStabHistory.differsFromLatest(d[1], in: d) && !GazeStabHistory.differsFromLatest(d[0], in: d))
        #expect(!d.map(\.comparabilityKey).contains(r[0].comparabilityKey))
        #expect(GazeStabRecord(configuration: Self.selfPaced).comparabilityKey == GazeStabRecord(configuration: Self.selfPaced).comparabilityKey)
        var longer = GazeStabProtocol()
        longer.phaseSeconds = 20
        #expect(GazeStabRecord(configuration: GazeStabConfiguration(mode: .display, protocolConfiguration: longer)).comparabilityKey
                != GazeStabRecord(configuration: Self.selfPaced).comparabilityKey)
        // Other drills' sessions never appear.
        #expect(GazeStabHistory.entries([pursuitBlankSession()], mode: .display).isEmpty)
    }

    // MARK: 43–44 Missing video and audio assets

    @Test func missingVideoAndAudioAssetsFallBackWithoutInventedFiles() throws {
        let intro = try source("Sources/FocusUI/GazeStab/GazeStabIntroViews.swift")
        #expect(intro.contains("InstructionVideoView(resourceName: \"vor-stabilization-real-world-demo\", fileExtension: \"mp4\")"))
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(!resources.contains { $0.hasPrefix("vor-stabilization") || $0.hasSuffix(".mp3") || $0.hasSuffix(".m4a") || $0.hasSuffix(".wav") })
        // No voice: every cue is synthesized locally; the texts say so instead of pretending a speaker.
        #expect(GazeStabTexts.noVoiceNote.contains("keine Sprachansagen"))
        #expect(GazeStabTexts.silentSwitchNote == "Bei eingeschaltetem Stummschalter sind Takt und Gong möglicherweise nicht zu hören.")
        // Shown on the ready screen of both modes, for both audio choices (outside the self-paced / guided switch).
        let ready = intro.components(separatedBy: "struct GazeStabReadyView: View {")[1]
        #expect(ready.contains("Text(GazeStabTexts.silentSwitchNote)") && !ready.contains("if audio == .guided { Label"))
        let player = try source("Sources/FocusUI/GazeStab/GazeStabCuePlayer.swift")
        #expect(!player.contains("forResource") && !player.contains("AVSpeechSynthesizer"))
    }

    // MARK: 45–47 No invented measurements, no scores

    @Test func recordsHoldNoHeadEyeOrVORValuesAndTextsMakeNoClaims() throws {
        var r = GazeStabRecord(configuration: Self.guided)
        r.feedback = GazeStabFeedback(clarity: .mostlyClear, complaints: [], toleranceAnswered: true, exertion: 2, recordedAt: Fixtures.t0)
        let json = String(decoding: try FocusJSON.encoder().encode(r), as: UTF8.self).lowercased()
        for key in ["gain", "head", "yaw", "pitch", "rotation", "gyro", "motion", "eye", "saccade", "score", "neural", "accuracy"] {
            #expect(!json.contains("\"\(key)"), "\(key)")
        }
        #expect(GazeStabilization.drill.scoring == nil)
        let text = (GazeStabTexts.allUserFacing + [GazeStabilization.drill.evidence.rationale]).joined(separator: " ").lowercased()
        for banned in ["vor gain", "vor-gain", "stability %", "neural efficiency", "focus energy", "mental endurance",
                       "kleinhirn", "cerebellum", "aktiviert", "neuronale energie", "heilt", "garantiert", "diagnose stellen",
                       "verbessert deine konzentration", "kalibriert"] {
            #expect(!text.contains(banned), "\(banned)")
        }
        #expect(GazeStabTexts.introNote.contains("misst weder deine Augen- noch deine Kopfbewegungen"))
        #expect(GazeStabTexts.displayNoMeasurement.contains("misst deine Kopfbewegung nicht"))
    }

    // MARK: 5 Safety and instruction texts

    @Test func safetyAndInstructionTextsAreAsSpecified() {
        #expect(GazeStabTexts.safety.count == 9 && GazeStabTexts.safety[0] == "Positioniere dich stabil.")
        #expect(GazeStabTexts.safety.contains("Wenn das Ziel unscharf wird, reduziere die Bewegung oder halte an."))
        #expect(GazeStabTexts.safety.contains("Bei Schwindel, Doppelbildern, Übelkeit oder anderen Beschwerden beende die Übung."))
        #expect(GazeStabTexts.safety.last?.contains("vestibulären Beschwerden oder relevanten Nackenproblemen") == true)
        #expect(GazeStabTexts.safetyItems.contains(NeuroSafety.urgent) && GazeStabTexts.safetyItems.contains(GazeStabTexts.seatedNote))
        #expect(GazeStabTexts.seatedNote.contains("Gehen") && GazeStabTexts.seatedNote.contains("Autofahren"))
        #expect(GazeStabTexts.displaySteps.count == 7 && GazeStabTexts.displaySteps[0] == "Positioniere das Smartphone stabil auf Augenhöhe.")
        // One name for the anchor in every text: "grüner Fixationspunkt" – never "Fadenkreuz" or another name.
        #expect(GazeStabTexts.displaySteps[1] == "Fixiere den grünen Fixationspunkt in der Bildschirmmitte.")
        #expect(GazeStabTexts.displaySteps[3] == "Halte deinen Blick auf dem grünen Fixationspunkt.")
        #expect(GazeStabTexts.displayDescription.contains("grünen Fixationspunkt"))
        let anchorTexts = (GazeStabTexts.allUserFacing).joined(separator: " ")
        for other in ["Fadenkreuz", "grünen Punkt", "grüner Punkt", "Blickanker"] { #expect(!anchorTexts.contains(other), "\(other)") }
        #expect(GazeStabTexts.displayHolderNote.contains("bewegt sich nicht mit"))
        #expect(GazeStabTexts.realWorldSteps.count == 9 && GazeStabTexts.realWorldSteps[4] == "Der Daumen bleibt möglichst ruhig.")
        #expect(GazeStabTexts.preAnnouncement == "Gleich vertikal." && GazeStabTexts.phaseHint == "Jetzt langsam nicken.")
        let all = GazeStabTexts.allUserFacing.joined(separator: " ").lowercased()
        for banned in ["schneller werden", "maximal", "bis zum maximum", "steigere das tempo", "augen schließen"] {
            #expect(!all.contains(banned), "\(banned)")
        }
    }

    // MARK: 49 Private data

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/GazeStabilizationTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}

/// A synthetic, empty Blickstabilisation session (no device or user data).
func gazeBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                  drill: DrillReference(drillId: GazeStabilization.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                  createdAt: Fixtures.t0, appVersion: "test", device: Fixtures.device, timingClock: .simulated)
}
