import Foundation

// BREATH-002 Phase B1: the breathing pattern of any technique as data – an ordered list of phase segments. The one
// engine (`BreathSessionEngine`) times every technique from this sequence; there is no technique-specific engine and no
// second clock. BREATH-001 produces exactly its previous values (same phase starts, same sums, same level formulas).

/// One phase of a cycle: duration and the modelled level (0…1) at its start and end. Equal levels = a hold.
public struct BreathSegment: Sendable, Hashable {
    public var phase: BreathPhase
    public var durationMs: Double
    public var fromLevel: Double
    public var toLevel: Double

    public init(phase: BreathPhase, durationMs: Double, fromLevel: Double, toLevel: Double) {
        self.phase = phase
        self.durationMs = durationMs
        self.fromLevel = fromLevel
        self.toLevel = toLevel
    }

    public var isHold: Bool { fromLevel == toLevel }

    /// Level for a progress 0…1. Breathing phases use the cosine ease of the BREATH-001 curve (continuous slope at the
    /// boundaries); a hold stays flat.
    public func level(progress p: Double) -> Double {
        fromLevel + (toLevel - fromLevel) * BreathCurve.ease(min(1, max(0, p)))
    }
}

/// One full cycle as a sequence of segments. Segments without duration (a hold of 0 s) are dropped: they get no phase
/// start, no announcement and no recorded transition.
public struct BreathSequence: Sendable, Hashable {
    public let segments: [BreathSegment]

    public init(_ segments: [BreathSegment]) {
        self.segments = segments.filter { $0.durationMs > 0 }
    }

    public var phases: [BreathPhase] { segments.map(\.phase) }

    /// Sum of the segment durations, added in order (for BREATH-001 bit-identical to `BreathPattern.cycleMs`).
    public var cycleMs: Double { segments.reduce(0) { $0 + $1.durationMs } }

    /// Offset of segment `index` within the cycle (running sum in order).
    public func startMs(ofSegment index: Int) -> Double {
        segments.prefix(index).reduce(0) { $0 + $1.durationMs }
    }

    /// Sample at any time; times beyond one cycle wrap into the following cycles, negative times are clamped to 0.
    public func sample(atMs t: Double) -> BreathCurveSample {
        let cycle = cycleMs
        guard cycle > 0, let last = segments.indices.last else { return BreathCurveSample(phase: .inhale, phaseProgress: 0, level: 0) }
        var x = max(0, t).truncatingRemainder(dividingBy: cycle)
        if x < 0 { x = 0 }
        // The first segment whose end lies after x; the last one takes the rest (same rule as the BREATH-001 curve).
        var index = 0
        var start = 0.0
        while index < last, x >= start + segments[index].durationMs {
            start += segments[index].durationMs
            index += 1
        }
        let segment = segments[index]
        let p = min(1, max(0, (x - start) / segment.durationMs))
        return BreathCurveSample(phase: segment.phase, phaseProgress: p, level: segment.level(progress: p))
    }
}

extension BreathPattern {
    /// The physiological sigh as a sequence: INHALE 0 → inhaleLevel, TOP_UP → 1, EXHALE → 0 (no hold).
    public var sequence: BreathSequence {
        BreathSequence([
            BreathSegment(phase: .inhale, durationMs: inhaleMs, fromLevel: 0, toLevel: inhaleLevel),
            BreathSegment(phase: .topUp, durationMs: topUpMs, fromLevel: inhaleLevel, toLevel: 1),
            BreathSegment(phase: .exhale, durationMs: exhaleMs, fromLevel: 1, toLevel: 0),
        ])
    }
}
