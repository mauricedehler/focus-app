import Foundation

/// Source of monotonic host time in seconds. Must never jump with wall-clock changes.
public protocol MonotonicTimeSource: Sendable {
    func nowSeconds() -> Double
}

/// `ProcessInfo.systemUptime` — seconds since boot, monotonic, paused while the device sleeps.
/// Same time base as `CACurrentMediaTime()`, `CADisplayLink.timestamp/targetTimestamp`
/// and `UITouch.timestamp`, so display and touch timestamps can be compared directly.
public struct SystemUptimeTimeSource: MonotonicTimeSource {
    public init() {}
    public func nowSeconds() -> Double { ProcessInfo.processInfo.systemUptime }
}

/// Deterministic time source for tests and simulations.
public final class ManualTimeSource: MonotonicTimeSource, @unchecked Sendable {
    private let lock = NSLock()
    private var seconds: Double

    public init(seconds: Double = 0) { self.seconds = seconds }

    public func nowSeconds() -> Double { lock.withLock { seconds } }
    public func advance(byMs ms: Double) { lock.withLock { seconds += ms / 1000 } }
}

/// Converts host time (seconds) into session time (milliseconds since session start).
/// All trial timestamps are session ms, so they stay small, readable and device-independent.
public struct SessionClock: Sendable, Hashable {
    /// Host time (seconds) that corresponds to session time 0.
    public let originSeconds: Double

    public init(originSeconds: Double) { self.originSeconds = originSeconds }

    /// Starts a session clock at the current instant of `source`.
    public static func start(using source: some MonotonicTimeSource) -> SessionClock {
        SessionClock(originSeconds: source.nowSeconds())
    }

    public func sessionMs(fromHostSeconds seconds: Double) -> Double { (seconds - originSeconds) * 1000 }
    public func hostSeconds(fromSessionMs ms: Double) -> Double { originSeconds + ms / 1000 }
    public func nowMs(using source: some MonotonicTimeSource) -> Double { sessionMs(fromHostSeconds: source.nowSeconds()) }
}
