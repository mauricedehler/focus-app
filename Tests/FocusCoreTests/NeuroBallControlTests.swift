import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 10 — Neuro Ball Control V2. Behaviour tests of the six variants and the complete session (sections, exact
/// active time, hand / eye / stance changes, confirmed transitions, pause, resume, skip, abort, gong), records, autosave /
/// recovery, history, backward compatibility with version-1 sessions, the UI without the retired voice challenge and the
/// safety and science limits.
@Suite struct NeuroBallControlTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static func engine(_ v: BallControlVariant) -> BallControlEngine { BallControlEngine(configuration: BallControlConfiguration(variant: v)) }

    /// Ticks with 10 ms frames from `from` to `until` (session ms), collecting the events.
    @discardableResult
    static func run(_ e: inout BallControlEngine, from: Double, until: Double, step: Double = 10) -> [(Double, BallEngineEvent)] {
        var out: [(Double, BallEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func gongs(_ events: [BallEngineEvent]) -> Int { events.filter { $0 == .audio(.completionGong) }.count }

    /// Runs a whole variant: confirms every transition after `confirmAfterMs`, never pauses. Returns all events and the end.
    static func complete(_ v: BallControlVariant, confirmAfterMs: Double = 7_000, bothFeet: Bool = false) -> (BallControlEngine, [BallEngineEvent], Double) {
        var e = engine(v)
        var events = e.start(atMs: 0)
        var t = 0.0
        while !e.isFinished && t < 2_000_000 {
            if case .awaitingConfirmation = e.step {
                t += confirmAfterMs
                events += e.confirm(atMs: t, bothFeet: bothFeet)
            }
            t += 10
            events += e.tick(atMs: t)
        }
        return (e, events, t)
    }

    // MARK: Registration, six variants

    @Test func drillStaysOneNeuroSupportDrillWithANewVersion() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro-ball-control"))
        #expect(d.id == NeuroBallControl.drillId && d.name == "Neuro Ball Control" && d.version == 2 && d.paradigm == .ballControl)
        #expect(d.validationIssues().isEmpty && d.scoring == nil && d.difficultyLevels.isEmpty && d.nominalDurationSeconds == 60)
        #expect(d.category == .visuomotorCoordination && d.evidence.neuroRoles == [.neuroSupport] && d.primarySkill == .selectiveAttention)
        #expect(AttentionSkill.allCases.count == 7)                                                // taxonomy unchanged
        #expect(DrillCatalog.all.filter { $0.id == NeuroBallControl.drillId }.count == 1 && DrillCatalog.all.count == 10)
        #expect(DrillCatalog.all.firstIndex { $0.id == NeuroBallControl.drillId } == 9)
    }

    @Test func sixVariantsAreOfferedInOrderWithTheirDurations() {
        #expect(BallControlVariant.offered.map(\.rawValue)
                == ["ball-control", "cross-hand", "monocular-vision", "balance-control", "monocular-cross-hand", "complete-session"])
        #expect(BallControlVariant.offered.map(BallControlTexts.variantName)
                == ["Ball Control", "Cross-Hand Coordination", "Monocular Vision", "Balance Control", "Monocular Cross-Hand", "Kompletter Durchgang"])
        #expect(BallControlVariant.offered.map { BallControlProtocol(variant: $0).trainingDurationMs } == [60_000, 60_000, 60_000, 60_000, 60_000, 240_000])
        #expect(Set(BallControlVariant.offered.map(BallControlTexts.variantSummary)).count == 6)
        // Version-1 ids are never offered and never reused for a new variant.
        #expect(BallControlVariant.legacy.map(\.rawValue) == ["visual-tracking", "cross-body", "cognitive-motor"])
        #expect(Set(BallControlVariant.offered.map(\.rawValue)).isDisjoint(with: BallControlVariant.legacy.map(\.rawValue)))
        #expect(BallControlVariant.allCases.count == 9 && BallControlVariant.legacy.allSatisfy(\.isLegacy))
    }

    @Test func sectionPlansMatchTheSpec() {
        func plan(_ v: BallControlVariant) -> [String] {
            BallControlProtocol(variant: v).sections.map { s in
                "\(s.task.rawValue)|\(s.coveredEye?.rawValue ?? "-")|\(s.stance.rawValue)|\(Int(s.durationMs / 1000))|\(s.confirmBefore ? "C" : "-")"
            }
        }
        #expect(plan(.ballControl) == ["rightHand|-|bothFeet|30|-", "leftHand|-|bothFeet|30|-"])
        #expect(plan(.crossHand) == ["crossHand|-|bothFeet|60|-"])
        #expect(plan(.monocularVision) == ["eitherHand|left|bothFeet|30|C", "eitherHand|right|bothFeet|30|C"])
        #expect(plan(.balanceControl) == ["eitherHand|-|rightLeg|30|C", "eitherHand|-|leftLeg|30|C"])
        #expect(plan(.monocularCrossHand) == ["crossHand|left|bothFeet|30|C", "crossHand|right|bothFeet|30|C"])
        #expect(plan(.completeSession) == ["rightHand|-|bothFeet|30|-", "leftHand|-|bothFeet|30|-", "crossHand|-|bothFeet|60|-",
                                           "eitherHand|left|bothFeet|30|C", "eitherHand|right|bothFeet|30|C",
                                           "eitherHand|-|rightLeg|30|C", "eitherHand|-|leftLeg|30|C"])
        #expect(BallControlProtocol(variant: .completeSession).sections.map(BallControlTexts.planLine)
                == ["01 Rechte Hand – 30 s", "02 Linke Hand – 30 s", "03 Überkreuzkoordination – 60 s", "04 Linkes Auge abdecken – 30 s",
                    "05 Rechtes Auge abdecken – 30 s", "06 Rechter Einbeinstand – 30 s", "07 Linker Einbeinstand – 30 s"])
        // Safety: never eye patch and one-leg stance together; monocular cross-hand only on both feet.
        for v in BallControlVariant.offered { #expect(!BallControlProtocol(variant: v).combinesEyePatchAndOneLeg, "\(v)") }
        #expect(BallControlProtocol(variant: .monocularCrossHand).sections.allSatisfy { $0.stance == .bothFeet })
        #expect(BallControlProtocol(variant: .balanceControl).sections.allSatisfy { $0.coveredEye == nil })
        #expect(BallControlProtocol(variant: .completeSession).allowsSkipping
                && BallControlVariant.offered.filter { BallControlProtocol(variant: $0).allowsSkipping } == [.completeSession])
    }

    // MARK: Hand change, active time

    @Test func ballControlSwitchesHandsAt30SecondsWithOneToneAndNoConfirmation() {
        var e = Self.engine(.ballControl)
        var events = e.start(atMs: 0).map { (0.0, $0) }
        events += Self.run(&e, from: 10, until: 70_000)
        let starts = events.filter { if case .sectionStarted = $0.1 { true } else { false } }.map(\.0)
        #expect(starts == [5_000, 35_000])                                                          // 5 s preparation + 30 s
        #expect(!events.contains { if case .awaitingConfirmation = $0.1 { true } else { false } })
        #expect(events.filter { $0.1 == .audio(.phaseSignal) }.map(\.0) == [35_000] && Self.gongs(events.map(\.1)) == 1)
        #expect(e.isFinished && e.activeMs(atMs: 70_000) == 60_000 && e.sections.map(\.activeMs) == [30_000, 30_000])
        #expect(e.sections.map(\.task) == [.rightHand, .leftHand] && e.transitions.isEmpty)
    }

    @Test func everyVariantYieldsExactlyItsActiveTimeAndOneGong() {
        for v in BallControlVariant.offered {
            let (e, events, end) = Self.complete(v)
            let p = BallControlProtocol(variant: v)
            #expect(e.isFinished && e.activeMs(atMs: end) == p.trainingDurationMs, "\(v)")
            #expect(e.sections.count == p.sections.count && e.sections.allSatisfy { $0.outcome == .completed && $0.activeMs == $0.plannedMs }, "\(v)")
            #expect(Self.gongs(events) == 1 && e.audioCues == [.completionGong], "\(v)")
            #expect(e.transitions.count == p.sections.filter(\.confirmBefore).count, "\(v)")
        }
    }

    @Test func completeSessionIsExactly240ActiveSecondsHoweverLongTheTransitionsAndPauses() {
        var e = Self.engine(.completeSession)
        var events = e.start(atMs: 0)
        var t = 0.0, pauses = 0
        while !e.isFinished && t < 5_000_000 {
            if case .awaitingConfirmation = e.step {
                t += 45_000                                                                          // slow, careful change
                events += e.confirm(atMs: t)
            }
            t += 10
            events += e.tick(atMs: t)
            if case .running = e.step, Int(t) % 17_000 == 0 {                                         // pause now and then
                e.pause(atMs: t); t += 20_000; e.resume(atMs: t); pauses += 1
            }
        }
        #expect(e.isFinished && pauses > 3)
        #expect(e.activeMs(atMs: t) == 240_000 && e.sections.reduce(0) { $0 + $1.activeMs } == 240_000)
        #expect(e.sections.map(\.number) == Array(1...7) && Self.gongs(events) == 1)
        #expect(e.transitions.map(\.beforeSectionIndex) == [3, 4, 5, 6] && e.transitions.allSatisfy { $0.outcome == .confirmed })
        #expect(e.transitions.allSatisfy { ($0.durationMs ?? 0) >= 45_000 })                        // transition time logged, not active
    }

    // MARK: Eye patch and one-leg changes – confirmation before continuing

    @Test func eyePatchChangeStopsTheActiveTimeUntilConfirmed() {
        var e = Self.engine(.monocularVision)
        #expect(e.start(atMs: 0) == [.awaitingConfirmation(0)])                                     // patch on before anything runs
        #expect(e.tick(atMs: 600_000).isEmpty && e.activeMs(atMs: 600_000) == 0)                   // waits, no time runs
        _ = e.confirm(atMs: 600_000)
        Self.run(&e, from: 600_010, until: 635_000)                                                 // 5 s countdown + 30 s left eye covered
        #expect(e.step == .awaitingConfirmation(1) && e.activeMs(atMs: 635_000) == 30_000)
        #expect(e.sections.first?.coveredEye == .left)
        // During the switch: no time, nothing advances, pause has nothing to stop.
        e.pause(atMs: 700_000)
        #expect(e.tick(atMs: 900_000).isEmpty && e.activeMs(atMs: 900_000) == 30_000 && !e.isPaused)
        _ = e.confirm(atMs: 900_000)
        let events = Self.run(&e, from: 900_010, until: 935_000)
        #expect(e.isFinished && e.activeMs(atMs: 935_000) == 60_000 && e.sections.map(\.coveredEye) == [.left, .right])
        #expect(Self.gongs(events.map(\.1)) == 1 && e.transitions.map(\.durationMs) == [600_000, 265_000])
    }

    @Test func oneLegChangeNeedsConfirmationAndOffersTheTwoLegAlternative() {
        var e = Self.engine(.balanceControl)
        #expect(e.start(atMs: 0) == [.awaitingConfirmation(0)])
        _ = e.confirm(atMs: 1_000)                                                                   // right leg as planned
        Self.run(&e, from: 1_010, until: 36_000)
        #expect(e.step == .awaitingConfirmation(1) && e.sections[0].stance == .rightLeg)
        _ = e.confirm(atMs: 40_000, bothFeet: true)                                                  // unsure: both feet instead
        #expect(e.stance(of: 1) == .bothFeet)
        Self.run(&e, from: 40_010, until: 75_000)
        #expect(e.isFinished && e.sections[1].stance == .bothFeet && e.transitions[1].choseBothFeet && !e.transitions[0].choseBothFeet)
        // "Both feet" has no meaning where the section is not a one-leg section.
        var m = Self.engine(.monocularVision)
        _ = m.start(atMs: 0)
        _ = m.confirm(atMs: 0, bothFeet: true)
        #expect(m.transitions[0].choseBothFeet == false)
    }

    @Test func confirmationIsOnlyAcceptedWhileWaiting() {
        var e = Self.engine(.ballControl)
        _ = e.start(atMs: 0)
        #expect(e.confirm(atMs: 100).isEmpty && e.step == .preparing(0))
        var m = Self.engine(.monocularVision)
        _ = m.start(atMs: 0)
        #expect(m.confirm(atMs: 10) == [.preparationCountdown(5)] && m.confirm(atMs: 20).isEmpty)  // once
    }

    @Test func transitionTextsNameTheCoveredAndTheOpenEyeAndTheStance() {
        let s = BallControlProtocol(variant: .completeSession).sections
        #expect(BallControlTexts.transitionTitle(from: s[2], to: s[3]) == "Augenklappe anlegen")
        #expect(BallControlTexts.transitionTitle(from: s[3], to: s[4]) == "Augenklappe wechseln")
        #expect(BallControlTexts.transitionTitle(from: s[4], to: s[5]) == "Augenklappe abnehmen · Einbeinstand")
        #expect(BallControlTexts.transitionTitle(from: s[5], to: s[6]) == "Standbein wechseln")
        #expect(BallControlTexts.coveredLine(.left) == "Abgedeckt: LINKES AUGE" && BallControlTexts.openLine(.right) == "Offen: rechtes Auge")
        #expect(BallControlTexts.sectionTitle(s[3]) == "Linkes Auge abgedeckt" && BallControlTexts.sectionInstruction(s[3]).hasPrefix("Rechtes Auge offen"))
        #expect(BallControlTexts.sectionTitle(s[4]) == "Rechtes Auge abgedeckt" && BallControlTexts.sectionInstruction(s[4]).hasPrefix("Linkes Auge offen"))
        #expect(BallControlTexts.sectionTitle(s[5]) == "Rechter Einbeinstand" && BallControlTexts.sectionTitle(s[6]) == "Linker Einbeinstand")
        #expect(BallControlTexts.sectionTitle(s[5], stance: .bothFeet) == "Zweibeinstand")            // alternative shown as such
        #expect(BallControlTexts.sectionInstruction(s[5], stance: .bothFeet).hasPrefix("Statt Rechter Einbeinstand"))
        #expect(BallControlTexts.holdBall.contains("kein Wurf während des Wechsels"))
    }

    // MARK: Pause, resume, skip, abort

    @Test func pauseInsideASectionKeepsTheSectionAndItsRemainingTime() {
        var e = Self.engine(.crossHand)
        _ = e.start(atMs: 0)
        Self.run(&e, from: 10, until: 25_000)                                                        // 20 s trained
        e.pause(atMs: 25_000)
        #expect(e.isPaused && e.tick(atMs: 90_000).isEmpty && e.activeMs(atMs: 90_000) == 20_000)
        #expect(e.frame(atMs: 90_000).sectionRemainingSeconds == 40)
        e.resume(atMs: 125_000)
        let events = Self.run(&e, from: 125_000, until: 170_000)
        #expect(events.first { $0.1 == .finished }?.0 == 165_000 && e.activeMs(atMs: 170_000) == 60_000)
    }

    @Test func pauseDuringTheCountdownKeepsTheCountdown() {
        var e = Self.engine(.ballControl)
        _ = e.start(atMs: 0)
        Self.run(&e, from: 10, until: 2_000)
        e.pause(atMs: 2_000)
        e.resume(atMs: 50_000)
        let events = Self.run(&e, from: 50_000, until: 60_000)
        #expect(events.first { $0.1 == .sectionStarted(0) }?.0 == 53_000 && e.activeMs(atMs: 53_000) == 0)
    }

    @Test func completeSessionSectionsCanBeSkippedWaitingCountingDownOrRunning() {
        var e = Self.engine(.completeSession)
        _ = e.start(atMs: 0)
        #expect(e.skip(atMs: 2_000) == [.sectionSkipped(0), .preparationCountdown(5)])              // skipped in the countdown
        Self.run(&e, from: 2_010, until: 17_000)                                                     // section 2: 10 s trained
        e.pause(atMs: 17_000)
        _ = e.skip(atMs: 30_000)                                                                     // skipped while paused, 10 s count
        #expect(!e.isPaused && e.step == .preparing(2))
        Self.run(&e, from: 30_010, until: 95_000)                                                    // 03 cross-hand 60 s → patch on
        #expect(e.step == .awaitingConfirmation(3))
        #expect(e.skip(atMs: 96_000).contains(.awaitingConfirmation(4)))                             // skipped while waiting
        _ = e.confirm(atMs: 97_000)
        Self.run(&e, from: 97_010, until: 132_000)
        _ = e.confirm(atMs: 133_000)
        Self.run(&e, from: 133_010, until: 168_000)
        _ = e.confirm(atMs: 169_000)
        let events = Self.run(&e, from: 169_010, until: 210_000)
        #expect(e.isFinished && Self.gongs(events.map(\.1)) == 1)
        #expect(e.sections.map(\.outcome) == [.skipped, .skipped, .completed, .skipped, .completed, .completed, .completed])
        #expect(e.sections.map(\.activeMs) == [0, 10_000, 60_000, 0, 30_000, 30_000, 30_000] && e.activeMs(atMs: 210_000) == 160_000)
        #expect(e.transitions.first?.outcome == .skipped)
        // Single-part variants cannot skip.
        var b = Self.engine(.ballControl)
        _ = b.start(atMs: 0)
        #expect(b.skip(atMs: 1_000).isEmpty)
    }

    @Test func skippingTheLastSectionEndsRegularlyWithOneGong() {
        var e = Self.engine(.completeSession)
        var events = e.start(atMs: 0)
        for t in stride(from: 1_000.0, through: 7_000, by: 1_000) { events += e.skip(atMs: t) }
        #expect(e.isFinished && Self.gongs(events) == 1 && e.sections.allSatisfy { $0.outcome == .skipped } && e.activeMs(atMs: 8_000) == 0)
        #expect(e.skip(atMs: 9_000).isEmpty)
    }

    @Test func abortEndsWithoutGongAndKeepsTheTrainedTime() {
        var e = Self.engine(.completeSession)
        _ = e.start(atMs: 0)
        let events = Self.run(&e, from: 10, until: 50_000)                                           // 01 done, 02 at 15 s
        e.abort(atMs: 50_000)
        #expect(e.isAborted && Self.gongs(events.map(\.1)) == 0 && e.audioCues.isEmpty)
        #expect(e.sections.map(\.outcome) == [.completed, .aborted] && e.activeMs(atMs: 50_000) == 45_000)
        #expect(e.tick(atMs: 500_000).isEmpty && e.skip(atMs: 500_000).isEmpty && e.confirm(atMs: 500_000).isEmpty)
        var w = Self.engine(.monocularVision)
        _ = w.start(atMs: 0)
        w.abort(atMs: 4_000)                                                                         // during the confirmation
        #expect(w.isAborted && w.transitions[0].outcome == .aborted && w.sections.isEmpty && w.audioCues.isEmpty)
    }

    @Test func aFrameStallCrossesBoundariesExactlyAndSkipsOnlyTheLateTone() {
        var e = Self.engine(.ballControl)
        _ = e.start(atMs: 0)
        Self.run(&e, from: 10, until: 30_000)
        let events = e.tick(atMs: 80_000)                                                            // stall over the hand change and the end
        #expect(events.contains(.sectionCompleted(0)) && events.contains(.sectionCompleted(1)) && Self.gongs(events) == 1)
        #expect(e.sections.map(\.endedAtSessionMs) == [35_000, 65_000] && e.activeMs(atMs: 80_000) == 60_000)
        #expect(e.phaseSignals == 0 && e.skippedLateSignals == 1)
    }

    // MARK: Records, autosave, recovery, history

    @Test func recordStoresSectionsTransitionsPausesAndRoundTrips() throws {
        let (e, _, end) = Self.complete(.completeSession, bothFeet: true)
        var r = BallControlRecord(configuration: BallControlConfiguration(variant: .completeSession))
        r.sections = e.sections
        r.transitions = e.transitions
        r.activeTrainingMs = e.activeMs(atMs: end)
        r.audioCues = e.audioCues
        r.pauses = [ConvergencePause(reason: .appBackgrounded, atActiveMs: 12_000, startedAtSessionMs: 20_000, durationMs: 9_000)]
        r.feedback = BallControlFeedback(catchControl: .good, exertion: 4, drops: .oneOrTwo, recordedAt: Fixtures.t0)
        var s = ballBlankSession()
        s.ballControl = r
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ball-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileSessionRepository(directory: dir).save(s)
        let back = try #require(try FileSessionRepository(directory: dir).session(id: s.id))       // relaunch: fresh repository
        #expect(back == s && back.ballControl?.protocolVersion == 2 && !(back.ballControl?.isLegacy ?? true))
        #expect(back.ballControl?.completedSections == 7 && back.ballControl?.plannedSections == 7 && back.ballControl?.skippedSections == [])
        #expect(back.ballControl?.sections?.filter { $0.stance == .bothFeet }.count == 7)            // both-feet alternative stored
        #expect(back.ballControl?.transitionDurationMs == 4 * 7_000 && back.ballControl?.pauseDurationMs == 9_000)
        #expect(TrainingActivity.activeSeconds(back) == 240 && TrainingExperience.modeKey(of: back) == "complete-session")
        // Recovery ends an interrupted session as incomplete; nothing is resumed or changed.
        let ended = try SessionRecoveryPolicy.endAsIncomplete(back, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.ballControl == back.ballControl)
        // V2 sessions carry no voice data.
        #expect(r.cueOutput == .none && r.plannedCues.isEmpty && r.firedCues.isEmpty && r.seed == nil && r.speechVoice == nil)
    }

    @Test func historyIsSeparatedByVariantShowsSectionsAndKeepsVersionOneApart() throws {
        func session(_ r: BallControlRecord, at offset: Double, completed: Bool = true) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: NeuroBallControl.drillId, drillVersion: 2, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            s.ballControl = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            if completed { try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1) } else {
                try s.lifecycle.abort(at: s.createdAt, sessionTimeMs: 1, reason: .userCancelled)
            }
            return s
        }
        var full = BallControlRecord(configuration: BallControlConfiguration(variant: .completeSession))
        let skipped = { () -> BallControlEngine in
            var e = Self.engine(.completeSession)
            _ = e.start(atMs: 0)
            _ = e.skip(atMs: 1_000)
            return e
        }()
        full.sections = skipped.sections + Self.complete(.completeSession).0.sections.dropFirst()
        full.activeTrainingMs = 210_000
        var ball = BallControlRecord(configuration: BallControlConfiguration(variant: .ballControl))
        ball.activeTrainingMs = 60_000
        ball.feedback = BallControlFeedback(catchControl: .veryGood, exertion: nil, drops: .never, recordedAt: Fixtures.t0)
        let legacy = try legacySession()
        let sessions = [try session(full, at: 0), try session(ball, at: 10), legacy]
        let c = BallControlHistory.entries(sessions, variant: .completeSession)
        #expect(c.count == 1 && BallControlHistory.summary(c[0]) == "210 Sekunden · 6 von 7 Abschnitten · übersprungen: 1")
        let b = BallControlHistory.entries(sessions, variant: .ballControl)
        #expect(BallControlHistory.summary(b[0]) == "60 Sekunden · Selbstgesteuert")
        #expect(BallControlHistory.feedbackNote(b[0]) == "Selbstauskunft – Fangen: Sehr gut · Ball gefallen: Keinmal")
        for v in [BallControlVariant.crossHand, .monocularVision, .balanceControl, .monocularCrossHand] {
            #expect(BallControlHistory.entries(sessions, variant: v).isEmpty)
        }
        let old = BallControlHistory.legacyEntries(sessions)
        #expect(old.count == 1 && old[0].variant == .legacyCognitiveMotor)
        #expect(BallControlHistory.summary(old[0]) == "60 Sekunden · Cognitive-Motor Challenge (frühere Version)")
        #expect(c[0].comparabilityKey != old[0].comparabilityKey)
    }

    // MARK: Backward compatibility with version-1 sessions

    /// A real version-1 session (Cognitive-Motor Challenge, written by the 2026-11-02 simulator build; ids replaced).
    func legacySession() throws -> SessionRecord {
        let data = try Data(contentsOf: root.appendingPathComponent("Tests/FocusCoreTests/Fixtures/ball-control-v1-cognitive-motor.json"))
        return try FocusJSON.decoder().decode(SessionRecord.self, from: data)
    }

    @Test func versionOneSessionsStayReadableUnchanged() throws {
        let s = try legacySession()
        let r = try #require(s.ballControl)
        #expect(r.variant == .legacyCognitiveMotor && r.isLegacy && r.configuration.protocolConfiguration == nil)
        #expect(r.configuration.legacyProtocol?.phases.map(\.kind) == [.familiarization, .cuedThrows, .controlledFinish])
        #expect(r.activeTrainingMs == 60_000 && r.firedCues.count == 8 && r.plannedCues.count == 8 && r.cueOutput == .speechSynthesis)
        #expect(r.sections == nil && r.transitions == nil && r.plannedSections == 0 && r.completedSections == 0)
        #expect(r.feedback?.exertion == 8 && r.feedback?.drops == .notSure && r.audioCues == [.completionGong])
        #expect(s.drill?.drillVersion == 1 && TrainingActivity.activeSeconds(s) == 60)
        // Re-encoding (e.g. recovery, feedback save) keeps the version-1 shape: same JSON object as stored.
        let original = try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent(
            "Tests/FocusCoreTests/Fixtures/ball-control-v1-cognitive-motor.json"))) as! [String: Any]
        let again = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(s)) as! [String: Any]
        let o = original["ballControl"] as! [String: Any], a = again["ballControl"] as! [String: Any]
        #expect(NSDictionary(dictionary: o["configuration"] as! [String: Any]).isEqual(to: a["configuration"] as! [String: Any]))
        #expect(Set(o.keys).isSubset(of: Set(a.keys)) && a["sections"] == nil)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s))
        #expect(back.ballControl == s.ballControl && back.id == s.id)          // ball data unchanged; lifecycle dates are compared elsewhere
        // A legacy id never maps to a new variant; quick start goes to the variant selection.
        #expect(BallControlVariant(rawValue: "cross-body") == .legacyCrossBody && BallControlVariant(rawValue: "cross-hand") == .crossHand)
        let quick = try source("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(quick.contains("return v.isLegacy ? .ballVariantSelection : InstructionGate.entryRoute(.ball(v))"))
    }

    @Test func olderSessionsWithoutBallDataStayReadable() throws {
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(tongueBlankSession())) as! [String: Any]
        json.removeValue(forKey: "ballControl")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).ballControl == nil)
    }

    // MARK: Feedback

    @Test func everyFeedbackOptionSelectsTogglesAndPersists() throws {
        var form = BallFeedbackForm()
        #expect(form.feedback(recordedAt: Fixtures.t0) == nil)
        for a in BallCatchControl.allCases {
            form.toggle(a)
            let back = try roundTrip(form)
            #expect(form.catchControl == a && back?.catchControl == a, "\(a)")
        }
        form.toggle(BallCatchControl.allCases.last!)
        #expect(form.catchControl == nil)
        for v in BallFeedbackForm.exertionRange {
            form.toggle(exertion: v)
            let back = try roundTrip(form)
            #expect(form.exertion == v && back?.exertion == v, "\(v)")
        }
        form.toggle(exertion: 11)
        #expect(form.exertion == 10)
        for d in BallDrops.allCases {
            form.toggle(d)
            let back = try roundTrip(form)
            #expect(form.drops == d && back?.drops == d && back?.cueFollowing == nil, "\(d)")
        }
        #expect(BallControlFeedback(catchControl: nil, exertion: 14, drops: nil, recordedAt: Fixtures.t0).exertion == 10)
    }

    private func roundTrip(_ form: BallFeedbackForm) throws -> BallControlFeedback? {
        var s = ballBlankSession()
        var r = BallControlRecord(configuration: BallControlConfiguration(variant: .ballControl))
        r.feedback = form.feedback(recordedAt: Fixtures.t0)
        s.ballControl = r
        return try FocusJSON.decoder().decode(SessionRecord.self, from: FocusJSON.encoder().encode(s)).ballControl?.feedback
    }

    // MARK: UI: no voice challenge, confirmation, accessibility

    @Test func newUIHasNoVoiceChallengeElements() throws {
        let files = ["BallControl/BallControlViews.swift", "BallControl/BallControlIntroViews.swift", "BallControl/BallControlSessionController.swift"]
        let all = try files.map { try source("Sources/FocusUI/" + $0) }.joined()
        for old in ["AVSpeechSynthesizer", "BallCueSpeaker", "BallSpeechReadiness", "nextThrow", "Nächster Wurf", "cueFollowing",
                    "cognitiveMotor", "FOCUS_QC_SPEECH", "Sprachansage", ".playback", "duckOthers", "handCue"] {
            #expect(!all.contains(old), "\(old)")
        }
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Sources/FocusUI/BallControl/BallCueSpeaker.swift").path))
        let texts = BallControlTexts.allUserFacing.joined(separator: " ")
        for old in ["„Links“", "„Rechts“", "Ansage", "Nächster Wurf"] { #expect(!texts.contains(old), "\(old)") }
        let intro = try source("Sources/FocusUI/BallControl/BallControlIntroViews.swift")
        #expect(intro.contains("ForEach(BallControlVariant.offered") && !intro.contains("BallControlVariant.allCases"))
        // The shared ready layout is unchanged (the V1 start gate is gone).
        #expect(!(try source("Sources/FocusUI/Design/DrillIntroComponents.swift")).contains("func startUnavailable"))
    }

    @Test func transitionScreenAsksForExplicitConfirmationAndShowsTheEyes() throws {
        let views = try source("Sources/FocusUI/BallControl/BallControlViews.swift")
        let transition = try #require(views.components(separatedBy: "struct BallTransitionView").dropFirst().first?
            .components(separatedBy: "// MARK: Result").first)
        for needed in ["BallControlTexts.transitionLabel", "BallControlTexts.coveredLine(covered)", "BallControlTexts.openLine(open)",
                       "BallControlTexts.confirm) { controller.confirm() }", "controller.confirm(bothFeet: true)",
                       "if controller.canSkip", "BallControlTexts.holdBall", "controller.abort()"] {
            #expect(transition.contains(needed), "\(needed)")
        }
        let controller = try source("Sources/FocusUI/BallControl/BallControlSessionController.swift")
        #expect(controller.contains("displayLink?.isPaused = true                             // nothing runs until the confirmation"))
        #expect(controller.contains("tones.prepare(for: .selfPaced)") && controller.contains("gong.playOnce()"))
    }

    @Test func viewsSupportVoiceOverDynamicTypeAndTouchTargets() throws {
        let views = try source("Sources/FocusUI/BallControl/BallControlViews.swift")
        let intro = try source("Sources/FocusUI/BallControl/BallControlIntroViews.swift")
        let controller = try source("Sources/FocusUI/BallControl/BallControlSessionController.swift")
        #expect(controller.contains("UIAccessibility.post(notification: .announcement, argument: text)"))
        #expect(intro.contains(".accessibilityLabel(") && intro.contains(".accessibilityHint(") && intro.contains(".accessibilityHidden(true)"))
        #expect(views.contains(".accessibilityAddTraits(.isHeader)") && views.contains(".accessibilityLabel(\"\\(v) von 10\")"))
        for s in [views, intro] { #expect(!s.contains(".font(.system(size:") && !s.contains("lineLimit(1)")) }
        #expect(views.contains("frame(minWidth: 160, minHeight: 44)") && views.contains("CountdownTrainingLayout("))
        let session = try #require(views.components(separatedBy: "// MARK: Confirmed setup change").first)
        for symbol in ["NeuroIllustration", "withAnimation", ".animation(", "TimelineView"] { #expect(!session.contains(symbol), "\(symbol)") }
    }

    // MARK: Safety and science

    @Test func approvedTextChangesAndUnchangedIdentifiers() throws {
        #expect(BallControlTexts.variantName(.completeSession) == "Kompletter Durchgang")
        #expect(BallControlVariant.completeSession.rawValue == "complete-session")                // identifier unchanged
        #expect(BallControlTexts.bothFeetNote.hasPrefix("Wenn du dich unsicher fühlst, trainiere mit beiden Füßen auf dem Boden."))
        #expect(BallControlTexts.monocularSafety.contains { $0.hasPrefix("Mit einem abgedeckten Auge kann die Entfernungseinschätzung schwieriger sein.") })
        #expect(try source("Sources/FocusUI/BallControl/BallControlIntroViews.swift").contains("(\"Trainingsziel\", \"Visuelle Kontrolle & Koordination\")"))
        for text in BallControlTexts.allUserFacing { #expect(!text.contains("Complete Session"), "\(text)") }
    }

    @Test func classificationKeepsTheAttentionSkillSecondaryAndProvisional() throws {
        #expect(BallControlClassification.trainingArea == .sensorimotor
                && NeuroTrainingArea.area(for: NeuroBallControl.drill.category) == BallControlClassification.trainingArea)
        #expect(BallControlClassification.primaryDemand == "Visuell-motorische Koordination")
        #expect(BallControlClassification.attentionSkillIsProvisional
                && NeuroBallControl.drill.primarySkill == BallControlClassification.provisionalAttentionSkill
                && NeuroBallControl.drill.secondarySkills.isEmpty)
        #expect(BallControlClassification.demands(.ballControl)
                == ["Hand-Auge-Koordination", "Objektverfolgung", "Sensorimotorische Anpassung", "Aufmerksamkeitssteuerung während der Aufgabe"])
        for v in BallControlVariant.offered {
            #expect(BallControlClassification.demands(v).contains("Gleichgewichtskontrolle") == [.balanceControl, .completeSession].contains(v), "\(v)")
        }
        let rationale = NeuroBallControl.drill.evidence.rationale
        #expect(rationale.contains("secondary, provisional assignment") && rationale.contains("not a statement about a proven training transfer"))
        // The assignment is never shown as a training effect in the app (no UI reads the skill of this drill).
        for file in ["BallControl/BallControlViews.swift", "BallControl/BallControlIntroViews.swift"] {
            #expect(!(try source("Sources/FocusUI/" + file)).contains("primarySkill"))
        }
    }

    @Test func safetyTextsCoverEyePatchAndBalance() {
        let all = BallControlTexts.safetyItems(BallControlProtocol(variant: .completeSession)).joined(separator: " ")
        for needed in ["weicher Ball", "rutschfeste", "Keine hohen oder kraftvollen Würfe", "Kein hektisches Hinterherlaufen",
                       "Doppelbildern", "Schwindel", "Haltemöglichkeit", "Zweibeinstand", "eingeschränktem Sehen"] {
            #expect(all.contains(needed), "\(needed)")
        }
        let balance = BallControlTexts.balanceSafety.joined(separator: " ")
        for needed in ["Stabiler, sicherer Untergrund", "Haltemöglichkeit", "jederzeit beide Füße abstellen"] { #expect(balance.contains(needed), "\(needed)") }
        let eye = BallControlTexts.monocularSafety.joined(separator: " ")
        for needed in ["nur im sicheren Zweibeinstand", "sehr niedrige", "Ball sicher in der Hand"] { #expect(eye.contains(needed), "\(needed)") }
        #expect(BallControlTexts.stopNote.hasPrefix("Bei Unsicherheit") && BallControlTexts.stopNote.contains("sofort ab"))
        let ball = BallControlTexts.safetyItems(BallControlProtocol(variant: .ballControl)).joined(separator: " ")
        #expect(!ball.contains("Augenklappe") && !ball.contains("Einbeinstand"))
    }

    @Test func noMeasurementsAndNoClaims() throws {
        let (e, _, _) = Self.complete(.completeSession)
        var r = BallControlRecord(configuration: BallControlConfiguration(variant: .completeSession))
        r.sections = e.sections
        r.transitions = e.transitions
        func keys(_ v: Any) -> [String] {
            if let d = v as? [String: Any] { return d.keys.map { $0.lowercased() } + d.values.flatMap(keys) }
            if let a = v as? [Any] { return a.flatMap(keys) }
            return []
        }
        let all = keys(try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r)))
        for word in ["catchrate", "catches", "caught", "reaction", "score", "accuracy", "sway", "balance", "gaze", "eyemovement",
                     "depth", "brain", "iq", "neural"] {
            #expect(!all.contains { $0.hasPrefix(word) }, "\(word)")
        }
        let forbidden = ["IQ", "kognitive Reserve", "Gehirnhälfte", "Hemisphäre", "neuronale Verbindung", "aktiviert", "garantiert",
                         "verbessert deine", "Fangquote:", "Score", "Punkte", "ADHS", "Diagnose"]
        for text in BallControlTexts.allUserFacing { for word in forbidden { #expect(!text.contains(word), "\(word): \(text)") } }
        #expect(BallControlTexts.scienceLimit.contains("nicht belegt"))
        for file in ["BallControl/BallControlViews.swift", "BallControl/BallControlIntroViews.swift", "BallControl/BallControlSessionController.swift"] {
            let s = try source("Sources/FocusUI/" + file)
            for api in ["CoreMotion", "CMMotionManager", "AVCaptureDevice", "ARKit", "import Vision"] { #expect(!s.contains(api), "\(file): \(api)") }
        }
    }

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/NeuroBallControlTests.swift")
        let fixture = try source("Tests/FocusCoreTests/Fixtures/ball-control-v1-cognitive-motor.json")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von", "maurice" + "dehler"] {
            #expect(!tests.contains(pattern) && !fixture.contains(pattern), "\(pattern)")
        }
    }
}

/// A synthetic, empty Neuro Ball Control session (no device or user data).
func ballBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                  drill: DrillReference(drillId: NeuroBallControl.drillId, drillVersion: 2, difficultyLevel: nil, stimulusSeed: nil),
                  createdAt: Fixtures.t0, appVersion: "test", device: Fixtures.device, timingClock: .simulated)
}
