import Foundation
import CoreGraphics

// BREATH-002 Phase B3: what the breathing square shows in one display frame – derived only from the engine's frame
// (`BreathFrame`, one active time base). Dot position, schematic fill, phase countdown, highlighted / completed /
// skipped sides: one pure function, no clock of its own, no animation. The fill is a schematic guide, never a measured
// lung volume.

public struct BoxSquarePresentation: Sendable, Equatable {
    public typealias Style = BreathCurvePresentation.Style

    public let style: Style
    /// Current phase; nil before the training starts.
    public let phase: BreathPhase?
    /// Dot in the unit square (origin top left, y down); nil before the start and with Reduce Motion.
    public let dot: CGPoint?
    /// Schematic fill 0…1 (0 = bottom, 1 = top); nil before the start and with Reduce Motion (no animated fill).
    public let fillLevel: Double?
    /// Side drawn as the current one (every style, during the training).
    public let highlightedSide: BreathPhase?
    /// Sides already done in the current cycle (faint).
    public let completedSides: Set<BreathPhase>
    /// Holds of 0 s: not part of the pattern (drawn dashed, never highlighted).
    public let skippedSides: Set<BreathPhase>
    /// Whole seconds left in the current phase (4 … 1); nil outside the training.
    public let countdownSeconds: Int?
    /// Preparation or pause: the whole figure is dimmed.
    public let dimmed: Bool

    public init(frame f: BreathFrame, pattern: BoxPattern, style: Style) {
        self.style = style
        let started = f.sample != nil && f.countdown == nil
        let sample = started ? f.sample : nil
        phase = sample?.phase
        skippedSides = Set(BoxBreathing.allPhases.filter { pattern.durationMs($0) == 0 })
        dimmed = !started || f.stage == .paused
        highlightedSide = phase
        let skipped = skippedSides
        completedSides = phase.map { current in
            Set(BoxBreathing.allPhases.prefix { $0 != current }.filter { !skipped.contains($0) })
        } ?? []
        if let s = sample, f.stage != .finished {
            countdownSeconds = Self.secondsLeft(phase: s.phase, progress: s.phaseProgress, pattern: pattern)
        } else {
            countdownSeconds = nil
        }
        switch (style, sample) {
        case (.animated, .some(let s)):
            dot = Self.point(phase: s.phase, progress: s.phaseProgress, level: s.level)
            fillLevel = s.level
        default:
            dot = nil
            fillLevel = nil
        }
    }

    /// Clockwise from the bottom left: INHALE up the left side, HOLD_FULL along the top, EXHALE down the right side,
    /// HOLD_EMPTY back along the bottom. On the vertical sides the dot sits at the height of the schematic fill (same
    /// eased level); on the holds it moves evenly. Every side has the same length – the duration only sets the speed.
    public static func point(phase: BreathPhase, progress p: Double, level: Double) -> CGPoint {
        let p = min(1, max(0, p)), y = 1 - min(1, max(0, level))
        switch phase {
        case .inhale: return CGPoint(x: 0, y: y)
        case .holdFull: return CGPoint(x: p, y: 0)
        case .exhale: return CGPoint(x: 1, y: y)
        case .holdEmpty: return CGPoint(x: 1 - p, y: 1)
        case .topUp: return CGPoint(x: 0, y: y)
        }
    }

    /// Start and end of a side in the unit square.
    public static func side(_ phase: BreathPhase) -> (from: CGPoint, to: CGPoint) {
        switch phase {
        case .inhale, .topUp: (CGPoint(x: 0, y: 1), CGPoint(x: 0, y: 0))
        case .holdFull: (CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0))
        case .exhale: (CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1))
        case .holdEmpty: (CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1))
        }
    }

    /// Whole seconds left in a phase, counted down like a clock: 4 from the phase start, 1 in its last second.
    public static func secondsLeft(phase: BreathPhase, progress: Double, pattern: BoxPattern) -> Int {
        let remaining = pattern.durationMs(phase) * (1 - min(1, max(0, progress)))
        return max(1, Int((remaining / 1000 - 1e-9).rounded(.up)))
    }
}

// MARK: Session layout geometry (B5.1)

/// Size of the breathing square on the session screen, from the available space (points). Portrait: large and central,
/// leaving room for header, phase texts, target and pause button (more with accessibility text sizes). Landscape
/// (compact height): smaller, on the left, at most half the width – the texts and controls sit next to it.
public enum BoxSessionGeometry {
    public static let maxSide: CGFloat = 340
    public static let minSide: CGFloat = 150

    public static func isLandscape(_ size: CGSize, compactHeight: Bool) -> Bool { compactHeight || size.width > size.height }

    public static func portraitSide(_ size: CGSize, accessibilityText: Bool) -> CGFloat {
        let reserved: CGFloat = accessibilityText ? 420 : 330
        return max(180, min(maxSide, size.width - 32, size.height - reserved))
    }

    public static func landscapeSide(_ size: CGSize) -> CGFloat {
        max(minSide, min(size.height - 64, size.width * 0.5))
    }

    /// Countdown and preparation digits scale with the square, so they always fit inside it.
    public static func countdownPointSize(side: CGFloat) -> CGFloat { side * 0.24 }
    /// Inner padding of the centre text.
    public static func centerInset(side: CGFloat) -> CGFloat { side * 0.16 }
}

// MARK: Cues at a phase start (haptics, VoiceOver)

/// What a phase start triggers. The controller plays exactly these – no cue of its own.
public enum BreathCue: Equatable, Sendable {
    case haptic
    case announcement(String)
}

extension BoxBreathingTexts {
    /// VoiceOver cue at a phase start: short, and the two holds are told apart.
    public static func spokenCue(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen"
        case .holdFull: "Halten nach Einatmen"
        case .exhale: "Ausatmen"
        case .holdEmpty: "Halten nach Ausatmen"
        case .topUp: BreathTexts.spokenCue(.topUp)
        }
    }
}

extension BreathModeConfiguration {
    /// Spoken cue of a phase in this drill (BREATH-001 unchanged: `BreathTexts.spokenCue`).
    public func spokenCue(_ phase: BreathPhase) -> String {
        if drillId == FourSevenEight.drillId { return FourSevenEightTexts.spokenCue(phase) }
        return drillId == BoxBreathing.drillId ? BoxBreathingTexts.spokenCue(phase) : BreathTexts.spokenCue(phase)
    }

    /// Cues of one engine event. Only a phase start has cues, and only in the foreground: never while paused (the engine
    /// emits no events then), never twice on resume (each phase start is emitted once), never in the background, never
    /// for a skipped 0-s hold (it has no phase start). Haptics only when switched on (off by default).
    public func cues(for event: BreathEngineEvent, isForeground: Bool) -> [BreathCue] {
        guard isForeground, case .phaseStarted(let mark) = event else { return [] }
        return (hapticCues ? [.haptic] : []) + [.announcement(spokenCue(mark.phase))]
    }

    /// Whole seconds left in the current phase of a frame (nil outside the training) – the session countdown.
    public func phaseSecondsLeft(_ f: BreathFrame) -> Int? {
        guard let s = f.sample, f.countdown == nil, f.stage == .training || f.stage == .paused else { return nil }
        switch self {
        case .classicBox(let c), .customBox(let c):
            return BoxSquarePresentation.secondsLeft(phase: s.phase, progress: s.phaseProgress, pattern: c.pattern)
        case .fourSevenEight(let c):
            return FourSevenEightTexts.secondsLeft(phase: s.phase, progress: s.phaseProgress, variant: c.variant)
        case .quickReset, .dailyRegulation:
            return nil
        }
    }
}

extension BreathMode {
    /// Name of the drill the mode belongs to.
    public var drillName: String {
        switch drillId {
        case BoxBreathing.drillId: BoxBreathing.name
        case FourSevenEight.drillId: FourSevenEight.name
        default: PhysiologicalSigh.name
        }
    }
}
