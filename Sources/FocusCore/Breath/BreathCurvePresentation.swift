import Foundation
import CoreGraphics

// BREATH-001 Phase C2: what the animated breath curve shows in one display frame – pure and testable. Everything is
// derived from the engine's `BreathFrame` (one time base); the view only draws it. The curve is the modelled
// `BreathCurve` (two rises of different size, one long fall – no sine), never a measurement.

/// One cycle of the breath curve laid out in a concrete rect (points; y grows downwards).
public struct BreathCurveLayout: Sendable, Equatable {
    public let pattern: BreathPattern
    public let rect: CGRect
    /// Samples of one full cycle, evenly spaced in time (used for the track and, as a prefix, for the progress line).
    public let samples: [CGPoint]

    public init(pattern: BreathPattern, rect: CGRect, sampleCount: Int = 480) {
        self.pattern = pattern
        self.rect = rect
        let curve = BreathCurve(pattern: pattern)
        let n = max(2, sampleCount)
        samples = (0..<n).map { i in
            let ms = pattern.cycleMs * Double(i) / Double(n - 1)
            let level = i == n - 1 ? curve.level(.exhale, progress: 1) : curve.level(atMs: ms)
            return Self.point(ms: ms, level: level, pattern: pattern, rect: rect)
        }
    }

    /// Point of the curve at `cycleMs` (0…cycle; values outside are clamped, the end of the exhale is the cycle end).
    public func point(atCycleMs ms: Double) -> CGPoint {
        let t = min(max(0, ms), pattern.cycleMs)
        let curve = BreathCurve(pattern: pattern)
        let level = t >= pattern.cycleMs ? curve.level(.exhale, progress: 1) : curve.level(atMs: t)
        return Self.point(ms: t, level: level, pattern: pattern, rect: rect)
    }

    /// The curve from the cycle start up to `cycleMs` (sample prefix plus the exact end point).
    public func progressPoints(upToCycleMs ms: Double) -> [CGPoint] {
        guard ms > 0 else { return [] }
        let t = min(ms, pattern.cycleMs)
        let k = Int((t / pattern.cycleMs * Double(samples.count - 1)).rounded(.down))
        return Array(samples.prefix(k + 1)) + [point(atCycleMs: t)]
    }

    /// The samples of one phase (for the highlighted phase with reduced motion).
    public func points(of phase: BreathPhase) -> [CGPoint] {
        let start = pattern.startMs(phase), end = start + pattern.durationMs(phase)
        return (0...60).map { point(atCycleMs: start + (end - start) * Double($0) / 60) }
    }

    /// x position of a phase start (phase boundaries are drawn as faint hairlines).
    public func x(atCycleMs ms: Double) -> CGFloat { rect.minX + rect.width * CGFloat(min(max(0, ms), pattern.cycleMs) / pattern.cycleMs) }

    static func point(ms: Double, level: Double, pattern: BreathPattern, rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + rect.width * CGFloat(ms / pattern.cycleMs), y: rect.maxY - rect.height * CGFloat(level))
    }
}

/// What the curve view draws in one frame.
public struct BreathCurvePresentation: Sendable, Equatable {
    public enum Style: Sendable, Equatable {
        /// The dot moves along the curve, the travelled part of the current cycle is highlighted.
        case animated
        /// iOS "Reduce Motion": static curve, the current phase highlighted, no moving dot, no pulsing light.
        case reducedMotion
    }

    public let style: Style
    /// Position inside the current cycle (0…cycle ms); nil before the training starts.
    public let cycleMs: Double?
    public let phase: BreathPhase?
    /// Moving dot (animated style, during the training only).
    public let showsDot: Bool
    /// End of the highlighted line within the cycle (animated style).
    public let progressMs: Double?
    /// Highlighted phase segment (reduced motion).
    public let highlightedPhase: BreathPhase?
    /// The whole drawing is dimmed (preparation, pause).
    public let dimmed: Bool

    public init(frame f: BreathFrame, pattern: BreathPattern, style: Style) {
        self.style = style
        let cycle = pattern.cycleMs
        let started = f.sample != nil && f.countdown == nil
        let finished = f.stage == .finished
        // Cycle position from the same active time; at the regular end the dot rests at the end of the last exhale.
        let position: Double? = started ? (finished ? cycle : f.trainingMs.truncatingRemainder(dividingBy: cycle)) : nil
        cycleMs = position
        phase = started ? f.sample?.phase : nil
        dimmed = !started || f.stage == .paused
        switch style {
        case .animated:
            showsDot = started
            progressMs = position
            highlightedPhase = nil
        case .reducedMotion:
            showsDot = false
            progressMs = nil
            highlightedPhase = phase
        }
    }
}

/// The labels under the curve, from the same frame: phase word, Quick Reset cycle, Daily target and progress.
public struct BreathSessionLabels: Sendable, Equatable {
    /// Current phase; nil during the preparation.
    public let phase: BreathPhase?
    /// "EINATMEN" / "NACHATMEN" / "AUSATMEN"; nil during the preparation.
    public let phaseWord: String?
    /// Quick Reset: "Zyklus 1 von 3".
    public let cycleText: String?
    /// Daily Regulation: "Trainingsziel: 5:00 Min" (always the chosen target, never the slightly longer end).
    public let targetText: String?
    /// Daily Regulation: share of the target time (0…1, capped).
    public let targetProgress: Double?
    /// Daily Regulation after the target: "Letzten Atemzyklus vollständig beenden."
    public let finishingNote: String?

    public init(frame f: BreathFrame, configuration: BreathModeConfiguration) {
        let started = f.sample != nil && f.countdown == nil
        phase = started ? f.sample?.phase : nil
        phaseWord = phase.map { BreathTexts.phaseName($0).uppercased() }
        switch configuration {
        case .quickReset(let c):
            cycleText = started ? f.cycle.map { BreathTexts.cycleProgress($0, of: c.cycles) } : nil
            targetText = nil
            targetProgress = nil
            finishingNote = nil
        case .fourSevenEight(let c):
            cycleText = started ? f.cycle.map { BreathTexts.cycleProgress($0, of: c.cycles) } : nil
            targetText = nil
            targetProgress = nil
            finishingNote = nil
        case .dailyRegulation, .classicBox, .customBox:
            let targetSeconds = configuration.targetDurationSeconds ?? 0
            let targetMs = targetSeconds * 1000
            cycleText = nil
            targetText = BreathTexts.targetText(targetSeconds)
            targetProgress = targetMs > 0 ? min(1, f.trainingMs / targetMs) : nil
            // BREATH-002 has its own wording: the last cycle simply runs to its end (no pressure to finish a hold).
            let note = configuration.drillId == BoxBreathing.drillId ? BoxBreathingTexts.finishingNote : BreathTexts.finishingNote
            finishingNote = started && f.stage != .finished && f.trainingMs >= targetMs ? note : nil
        }
    }
}
