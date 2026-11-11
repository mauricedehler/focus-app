import Foundation

/// When a tab root may push its next page (11.11.2026, revised). A push while the pop back to the root is still
/// animating breaks the navigation stack (router path and UIKit stack disagree: black page, dead back button). The path
/// is already empty when the pop *starts*, so the root waits until the pop has really ended.
///
/// State machine: `idle` → (back navigation) → `popping` → (confirmed end, or a time limit) → `idle`.
/// - The end is confirmed by UIKit's transition coordinator of the navigation controller (`transitionFinished`);
///   each pop has its own number, so a duplicate or late confirmation of an earlier pop changes nothing.
/// - Without a coordinator (no animation found) a conservative fallback of 0.7 s applies.
/// - With a coordinator that never reports (should not happen) a safety limit releases the root after 1.5 s, so no
///   tab switch or cancelled gesture can lock the navigation for good.
/// Pure logic on a monotonic clock (seconds); the view supplies the times and the confirmations.
public struct RootNavigationGate: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case idle
        /// A pop back to the root is running: its number, its start, and whether a completion signal is expected.
        case popping(id: Int, since: TimeInterval, confirmationExpected: Bool)
    }

    /// Release without a completion signal: longer than the measured pop (0.46–0.51 s on the simulator).
    public static let fallbackSeconds: TimeInterval = 0.7
    /// Release if an expected completion signal never arrives.
    public static let confirmationTimeoutSeconds: TimeInterval = 1.5

    public private(set) var phase: Phase = .idle
    private var lastPopId = 0

    public init() {}

    /// The gate's clock: monotonic seconds since boot (never wall-clock time, so clock changes cannot open or hold it).
    public static func monotonicNow() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// Records a real back navigation only: the root's stack went from pages to none. Returns the new pop's number, or nil
    /// when nothing was recorded (opening a page, a deeper push, a stack that stays empty).
    @discardableResult
    public mutating func stackChanged(wasEmpty: Bool, isEmpty: Bool, at now: TimeInterval) -> Int? {
        guard !wasEmpty && isEmpty else { return nil }
        lastPopId += 1
        phase = .popping(id: lastPopId, since: now, confirmationExpected: false)
        return lastPopId
    }

    /// The navigation controller has a transition coordinator for this pop: its end will be reported.
    public mutating func confirmationExpected(for id: Int) {
        guard case .popping(id, let since, _) = phase else { return }
        phase = .popping(id: id, since: since, confirmationExpected: true)
    }

    /// The pop with this number has ended. A late or repeated report of an earlier pop is ignored.
    public mutating func transitionFinished(id: Int) {
        guard case .popping(id, _, _) = phase else { return }
        phase = .idle
    }

    /// Whether a push from the root is safe now: the stack is empty and no pop is still running.
    public func allowsPush(stackIsEmpty: Bool, now: TimeInterval) -> Bool {
        guard stackIsEmpty else { return false }
        switch phase {
        case .idle:
            return true
        case .popping(_, let since, let expected):
            return now - since >= (expected ? Self.confirmationTimeoutSeconds : Self.fallbackSeconds)
        }
    }
}
