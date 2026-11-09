import Foundation
import Testing
@testable import FocusCore

/// FOCUS Home Final, Stage 2: greeting with an optional name (A2), real durations (A7), the isolated header and Today's
/// Focus components, the asset slot without substitute images, and no change to the production Home or navigation.
@Suite struct HomeFinalTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    @Test func greetingUsesTheNameOnlyWhenOneIsGiven() {
        #expect(HomeGreeting.lines(.morning, name: "Maurice") == ["Guten Morgen,", "Maurice"])
        #expect(HomeGreeting.lines(.day, name: "  Maurice \n") == ["Guten Tag,", "Maurice"])
        #expect(HomeGreeting.lines(.evening, name: nil) == ["Guten Abend"])
        #expect(HomeGreeting.lines(.morning, name: "   ") == ["Guten Morgen"])
    }

    @Test func durationsAreTheRealOnes() {
        #expect(FocusDurationLabel.short(seconds: 30) == "30 s")
        #expect(FocusDurationLabel.short(seconds: 240) == "4 Min")
        #expect(FocusDurationLabel.short(seconds: 230) == "≈ 4 Min")
        #expect(FocusDurationLabel.short(seconds: 90) == "≈ 2 Min")
        #expect(FocusDurationLabel.spoken(seconds: 30) == "30 Sekunden" && FocusDurationLabel.spoken(seconds: 230) == "etwa 4 Minuten"
                && FocusDurationLabel.spoken(seconds: 60) == "1 Minute")
        // Every catalog drill has a positive real duration for Today's Focus.
        for drill in DrillCatalog.all { #expect(drill.nominalDurationSeconds > 0, "\(drill.id)") }
    }

    @Test func componentsFollowTheSpecAndStayIsolated() throws {
        let c = try text("Sources/FocusUI/HomeFinal/HomeFinalComponents.swift")
        // Reference geometry and the adaptive start (never a direct session).
        #expect(c.contains("static let margin: CGFloat = 17") && c.contains("CalmGlassCard(level: .hero, padding: 0)"))
        #expect(c.contains("ExerciseActions.startRoute") && !c.contains("router.") && !c.contains("Session("))
        // Real values only: duration label from the drill, no invented durations or recommendations.
        #expect(c.contains("FocusDurationLabel.short(seconds: durationSeconds)") && !c.contains("≈ 4 Min") && !c.contains("Aufmerksamkeits-"))
        // Accessibility: one combined label, header trait, 44 pt targets via the glass controls, stacking at AX sizes.
        #expect(c.contains(".accessibilityLabel(\"Dein Tagesfokus: ") && c.contains(".accessibilityAddTraits(.isHeader)")
                && c.contains("dynamicTypeSize.isAccessibilitySize || !fits"))
        // Asset slot: the bundled file or a DEBUG-only labelled placeholder – never a substitute photo.
        #expect(c.contains("static let assetName = \"home-landscape\"") && c.contains("MissingAssetPlaceholder()") && c.contains("contrast == .increased ? 2.0 : 1.0"))
        for other in ["breath-landscape", "home-mountains", "home-landscape-sunrise", "routines-sky", "routine-cover"] {
            #expect(!c.contains(other), "\(other)")
        }
        // The Stage 2 components stay unused; production Home uses the approved HomeFinalPage instead (02.11.2026).
        for path in ["Sources/FocusUI/Screens/HomeView.swift", "Sources/FocusUI/Navigation/RootView.swift",
                     "Sources/FocusUI/Navigation/AppRouter.swift", "Sources/FocusUI/Design/FocusComponents.swift"] {
            let s = try text(path)
            #expect(!s.contains("HomeFinalScaffold") && !s.contains("TodaysFocusGlassCard"), "\(path)")
        }
        // New Home (Summit design, 09.11.2026): production Home uses SummitHomePage; HomeFinalPage stays for its DEBUG preview.
        #expect(try text("Sources/FocusUI/Screens/HomeView.swift").contains("SummitHomePage(data: data, actions: actions)"))
        // Stage 2 preview and the Stage 3 concept: DEBUG only, static sample values, no data access.
        for path in ["Sources/FocusUI/HomeFinal/HomeFinalPreview.swift", "Sources/FocusUI/HomeFinal/HomeFinalStage3Concept.swift"] {
            let preview = try text(path)
            #expect(preview.hasPrefix("#if DEBUG && canImport(UIKit)"), "\(path)")
            for forbidden in ["AppModel", "model.", "save(", "UserDefaults", "AppStorage", "FileManager", "WeekActivity("] {
                #expect(!preview.contains(forbidden), "\(path): \(forbidden)")
            }
        }
        // Page tokens only for Home/Routinen (A9): the global background stays.
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("static let homePageTop = Color(hex: 0x042226)") && theme.contains("static let backgroundPrimary = Color(hex: 0x070C0A)"))
    }

    // MARK: Production (approved 02.11.2026)

    private func session(_ drillId: String, at date: Date, seconds: Double, complete: Bool) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        // Stored active time (the area comes from the drill id; the record type only carries the time, as in CalendarPeriodTests).
        var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
        r.activeTrainingMs = seconds * 1000
        s.convergence = r
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        let end = date.addingTimeInterval(seconds)
        if complete { try s.lifecycle.complete(at: end, sessionTimeMs: seconds * 1000) }
        else { try s.lifecycle.abort(at: end, sessionTimeMs: seconds * 1000, reason: .userCancelled) }
        return s
    }

    /// "Deine Woche": completed sessions only – ended-early sessions add neither minutes, sessions nor training days.
    @Test func deineWocheCountsCompletedSessionsOnly() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let now = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 4, hour: 18)))      // Wednesday
        func day(_ d: Int, _ h: Int) throws -> Date { try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: d, hour: h))) }
        let records = [
            try session(PreciseSaccades.drillId, at: day(2, 9), seconds: 120, complete: true),      // Mon, neuro
            try session(PhysiologicalSigh.drillId, at: day(2, 20), seconds: 300, complete: true),   // Mon, breathwork
            try session(StroopClap.drillId, at: day(3, 9), seconds: 600, complete: false),          // Tue, ended early
            try session(Convergence.drillId, at: day(4, 8), seconds: 60, complete: true),           // Wed, neuro
            try session(Convergence.drillId, at: day(1, 8), seconds: 900, complete: true),          // Sun before: other week
        ]
        let week = CompletedWeek(records, now: now, calendar: cal)
        #expect(week.days.count == 7 && week.sessions == 3 && week.trainingDays == 2)
        #expect(week.neuroSeconds == 180 && week.breathworkSeconds == 300 && week.totalSeconds == 480)
        #expect(week.daySeconds == [420, 0, 60, 0, 0, 0, 0])
        #expect(CompletedWeek.minutes(150) == 3 && CompletedWeek.minutes(0) == 0)
        let empty = CompletedWeek([], now: now, calendar: cal)
        #expect(empty.sessions == 0 && empty.trainingDays == 0 && empty.daySeconds.allSatisfy { $0 == 0 })
    }

    /// Production wiring: real data, existing routes, no invented values; Protocols is not navigable.
    @Test func productionHomeUsesRealDataAndExistingRoutes() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(!home.contains(".steps(") && !home.contains("Beispieldaten"))
        // The skills radar reads the stored profile only; sample values exist only behind the DEBUG switch.
        #expect(home.contains("return FocusSkillProfile.current(sessions: model.sessions)"))
        let sample = home.components(separatedBy: "private var skillProfile: FocusSkillProfile {")[1].components(separatedBy: "#endif")[0]
        #expect(sample.contains("#if DEBUG") && sample.contains("if skillsAreSample"))
        #expect(home.contains("startFocus: { if let drill = suggested { router.show(.neuroDrill(drill.id)) } }"))   // adaptive entry unchanged
        #expect(home.contains("breathwork: { router.selectedTab = .breathwork }"))
        #expect(home.contains("Button(\"In den Papierkorb\")") && home.contains(".referenceTimeRefresh($now)"))
        let page = try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift")
        #expect(page.contains("unavailable(\"square.3.layers.3d\", \"Protocols\")") && page.contains("Vorschau, noch nicht verfügbar"))
        #expect(page.contains("Eigene Routinen folgen in einer späteren Version."))
        // Decorative accent bars: the same segment everywhere, hidden from VoiceOver.
        #expect(page.contains("static let share: CGFloat = 0.4") && page.contains("struct AccentTrack: View"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("HomeTabBar(selection: $router.selectedTab)") && !root.contains("FocusTabBar(selection:"))
        let profile = try text("Sources/FocusUI/Screens/TabScreens.swift")
        #expect(profile.contains("@AppStorage(HomeGreeting.nameKey)") && profile.contains("TextField(\"Dein Name (optional)\""))
        let resources = try FileManager.default.contentsOfDirectory(atPath: root_().appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(resources.contains("home-background.jpg") && resources.contains("focus-brain-a2.png"))
    }

    /// Routinen (design approved 02.11.2026): reached from the Home routine card, labelled sample data only – no routine
    /// model, no persistence, no data access; play and menu are not interactive; DEBUG switches stay in DEBUG.
    @Test func routinesPageIsWiredWithSampleDataOnly() throws {
        let view = try text("Sources/FocusUI/HomeFinal/RoutinesView.swift")
        #expect(view.hasPrefix("#if canImport(UIKit)") && view.contains("Vorschau · Beispieldaten"))
        for forbidden in ["AppModel", "model.", "save(", "repository", "UserDefaults", "AppStorage", "FileManager", "Codable"] {
            #expect(!view.contains(forbidden), "\(forbidden)")
        }
        #expect(view.contains("Bald verfügbar") && view.contains("icon: .apple"))
        // Play and menu: shown, not interactive, announced as not available.
        #expect(view.contains(".allowsHitTesting(false)") && view.contains("starten, noch nicht verfügbar")
                && view.contains("Mehr Optionen, noch nicht verfügbar"))
        #expect(!view.contains("Button {} label"))                                          // no buttons without a function
        #expect(view.contains("Button { dismiss() }") && view.contains("HomeTabBar(selection: $router.selectedTab)"))
        // The disk override and the Evening switch exist in DEBUG only.
        let debug = view.components(separatedBy: "#if DEBUG")[1].components(separatedBy: "#else")[0]
        #expect(debug.contains("FOCUS_QC_ROUTINES_DIR") && debug.contains("FOCUS_QC_ROUTINE"))
        let release = view.components(separatedBy: "#else")[1].components(separatedBy: "#endif")[0]
        #expect(release.contains("private static let dir: String? = nil") && !release.contains("ProcessInfo"))
        // Wiring: route, destination, Home entry.
        #expect(try text("Sources/FocusUI/Navigation/AppRouter.swift").contains("    case routines\n"))
        #expect(try text("Sources/FocusUI/Navigation/RootView.swift").contains("case .routines: RoutinesView()"))
        #expect(try text("Sources/FocusUI/Screens/HomeView.swift").contains("routines: { router.show(.routines) }"))
        #expect(try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift").contains("Button(action: actions.routines) { RefRoutineCard(routine: data.routine) }"))
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        for file in ["routinen-background.jpg", "routinen-cover-morning.jpg", "routinen-cover-evening.jpg"] {
            #expect(resources.contains(file), "\(file)")
        }
    }

    private func root_() -> URL { root }
}
