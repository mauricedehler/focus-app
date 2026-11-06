import Foundation
import Testing
@testable import FocusCore

/// BREATH-004 4-7-8 Breathing – B4.4: the integration into Breathwork → Sleep & Recovery. One catalog entry, the only
/// exercise of Sleep & Recovery, the start through the existing `.neuroDrill(id)` route into the self-contained flow,
/// history and progress built from the stored records (tempo kept, full vs. restarted cycles, guided vs. planned time,
/// pauses, abort). Deterministic: session milliseconds are injected, files go to a temporary directory.
@Suite struct FourSevenEightIntegrationTests {
    typealias T = FourSevenEightTests
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    // MARK: Catalog and Sleep & Recovery

    @Test func fourSevenEightIsOneCatalogEntryAndOnlyInSleepAndRecovery() throws {
        let d = FourSevenEight.drill
        #expect(DrillCatalog.breathwork.filter { $0.id == d.id } == [d] && !DrillCatalog.all.contains(d))
        let registry = try DrillCatalog.registry()
        #expect(registry.drill(id: d.id) == d && DrillCatalog.breathworkDrills(in: registry).last == d)
        #expect(NeuroTrainingArea.area(for: d.category) == nil)                              // never in the neuro library
        // Sleep & Recovery holds exactly this exercise; no other area offers it.
        #expect(BreathworkCategory.sleepRecovery.modes == [.fourSevenEight] && BreathworkCategory.sleepRecovery.drillIds == [d.id])
        #expect(BreathworkCategory.allCases.filter { $0.modes.contains(.fourSevenEight) } == [.sleepRecovery])
        #expect(BreathworkCategory.sleepRecovery.countText == "1 Übung" && BreathworkCategory.sleepRecovery.upcoming == nil)
        #expect(BreathworkCategory.performanceActivation.modes.isEmpty && BreathworkCategory.performanceActivation.upcoming != nil)
        // Display name, short description, duration – the existing wording.
        #expect(BreathworkCategory.modeTitle(.fourSevenEight) == "4-7-8 Breathing" && BreathMode.fourSevenEight.drillName == "4-7-8 Breathing")
        #expect(BreathworkCategory.durationText(.fourSevenEight) == "4 Zyklen · ca. 1 Min")
        #expect(BreathTexts.modeDescription(.fourSevenEight) == FourSevenEightTexts.modeDescription)
        // The drill name of the other breath modes is unchanged.
        #expect(BreathMode.quickReset.drillName == PhysiologicalSigh.name && BreathMode.classicBox.drillName == BoxBreathing.name)
    }

    @Test func navigationUsesTheExistingRouteAndNoNewRouteType() throws {
        let home = try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift")
        #expect(home.contains("case .fourSevenEight:") && home.contains("return .neuroDrill(FourSevenEight.drillId)"))
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        let entry = try #require(rootView.range(of: "case .neuroDrill(FourSevenEight.drillId): FourSevenEightFlowView()"))
        let history = try #require(rootView.range(of: "case .neuroDrillHistory(FourSevenEight.drillId): BreathHistoryView(drillId: FourSevenEight.drillId)"))
        let fallback = try #require(rootView.range(of: "case .neuroDrill(let id): UnavailableDrillView(drillId: id)"))
        #expect(entry.lowerBound < fallback.lowerBound && history.lowerBound < fallback.lowerBound)
        #expect(rootView.contains("case \"x478\": router.show(.neuroDrill(FourSevenEight.drillId))"))
        // No new navigation type: AppRouter does not know BREATH-004.
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        #expect(!router.contains("fourSevenEight") && !router.contains("FourSevenEight"))
        // The area page starts every mode through BreathworkStart and names each exercise by its own drill.
        let library = try text("Sources/FocusUI/Breathwork/BreathworkLibraryView.swift")
        #expect(library.contains("router.show(BreathworkStart.route(mode))")
                && library.contains("BreathMode.allCases.first { $0.drillId == drillId }?.drillName ?? PhysiologicalSigh.name"))
        // The flow offers its history; the moon is its symbol.
        let views = try text("Sources/FocusUI/Breathwork/FourSevenEightViews.swift")
        #expect(views.contains("router.show(.neuroDrillHistory(FourSevenEight.drillId))"))
        #expect(try text("Sources/FocusUI/Breathwork/BreathworkViews.swift").contains("case FourSevenEight.drillId: \"moon\""))
    }

    // MARK: Whole flow, both tempos, history and progress

    /// Runs the screen flow and one session (optionally with a pause in the hold and/or an early end) and returns it.
    private func session(_ v: FourSevenEightVariant, pauseInHold: Bool, abortAfterMs: Double? = nil) throws -> SessionRecord {
        var flow = FourSevenEightFlow(completedInstructionVersion: nil)
        flow.prepare()
        #expect(flow.step == .instructions)                                                   // mandatory the first time
        _ = flow.finishInstructions()
        flow.select(v)
        #expect(!flow.configuration.hapticCues && !flow.configuration.completionSound)       // both off by default
        #expect(flow.start() && flow.step == .session)
        var r = T.newRun(.fourSevenEight(flow.configuration))
        try r.start(at: Fixtures.t0)
        var t = 0.0
        if pauseInHold {
            t = T.prep + v.inhaleMs + v.holdMs / 2
            T.drive(&r, from: 0, to: t)
            r.pause(atMs: t, reason: .appBackgrounded, at: Fixtures.t0)
            t += 20_000
            r.resume(atMs: t, at: Fixtures.t0)
        }
        if let abortAfterMs {
            T.drive(&r, from: t, to: t + abortAfterMs)
            r.abort(atMs: t + abortAfterMs, at: Fixtures.t0)
        } else {
            T.drive(&r, from: t, to: t + 200_000, step: 10)
        }
        flow.sessionEnded()
        #expect(flow.step == .completion)
        flow.done()
        #expect(flow.step == .introduction && flow.sessionNumber == 1)                        // nothing starts on its own
        return r.session
    }

    @Test func bothTemposRunThroughAndArePersistedWithTheirData() throws {
        let classic = try session(.classic, pauseInHold: false)
        let gentle = try session(.gentle, pauseInHold: true)
        let aborted = try session(.classic, pauseInHold: true, abortAfterMs: 30_000)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("478-int-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = try FileSessionRepository(directory: dir)
        for s in [classic, gentle, aborted] { try repo.save(s) }
        let loaded = try repo.allSessions()
        #expect(loaded.unreadable.isEmpty && loaded.sessions.count == 3)
        let byId = Dictionary(uniqueKeysWithValues: loaded.sessions.map { ($0.id, $0) })

        let c = try #require(byId[classic.id]?.breathwork), g = try #require(byId[gentle.id]?.breathwork)
        let a = try #require(byId[aborted.id]?.breathwork)
        #expect(c.configuration == .fourSevenEight(FourSevenEightConfiguration(variant: .classic)) && c.plannedTrainingMs == 76_000)
        #expect(c.activeTrainingMs == 76_000 && c.completedCycles == 4 && c.interruptedCycles == [] && c.pauses.isEmpty)
        #expect(g.configuration == .fourSevenEight(FourSevenEightConfiguration(variant: .gentle)) && g.plannedTrainingMs == 57_000)
        #expect(g.completedCycles == 4 && g.interruptedCycles?.count == 1 && g.interruptedCycles?.first?.phase == .holdFull)
        #expect(g.activeTrainingMs == 57_000 + 3000 + 2625 && g.pauses.first?.reason == .appBackgrounded && g.pauses.first?.durationMs == 20_000)
        #expect(byId[aborted.id]?.phase == .aborted && a.completedCycles == 1 && a.interruptedCycles?.count == 1)
        #expect(a.activeTrainingMs == 30_000 + 4000 + 3500 && a.audioCues.isEmpty)           // guided time, never "completed"
        #expect(byId[classic.id]?.phase == .completed && byId[gentle.id]?.phase == .completed)
    }

    @Test func historyShowsTempoFullAndRestartedCyclesAndTheGuidedTime() throws {
        let classic = try session(.classic, pauseInHold: false)
        let gentle = try session(.gentle, pauseInHold: true)
        let aborted = try session(.classic, pauseInHold: true, abortAfterMs: 30_000)
        let all = [classic, gentle, aborted]
        let entries = BreathHistory.entries(all, mode: .fourSevenEight)
        #expect(entries.count == 3 && BreathHistory.entries(all, mode: .classicBox).isEmpty && BreathHistory.entries(all, mode: .quickReset).isEmpty)
        let summaries = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, BreathHistory.summary($0)) })
        #expect(summaries[classic.id] == "Klassisch · 4 von 4 Zyklen · 1:16 min")
        #expect(summaries[gentle.id] == "Ruhiger Einstieg · 4 von 4 Zyklen · 1 neu begonnen · 1:03 min")
        #expect(summaries[aborted.id] == "Klassisch · 1 von 4 Zyklen · 1 neu begonnen · 38 Sekunden")
        #expect(entries.first { $0.id == aborted.id }?.completed == false)
        // The two tempos are different configurations – marked, never compared.
        let latestClassic = try #require(entries.first { $0.fourSevenEightVariant == .classic })
        #expect(!BreathHistory.differsFromLatest(latestClassic, in: entries.filter { $0.fourSevenEightVariant == .classic }))
        #expect(BreathHistory.title(.fourSevenEight) == "4-7-8 Breathing")
        #expect(BreathHistory.title(.classicBox) == "Box Breathing – Classic Box")                // other drills unchanged
        // The session detail facts: tempo, full of planned, planned and guided time, restarted cycles, pauses.
        let facts = FourSevenEightSummary.recordFacts(try #require(gentle.breathwork), completed: true)
        #expect(facts.map(\.title) == ["Tempo", "Vollständige Zyklen", "Geplante Atemzeit", "Angeleitete Atemzeit", "Unterbrochene Zyklen", "Pausen"])
        #expect(facts.map(\.value) == ["Ruhiger Einstieg · 3 s · 5,25 s · 6 s", "4 von 4", "57 Sekunden", "1:03 min", "1 · neu begonnen", "1 · 20 Sekunden"])
        #expect(FourSevenEightSummary.recordFacts(try #require(T.newRun(.classicBox(.classic())).record), completed: true).isEmpty)
    }

    @Test func progressCountsBreathworkWithGuidedTimeAndOnlyFullCycles() throws {
        let classic = try session(.classic, pauseInHold: false)
        let aborted = try session(.classic, pauseInHold: true, abortAfterMs: 30_000)
        let all = [classic, aborted]
        for s in all {
            #expect(BreathworkActivity.isBreathwork(s))
            #expect(try DrillCatalog.registry().drill(for: s)?.name == "4-7-8 Breathing")
        }
        let now = Fixtures.t0.addingTimeInterval(3600)
        let summary = BreathworkActivity.summary(all, range: .week, now: now)
        #expect(summary.sessions == 2 && summary.completedSessions == 1 && summary.notCompletedSessions == 1)
        #expect(summary.completedCycles == 5)                                                 // 4 + 1; the restarted cycle is not one
        #expect(summary.activeSeconds == 76 + 37.5)                                           // guided time, pauses excluded
        #expect(TrainingActivity.activeSeconds(aborted) == 37.5 && TrainingActivity.activeSeconds(classic) == 76)
        // Breathwork is volume only: no score, no neuro value.
        #expect(FourSevenEight.drill.scoring == nil && FourSevenEight.drill.progression.allowedVariables.isEmpty)
    }

    // MARK: Accessibility states

    @Test func accessibilityStatesFollowTheSession() throws {
        var r = T.newRun()
        try r.start(at: Fixtures.t0)
        let c = FourSevenEightConfiguration()
        let prep = FourSevenEightPresentation(frame: r.frame(atMs: 100), configuration: c, reduceMotion: false).labels
        #expect(prep.accessibilityLabel == "Vorbereitung, noch 3 Sekunden" && prep.phaseWord == nil && !prep.isPaused)
        T.drive(&r, from: 0, to: T.prep + 5000)
        let hold = FourSevenEightPresentation(frame: r.frame(atMs: T.prep + 5000), configuration: c, reduceMotion: true)
        #expect(hold.labels.accessibilityLabel == "Halten, noch 6 Sekunden" && hold.labels.accessibilityProgress == "Zyklus 1 von 4, noch 1 Minute 11 Sekunden")
        #expect(hold.style == .reducedMotion && hold.fill == FourSevenEightPresentation.staticFill)
        r.pause(atMs: T.prep + 5000, reason: .userPaused, at: Fixtures.t0)
        let paused = FourSevenEightPresentation(frame: r.frame(atMs: T.prep + 9000), configuration: c, reduceMotion: false).labels
        #expect(paused.isPaused && paused.accessibilityLabel == "Pausiert" && paused.phaseWord == nil && paused.phaseSecondsLeft == nil)
        // The screens carry Magic Tap, the escape gesture, combined elements and a hidden figure.
        let views = try text("Sources/FocusUI/Breathwork/FourSevenEightViews.swift")
        for marker in [".accessibilityAction(.magicTap)", ".accessibilityAction(.escape)", "accessibilityElementsHidden = true",
                       ".accessibilityLabel(labels.accessibilityLabel)", ".accessibilityLabel(labels.accessibilityProgress)",
                       "RoundPauseButton(action: { c.pause() })", ".dynamicTypeSize(...DynamicTypeSize.xLarge)"] {
            #expect(views.contains(marker), "\(marker)")
        }
        // No frequently-updating element: the countdown is read when focused, never announced every second.
        #expect(!views.contains(".updatesFrequently"))
    }

    /// B4.5: the shared result header puts its mark above the title only at accessibility text sizes (no word broken in
    /// the middle at AX5); normal sizes keep the side-by-side layout, the arrival layout is unchanged.
    @Test func resultHeaderStacksOnlyAtAccessibilitySizes() throws {
        let r = try text("Sources/FocusUI/Design/ResultComponents.swift")
        #expect(r.contains("let layout = dynamicTypeSize.isAccessibilitySize\n            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.s))\n            : AnyLayout(HStackLayout(alignment: .center, spacing: FocusSpacing.m))"))
        #expect(r.contains("private func arrivalLayout(_ seconds: Double) -> some View {\n        VStack(spacing: 0) {"))
        #expect(r.components(separatedBy: "isAccessibilitySize").count == 2)                // only the compact layout changes
    }
}
