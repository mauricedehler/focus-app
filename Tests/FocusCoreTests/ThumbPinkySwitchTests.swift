import Foundation
import Testing
@testable import FocusCore

/// Neurodrill 11 — Thumb–Pinky Switch. Registration and classification, positions, levels, the timer engine (preparation,
/// pause, resume, abort, exactly one gong), persistence and recovery, history, navigation wiring, accessibility and the
/// science limits (nothing measured, no invented scores, no unproven claims).
@Suite struct ThumbPinkySwitchTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func source(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    static func run(_ e: inout ThumbPinkyEngine, from: Double = 0, until: Double, step: Double = 10) -> [(Double, ThumbPinkyEngineEvent)] {
        var out: [(Double, ThumbPinkyEngineEvent)] = []
        var t = from
        while t <= until { for ev in e.tick(atMs: t) { out.append((t, ev)) }; t += step }
        return out
    }

    static func gongs(_ events: [(Double, ThumbPinkyEngineEvent)]) -> Int { events.filter { $0.1 == .audio(.completionGong) }.count }

    // MARK: 1 Registration, classification

    @Test func drillIsRegisteredAsEleventhSensorimotorDrill() throws {
        let registry = try DrillCatalog.registry()
        let d = try #require(registry.drill(id: "neuro_thumb_pinky_switch_001"))
        #expect(d.name == "Thumb–Pinky Switch" && d.version == 1 && d.paradigm == .thumbPinkySwitch && d.scoring == nil)
        #expect(d.validationIssues().isEmpty && !d.paradigm.isTrialBased && d.difficultyLevels.isEmpty)
        #expect(d.category == .fingerCoordination && NeuroTrainingArea.area(for: d.category) == .sensorimotor)
        #expect(d.evidence.neuroRoles == [.neuroSupport] && d.primarySkill == ThumbPinkyClassification.provisionalAttentionSkill)
        #expect(DrillCatalog.all.firstIndex { $0.id == ThumbPinkySwitch.drillId } == 10 && DrillCatalog.all.count == 11)
        #expect(ThumbPinkySwitch.subtitle == "Bimanual Finger Coordination" && ThumbPinkySwitch.germanName == "Daumen-Kleinfinger-Wechsel")
        // Not an assessment, not breathwork.
        #expect(!DrillCatalog.assessmentDrillIds.contains(d.id) && !DrillCatalog.breathworkDrillIds.contains(d.id))
        for drill in [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill, VORCancellation.drill,
                      SmoothPursuit.drill, GazeStabilization.drill, TongueCircles.drill, AntiSaccades.drill, NeuroBallControl.drill] {
            #expect(registry.drill(id: drill.id) == drill)
        }
    }

    @Test func classificationFollowsTheSpecAndKeepsTheSkillProvisional() {
        #expect(ThumbPinkyClassification.trainingArea == .sensorimotor && ThumbPinkyClassification.drillFamily == "Finger Coordination")
        #expect(ThumbPinkyClassification.scientificClass == "Sensorimotor Coordination Drill")
        #expect(ThumbPinkyClassification.primaryContent == "Bimanuelle Koordination")
        #expect(ThumbPinkyClassification.secondaryDemands == ["Motorische Bewegungsselektion", "Motorische Inhibition",
                                                             "Zeitliche Synchronisation", "Feinmotorische Präzision", "Sensomotorisches Lernen"])
        #expect(ThumbPinkyClassification.attentionSkillIsProvisional && AttentionSkill.allCases.count == 7)
        #expect(ThumbPinkySwitch.drill.evidence.rationale.contains("provisional assignment"))
    }

    /// The model-required skill has no effect anywhere: no UI or product logic reads `primarySkill`, the registry lookup
    /// by skill is not used by the app, the radar shows labels only, recommendations and assessments ignore skills, and no
    /// text of this drill mentions an attention skill.
    @Test func provisionalSkillHasNoScoreRadarRecommendationOrTextEffect() throws {
        let fm = FileManager.default
        let sources = root.appendingPathComponent("Sources")
        var readers: [String] = [], lookups: [String] = []
        for case let url as URL in fm.enumerator(at: sources, includingPropertiesForKeys: nil)! where url.pathExtension == "swift" {
            let text = try String(contentsOf: url, encoding: .utf8)
            let rel = url.path.replacingOccurrences(of: root.path + "/", with: "")
            for line in text.components(separatedBy: "\n") where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                if line.contains(".primarySkill") || line.contains(".secondarySkills") { readers.append(rel) }
                if line.contains("drills(for:") { lookups.append(rel) }
            }
        }
        // Only the model itself (init, validation, the unused registry lookup) touches the skill fields.
        #expect(Set(readers) == ["Sources/FocusCore/Drills/DrillDefinition.swift", "Sources/FocusCore/Drills/DrillValidation.swift"], "\(readers)")
        #expect(lookups.isEmpty, "\(lookups)")                                   // `drills(for skill:)` has no caller in the app
        let radar = try source("Sources/FocusUI/Design/FocusComponents.swift")
        #expect(radar.contains("struct SkillRadarWeb: View {\n    let labels: [String]") && radar.contains("Deliberately no values"))
        #expect(!(try source("Sources/FocusCore/Product/TrainingOverview.swift")).contains("Skill"))
        #expect(!(try source("Sources/FocusCore/Assessment/FunctionalProfiles.swift")).contains("AttentionSkill"))
        #expect(!DrillCatalog.assessmentDrillIds.contains(ThumbPinkySwitch.drillId))
        for text in ThumbPinkyTexts.allUserFacing { #expect(!text.contains("Aufmerksamkeit"), "\(text)") }
        for file in ["ThumbPinky/ThumbPinkyViews.swift", "ThumbPinky/ThumbPinkyIntroViews.swift"] {
            #expect(!(try source("Sources/FocusUI/" + file)).contains("Skill"), "\(file)")
        }
    }

    // MARK: Positions

    @Test func positionsAAndBMirrorEachOther() {
        #expect(ThumbPinkyPosition.a.leftExtended == .littleFinger && ThumbPinkyPosition.a.rightExtended == .thumb)
        #expect(ThumbPinkyPosition.b.leftExtended == .thumb && ThumbPinkyPosition.b.rightExtended == .littleFinger)
        #expect(ThumbPinkyPosition.a.other == .b && ThumbPinkyPosition.b.other == .a)
        for p in ThumbPinkyPosition.allCases { #expect(p.leftExtended != p.rightExtended) }
        #expect(ThumbPinkyTexts.extendedLine(.a) == "Links kleiner Finger · rechts Daumen")
        #expect(ThumbPinkyTexts.extendedLine(.b) == "Links Daumen · rechts kleiner Finger")
    }

    // MARK: 3 Levels

    @Test func threeLevelsWithTheirDurationsAndInstructions() {
        #expect(ThumbPinkyLevel.allCases.map(\.rawValue) == ["control", "coordination", "precision"])
        #expect(ThumbPinkyLevel.allCases.map(\.durationSeconds) == [30, 45, 60])
        #expect(ThumbPinkyLevel.allCases.map(ThumbPinkyTexts.levelLabel) == ["Level 01 – Control", "Level 02 – Coordination", "Level 03 – Precision"])
        #expect(ThumbPinkyTexts.levelInstruction(.control) == "Wechsle langsam und kontrolliert zwischen beiden Fingerpositionen.")
        #expect(ThumbPinkyTexts.levelInstruction(.coordination) == "Verbinde beide Bewegungen zu einem gleichmäßigen, flüssigen Rhythmus.")
        #expect(ThumbPinkyTexts.levelInstruction(.precision) == "Steigere das Tempo nur so weit, wie du beide Hände präzise koordinieren kannst.")
        #expect(ThumbPinkyTexts.levelNote.contains("keine geprüften Schwierigkeitsgrade") && ThumbPinkyTexts.levelNote.contains("jederzeit wählbar"))
        for l in ThumbPinkyLevel.allCases {
            let c = ThumbPinkyConfiguration(level: l)
            #expect(c.trainingDurationMs == Double(l.durationSeconds) * 1000 && c.preparationSeconds == 3 && c.protocolVersion == 1)
        }
    }

    @Test func levelsAreNeverUnlockedOrLockedAutomatically() throws {
        let intro = try source("Sources/FocusUI/ThumbPinky/ThumbPinkyIntroViews.swift")
        #expect(intro.contains("ForEach(ThumbPinkyLevel.allCases") && !intro.contains("locked") && !intro.contains("unlock")
                && !intro.contains(".disabled("))
    }

    // MARK: 4–6 Timer, pause / resume, early end

    @Test func timerRunsPreparationThenTheLevelTimeAndEndsWithOneGong() {
        for l in ThumbPinkyLevel.allCases {
            var e = ThumbPinkyEngine(configuration: ThumbPinkyConfiguration(level: l))
            e.start(atMs: 0)
            let ev = Self.run(&e, until: 3_000 + Double(l.durationSeconds) * 1000 + 1_000)
            #expect(ev.compactMap { if case .preparationCountdown(let n) = $0.1 { n } else { nil } } == [3, 2, 1], "\(l)")
            #expect(ev.first { $0.1 == .trainingStarted }?.0 == 3_000)
            #expect(ev.first { $0.1 == .finished }?.0 == 3_000 + Double(l.durationSeconds) * 1000)
            #expect(Self.gongs(ev) == 1 && e.audioCues == [.completionGong] && e.trainingActiveMs(atMs: 999_999) == Double(l.durationSeconds) * 1000)
            #expect(e.tick(atMs: 999_999).isEmpty)
        }
    }

    @Test func pauseStopsTheTimeAndResumeContinuesWithoutShortening() {
        var e = ThumbPinkyEngine(configuration: ThumbPinkyConfiguration(level: .coordination))
        e.start(atMs: 0)
        _ = Self.run(&e, until: 13_000)                                                   // 10 s trained
        e.pause(atMs: 13_000)
        #expect(e.tick(atMs: 60_000).isEmpty && e.frame(atMs: 60_000).stage == .paused && e.frame(atMs: 60_000).remainingSeconds == 35)
        e.resume(atMs: 73_000)                                                            // 60 s pause
        let ev = Self.run(&e, from: 73_000, until: 120_000)
        #expect(ev.first { $0.1 == .finished }?.0 == 108_000 && e.trainingActiveMs(atMs: 120_000) == 45_000 && Self.gongs(ev) == 1)
        // A pause during the preparation keeps the countdown.
        var p = ThumbPinkyEngine(configuration: ThumbPinkyConfiguration(level: .control))
        p.start(atMs: 0)
        _ = Self.run(&p, until: 1_000)
        p.pause(atMs: 1_000)
        p.resume(atMs: 30_000)
        #expect(Self.run(&p, from: 30_000, until: 40_000).first { $0.1 == .trainingStarted }?.0 == 32_000)
    }

    @Test func earlyEndHasNoGongAndKeepsTheTrainedTime() {
        var e = ThumbPinkyEngine(configuration: ThumbPinkyConfiguration(level: .precision))
        e.start(atMs: 0)
        let ev = Self.run(&e, until: 23_000)
        e.abort(atMs: 23_000)
        #expect(e.isAborted && Self.gongs(ev) == 0 && e.audioCues.isEmpty && e.trainingActiveMs(atMs: 99_000) == 20_000)
        e.resume(atMs: 30_000)
        #expect(e.tick(atMs: 200_000).isEmpty && e.frame(atMs: 200_000).stage == .aborted)
    }

    // MARK: 7–9 Persistence, completion, progress / history

    @Test func sessionPersistsRoundTripsAndRecoveryEndsIncomplete() throws {
        var s = thumbPinkyBlankSession()
        var r = ThumbPinkyRecord(configuration: ThumbPinkyConfiguration(level: .coordination))
        r.activeTrainingMs = 45_000
        r.pauses = [ConvergencePause(reason: .appBackgrounded, atActiveMs: 13_000, startedAtSessionMs: 13_000, durationMs: 60_000)]
        r.audioCues = [.completionGong]
        r.feedback = ThumbPinkyFeedback(control: .increasinglySmooth, recordedAt: Fixtures.t0)
        s.thumbPinkySwitch = r
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("tps-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileSessionRepository(directory: dir).save(s)
        let back = try #require(try FileSessionRepository(directory: dir).session(id: s.id))
        #expect(back.thumbPinkySwitch == s.thumbPinkySwitch && back.thumbPinkySwitch?.pauseDurationMs == 60_000)
        #expect(TrainingActivity.activeSeconds(back) == 45 && TrainingExperience.modeKey(of: back) == "coordination")
        #expect(back.thumbPinkySwitch?.feedback?.isSelfReport == true)
        let ended = try SessionRecoveryPolicy.endAsIncomplete(back, detectedAt: Fixtures.t0, now: Fixtures.t0)
        #expect(ended.phase == .aborted && ended.thumbPinkySwitch == back.thumbPinkySwitch)
        // Older sessions without the field stay readable; the record is stored once (no second copy elsewhere).
        var json = try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(tongueBlankSession())) as! [String: Any]
        json.removeValue(forKey: "thumbPinkySwitch")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).thumbPinkySwitch == nil)
        let encoded = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        #expect(encoded.components(separatedBy: "\"increasinglySmooth\"").count == 2)
    }

    @Test func historyIsSeparatedByLevelAndShowsTheSelfReportAsSuch() throws {
        func session(_ l: ThumbPinkyLevel, at offset: Double, completed: Bool, feedback: ThumbPinkyControlAnswer? = nil) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: ThumbPinkySwitch.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "t", device: Fixtures.device, timingClock: .simulated)
            var r = ThumbPinkyRecord(configuration: ThumbPinkyConfiguration(level: l))
            r.activeTrainingMs = completed ? Double(l.durationSeconds) * 1000 : 12_000
            r.feedback = feedback.map { ThumbPinkyFeedback(control: $0, recordedAt: Fixtures.t0) }
            s.thumbPinkySwitch = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            if completed { try s.lifecycle.complete(at: s.createdAt, sessionTimeMs: 1) } else {
                try s.lifecycle.abort(at: s.createdAt, sessionTimeMs: 1, reason: .userCancelled)
            }
            return s
        }
        let sessions = [try session(.control, at: 0, completed: true, feedback: .veryControlled), try session(.control, at: 10, completed: false),
                        try session(.precision, at: 20, completed: true)]
        let c = ThumbPinkyHistory.entries(sessions, level: .control)
        #expect(c.count == 2 && !c[0].completed && c[1].completed && ThumbPinkyHistory.summary(c[1]) == "30 Sekunden · Selbstgesteuert")
        #expect(ThumbPinkyHistory.feedbackNote(c[1]) == "Selbsteinschätzung: Sehr kontrolliert" && ThumbPinkyHistory.feedbackNote(c[0]) == nil)
        #expect(ThumbPinkyHistory.entries(sessions, level: .coordination).isEmpty && ThumbPinkyHistory.entries(sessions, level: .precision).count == 1)
        #expect(ThumbPinkyHistory.title(.precision) == "Level 03 – Precision")
        #expect(ThumbPinkyHistory.entries([tongueBlankSession()], level: .control).isEmpty)
    }

    @Test func completionShowsTheSpecifiedFacts() throws {
        let views = try source("Sources/FocusUI/ThumbPinky/ThumbPinkyViews.swift")
        for needed in ["(\"Übung\", ThumbPinkySwitch.name)", "(\"Trainingslevel\"", "(\"Trainingsdauer\"", "(\"Datum\"", "(\"Status\"",
                       "ThumbPinkyTexts.completedTitle", "ThumbPinkyTexts.controlQuestion"] {
            #expect(views.contains(needed), "\(needed)")
        }
        #expect(ThumbPinkyControlAnswer.allCases.map(ThumbPinkyTexts.name) == ["Noch schwierig", "Zunehmend flüssig", "Sehr kontrolliert"])
        #expect(ThumbPinkyTexts.controlQuestion == "Wie kontrolliert hat sich die Bewegung angefühlt?")
    }

    // MARK: 2 Navigation

    @Test func navigationRunsThroughDiscoverUnderstandExecute() throws {
        let root = try source("Sources/FocusUI/Navigation/RootView.swift")
        for route in ["case .neuroDrill(ThumbPinkySwitch.drillId): ThumbPinkyIntroductionView()",
                      "case .thumbPinkyLevelSelection: ThumbPinkyLevelSelectionView()",
                      "case .thumbPinkyInstructions(let level): ThumbPinkyInstructionsView(level: level)",
                      "case .thumbPinkyReady(let level): ThumbPinkyReadyView(level: level)",
                      "case .thumbPinkySession(let configuration): ThumbPinkySessionView(configuration: configuration)",
                      "case .neuroDrillHistory(ThumbPinkySwitch.drillId): ThumbPinkyHistoryView()"] {
            #expect(root.contains(route), "\(route)")
        }
        let intro = try source("Sources/FocusUI/ThumbPinky/ThumbPinkyIntroViews.swift")
        #expect(intro.contains("onPrepare: { router.show(.thumbPinkyLevelSelection) }")
                && intro.contains("router.show(InstructionGate.entryRoute(.thumbPinky(level)))"))
        #expect(try source("Sources/FocusUI/Support/InstructionGate.swift").contains("case .thumbPinky(let level): ThumbPinkyIntro.steps(level)"))
        #expect(ThumbPinkyTexts.stepTitles == ["Vorbereitung", "Position A", "Position B", "Kontinuierlicher Wechsel"])
    }

    // MARK: 10 Accessibility

    @Test func accessibilityConventions() throws {
        let views = try source("Sources/FocusUI/ThumbPinky/ThumbPinkyViews.swift")
        let intro = try source("Sources/FocusUI/ThumbPinky/ThumbPinkyIntroViews.swift")
        let controller = try source("Sources/FocusUI/ThumbPinky/ThumbPinkySessionController.swift")
        // The movement display has a spoken description; the timer reads as seconds; level instruction announced at start.
        #expect(views.contains(".accessibilityLabel(\"Position A: links kleiner Finger, rechts Daumen. Position B: links Daumen, rechts kleiner Finger.\")"))
        #expect(views.contains("\"Noch \\(remaining) Sekunden\"") && views.contains(".accessibilityLabel(\"Training unterbrechen\")"))
        #expect(controller.contains("UIAccessibility.post(notification: .announcement, argument: ThumbPinkyTexts.levelInstruction(configuration.level))"))
        #expect(intro.contains(".accessibilityLabel(") && intro.contains(".accessibilityHint("))
        // Reduce Motion: no animation at all; touch targets 44 pt; text styles only (Dynamic Type) outside the timer digits.
        for s in [views, intro, controller] { #expect(!s.contains("withAnimation") && !s.contains(".animation(") && !s.contains("repeatForever")) }
        #expect(views.contains(".frame(width: 44, height: 44)") && views.contains("RoundPauseButton("))
        #expect(!intro.contains(".font(.system(size:") && !intro.contains("lineLimit(1)"))
        // Instructions understandable without pictures: each step has text; positions also named in text, not by colour.
        for step in [ThumbPinkyTexts.preparation, ThumbPinkyTexts.positionA, ThumbPinkyTexts.positionB, ThumbPinkyTexts.continuous] {
            #expect(step.count > 20)
        }
        #expect(ThumbPinkyTexts.viewNote.contains("links ist deine linke Hand"))
        #expect(ThumbPinkyTexts.safety.contains("Bei Schmerzen, Krämpfen oder deutlichem Unwohlsein beende das Training."))
    }

    // MARK: Nothing invented

    @Test func noScoresNoMeasurementsNoUnprovenClaims() throws {
        var r = ThumbPinkyRecord(configuration: ThumbPinkyConfiguration(level: .precision))
        r.feedback = ThumbPinkyFeedback(control: .veryControlled, recordedAt: Fixtures.t0)
        func keys(_ v: Any) -> [String] {
            if let d = v as? [String: Any] { return d.keys.map { $0.lowercased() } + d.values.flatMap(keys) }
            if let a = v as? [Any] { return a.flatMap(keys) }
            return []
        }
        let all = keys(try JSONSerialization.jsonObject(with: FocusJSON.encoder().encode(r)))
        for word in ["score", "accuracy", "precisionvalue", "switchcount", "switches", "errors", "speed", "rate", "brain"] {
            #expect(!all.contains { $0.hasPrefix(word) }, "\(word)")
        }
        #expect(ThumbPinkySwitch.drill.scoring == nil)
        let forbidden = ["Intelligenz", "IQ", "Gedächtnis", "Gehirnhälfte", "Hemisphäre", "Corpus callosum", "Balken",
                         "verbessert deine Konzentration", "exekutive Funktion", "aktiviert", "Score", "Punkte", "klinisch validiert"]
        for text in ThumbPinkyTexts.allUserFacing { for word in forbidden { #expect(!text.contains(word), "\(word): \(text)") } }
        #expect(ThumbPinkyTexts.scienceNote.contains("nicht ausreichend belegt"))
        for file in ["ThumbPinky/ThumbPinkyViews.swift", "ThumbPinky/ThumbPinkyIntroViews.swift", "ThumbPinky/ThumbPinkySessionController.swift"] {
            let s = try source("Sources/FocusUI/" + file)
            for api in ["CoreMotion", "AVCaptureDevice", "import Vision", "ARKit"] { #expect(!s.contains(api), "\(file): \(api)") }
        }
    }

    @Test func fixturesHoldNoPrivateData() throws {
        let tests = try source("Tests/FocusCoreTests/ThumbPinkySwitchTests.swift")
        for pattern in ["0000" + "8140", "/var/" + "mobile", "@" + "icloud", "iPhone " + "von"] { #expect(!tests.contains(pattern)) }
    }
}

/// A synthetic, empty Thumb–Pinky Switch session (no device or user data).
func thumbPinkyBlankSession() -> SessionRecord {
    SessionRecord(id: Fixtures.sessionId, userId: Fixtures.userId, kind: .training,
                  drill: DrillReference(drillId: ThumbPinkySwitch.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                  createdAt: Fixtures.t0, appVersion: "test", device: Fixtures.device, timingClock: .simulated)
}
