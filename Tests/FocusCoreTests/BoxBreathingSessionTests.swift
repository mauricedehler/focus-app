import Foundation
import CoreGraphics
import Testing
@testable import FocusCore

/// BREATH-002 Phase B3: the animated session on the shared engine – square position, schematic fill, countdown, cues and
/// the session lifecycle, all from one engine frame. UI wiring as source text (FocusUI is not a test target).
@Suite struct BoxBreathingSessionTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func run(_ c: BreathModeConfiguration) -> BreathSessionRun {
        BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: Self.t0)
    }

    private func date(_ ms: Double) -> Date { Self.t0.addingTimeInterval(ms / 1000) }

    @discardableResult
    private func drive(_ r: inout BreathSessionRun, from: Double, to: Double, hz: Double = 60) -> [BreathEngineEvent] {
        var events: [BreathEngineEvent] = []
        var t = from
        while t <= to + 1e-9 {
            events += r.advance(toMs: t, at: date(t))
            if r.isEnded { break }
            t += 1000 / hz
        }
        return events
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Presentation of a running classic session at training ms `ms` (preparation 3 s before).
    private func classic(_ ms: Double, style: BoxSquarePresentation.Style = .animated) -> BoxSquarePresentation {
        var r = run(.classicBox(.classic()))
        try? r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000)
        _ = r.advance(toMs: 3000 + ms, at: date(3000 + ms))
        return BoxSquarePresentation(frame: r.frame(atMs: 3000 + ms), pattern: .classic, style: style)
    }

    private func close(_ a: CGPoint?, _ b: CGPoint, _ tol: CGFloat = 1e-9) -> Bool {
        guard let a else { return false }
        return abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol
    }

    // 1, 2: four phases and their changes

    @Test func fourPhasesInClockwiseOrderWithTheirChanges() {
        let p = [0.0, 4000, 8000, 12_000].map { classic($0 + 1).phase }
        #expect(p == [.inhale, .holdFull, .exhale, .holdEmpty])
        #expect(classic(15_999).phase == .holdEmpty && classic(16_000).phase == .inhale)    // next cycle starts with the inhale
        #expect([0.0, 4000, 8000, 12_000].map { classic($0).highlightedSide } == [.inhale, .holdFull, .exhale, .holdEmpty])
        #expect(classic(9000).completedSides == [.inhale, .holdFull] && classic(17_000).completedSides.isEmpty)
    }

    // 3: square position (corners = phase changes; every side the same length)

    @Test func dotRunsClockwiseAlongTheSquare() {
        #expect(close(classic(0).dot, CGPoint(x: 0, y: 1)))                  // bottom left: start of the inhale
        #expect(close(classic(4000).dot, CGPoint(x: 0, y: 0)))               // top left: hold after the inhale
        #expect(close(classic(6000).dot, CGPoint(x: 0.5, y: 0)))             // half way along the top
        #expect(close(classic(8000).dot, CGPoint(x: 1, y: 0)))               // top right: exhale
        #expect(close(classic(10_000).dot, CGPoint(x: 1, y: 0.5)))           // eased: half way at half time
        #expect(close(classic(12_000).dot, CGPoint(x: 1, y: 1)))             // bottom right: hold after the exhale
        #expect(close(classic(14_000).dot, CGPoint(x: 0.5, y: 1)))
        // The inhale moves up the left side (x = 0), never leaves the square.
        for ms in stride(from: 0.0, to: 16_000, by: 125) {
            let d = classic(ms).dot!
            #expect((0...1).contains(d.x) && (0...1).contains(d.y))
            #expect(d.x == 0 || d.x == 1 || d.y == 0 || d.y == 1)            // always on the outline
        }
        #expect(BoxSquarePresentation.side(.inhale) == (CGPoint(x: 0, y: 1), CGPoint(x: 0, y: 0)))
        #expect(BoxSquarePresentation.side(.holdEmpty) == (CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)))
    }

    // 4: schematic fill

    @Test func fillRisesHoldsFallsAndStaysLow() {
        #expect(classic(0).fillLevel == 0 && classic(4000).fillLevel == 1 && classic(8000).fillLevel == 1 && classic(12_000).fillLevel == 0)
        #expect(abs((classic(2000).fillLevel ?? 0) - 0.5) < 1e-12 && abs((classic(10_000).fillLevel ?? 0) - 0.5) < 1e-12)
        for ms in stride(from: 4000.0, to: 8000, by: 250) { #expect(classic(ms).fillLevel == 1) }
        for ms in stride(from: 12_000.0, to: 16_000, by: 250) { #expect(classic(ms).fillLevel == 0) }
        // Same time base: on the vertical sides the dot sits exactly at the height of the fill.
        for ms in Array(stride(from: 0.0, to: 4000, by: 100)) + Array(stride(from: 8000.0, to: 12_000, by: 100)) {
            let p = classic(ms)
            #expect(abs((p.dot?.y ?? -1) - (1 - CGFloat(p.fillLevel ?? -1))) < 1e-12)
        }
        // Never presented as a measurement.
        let v = try? text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v?.contains("Text(BoxBreathingTexts.figureNote)") == true && BoxBreathingTexts.figureNote.contains("kein gemessenes Atemvolumen"))
    }

    // 5: countdown

    @Test func countdownCountsTheWholeSecondsOfThePhase() {
        #expect([0.0, 999, 1000, 1999, 2000, 3000, 3999].map { classic($0).countdownSeconds } == [4, 4, 3, 3, 2, 1, 1])
        #expect(classic(4000).countdownSeconds == 4 && classic(15_500).countdownSeconds == 1)
        // The controller publishes the same value from the same frame.
        var r = run(.classicBox(.classic()))
        try? r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 5500)
        let f = r.frame(atMs: 3000 + 5500)
        #expect(r.configuration.phaseSecondsLeft(f) == BoxSquarePresentation(frame: f, pattern: .classic, style: .animated).countdownSeconds)
        #expect(r.configuration.phaseSecondsLeft(f) == 3)
        // Preparation: no phase countdown (the preparation countdown is shown instead); BREATH-001 has none.
        #expect(r.configuration.phaseSecondsLeft(r.frame(atMs: 1000)) == nil)
        #expect(BreathModeConfiguration.quickReset(.init()).phaseSecondsLeft(f) == nil)
    }

    // 6: custom durations

    @Test func customDurationsOnlyChangeTheSpeed() {
        let c = BoxBreathingConfiguration.custom(inhaleSeconds: 3, holdFullSeconds: 2, exhaleSeconds: 8, holdEmptySeconds: 5, durationMinutes: 1)
        var r = run(.customBox(c))
        try? r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000)
        func at(_ ms: Double) -> BoxSquarePresentation {
            _ = r.advance(toMs: 3000 + ms, at: date(3000 + ms))
            return BoxSquarePresentation(frame: r.frame(atMs: 3000 + ms), pattern: c.pattern, style: .animated)
        }
        #expect(close(at(3000).dot, CGPoint(x: 0, y: 0)) && close(at(4000).dot, CGPoint(x: 0.5, y: 0)))   // 2 s hold: half at 1 s
        #expect(close(at(5000).dot, CGPoint(x: 1, y: 0)) && close(at(9000).dot, CGPoint(x: 1, y: 0.5)))   // 8 s exhale: half at 4 s
        #expect(close(at(13_000).dot, CGPoint(x: 1, y: 1)) && close(at(15_500).dot, CGPoint(x: 0.5, y: 1)))
        #expect(at(13_000).countdownSeconds == 5 && at(5000).countdownSeconds == 8)
        #expect(c.plannedCycles == 4 && c.pattern.cycleMs == 18_000)          // 1 min → 4 full cycles = 72 s
    }

    // 7: skipped 0-s holds

    @Test func zeroSecondHoldsAreSkippedWithoutAnExtraCycleOrDelay() throws {
        let c = BoxBreathingConfiguration.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 0, durationMinutes: 1)
        var r = run(.customBox(c))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000)
        let p = { (ms: Double) -> BoxSquarePresentation in
            _ = r.advance(toMs: 3000 + ms, at: self.date(3000 + ms))
            return BoxSquarePresentation(frame: r.frame(atMs: 3000 + ms), pattern: c.pattern, style: .animated)
        }
        #expect(p(3999).phase == .inhale && p(4000).phase == .exhale)        // straight from the top left to the exhale
        #expect(close(p(4000).dot, CGPoint(x: 1, y: 0)) && p(4000).skippedSides == [.holdFull, .holdEmpty])
        #expect(p(9999).phase == .exhale && p(10_000).phase == .inhale)      // no time on the skipped bottom side
        #expect(!p(5000).completedSides.contains(.holdFull) && p(5000).highlightedSide == .exhale)
        // Whole session: 6 cycles × 10 s = 60 s, no extra cycle, no hold transition.
        drive(&r, from: 13_000, to: 70_000)
        #expect(r.state == .completed && r.record?.completedCycles == 6 && r.record?.activeTrainingMs == 60_000)
        #expect(r.record?.phaseTransitions.count == 12)
    }

    // 8–13: lifecycle on the shared run

    @Test func pauseFreezesTheSquareAndResumeContinuesWithoutRepeatedPhaseStarts() throws {
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 5000)
        r.pause(atMs: 8000, reason: .userPaused, at: date(8000))
        let paused = BoxSquarePresentation(frame: r.frame(atMs: 30_000), pattern: .classic, style: .animated)
        #expect(paused.dimmed && paused.phase == .holdFull && close(paused.dot, CGPoint(x: 0.25, y: 0), 0.01) && paused.countdownSeconds == 3)
        #expect(r.advance(toMs: 30_000, at: date(30_000)).isEmpty)             // no event, so no haptic and no cue
        r.resume(atMs: 30_000, at: date(30_000))
        let after = drive(&r, from: 30_000, to: 30_000 + 3000)                // until the exhale starts
        let starts = after.compactMap { if case .phaseStarted(let m) = $0 { m.phase } else { nil } }
        #expect(starts == [.exhale])                                          // the hold is not started again
        #expect(r.record?.pauses.count == 1 && r.record?.phaseTransitions.filter { $0.phase == .holdFull }.count == 1)
    }

    @Test func backgroundInterruptionAbortAndCompletionAreStoredOnTheSharedRecord() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("box-b3-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        // Background: pause with its reason, then the regular end – 12 cycles, 192 s active.
        var done = run(.classicBox(.classic()))
        try done.start(at: Self.t0)
        drive(&done, from: 0, to: 3000 + 40_000)
        done.pause(atMs: 43_000, reason: .appBackgrounded, at: date(43_000))
        done.resume(atMs: 55_000, at: date(55_000))
        drive(&done, from: 55_000, to: 55_000 + 160_000, hz: 120)
        #expect(done.state == .completed && done.record?.completedCycles == 12 && done.record?.activeTrainingMs == 192_000)
        #expect(done.record?.pauses.first?.reason == .appBackgrounded && done.session.phase == .completed)
        let end = BoxSquarePresentation(frame: done.frame(atMs: 400_000), pattern: .classic, style: .animated)
        #expect(close(end.dot, CGPoint(x: 0, y: 1), 1e-3) && end.countdownSeconds == nil)     // rests at the start corner
        // Abort: stored as aborted with the full cycles actually done, never as completed.
        var cut = run(.customBox(.custom(inhaleSeconds: 3, holdFullSeconds: 3, exhaleSeconds: 3, holdEmptySeconds: 3, durationMinutes: 2)))
        try cut.start(at: Self.t0)
        drive(&cut, from: 0, to: 3000 + 30_000)
        cut.abort(atMs: 33_000, at: date(33_000))
        #expect(cut.state == .aborted && cut.session.phase != .completed && cut.record?.completedCycles == 2)
        // Saving: both land in the one repository, format v3, read back unchanged.
        try repo.save(done.session)
        try repo.save(cut.session)
        let loaded = try repo.allSessions()
        #expect(loaded.sessions.count == 2 && loaded.unreadable.isEmpty && loaded.sessions.allSatisfy { $0.schemaVersion == 3 })
        #expect(Set(loaded.sessions.map(\.id)) == [done.session.id, cut.session.id])
        #expect(loaded.sessions.first { $0.id == done.session.id } == done.session)
        #expect(BreathHistory.entries(loaded.sessions, mode: .classicBox).count == 1 && BreathHistory.entries(loaded.sessions, mode: .customBox).count == 1)
    }

    // 14, 15: haptics and VoiceOver cues

    @Test func hapticsAreOptionalForegroundOnlyAndOncePerPhaseStart() {
        let mark = BreathPhaseMark(cycle: 1, phase: .holdFull, plannedTrainingMs: 4000)
        let off = BreathModeConfiguration.classicBox(.classic())
        let on = BreathModeConfiguration.classicBox(.classic(hapticCues: true))
        #expect(!BoxBreathingConfiguration.classic().hapticCues)                // off by default
        #expect(off.cues(for: .phaseStarted(mark), isForeground: true) == [.announcement("Halten nach Einatmen")])
        #expect(on.cues(for: .phaseStarted(mark), isForeground: true) == [.haptic, .announcement("Halten nach Einatmen")])
        #expect(on.cues(for: .phaseStarted(mark), isForeground: false).isEmpty)  // background: nothing
        for e in [BreathEngineEvent.cycleCompleted(1), .trainingStarted, .preparationCountdown(2), .finished] {
            #expect(on.cues(for: e, isForeground: true).isEmpty)
        }
        // A whole session: exactly one phase start per phase (48 for Classic), so one impulse each – none twice.
        var r = run(on)
        try? r.start(at: Self.t0)
        let events = drive(&r, from: 0, to: 200_000, hz: 120)
        #expect(events.flatMap { on.cues(for: $0, isForeground: true) }.filter { $0 == .haptic }.count == 48)
        let controller = try? text("Sources/FocusUI/Breathwork/BreathworkSessionController.swift")
        #expect(controller?.contains("configuration.cues(for: event, isForeground: UIApplication.shared.applicationState == .active)") == true
            && controller?.contains("case .haptic: haptics.impactOccurred(); haptics.prepare()") == true)
    }

    @Test func voiceOverCuesTellTheHoldsApartAndSkipZeroSecondPhases() {
        #expect(BoxBreathing.allPhases.map(BoxBreathingTexts.spokenCue) == ["Einatmen", "Halten nach Einatmen", "Ausatmen", "Halten nach Ausatmen"])
        #expect(BoxBreathingTexts.spokenCue(.holdFull) != BoxBreathingTexts.spokenCue(.holdEmpty))
        // BREATH-001 cues unchanged.
        #expect(PhysiologicalSigh.phases.map { BreathModeConfiguration.quickReset(.init()).spokenCue($0) } == PhysiologicalSigh.phases.map(BreathTexts.spokenCue))
        // A skipped hold has no phase start, so no cue.
        let c = BreathModeConfiguration.customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 3, durationMinutes: 1))
        var r = run(c)
        try? r.start(at: Self.t0)
        let spoken = drive(&r, from: 0, to: 80_000).flatMap { c.cues(for: $0, isForeground: true) }
        #expect(!spoken.contains(.announcement("Halten nach Einatmen")) && spoken.contains(.announcement("Halten nach Ausatmen")))
        // No overlap: every cue interrupts the previous one; the centre element names the phase and the seconds.
        let controller = try? text("Sources/FocusUI/Breathwork/BreathworkSessionController.swift")
        #expect(controller?.contains(".accessibilitySpeechQueueAnnouncement: false") == true)
        let v = try? text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(v?.contains("return BoxBreathingTexts.phaseTitle(phase) + seconds") == true && v?.contains(".accessibilityElement(children: .ignore)") == true)
    }

    // 16: Reduce Motion

    @Test func reduceMotionShowsAStaticSquareWithTheCurrentSide() {
        for ms in [0.0, 2000, 5000, 9000, 13_000] {
            let p = classic(ms, style: .reducedMotion)
            #expect(p.dot == nil && p.fillLevel == nil)                          // no moving dot, no animated fill
            #expect(p.highlightedSide == p.phase && p.phase != nil && p.countdownSeconds != nil)
        }
        #expect(classic(9000, style: .reducedMotion).countdownSeconds == 3)
        let view = try? text("Sources/FocusUI/Breathwork/BoxSquareView.swift")
        #expect(view?.contains("path.addLine(to: viewPoint(p.dot ?? s.to))") == true)  // whole side highlighted without a dot
        let controller = try? text("Sources/FocusUI/Breathwork/BreathworkSessionController.swift")
        #expect(controller?.contains("UIAccessibility.isReduceMotionEnabled ? .reducedMotion : .animated") == true
            && controller?.contains("figure.render(f, style: style)") == true)
    }

    // Timing, figure and reachability (source checks)

    @Test func squareUsesTheOneTimeBaseAndNoGold() throws {
        let view = try text("Sources/FocusUI/Breathwork/BoxSquareView.swift")
        #expect(view.hasPrefix("#if canImport(UIKit)") && view.contains("CATransaction.setDisableActions(true)"))
        #expect(view.contains("UIColor(FocusColor.accentPrimary)") && !view.contains("warmGold") && !view.contains("Gold)"))
        #expect(view.contains("BoxSquarePresentation(frame: frame, pattern: pattern, style: style)"))
        let layout = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        for code in [view, layout] {
            for forbidden in ["withAnimation", "Timer.", "Timer(", "TimelineView", "repeatForever", "CABasicAnimation", "CADisplayLink", "Date()",
                              "DispatchQueue.main.asyncAfter", "Task.sleep", "warmGold"] {
                #expect(!code.contains(forbidden), "forbidden: \(forbidden)")
            }
        }
        // One controller, one clock: the display link (callback measured, targetTimestamp predicted) drives every figure.
        let controller = try text("Sources/FocusUI/Breathwork/BreathworkSessionController.swift")
        #expect(controller.contains("run.advance(toMs: targetMs, at: .now, presentation: timing)") && controller.components(separatedBy: "CADisplayLink(").count == 2)
        #expect(controller.contains("protocol BreathFigureView") && !controller.contains("BoxSquareView(") && !controller.contains("BoxSessionLayout"))
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        // V9: the premium square (same BoxSquarePresentation, see PremiumBreathFiguresTests) replaces the B3 square.
        let figure = session.components(separatedBy: "static func figure(")[1].components(separatedBy: "\n    }\n")[0]
        #expect(!figure.contains("#if DEBUG") && figure.contains("PremiumBoxSquareView(pattern: b.pattern)"))
        #expect(session.contains("if c.configuration.drillId == BoxBreathing.drillId { BoxSessionLayout(controller: c) } else { BreathSessionLayout(controller: c) }"))
        #expect(session.contains("router.path = [.neuroDrill(configuration.drillId)]"))
        // B5.2A: public through the catalog; the QC start path stays debug-only (RootView QC block).
        #expect(DrillCatalog.breathworkDrillIds.contains(BoxBreathing.drillId))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case \"xstart\": router.show(.breathSession(boxConfiguration(arg)))"))
    }

    @Test func classicSessionMeetsTheProtocol() throws {
        var r = run(.classicBox(.classic()))
        try r.start(at: Self.t0)
        drive(&r, from: 0, to: 3000 + 200_000, hz: 120)
        let record = try #require(r.record)
        #expect(record.completedCycles == 12 && record.activeTrainingMs == 192_000 && record.phaseTransitions.count == 48)
        // Planned vs detected stay apart; presentation timing is attached by the controller only (nil in tests).
        #expect(record.phaseTransitions.allSatisfy { $0.detectionLagMs >= -1e-6 && $0.presentation == nil })
    }
}
