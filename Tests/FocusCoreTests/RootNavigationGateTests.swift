import Foundation
import Testing
@testable import FocusCore

/// A tab root never pushes into a running pop transition (11.11.2026: black page after a quick back-and-open in Breathwork).
@Suite struct RootNavigationGateTests {
    private var breathworkPage: String {
        get throws {
            let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            return try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Breathwork/BreathworkHomeView.swift"), encoding: .utf8)
        }
    }

    @Test func beforeAnyBackNavigationAnEmptyStackPushesImmediately() {
        let gate = RootNavigationGate()
        #expect(gate.allowsPush(stackIsEmpty: true, now: 10))
        // A page is already open (double tap during the push): no second page.
        #expect(!gate.allowsPush(stackIsEmpty: false, now: 10))
    }

    @Test func aTapDuringTheBackAnimationIsIgnored() {
        var gate = RootNavigationGate()
        gate.stackChanged(wasEmpty: false, isEmpty: true, at: 100)
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 100.024))   // the 24 ms of the reproduced bug
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 100.35))
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 100 + RootNavigationGate.settleSeconds - 0.001))
        // Once the transition has settled, the card opens as usual.
        #expect(gate.allowsPush(stackIsEmpty: true, now: 100 + RootNavigationGate.settleSeconds))
        #expect(gate.allowsPush(stackIsEmpty: true, now: 103))
    }

    @Test func onlyARealBackNavigationArmsTheGate() {
        var gate = RootNavigationGate()
        // Opening a page (empty → pages) and a deeper push (pages → pages) never arm it.
        gate.stackChanged(wasEmpty: true, isEmpty: false, at: 50)
        gate.stackChanged(wasEmpty: false, isEmpty: false, at: 51)
        #expect(gate.uncoveredAt == nil)
        // A stack that was and stays empty (e.g. a tab switch elsewhere) leaves it untouched.
        gate.stackChanged(wasEmpty: true, isEmpty: true, at: 52)
        #expect(gate.uncoveredAt == nil && gate.allowsPush(stackIsEmpty: true, now: 52))
        // Back to the root (pages → empty) arms it.
        gate.stackChanged(wasEmpty: false, isEmpty: true, at: 60)
        #expect(gate.uncoveredAt == 60 && !gate.allowsPush(stackIsEmpty: true, now: 60.1))
    }

    @Test func reopeningTheSameAreaWorksAfterEveryBackNavigation() {
        var gate = RootNavigationGate()
        var t: TimeInterval = 0
        for _ in 0..<5 {
            #expect(gate.allowsPush(stackIsEmpty: true, now: t))          // open
            gate.stackChanged(wasEmpty: true, isEmpty: false, at: t)
            t += 2
            gate.stackChanged(wasEmpty: false, isEmpty: true, at: t)     // back
            #expect(!gate.allowsPush(stackIsEmpty: true, now: t + 0.2))  // too quick: ignored
            t += 0.6
        }
    }

    @Test func theSettleTimeIsShortAndLongerThanThePop() {
        #expect(RootNavigationGate.settleSeconds > 0.35 && RootNavigationGate.settleSeconds <= 0.5)
        // Monotonic clock: seconds since boot, never `Date()`.
        let a = RootNavigationGate.monotonicNow(), b = RootNavigationGate.monotonicNow()
        #expect(b >= a && a > 0)
    }

    @Test func breathworkUsesTheGateOnItsOwnStackOnly() throws {
        let p = try breathworkPage
        #expect(p.contains("guard gate.allowsPush(stackIsEmpty: router.path.isEmpty, now: RootNavigationGate.monotonicNow()) else { return }"))
        #expect(p.contains(".onChange(of: router.paths[.breathwork]?.isEmpty ?? true) { wasEmpty, isEmpty in")
                && p.contains("gate.stackChanged(wasEmpty: wasEmpty, isEmpty: isEmpty, at: RootNavigationGate.monotonicNow())"))
        // Every Breathwork entry goes through the gate – cards, links and the "Zuletzt genutzt" shortcut.
        #expect(p.contains("navigate { router.show(BreathworkStart.route(mode)) }"))
        #expect(!p.contains("systemUptime") && !p.contains("Logger(") && !p.contains("print("))
    }

    @Test func noOtherAreaUsesTheGate() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let ui = root.appendingPathComponent("Sources/FocusUI")
        let files = FileManager.default.enumerator(at: ui, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        let users = try files.filter { try String(contentsOf: $0, encoding: .utf8).contains("RootNavigationGate") }.map(\.lastPathComponent)
        #expect(users == ["BreathworkHomeView.swift"])
        // The router itself stays unchanged: no global lock that could hold back flows replacing a page.
        #expect(!(try String(contentsOf: ui.appendingPathComponent("Navigation/AppRouter.swift"), encoding: .utf8)).contains("RootNavigationGate"))
    }
}
