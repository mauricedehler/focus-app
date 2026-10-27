import Foundation
import CoreGraphics
import Testing
@testable import FocusCore

/// BREATH-001 Phase C2: curve geometry, per-frame presentation and labels from the engine frame, reduce motion,
/// display timing and frame statistics.
@Suite struct BreathCurvePresentationTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    static let rect = CGRect(x: 20, y: 34, width: 350, height: 180)
    static let layout = BreathCurveLayout(pattern: .designDefault, rect: rect)

    private func run(_ c: BreathModeConfiguration) throws -> BreathSessionRun {
        var r = BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: Self.t0)
        try r.start(at: Self.t0)
        return r
    }

    /// Simulated display link: frames at `hz` with targetTimestamp = callback + lead (or late callbacks when `late`).
    @discardableResult
    private func drive(_ r: inout BreathSessionRun, from: Double, to: Double, hz: Double, late: Bool = false,
                       each: (BreathFrame) -> Void = { _ in }) -> [BreathEngineEvent] {
        let step = 1000 / hz
        var events: [BreathEngineEvent] = []
        var t = from
        while t <= to + 1e-9 && !r.isEnded {
            let timing = PresentationTiming(callbackMs: late ? t + 2 : t - step / 2, targetTimestampMs: t, frameDurationMs: step)
            events += r.advance(toMs: t, at: Self.t0.addingTimeInterval(t / 1000), presentation: timing)
            each(r.frame(atMs: t))
            t += step
        }
        return events
    }

    // MARK: Curve position in all three phases

    @Test func curvePositionsMarkTheThreePhases() {
        let l = Self.layout, r = Self.rect
        let start = l.point(atCycleMs: 0), inhaleEnd = l.point(atCycleMs: 2000), peak = l.point(atCycleMs: 2800), end = l.point(atCycleMs: 8800)
        #expect(start == CGPoint(x: r.minX, y: r.maxY) && end == CGPoint(x: r.maxX, y: r.maxY))
        #expect(abs(inhaleEnd.x - (r.minX + r.width * 2000 / 8800)) < 1e-9 && abs(inhaleEnd.y - (r.maxY - r.height * 0.8)) < 1e-9)
        #expect(abs(peak.y - r.minY) < 1e-9)                                  // top of the small top-up rise
        // Two rises of different size and steepness, then a long fall – not a sine.
        let firstRise = start.y - inhaleEnd.y, secondRise = inhaleEnd.y - peak.y
        #expect(firstRise > 3 * secondRise && secondRise > 0)
        #expect(end.x - peak.x > 2 * (peak.x - start.x))                       // the fall takes more than twice as long
        #expect(l.samples.count == 480 && zip(l.samples, l.samples.dropFirst()).allSatisfy { $0.x < $1.x })
        #expect(l.x(atCycleMs: 2000) == inhaleEnd.x && l.x(atCycleMs: 2800) == peak.x)
    }

    @Test func progressLineEndsExactlyAtTheDot() {
        let l = Self.layout
        #expect(l.progressPoints(upToCycleMs: 0).isEmpty)
        for ms in [500.0, 2000, 2400, 5000, 8800] {
            let p = l.progressPoints(upToCycleMs: ms)
            #expect(p.first == l.point(atCycleMs: 0) && p.last == l.point(atCycleMs: ms))
            #expect(zip(p, p.dropFirst()).allSatisfy { $0.x <= $1.x + 1e-9 })
        }
        #expect(l.points(of: .topUp).first == l.point(atCycleMs: 2000) && l.points(of: .topUp).last == l.point(atCycleMs: 2800))
    }

    // MARK: Synchronisation with the engine

    @Test func presentationFollowsTheEngineFrame() throws {
        var r = try run(.quickReset(.init(cycles: 3)))
        let pattern = BreathPattern.designDefault
        func p(_ ms: Double) -> BreathCurvePresentation { BreathCurvePresentation(frame: r.frame(atMs: ms), pattern: pattern, style: .animated) }
        drive(&r, from: 0, to: 1000, hz: 60)
        #expect(p(1000).showsDot == false && p(1000).dimmed && p(1000).cycleMs == nil)          // preparation: no dot
        drive(&r, from: 1000, to: 3000 + 2400, hz: 60)
        let topUp = p(3000 + 2400)
        #expect(topUp.phase == .topUp && topUp.showsDot && !topUp.dimmed && abs(topUp.cycleMs! - 2400) < 1e-6 && topUp.progressMs == topUp.cycleMs)
        // Cycle boundary: the next cycle starts at the curve start – no jump, no extra cycle.
        drive(&r, from: 3000 + 2400, to: 3000 + 8800, hz: 60)
        let boundary = r.frame(atMs: 3000 + 8800)
        #expect(boundary.cycle == 2 && boundary.completedCycles == 1)
        #expect(abs(p(3000 + 8800).cycleMs!) < 1e-6 && p(3000 + 8800).phase == .inhale)
        // Regular end: the dot rests at the end of the last exhale.
        drive(&r, from: 3000 + 8800, to: 40_000, hz: 60)
        let end = BreathCurvePresentation(frame: r.frame(atMs: 40_000), pattern: pattern, style: .animated)
        #expect(r.state == .completed && end.cycleMs == pattern.cycleMs && end.showsDot)
    }

    @Test func cycleTransitionsStaySynchronousAtSixtyAndHundredTwentyHertz() throws {
        for hz in [60.0, 120.0] {
            var r = try run(.quickReset(.init(cycles: 3)))
            var phases: [BreathPhase] = [], cycles: [Int] = []
            let config = r.configuration
            drive(&r, from: 0, to: 40_000, hz: hz) { f in
                let labels = BreathSessionLabels(frame: f, configuration: config)
                let curve = BreathCurvePresentation(frame: f, pattern: .designDefault, style: .animated)
                #expect(labels.phase == curve.phase)                          // label and curve from the same frame
                if let ph = labels.phase, phases.last != ph { phases.append(ph) }
                if let c = f.cycle, cycles.last != c, f.countdown == nil { cycles.append(c) }
            }
            #expect(phases == Array(repeating: [BreathPhase.inhale, .topUp, .exhale], count: 3).flatMap { $0 }, "\(hz) Hz")
            #expect(cycles == [1, 2, 3] && r.record?.completedCycles == 3 && r.record?.phaseTransitions.count == 9)
        }
    }

    @Test func pauseFreezesTheDrawingAndResumeContinuesAtTheSamePosition() throws {
        var r = try run(.dailyRegulation(.init()))
        drive(&r, from: 0, to: 3000 + 4000, hz: 120)
        let before = BreathCurvePresentation(frame: r.frame(atMs: 7000), pattern: .designDefault, style: .animated)
        r.pause(atMs: 7000, reason: .appBackgrounded, at: Self.t0)
        let paused = BreathCurvePresentation(frame: r.frame(atMs: 60_000), pattern: .designDefault, style: .animated)
        #expect(paused.dimmed && paused.cycleMs == before.cycleMs && paused.phase == before.phase)
        r.resume(atMs: 60_000, at: Self.t0)
        let resumed = BreathCurvePresentation(frame: r.frame(atMs: 60_000), pattern: .designDefault, style: .animated)
        #expect(!resumed.dimmed && resumed.cycleMs == before.cycleMs)
        drive(&r, from: 60_000, to: 60_500, hz: 120)
        // Frame statistics: the 53 s pause is no frame interval.
        let stats = try #require(r.record?.rendering ?? { r.pause(atMs: 60_500, reason: .userPaused, at: Self.t0); return r.record?.rendering }())
        #expect((stats.maxIntervalMs ?? 0) < 20)
    }

    @Test func droppedFramesNeverCreateWrongPhasesOrExtraCycles() throws {
        var r = try run(.quickReset(.init(cycles: 2)))
        var t = 0.0, k = 0
        while !r.isEnded && t < 60_000 {
            let timing = PresentationTiming(callbackMs: t - 3, targetTimestampMs: t, frameDurationMs: 8.33)
            _ = r.advance(toMs: t, at: Self.t0, presentation: timing)
            k += 1
            t += k % 23 == 0 ? 900 : 8.33                                      // regular long gaps (dropped frames)
        }
        let rec = try #require(r.record)
        #expect(rec.completedCycles == 2 && rec.phaseTransitions.map(\.phase) == [.inhale, .topUp, .exhale, .inhale, .topUp, .exhale])
        #expect((rec.rendering?.longIntervals ?? 0) > 0)                       // visible in the technical summary
    }

    // MARK: Reduce motion

    @Test func reduceMotionShowsAStaticCurveWithTheCurrentPhase() throws {
        var r = try run(.quickReset(.init(cycles: 1)))
        var highlighted: [BreathPhase] = []
        let config = r.configuration
        drive(&r, from: 0, to: 15_000, hz: 60) { f in
            let p = BreathCurvePresentation(frame: f, pattern: .designDefault, style: .reducedMotion)
            #expect(!p.showsDot && p.progressMs == nil)                       // nothing moves continuously
            if let h = p.highlightedPhase, highlighted.last != h { highlighted.append(h) }
            #expect(BreathSessionLabels(frame: f, configuration: config).phase == p.highlightedPhase)
        }
        #expect(highlighted == [.inhale, .topUp, .exhale] && r.state == .completed)
    }

    // MARK: Labels

    @Test func quickResetShowsTheCycleFromTheEngine() throws {
        var r = try run(.quickReset(.init(cycles: 3)))
        var texts: [String] = []
        let config = r.configuration
        drive(&r, from: 0, to: 40_000, hz: 60) { f in
            let l = BreathSessionLabels(frame: f, configuration: config)
            if let c = l.cycleText, texts.last != c { texts.append(c) }
            #expect(l.targetText == nil && l.finishingNote == nil)
        }
        #expect(texts == ["Zyklus 1 von 3", "Zyklus 2 von 3", "Zyklus 3 von 3"])
        #expect(BreathSessionLabels(frame: r.frame(atMs: 5000), configuration: r.configuration).phaseWord == nil
            || PhysiologicalSigh.phases.map { BreathTexts.phaseName($0).uppercased() } == ["EINATMEN", "NACHATMEN", "AUSATMEN"])
    }

    @Test func dailyRegulationKeepsTheTargetAndExplainsTheLastCycle() throws {
        var r = try run(.dailyRegulation(.init()))
        var notesBefore = 0, notesAfter = 0, maxProgress = 0.0
        let config = r.configuration
        drive(&r, from: 0, to: 320_000, hz: 30) { f in
            let l = BreathSessionLabels(frame: f, configuration: config)
            #expect(l.targetText == "Trainingsziel: 5:00 Min" && l.cycleText == nil)   // the chosen target never changes
            if l.finishingNote != nil { if f.trainingMs < 300_000 { notesBefore += 1 } else { notesAfter += 1 } }
            maxProgress = max(maxProgress, l.targetProgress ?? 0)
        }
        #expect(notesBefore == 0 && notesAfter > 0 && maxProgress == 1)
        #expect(BreathTexts.finishingNote == "Letzten Atemzyklus vollständig beenden.")
        let end = BreathSessionLabels(frame: r.frame(atMs: 400_000), configuration: r.configuration)
        #expect(r.state == .completed && end.finishingNote == nil && r.record?.activeTrainingMs == 308_000)
    }

    // MARK: Timing record

    @Test func phaseChangesCarryTheDisplayTimingOfTheirFrame() throws {
        var r = try run(.quickReset(.init(cycles: 2)))
        r.preferredFramesPerSecond = 120
        drive(&r, from: 0, to: 25_000, hz: 120)
        let rec = try #require(r.record)
        #expect(rec.phaseTransitions.count == 6 && rec.phaseTransitions.allSatisfy { $0.presentation != nil })
        for t in rec.phaseTransitions {
            let p = try #require(t.presentation)
            #expect(t.detectedTrainingMs >= t.plannedTrainingMs - 1e-6)          // detected in the first frame at or after
            #expect(p.callbackMs < p.targetTimestampMs && !p.callbackAfterTarget)
            #expect(p.estimateMethod == .targetTimestamp)                       // an estimate from the prediction, labelled
        }
        let stats = try #require(rec.rendering)
        #expect(stats.preferredFramesPerSecond == 120 && abs((stats.medianIntervalMs ?? 0) - 1000.0 / 120) < 0.01)
        #expect(stats.lateCallbacks == 0 && stats.longIntervals == 0)
        // Nothing is stored as an "actual" / measured on-screen time.
        let labels = Mirror(reflecting: rec.phaseTransitions[0]).children.compactMap(\.label)
            + Mirror(reflecting: try #require(rec.phaseTransitions[0].presentation)).children.compactMap(\.label)
        #expect(!labels.contains { $0.lowercased().contains("actual") || $0.lowercased().contains("photon") })
    }

    @Test func lateCallbacksAreEstimatedNotMeasured() throws {
        var r = try run(.quickReset(.init()))
        drive(&r, from: 0, to: 12_000, hz: 60, late: true)
        let rec = try #require(r.record)
        #expect(rec.phaseTransitions.allSatisfy { $0.presentation?.estimateMethod == .nextFrameAfterLateCallback })
        #expect((rec.rendering?.lateCallbacks ?? 0) > 0)
    }

    @Test func oldSessionsWithoutRenderingStillDecode() throws {
        var r = try run(.quickReset(.init()))
        drive(&r, from: 0, to: 12_000, hz: 60)
        let data = try FocusJSON.encoder().encode(r.session)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var breath = try #require(json["breathwork"] as? [String: Any])
        breath.removeValue(forKey: "rendering")
        json["breathwork"] = breath
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(back.breathwork?.rendering == nil && back.breathwork?.completedCycles == 1 && back.schemaVersion == 3)
    }

    // MARK: UI wiring (source checks)

    @Test func viewAndControllerUseOneTimeBaseAndAccessibleCues() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        func text(_ p: String) throws -> String { try String(contentsOf: root.appendingPathComponent(p), encoding: .utf8) }
        let controller = try text("Sources/FocusUI/Breathwork/BreathworkSessionController.swift")
        #expect(controller.contains("CAFrameRateRange(minimum: 60, maximum: max(60, fps), preferred: fps)"))
        #expect(controller.contains("run.advance(toMs: targetMs, at: .now, presentation: timing)"))
        #expect(controller.contains("UIAccessibility.isReduceMotionEnabled ? .reducedMotion : .animated"))
        #expect(controller.contains(".accessibilitySpeechQueueAnnouncement: false"))           // cues never queue up
        #expect(BreathPhase.allCases.allSatisfy { BreathTexts.spokenCue($0).split(separator: " ").count == 1 })
        let view = try text("Sources/FocusUI/Breathwork/BreathCurveView.swift")
        #expect(view.contains("CATransaction.setDisableActions(true)") && view.contains("UIColor(FocusColor.warmGold)"))
        #expect(view.contains("BreathCurveLayout(pattern: pattern, rect: rect)"))
        for code in [controller, view, try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")] {
            for forbidden in ["withAnimation", "Timer.", "TimelineView", "repeatForever", "CABasicAnimation"] {
                #expect(!code.contains(forbidden), "forbidden: \(forbidden)")
            }
        }
    }
}
