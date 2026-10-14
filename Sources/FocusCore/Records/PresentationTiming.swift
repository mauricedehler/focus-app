import Foundation

/// How `PresentationTiming.estimatedDisplayMs` was derived.
public enum PresentationEstimateMethod: String, Codable, Sendable, CaseIterable {
    /// Callback ran before its `targetTimestamp`: estimate = `targetTimestamp`
    /// (the system-predicted display time of the frame being prepared).
    case targetTimestamp
    /// Callback ran after its `targetTimestamp`, so that frame was already being shown.
    /// Estimate = first frame boundary after the callback, extrapolated as
    /// `targetTimestamp + n × frameDuration`. An assumption, not an observation.
    case nextFrameAfterLateCallback
    /// Callback ran after `targetTimestamp` but the frame duration was unknown:
    /// estimate left at `targetTimestamp` and therefore likely too early.
    case lateCallbackUnadjusted
    /// Synthetic timing from tests or simulations (no display involved).
    case simulated
}

/// Timing of one visual change (stimulus shown or hidden), with three explicitly separated kinds of value:
///
/// - **measured** — `callbackMs`: host time (`CACurrentMediaTime`) read inside the display-link
///   callback immediately before the layer change was issued.
/// - **system-predicted** — `targetTimestampMs`: `CADisplayLink.targetTimestamp` of that callback.
/// - **estimated** — `estimatedDisplayMs`: our best estimate of when the frame containing the change
///   was displayed. It is *not* a measured pixel/photon onset; display pipeline latency is unknown.
///
/// All values are session milliseconds (`SessionClock`).
public struct PresentationTiming: Codable, Sendable, Hashable {
    public let callbackMs: Double
    public let targetTimestampMs: Double
    /// Nominal frame duration announced at the callback (`targetTimestamp − timestamp`); nil if unknown.
    public let frameDurationMs: Double?
    /// True when `callbackMs` lies after the callback's own `targetTimestamp` (stored explicitly for export).
    public let callbackAfterTarget: Bool
    public let estimatedDisplayMs: Double
    public let estimateMethod: PresentationEstimateMethod

    /// Derives the estimate from a real display-link callback.
    public init(callbackMs: Double, targetTimestampMs: Double, frameDurationMs: Double?) {
        self.callbackMs = callbackMs
        self.targetTimestampMs = targetTimestampMs
        self.frameDurationMs = frameDurationMs
        let late = callbackMs > targetTimestampMs
        self.callbackAfterTarget = late
        if !late {
            estimatedDisplayMs = targetTimestampMs
            estimateMethod = .targetTimestamp
        } else if let frame = frameDurationMs, frame > 0 {
            let framesLate = ((callbackMs - targetTimestampMs) / frame).rounded(.down) + 1
            estimatedDisplayMs = targetTimestampMs + framesLate * frame
            estimateMethod = .nextFrameAfterLateCallback
        } else {
            estimatedDisplayMs = targetTimestampMs
            estimateMethod = .lateCallbackUnadjusted
        }
    }

    private init(simulatedDisplayMs: Double) {
        callbackMs = simulatedDisplayMs
        targetTimestampMs = simulatedDisplayMs
        frameDurationMs = nil
        callbackAfterTarget = false
        estimatedDisplayMs = simulatedDisplayMs
        estimateMethod = .simulated
    }

    /// Synthetic presentation for tests/simulation: all three values equal, method `.simulated`.
    public static func simulated(displayAtMs: Double) -> PresentationTiming {
        PresentationTiming(simulatedDisplayMs: displayAtMs)
    }

    /// targetTimestamp − callback; positive = callback ran ahead of the predicted frame time.
    public var callbackLeadMs: Double { targetTimestampMs - callbackMs }
}
