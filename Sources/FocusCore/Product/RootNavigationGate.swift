import Foundation

/// When a tab root may push its next page (11.11.2026). A push while the pop back to the root is still animating breaks
/// the navigation stack: the path is already empty when the pop *starts*, so a card tapped during the back animation
/// was pushed into the running transition – the pushed page stayed black and its back button stopped working. The root
/// therefore waits until the pop transition has settled. Pure timing logic on a monotonic clock (seconds).
public struct RootNavigationGate: Equatable, Sendable {
    /// Longer than the system's pop transition (≈ 0.35 s), short enough not to be felt as a delay.
    public static let settleSeconds: TimeInterval = 0.5

    /// Monotonic time at which the root was last uncovered (its stack became empty); nil before the first pop.
    public private(set) var uncoveredAt: TimeInterval?

    public init(uncoveredAt: TimeInterval? = nil) { self.uncoveredAt = uncoveredAt }

    /// The gate's clock: monotonic seconds since boot (never wall-clock time, so clock changes cannot open or hold it).
    public static func monotonicNow() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// Records a real back navigation only: the root's stack went from pages to none. Opening a page, the first
    /// appearance and a stack that stays empty leave the gate as it is.
    public mutating func stackChanged(wasEmpty: Bool, isEmpty: Bool, at now: TimeInterval) {
        if !wasEmpty && isEmpty { rootUncovered(at: now) }
    }

    /// Call when the root's stack becomes empty (a pop back to the root has started).
    public mutating func rootUncovered(at now: TimeInterval) { uncoveredAt = now }

    /// Whether a push from the root is safe now: the stack is empty and no pop transition is still running.
    public func allowsPush(stackIsEmpty: Bool, now: TimeInterval) -> Bool {
        guard stackIsEmpty else { return false }
        guard let uncoveredAt else { return true }
        return now - uncoveredAt >= Self.settleSeconds
    }
}
