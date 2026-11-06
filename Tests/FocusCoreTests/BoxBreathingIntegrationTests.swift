import Foundation
import Testing
@testable import FocusCore

/// BREATH-002 Phase B5.2A: full app integration – catalog and registry, regular navigation, sessions in the shared
/// repository, history and the Breathwork progress card for both drills, debug/release separation. UI wiring as source
/// text (FocusUI is not a test target).
@Suite struct BoxBreathingIntegrationTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Runs a session like the display link (60 Hz); stops after `abortAtMs` if given.
    private func session(_ c: BreathModeConfiguration, createdAt: Date, abortAtMs: Double? = nil, pauseAtMs: Double? = nil) throws -> SessionRecord {
        var r = BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: createdAt)
        try r.start(at: createdAt)
        var t = 0.0
        var paused = false
        while !r.isEnded && t < 400_000 {
            if let p = pauseAtMs, !paused, t >= p {
                r.pause(atMs: t, reason: .appBackgrounded, at: createdAt.addingTimeInterval(t / 1000)); paused = true; t += 5000
                r.resume(atMs: t, at: createdAt.addingTimeInterval(t / 1000))
            }
            if let a = abortAtMs, t >= a { r.abort(atMs: t, at: createdAt.addingTimeInterval(t / 1000)); break }
            _ = r.advance(toMs: t, at: createdAt.addingTimeInterval(t / 1000))
            t += 1000.0 / 60
        }
        return r.session
    }

    // 1, 11: registration – once, next to BREATH-001

    @Test func boxIsRegisteredOnceInTheBreathworkCatalog() throws {
        #expect(DrillCatalog.breathwork.map(\.id) == [PhysiologicalSigh.drillId, BoxBreathing.drillId, FourSevenEight.drillId])
        let registry = try DrillCatalog.registry()
        #expect(registry.drill(id: BoxBreathing.drillId) == BoxBreathing.drill && registry.drill(id: PhysiologicalSigh.drillId) == PhysiologicalSigh.drill)
        #expect(DrillCatalog.breathworkDrills(in: registry).map(\.id) == [PhysiologicalSigh.drillId, BoxBreathing.drillId, FourSevenEight.drillId])
        // Not in the neuro library, so not in the Training tab or Today's Focus (AppModel.drills filters breathwork out).
        #expect(!DrillCatalog.all.contains { $0.id == BoxBreathing.drillId })
        let ids = (DrillCatalog.all + DrillCatalog.breathwork).map(\.id)
        #expect(Set(ids).count == ids.count)                                     // no duplicate entries
        let d = BoxBreathing.drill
        #expect(d.name == "Box Breathing" && d.category == .breathRegulation && d.paradigm == .pacedBreathing && d.evidence.tier == .e1Mechanistic)
        #expect(BreathMode.modes(forDrill: BoxBreathing.drillId) == [.classicBox, .customBox]
            && BreathMode.modes(forDrill: PhysiologicalSigh.drillId) == [.quickReset, .dailyRegulation])
    }

    // 2, 3, 4, 5: regular navigation, starting both modes, mandatory instructions

    @Test func boxIsReachableFromTheBreathworkTabWithoutQCPaths() throws {
        // Tab → card (catalog) → DISCOVER → mode selection → instructions / ready → session, all regular routes.
        let tab = try text("Sources/FocusUI/Breathwork/BreathworkViews.swift")
        #expect(tab.contains("ForEach(model.breathworkDrills)") && tab.contains("router.show(.neuroDrill(drill.id))"))
        #expect(tab.contains("case BoxBreathing.drillId: BoxBreathingTexts.subtitle") && tab.contains("case BoxBreathing.drillId: BoxBreathingTexts.cardMeta"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let regular = root.components(separatedBy: "private func destination(")[1].components(separatedBy: "#if DEBUG && canImport(UIKit)")[0]
        for route in ["case .neuroDrill(BoxBreathing.drillId): BoxIntroductionView()", "case .boxModeSelection: BoxModeSelectionView()",
                      "case .boxInstructions(let configuration): BoxInstructionsView(configuration: configuration)",
                      "case .boxReady(let configuration): BoxReadyView(configuration: configuration)",
                      "case .neuroDrillHistory(BoxBreathing.drillId): BreathHistoryView(drillId: BoxBreathing.drillId)",
                      "case .breathSession(let configuration): BreathSessionView(configuration: configuration)"] {
            #expect(regular.contains(route), "\(route)")
        }
        // The box DISCOVER route comes before the generic neuro-drill fallback, otherwise it would open the saccades intro.
        #expect(regular.components(separatedBy: "case .neuroDrill(BoxBreathing.drillId)")[0].components(separatedBy: "case .neuroDrill: ").count == 1)
        let views = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(views.contains("onPrepare: { router.show(.boxModeSelection) }"))
        #expect(views.contains("mode == .customBox ? .customBox(.custom()) : .classicBox(.classic())"))     // both modes start from here
        #expect(views.contains("router.show(classic && !done ? .boxInstructions(c) : .boxReady(c))"))
        #expect(views.contains("router.show(BoxIntro.isCompleted(c) ? .breathSession(c) : .boxInstructions(c))"))  // mandatory first
        #expect(!views.contains("startUnavailableNote"))
    }

    // 6, 7, 9: sessions saved, history per drill and mode, aborted ones recognisable

    @Test func sessionsAreSavedAndShownPerDrillAndMode() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("box-b52a-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let repo = FileSessionRepository(directory: dir)
        let classic = try session(.classicBox(.classic()), createdAt: Self.t0, pauseAtMs: 20_000)
        let custom = try session(.customBox(.custom(inhaleSeconds: 3, holdFullSeconds: 0, exhaleSeconds: 5, holdEmptySeconds: 2, durationMinutes: 1)),
                                 createdAt: Self.t0.addingTimeInterval(600))
        let aborted = try session(.customBox(.custom(durationMinutes: 2)), createdAt: Self.t0.addingTimeInterval(1200), abortAtMs: 3000 + 40_000)
        let sigh = try session(.quickReset(.init(cycles: 2)), createdAt: Self.t0.addingTimeInterval(1800))
        for s in [classic, custom, aborted, sigh] { try repo.save(s) }
        let loaded = try repo.allSessions()
        #expect(loaded.sessions.count == 4 && loaded.unreadable.isEmpty && loaded.sessions.allSatisfy { $0.schemaVersion == 3 })
        let byId = Dictionary(uniqueKeysWithValues: loaded.sessions.map { ($0.id, $0) })
        let c = try #require(byId[classic.id]?.breathwork)
        #expect(byId[classic.id]?.drill?.drillId == BoxBreathing.drillId && c.modeId == .classicBox && c.completedCycles == 12 && c.activeTrainingMs == 192_000)
        #expect(c.pauses.first?.reason == .appBackgrounded && byId[classic.id]?.phase == .completed)
        let cu = try #require(byId[custom.id]?.breathwork)
        #expect(cu.modeId == .customBox && cu.completedCycles == 6 && cu.activeTrainingMs == 60_000)
        #expect(byId[aborted.id]?.phase == .aborted && byId[aborted.id]?.breathwork?.completedCycles == 2)  // 40 s of 16-s cycles
        // History: per drill and mode, never mixed with BREATH-001.
        let classicEntries = BreathHistory.entries(loaded.sessions, mode: .classicBox)
        let customEntries = BreathHistory.entries(loaded.sessions, mode: .customBox)
        #expect(classicEntries.map(\.id) == [classic.id] && Set(customEntries.map(\.id)) == [custom.id, aborted.id])
        #expect(BreathHistory.entries(loaded.sessions, mode: .quickReset).map(\.id) == [sigh.id])
        #expect(customEntries.first { $0.id == aborted.id }?.completed == false && customEntries.first { $0.id == custom.id }?.completed == true)
        #expect(BreathHistory.title(.classicBox) == "Box Breathing – Classic Box" && BreathHistory.title(.customBox) == "Box Breathing – Custom Box")
        #expect(BreathHistory.summary(classicEntries[0]) == "12 Atemzyklen · 3:12 min")
        // Registry resolution (history list, session detail) finds the right drill.
        let registry = try DrillCatalog.registry()
        #expect(registry.drill(for: classic)?.id == BoxBreathing.drillId && registry.drill(for: sigh)?.id == PhysiologicalSigh.drillId)
        #expect(loaded.sessions.allSatisfy(BreathworkActivity.isBreathwork))
    }

    // 8: progress card for both drills – volume only

    @Test func progressCountsBothDrillsAsVolumeOnly() throws {
        let classic = try session(.classicBox(.classic()), createdAt: Self.t0)
        let aborted = try session(.customBox(.custom(durationMinutes: 2)), createdAt: Self.t0.addingTimeInterval(600), abortAtMs: 3000 + 40_000)
        let sigh = try session(.quickReset(.init(cycles: 3)), createdAt: Self.t0.addingTimeInterval(1200))
        let summary = BreathworkActivity.summary([classic, aborted, sigh], range: .week, now: Self.t0.addingTimeInterval(3600))
        #expect(summary.sessions == 3 && summary.completedSessions == 2 && summary.notCompletedSessions == 1)
        #expect(summary.completedCycles == 12 + 2 + 3)                         // Classic, aborted Custom (40 s / 16 s), Quick Reset
        let active = 192.0 + (aborted.breathwork?.activeTrainingMs ?? 0) / 1000 + 26.4
        #expect(abs(summary.activeSeconds - active) < 0.01)
        #expect(BreathworkActivity.distributionName(BoxBreathing.drill) == "Breathwork · Box Breathing")
        #expect(BreathworkActivity.distributionName(PhysiologicalSigh.drill) == "Breathwork · Physiologischer Seufzer")
        // No score, no hold record, no progress rating anywhere in the summary.
        let labels = Mirror(reflecting: summary).children.compactMap(\.label).map { $0.lowercased() }
        #expect(!labels.contains { $0.contains("score") || $0.contains("record") || $0.contains("best") || $0.contains("hold") || $0.contains("level") })
        let card = try text("Sources/FocusUI/Breathwork/BreathworkProgressViews.swift")
        #expect(card.contains("BreathworkActivity.summary(model.sessions") && card.contains("Trainingsvolumen, kein Leistungswert."))
    }

    // 10: BREATH-001 unchanged (golden values in BreathSequenceTests), card and flow unchanged

    @Test func breath001CardAndFlowStayAsTheyWere() throws {
        let tab = try text("Sources/FocusUI/Breathwork/BreathworkViews.swift")
        #expect(tab.contains("case PhysiologicalSigh.drillId: PhysiologicalSigh.englishName") && tab.contains("case PhysiologicalSigh.drillId: BreathTexts.cardMeta"))
        let sighIntro = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(!sighIntro.contains("BoxBreathing") && sighIntro.contains("ForEach(BreathMode.modes(forDrill: PhysiologicalSigh.drillId)"))
        #expect(BreathTexts.finishingNote == "Letzten Atemzyklus vollständig beenden.")
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        #expect(session.contains("if c.configuration.drillId == BoxBreathing.drillId { BoxSessionLayout(controller: c) } else { BreathSessionLayout(controller: c) }"))
    }

    // 12, 13, 14: debug / release

    @Test func scienceLayerAndQCStayDebugOnlyWhileTheBoxScreensShip() throws {
        #expect(try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift").hasPrefix("#if canImport(UIKit)"))
        #expect(try text("Sources/FocusUI/Breathwork/BoxSquareView.swift").hasPrefix("#if canImport(UIKit)"))
        #expect(try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift").hasPrefix("#if DEBUG && canImport(UIKit)"))
        // The science statements (FocusCore data of the Science Layer) are compiled into debug builds only …
        let content = try text("Sources/FocusCore/Breath/BoxBreathingContent.swift")
        let science = content.components(separatedBy: "// MARK: UNDERSTAND")[1]
        let guarded = science.components(separatedBy: "#if DEBUG\n")[1].components(separatedBy: "#endif\n")[0]
        #expect(!science.components(separatedBy: "#if DEBUG\n")[0].contains("public ")
            && guarded.contains("public struct BreathScienceItem") && guarded.contains("public enum BoxBreathingScience")
            && guarded.hasSuffix("\"Herzfrequenz und HRV\"]\n}\n"))
        // … while the productive DISCOVER, safety and instruction texts stay outside it.
        let productive = content.components(separatedBy: "// MARK: UNDERSTAND")[0]
        #expect(!productive.contains("#if DEBUG") && productive.contains("evidenceNote") && productive.contains("enum BoxBreathingInstructions"))
        let discover = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        let scienceEntry = discover.components(separatedBy: "Label(\"Die Wissenschaft hinter der Übung · Vorschau\"")[0]
        #expect(scienceEntry.components(separatedBy: "#if DEBUG").count > scienceEntry.components(separatedBy: "#endif").count)
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let qc = root.components(separatedBy: "enum QCLaunch {")
        #expect(qc[0].components(separatedBy: "#if DEBUG && canImport(UIKit)").last?.contains("#endif") == false)   // QC block is debug-only
        for flag in ["FOCUS_QC_BOX_HAPTICS", "FOCUS_QC_ORIENTATION", "\"xstart\""] { #expect(qc[1].contains(flag) && !qc[0].contains(flag), "\(flag)") }
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        #expect(router.components(separatedBy: "#if DEBUG && canImport(UIKit)")[1].contains("case scienceLayerPreview(String)"))
    }
}
