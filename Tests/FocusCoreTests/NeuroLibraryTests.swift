import Foundation
import Testing
@testable import FocusCore

/// Neuro Library 2.0, Step C: four training areas holding every catalog drill, "Weitertrainieren" from the last
/// regularly completed session only, honest day labels, plain language, and the existing drill flows unchanged.
@Suite struct NeuroLibraryTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func session(_ drillId: String, at offset: TimeInterval, complete: Bool) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: Fixtures.device,
                              timingClock: .machAbsoluteTime)
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(30), sessionTimeMs: 30_000) }
        else { try s.lifecycle.abort(at: s.createdAt.addingTimeInterval(10), sessionTimeMs: 10_000, reason: .userCancelled) }
        return s
    }

    @Test func everyCatalogDrillBelongsToExactlyOneArea() {
        let all = DrillCatalog.all
        #expect(all.count == 11)
        for drill in all { #expect(NeuroTrainingArea.area(for: drill.category) != nil, "\(drill.id)") }
        let counts = NeuroTrainingArea.allCases.map { $0.drills(in: all).count }
        #expect(counts == [5, 2, 1, 3] && counts.reduce(0, +) == all.count)
        #expect(NeuroTrainingArea.visual.drills(in: all).map(\.id)
                == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId, SmoothPursuit.drillId, AntiSaccades.drillId])
        #expect(NeuroTrainingArea.vestibular.drills(in: all).map(\.id) == [VORCancellation.drillId, GazeStabilization.drillId])
        #expect(NeuroTrainingArea.cognitive.drills(in: all).map(\.id) == [StroopClap.drillId])
        #expect(NeuroTrainingArea.sensorimotor.drills(in: all).map(\.id) == [TongueCircles.drillId, NeuroBallControl.drillId, ThumbPinkySwitch.drillId])
        // Breathwork stays in its own tab.
        for drill in DrillCatalog.breathwork { #expect(NeuroTrainingArea.area(for: drill.category) == nil) }
    }

    @Test func continueUsesTheLastRegularlyCompletedLibrarySessionOnly() throws {
        let ids = Set(DrillCatalog.all.map(\.id))
        let old = try session(Convergence.drillId, at: 0, complete: true)
        let newer = try session(PreciseSaccades.drillId, at: 3600, complete: true)
        let aborted = try session(StroopClap.drillId, at: 7200, complete: false)          // newest, but ended early
        let breath = try session(PhysiologicalSigh.drillId, at: 9000, complete: true)     // newest completed, other tab
        #expect(NeuroLibraryActivity.lastCompleted(drillIds: ids, sessions: [old, newer, aborted, breath])?.id == newer.id)
        #expect(NeuroLibraryActivity.lastCompleted(drillIds: ids, sessions: [aborted, breath]) == nil)   // first use
        #expect(NeuroLibraryActivity.lastCompleted(drillIds: ids, sessions: []) == nil)
        let dates = NeuroLibraryActivity.lastCompletedDates(sessions: [old, newer, aborted])
        #expect(dates[Convergence.drillId] == old.createdAt && dates[PreciseSaccades.drillId] == newer.createdAt
                && dates[StroopClap.drillId] == nil)
    }

    @Test func dayLabelsAreHonestAndGerman() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let now = try #require(cal.date(from: DateComponents(year: 2026, month: 10, day: 31, hour: 9)))
        func ago(_ days: Int, hour: Int = 22) throws -> Date {
            let d = try #require(cal.date(byAdding: .day, value: -days, to: now))
            return try #require(cal.date(bySettingHour: hour, minute: 0, second: 0, of: d))
        }
        #expect(NeuroLibraryActivity.dayLabel(try ago(0, hour: 7), now: now, calendar: cal) == "Heute")
        #expect(NeuroLibraryActivity.dayLabel(try ago(1), now: now, calendar: cal) == "Gestern")        // late yesterday
        #expect(NeuroLibraryActivity.dayLabel(try ago(3), now: now, calendar: cal) == "vor 3 Tagen")
        #expect(NeuroLibraryActivity.dayLabel(try ago(19), now: now, calendar: cal) == "12. Okt.")
        let lastYear = try #require(cal.date(from: DateComponents(year: 2025, month: 12, day: 24, hour: 10)))
        #expect(NeuroLibraryActivity.dayLabel(lastYear, now: now, calendar: cal) == "24. Dez. 2025")
    }

    @Test func areaTextsArePlainAndMakeNoClaims() {
        for area in NeuroTrainingArea.allCases {
            let words = area.title + " " + area.subtitle
            for forbidden in ["Gehirn", "Hirn", "präfrontal", "Frontallappen", "aktiviert", "verbessert", "steigert", "Dopamin"] {
                #expect(!words.contains(forbidden), "\(area): \(forbidden)")
            }
        }
        #expect(NeuroTrainingArea.allCases.map(\.title)
                == ["Visuelle Kontrolle", "Vestibuläre Kontrolle", "Kognitive Kontrolle", "Sensomotorische Kontrolle"])
    }

    @Test func theLibraryReplacesTheOldListAndOpensTheExistingFlows() throws {
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .training: NeuroTrainingView()") && root.contains("case .neuroArea(let id): NeuroAreaView(areaId: id)"))
        let lib = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        // Quick start: every library drill resolves through the existing InstructionGate (instructions or ready screen).
        let quick = lib.components(separatedBy: "enum NeuroQuickStart {")[1].components(separatedBy: "// MARK: - Library")[0]
        for id in ["PreciseSaccades", "Convergence", "PeripheralAttention", "StroopClap", "VORCancellation", "SmoothPursuit",
                   "GazeStabilization", "TongueCircles"] {
            #expect(quick.contains("case \(id).drillId:"), "\(id)")
        }
        #expect(quick.contains("InstructionGate.entryRoute(") && quick.contains("return .neuroDrill(id)"))
        // Per-drill motifs: one table, fallback to the area motif (no placeholders); only the approved Sakkaden motif so far.
        let art = lib.components(separatedBy: "static let dedicated: [String: Motif] = [")[1].components(separatedBy: "]\n")[0]
        #expect(art.components(separatedBy: "Motif(artwork:").count - 1 == 1 && art.contains("PreciseSaccades.drillId: Motif(artwork: .saccades"))
        #expect(lib.contains("return Motif(artwork: area?.artwork ?? .libraryHero, focus: area?.cardFocus ?? .center)"))
        // First use: no invented history – the first drill, through its introduction.
        #expect(lib.contains("\"Dein Einstieg\"") && lib.contains("\"Noch nicht trainiert · mit Einführung\"")
                && lib.contains("router.show(.neuroDrill(first.id))"))
        // Read-only: no session writes, no timers, no animation loops.
        for forbidden in ["save(", "repository", "Timer", "TimelineView", "repeatForever", "withAnimation"] {
            #expect(!lib.contains(forbidden), "\(forbidden)")
        }
    }

    @Test func theCardsAreAccessible() throws {
        let lib = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        // One element per card with label and hint; the artworks are decorative; no truncated text at large sizes.
        #expect(lib.components(separatedBy: ".accessibilityHint(").count - 1 >= 3)
        #expect(lib.contains("if dynamicTypeSize.isAccessibilitySize {") && !lib.contains("lineLimit(1)"))
        #expect(lib.contains(".accessibilityLabel(\"Neuro Library\")") && lib.contains(".accessibilityAddTraits(.isHeader)"))
        let art = try text("Sources/FocusUI/Design/NeuroArtwork.swift")
        #expect(art.contains("var decorative = true"))
    }
}
