import Foundation
import Testing
@testable import FocusCore

/// A tab root never pushes into a running pop transition (11.11.2026: black page after a quick back-and-open in
/// Breathwork). Revised: released on the pop's confirmed end (UIKit transition coordinator), 0.7 s fallback without one,
/// 1.5 s safety limit if an expected confirmation never arrives.
@Suite struct RootNavigationGateTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// A gate after a back navigation at t = 100 whose transition coordinator was found.
    private func popping(at t: TimeInterval = 100) -> (RootNavigationGate, Int) {
        var gate = RootNavigationGate()
        let id = gate.stackChanged(wasEmpty: false, isEmpty: true, at: t)!
        gate.confirmationExpected(for: id)
        return (gate, id)
    }

    @Test func beforeAnyBackNavigationAnEmptyStackPushesImmediately() {
        let gate = RootNavigationGate()
        #expect(gate.phase == .idle && gate.allowsPush(stackIsEmpty: true, now: 10))
        // A page is already open (double tap during the push): no second page.
        #expect(!gate.allowsPush(stackIsEmpty: false, now: 10))
    }

    /// The reproduced race: the tap arrives while the pop still runs – at 24 ms, and at 0.505 s (the measured pop takes
    /// 0.46–0.51 s, the former fixed 0.5 s lock had already opened there).
    @Test func noPushWhileThePopRunsEvenAfterTheFormerHalfSecond() {
        let (gate, _) = popping()
        for t in [100.024, 100.35, 100.5, 100.505, 100.51, 101.0, 101.49] {
            #expect(!gate.allowsPush(stackIsEmpty: true, now: t), "t = \(t)")
        }
    }

    @Test func theConfirmedEndReleasesImmediately() {
        var (gate, id) = popping()
        gate.transitionFinished(id: id)
        #expect(gate.phase == .idle && gate.allowsPush(stackIsEmpty: true, now: 100.47))
    }

    @Test func aDuplicateOrLateConfirmationOfAnEarlierPopChangesNothing() {
        var (gate, first) = popping()
        gate.transitionFinished(id: first)
        // The next pop starts; the first pop's confirmation arrives again (duplicate / late).
        let second = gate.stackChanged(wasEmpty: false, isEmpty: true, at: 102)!
        gate.confirmationExpected(for: second)
        gate.transitionFinished(id: first)
        gate.confirmationExpected(for: first)
        #expect(second != first && !gate.allowsPush(stackIsEmpty: true, now: 102.2))
        if case .popping(let id, _, true) = gate.phase { #expect(id == second) } else { Issue.record("still popping \(second)") }
        // Its own confirmation releases it; a repeated one changes nothing more.
        gate.transitionFinished(id: second)
        gate.transitionFinished(id: second)
        #expect(gate.phase == .idle && gate.allowsPush(stackIsEmpty: true, now: 102.3))
    }

    @Test func withoutACoordinatorTheConservativeFallbackApplies() {
        var gate = RootNavigationGate()
        _ = gate.stackChanged(wasEmpty: false, isEmpty: true, at: 50)
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 50.6))
        #expect(gate.allowsPush(stackIsEmpty: true, now: 50 + RootNavigationGate.fallbackSeconds))
        #expect(RootNavigationGate.fallbackSeconds == 0.7)
    }

    /// No permanent lock: if the expected confirmation never arrives (tab switch, cancelled gesture), the safety limit
    /// releases the root.
    @Test func aMissingConfirmationNeverLocksTheRootForGood() {
        let (gate, _) = popping()
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 101.49))
        #expect(gate.allowsPush(stackIsEmpty: true, now: 100 + RootNavigationGate.confirmationTimeoutSeconds))
        #expect(gate.allowsPush(stackIsEmpty: true, now: 200))
    }

    @Test func onlyARealBackNavigationArmsTheGate() {
        var gate = RootNavigationGate()
        // Opening a page (empty → pages), a deeper push (pages → pages) and an empty stack that stays empty (a tab
        // switch elsewhere) never arm it.
        #expect(gate.stackChanged(wasEmpty: true, isEmpty: false, at: 50) == nil)
        #expect(gate.stackChanged(wasEmpty: false, isEmpty: false, at: 51) == nil)
        #expect(gate.stackChanged(wasEmpty: true, isEmpty: true, at: 52) == nil)
        #expect(gate.phase == .idle && gate.allowsPush(stackIsEmpty: true, now: 52))
        #expect(gate.stackChanged(wasEmpty: false, isEmpty: true, at: 60) != nil)
        #expect(!gate.allowsPush(stackIsEmpty: true, now: 60.1))
    }

    @Test func repeatedNavigationWorksAfterEveryConfirmedPop() {
        var gate = RootNavigationGate()
        var t: TimeInterval = 0
        for _ in 0..<5 {
            #expect(gate.allowsPush(stackIsEmpty: true, now: t))                     // open
            gate.stackChanged(wasEmpty: true, isEmpty: false, at: t)
            t += 2
            let id = gate.stackChanged(wasEmpty: false, isEmpty: true, at: t)!       // back
            gate.confirmationExpected(for: id)
            #expect(!gate.allowsPush(stackIsEmpty: true, now: t + 0.3))              // during the pop: ignored
            gate.transitionFinished(id: id)                                           // UIKit: pop ended
            t += 0.5
        }
    }

    @Test func theClockIsMonotonic() {
        let a = RootNavigationGate.monotonicNow(), b = RootNavigationGate.monotonicNow()
        #expect(b >= a && a > 0)
    }

    @Test func breathworkReleasesOnTheConfirmedEndOfItsOwnStack() throws {
        let p = try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift")
        #expect(p.contains("guard gate.allowsPush(stackIsEmpty: router.path.isEmpty, now: RootNavigationGate.monotonicNow()) else { return }"))
        #expect(p.contains(".onChange(of: router.paths[.breathwork]?.isEmpty ?? true) { wasEmpty, isEmpty in")
                && p.contains("guard let pop = gate.stackChanged(wasEmpty: wasEmpty, isEmpty: isEmpty, at: RootNavigationGate.monotonicNow()) else { return }"))
        #expect(p.contains("transitions.observeRunningTransition(found: { if $0 { gate.confirmationExpected(for: pop) } },")
                && p.contains("finished: { gate.transitionFinished(id: pop) })"))
        #expect(p.contains(".background { NavigationTransitionAnchor(observer: transitions)"))
        // Every Breathwork entry goes through the gate – cards, links and the "Zuletzt genutzt" shortcut.
        #expect(p.contains("navigate { router.show(BreathworkStart.route(mode)) }"))
        #expect(!p.contains("systemUptime") && !p.contains("Logger(") && !p.contains("print("))
    }

    /// The end comes from UIKit's transition coordinator – not from onAppear / onDisappear.
    @Test func theEndIsUIKitsTransitionCoordinator() throws {
        let o = try text("Sources/FocusUI/Navigation/NavigationTransitionObserver.swift")
        #expect(o.contains("anchor?.navigationController?.transitionCoordinator") && o.contains("coordinator.animate(alongsideTransition: nil)"))
        #expect(!o.contains("onAppear") && !o.contains("onDisappear") && !o.contains("asyncAfter"))
    }

    @Test func noOtherAreaUsesTheGate() throws {
        let ui = root.appendingPathComponent("Sources/FocusUI")
        let files = FileManager.default.enumerator(at: ui, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        let users = try files.filter { try String(contentsOf: $0, encoding: .utf8).contains("RootNavigationGate") }.map(\.lastPathComponent)
        #expect(users == ["BreathworkHomeView.swift"])
        // The router itself stays unchanged: no global lock that could hold back flows replacing a page.
        #expect(!(try text("Sources/FocusUI/Navigation/AppRouter.swift")).contains("RootNavigationGate"))
    }
}
