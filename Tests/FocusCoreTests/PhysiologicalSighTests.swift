import Foundation
import Testing
@testable import FocusCore

/// BREATH-001 Phase A: definition, pattern, breath curve, engine, record, compatibility.
@Suite struct PhysiologicalSighTests {
    static let pattern = BreathPattern.designDefault                       // 2.0 / 0.8 / 6.0 s → 8.8 s per cycle

    private static func run(_ engine: inout BreathSessionEngine, from: Double, to: Double, step: Double = 16) -> [BreathEngineEvent] {
        var events: [BreathEngineEvent] = []
        var t = from
        while t <= to { events += engine.tick(atMs: t); t += step }
        return events
    }

    private static func marks(_ events: [BreathEngineEvent]) -> [BreathPhaseMark] {
        events.compactMap { if case .phaseStarted(let m) = $0 { m } else { nil } }
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Definition and catalog

    @Test func drillIsRegisteredForBreathworkOnly() throws {
        let d = PhysiologicalSigh.drill
        #expect(d.id == "breath-physiological-sigh" && PhysiologicalSigh.code == "BREATH-001" && d.version == 1)
        #expect(d.paradigm == .pacedBreathing && !d.paradigm.isTrialBased && d.scoring == nil && d.difficultyLevels.isEmpty)
        #expect(d.category == .breathRegulation && d.validationIssues().isEmpty)
        // Classification: research-supported for regulation, not a primer, no attention-performance claim.
        #expect(d.evidence.tier == .e2ResearchSupported && d.evidence.neuroRoles == [.cognitiveCore] && !d.evidence.references.isEmpty)
        #expect(d.evidence.rationale.contains("No claim about concentration or attention performance"))
        #expect(d.primarySkill == .arousalControl && d.phase == .regulate && d.transferTargets.isEmpty)
        let notes = try #require(d.safety.notes)
        #expect(["dizziness", "light-headedness", "tingling", "discomfort", "No breath holds"].allSatisfy(notes.contains))
        #expect(SafetyStopCriterion.allCases.count == 7)                     // shared criteria unchanged
        let registry = try DrillCatalog.registry()
        #expect(registry.drill(id: d.id) == d)
        // Not in the neuro-athletic library, the Training tab or Today's Focus.
        // B5.2A: BREATH-002 joined the breathwork catalog; BREATH-001 stays first.
        #expect(!DrillCatalog.all.contains(d) && DrillCatalog.breathworkDrillIds == [d.id, BoxBreathing.drillId, FourSevenEight.drillId])
        #expect(DrillCatalog.breathworkDrills(in: registry) == [d, BoxBreathing.drill, FourSevenEight.drill])
        // AppModel.drills (Training tab, Today's Focus) leaves breathwork out; the Breathwork tab reads breathworkDrills.
        let model = try text("Sources/FocusUI/AppModel.swift")
        #expect(model.contains("drillRegistry.drills.values.filter { !DrillCatalog.breathworkDrillIds.contains($0.id) }")
            && model.contains("DrillCatalog.breathworkDrills(in: drillRegistry)"))
    }

    @Test func noHoldPhaseAndNoBreathworkScore() {
        // The sigh keeps its three phases and no hold; the holds of BREATH-002 (B1) are not part of its sequence.
        #expect(PhysiologicalSigh.phases == [.inhale, .topUp, .exhale])
        #expect(PhysiologicalSigh.phases.map(\.rawValue) == ["inhale", "top-up", "exhale"])
        #expect(BreathPattern.designDefault.sequence.phases == PhysiologicalSigh.phases)
        #expect(BreathPattern.designDefault.sequence.segments.allSatisfy { !$0.isHold })
        let labels = Mirror(reflecting: BreathRecord(configuration: .quickReset(.init()))).children.compactMap(\.label)
        #expect(!labels.contains { $0.lowercased().contains("score") || $0.lowercased().contains("performance") })
    }

    // MARK: Pattern (configurable)

    @Test func designDefaultTiming() {
        #expect(Self.pattern.inhaleMs == 2000 && Self.pattern.topUpMs == 800 && Self.pattern.exhaleMs == 6000)
        #expect(Self.pattern.cycleMs == 8800 && Self.pattern.validationIssues().isEmpty)
        #expect(Self.pattern.startMs(.inhale) == 0 && Self.pattern.startMs(.topUp) == 2000 && Self.pattern.startMs(.exhale) == 2800)
    }

    @Test func parametersAreConfigurableAndValidated() {
        let slow = BreathPattern(inhaleMs: 2500, topUpMs: 1000, exhaleMs: 8000)
        #expect(slow.cycleMs == 11_500 && slow.validationIssues().isEmpty)
        #expect(BreathCurve(pattern: slow).sample(atMs: 3000).phase == .topUp)
        var engine = BreathSessionEngine(configuration: .quickReset(.init(cycles: 2, preparationSeconds: 0, pattern: slow)))
        #expect(engine.trainingDurationMs == 23_000)
        engine.start(atMs: 0)
        _ = Self.run(&engine, from: 0, to: 23_008)
        #expect(engine.isFinished && engine.completedCycles(atMs: 23_000) == 2)
        #expect(!BreathPattern(inhaleMs: 800, topUpMs: 800, exhaleMs: 6000).validationIssues().isEmpty)  // top-up not shorter
        #expect(!BreathPattern(inhaleMs: 2000, topUpMs: 800, exhaleMs: 2500).validationIssues().isEmpty) // exhale not prolonged
        #expect(!BreathPattern(inhaleMs: 0, topUpMs: 800, exhaleMs: 6000).validationIssues().isEmpty)
        #expect(!BreathPattern(inhaleLevel: 1).validationIssues().isEmpty)
    }

    // MARK: Breath curve

    @Test func curveHasThreeDistinctPhases() {
        let c = BreathCurve(pattern: Self.pattern)
        #expect(c.level(atMs: 0) == 0)
        #expect(abs(c.level(atMs: 2000) - 0.8) < 1e-9)                       // clear rise to 0.8
        #expect(abs(c.level(atMs: 2800) - 1) < 1e-9)                         // small additional rise to 1
        #expect(abs(c.level(atMs: 8800 - 1e-6)) < 1e-6)                       // slow fall back to 0
        let rise = c.level(atMs: 2000) - c.level(atMs: 0), topUp = c.level(atMs: 2800) - c.level(atMs: 2000)
        #expect(rise > 2 * topUp && topUp > 0)
        // Exhale takes longer than both inhales together and falls more slowly than the first inhale rises.
        #expect(Self.pattern.exhaleMs > Self.pattern.inhaleMs + Self.pattern.topUpMs)
        #expect(1 / Self.pattern.exhaleMs < 0.8 / Self.pattern.inhaleMs)
        #expect(c.sample(atMs: 1000).phase == .inhale && c.sample(atMs: 2400).phase == .topUp && c.sample(atMs: 5000).phase == .exhale)
    }

    @Test func curveIsStrictlyMonotonicInsideEachPhaseAndStaysInRange() {
        let c = BreathCurve(pattern: Self.pattern)
        for phase in PhysiologicalSigh.phases {
            var last = c.level(phase, progress: 0)
            for i in 1...200 {
                let v = c.level(phase, progress: Double(i) / 200)
                #expect(v >= 0 && v <= 1)
                // No plateau inside a phase = no hold.
                if phase == .exhale { #expect(v < last) } else { #expect(v > last) }
                last = v
            }
        }
    }

    @Test func curveIsContinuousAtPhaseAndCycleBoundaries() {
        let c = BreathCurve(pattern: Self.pattern)
        for boundary in [2000.0, 2800, 8800, 17_600] {
            #expect(abs(c.level(atMs: boundary - 0.01) - c.level(atMs: boundary + 0.01)) < 1e-4)
        }
        #expect(c.sample(atMs: 8800 + 1000) == c.sample(atMs: 1000))           // wraps into the next cycle
        #expect(c.sample(atMs: -50) == c.sample(atMs: 0))
        let points = c.points(count: 89)
        #expect(points.count == 89 && points.first?.level == 0 && abs(points.last!.level) < 1e-12 && points.last?.ms == 8800)
        #expect(points.map(\.level).max().map { abs($0 - 1) < 1e-9 } == true)
    }

    // MARK: Engine – phase order and Quick Reset

    @Test func phasesComeInOrderAndQuickResetCountsCycles() {
        for cycles in 1...3 {
            var engine = BreathSessionEngine(configuration: .quickReset(.init(cycles: cycles)))
            #expect(engine.plannedCycles == cycles && engine.trainingDurationMs == Double(cycles) * 8800)
            engine.start(atMs: 0)
            let events = Self.run(&engine, from: 0, to: 3000 + Double(cycles) * 8800 + 100)
            let marks = Self.marks(events)
            #expect(marks.count == cycles * 3)
            #expect(marks.map(\.phase) == Array([BreathPhase.inhale, .topUp, .exhale].repeated(cycles)))
            #expect(marks.map(\.cycle) == (1...cycles).flatMap { [$0, $0, $0] })
            #expect(marks.first?.plannedTrainingMs == 0 && marks.last?.plannedTrainingMs == Double(cycles - 1) * 8800 + 2800)
            #expect(events.filter { if case .cycleCompleted = $0 { true } else { false } }
                == (1...cycles).map { .cycleCompleted($0) })
            #expect(events.last == .finished && engine.isFinished)
            #expect(engine.completedCycles(atMs: 1_000_000) == cycles)
            #expect(engine.audioCues.isEmpty)                                 // no mandatory sound
        }
    }

    @Test func quickResetDefaultsToOneCycleAndClampsTheChoice() {
        #expect(BreathQuickResetConfiguration().cycles == 1)
        #expect(BreathQuickResetConfiguration(cycles: 0).cycles == 1 && BreathQuickResetConfiguration(cycles: 7).cycles == 3)
        #expect(BreathQuickResetConfiguration().hapticCues == false && BreathDailyConfiguration().hapticCues == false)
        #expect(BreathQuickResetConfiguration().completionSound == false && BreathDailyConfiguration().completionSound == false)
    }

    @Test func preparationComesFirstAndNoPhaseDuringIt() {
        var engine = BreathSessionEngine(configuration: .quickReset(.init()))
        engine.start(atMs: 0)
        let prep = Self.run(&engine, from: 0, to: 2990)
        #expect(prep == [.preparationCountdown(3), .preparationCountdown(2), .preparationCountdown(1)])
        #expect(engine.frame(atMs: 1000).stage == .preparation && engine.frame(atMs: 1000).sample == nil)
        let start = engine.tick(atMs: 3000)
        #expect(start == [.trainingStarted, .phaseStarted(BreathPhaseMark(cycle: 1, phase: .inhale, plannedTrainingMs: 0))])
    }

    @Test func longFrameEmitsAllCrossedPhaseStartsInOrder() {
        var engine = BreathSessionEngine(configuration: .quickReset(.init(cycles: 2, preparationSeconds: 0)))
        engine.start(atMs: 0)
        _ = engine.tick(atMs: 0)
        let events = engine.tick(atMs: 9000)                                  // skips top-up, exhale and the cycle end
        #expect(Self.marks(events).map { "\($0.cycle)\($0.phase.rawValue)" } == ["1top-up", "1exhale", "2inhale"])
        #expect(events.contains(.cycleCompleted(1)))
    }

    // MARK: Engine – Daily Regulation end condition

    @Test func dailyRegulationFinishesTheCurrentCycleAfterTheTargetTime() {
        let config = BreathDailyConfiguration()
        #expect(config.targetDurationSeconds == 300 && config.plannedCycles == 35)   // ceil(300 / 8.8)
        var engine = BreathSessionEngine(configuration: .dailyRegulation(config))
        engine.start(atMs: 0)
        _ = Self.run(&engine, from: 0, to: 3000 + 300_000, step: 50)
        #expect(!engine.isFinished)                                           // target reached, cycle still running
        // 300 s = 34 full cycles + 0.8 s: cycle 35 is running and is completed, not cut.
        #expect(engine.frame(atMs: 303_000).stage == .training && engine.frame(atMs: 303_000).cycle == 35)
        #expect(engine.completedCycles(atMs: 303_000) == 34)
        let rest = Self.run(&engine, from: 303_050, to: 3000 + 308_000 + 100, step: 50)
        #expect(engine.isFinished && rest.contains(.finished))
        #expect(engine.trainingDurationMs == 308_000 && engine.trainingActiveMs(atMs: 400_000) == 308_000)
        #expect(engine.completedCycles(atMs: 400_000) == 35)
        // Ends on a cycle boundary: the last exhale is never cut.
        #expect(engine.trainingDurationMs.truncatingRemainder(dividingBy: 8800) == 0)
    }

    @Test func dailyRegulationEndsExactlyAtTheTargetWhenItIsAFullCycle() {
        let exact = BreathDailyConfiguration(targetDurationSeconds: 8.8 * 10)
        #expect(exact.plannedCycles == 10)
        #expect(BreathDailyConfiguration(targetDurationSeconds: 88.0001).plannedCycles == 11)
    }

    // MARK: Engine – pause and resume

    @Test func pauseFreezesCurveAndCountsNoActiveTime() {
        var engine = BreathSessionEngine(configuration: .quickReset(.init(cycles: 1, preparationSeconds: 0)))
        engine.start(atMs: 0)
        _ = Self.run(&engine, from: 0, to: 1000)
        engine.pause(atMs: 1000)
        #expect(engine.tick(atMs: 5000).isEmpty)
        #expect(engine.frame(atMs: 5000).stage == .paused && engine.frame(atMs: 5000).trainingMs == 1000)
        #expect(engine.frame(atMs: 5000).sample == engine.frame(atMs: 1000).sample)
        engine.resume(atMs: 11_000)
        #expect(engine.trainingActiveMs(atMs: 12_000) == 2000)
        let after = Self.run(&engine, from: 11_000, to: 11_000 + 7800 + 50)
        #expect(Self.marks(after).map(\.phase) == [.topUp, .exhale] && engine.isFinished)
        #expect(engine.trainingActiveMs(atMs: 30_000) == 8800)
    }

    @Test func abortKeepsTheTrainedTimeAndCompletedCycles() {
        var engine = BreathSessionEngine(configuration: .quickReset(.init(cycles: 3, preparationSeconds: 0)))
        engine.start(atMs: 0)
        _ = Self.run(&engine, from: 0, to: 10_000)
        engine.abort(atMs: 10_000)
        #expect(engine.frame(atMs: 20_000).stage == .aborted && engine.completedCycles(atMs: 20_000) == 1)
        #expect(engine.trainingActiveMs(atMs: 20_000) == 10_000 && engine.tick(atMs: 30_000).isEmpty)
    }

    @Test func optionalCompletionSoundOnlyWhenEnabled() {
        var engine = BreathSessionEngine(configuration: .quickReset(.init(preparationSeconds: 0, completionSound: true)))
        engine.start(atMs: 0)
        let events = Self.run(&engine, from: 0, to: 9000)
        #expect(events.filter { $0 == .audio(.completionSound) }.count == 1 && engine.audioCues == [.completionSound])
    }

    // MARK: Record and compatibility

    @Test func recordStoresModeParametersAndTransitions() {
        var r = BreathRecord(configuration: .dailyRegulation(.init()))
        #expect(r.modeId == .dailyRegulation && r.plannedCycles == 35 && r.plannedTrainingMs == 308_000)
        #expect(r.targetDurationSeconds == 300 && r.configuration.pattern == .designDefault && r.completedCycles == 0)
        r.trainingStartedAtSessionMs = 4000
        r.trainingEndedAtSessionMs = 322_000
        #expect(r.sessionDurationMs == 318_000)
        let mark = BreathPhaseMark(cycle: 1, phase: .topUp, plannedTrainingMs: 2000)
        let t = BreathPhaseTransition(mark: mark, detectedTrainingMs: 2012, presentation: .simulated(displayAtMs: 6020))
        #expect(t.detectionLagMs == 12 && t.presentation?.estimateMethod == .simulated)
        #expect(BreathRecord(configuration: .quickReset(.init(cycles: 2))).targetDurationSeconds == nil)
        #expect(BreathRecord(configuration: .quickReset(.init(cycles: 1))).comparabilityKey
            != BreathRecord(configuration: .quickReset(.init(cycles: 2))).comparabilityKey)
        #expect(BreathRecord(configuration: .quickReset(.init())).comparabilityKey
            != BreathRecord(configuration: .quickReset(.init(pattern: BreathPattern(exhaleMs: 7000)))).comparabilityKey)
    }

    private func session(_ record: BreathRecord?) -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: PhysiologicalSigh.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Date(timeIntervalSince1970: 1_800_000_000), appVersion: "0.1.0", device: Fixtures.device,
                              timingClock: .machAbsoluteTime)
        s.breathwork = record
        return s
    }

    @Test func sessionRoundTripAndBackwardCompatibility() throws {
        var r = BreathRecord(configuration: .quickReset(.init(cycles: 3)))
        r.completedCycles = 3
        r.activeTrainingMs = 26_400
        r.phaseTransitions = [BreathPhaseTransition(mark: BreathPhaseMark(cycle: 1, phase: .inhale, plannedTrainingMs: 0),
                                                    detectedTrainingMs: 4)]
        let s = session(r)
        let data = try FocusJSON.encoder().encode(s)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: data)
        #expect(back == s && back.breathwork?.configuration.plannedCycles == 3)
        // Data format unchanged; sessions without the field decode as before.
        #expect(focusSchemaVersion == 3 && back.schemaVersion == 3)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "breathwork")
        #expect(try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json)).breathwork == nil)
        // Counts as its own training activity; the session is visible because the drill is registered.
        #expect(TrainingActivity.activeSeconds(s) == 26.4)
        #expect(SessionVisibility.visible([s], activeDrills: try DrillCatalog.registry()) == [s])
    }

    // MARK: Texts

    @Test func textsMakeNoClaimsAndDoNotDemandSync() {
        let text = (BreathTexts.allUserFacing + [PhysiologicalSigh.drill.evidence.rationale]).joined(separator: " ").lowercased()
        for word in ["dopamin", "cortisol", "vagus", "frontallappen", "heilt", "diagnose", "aktiviert"] {
            #expect(!text.contains(word))
        }
        for phase in BreathPhase.allCases { #expect(!BreathTexts.announcement(phase).isEmpty) }
        #expect(BreathTexts.ownPace.contains("eigenen Tempo") && BreathTexts.curveNote.contains("kein gemessenes Lungenvolumen"))
    }
}

private extension Array {
    func repeated(_ n: Int) -> [Element] { (0..<n).flatMap { _ in self } }
}
