import Foundation
import Testing
@testable import FocusCore

/// FOCUS V6 Home (docs/design/V6_HOME_LAYOUT.md): week strip from real sessions, quick list rule, compact titles and
/// descriptions (presentation only), readiness removed, five tabs.
@Suite struct HomeV6Tests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    private func berlin(firstWeekday: Int = 1) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = firstWeekday                                        // e.g. US setting: the strip still starts Monday
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    private func session(_ day: Date, activeSeconds: Double) -> SessionRecord {
        var s = SessionRecord(id: UUID(), userId: UUID(), kind: .training,
                              drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: day, appVersion: "test", device: DeviceContext(model: "t", osVersion: "0", inputMethod: .touch, displayRefreshRateHz: 60),
                              timingClock: .machAbsoluteTime)
        if activeSeconds > 0 {
            var r = PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration()))
            r.activeTrainingMs = activeSeconds * 1000
            s.preciseSaccades = r
        }
        return s
    }

    // MARK: Week strip

    /// Monday to Sunday of the week containing `now`, independent of the region's first weekday; today and future flagged.
    @Test func weekRunsMondayToSundayWithTodayMarked() {
        let cal = berlin(firstWeekday: 1)
        let now = date(2026, 10, 27, 9, cal)                                   // Tuesday
        let days = TrainingWeek.days([], now: now, calendar: cal)
        #expect(days.count == 7)
        #expect(days.map { cal.component(.day, from: $0.date) } == [26, 27, 28, 29, 30, 31, 1])
        #expect(days.map { cal.component(.weekday, from: $0.date) } == [2, 3, 4, 5, 6, 7, 1])
        #expect(days.map(\.isToday) == [false, true, false, false, false, false, false])
        #expect(days.map(\.isFuture) == [false, false, true, true, true, true, true])
        #expect(days.allSatisfy { !$0.trained })                               // empty history: no dots
    }

    /// Week change: Sunday still belongs to the old week, Monday starts a new one; year boundary and DST end.
    @Test func weekChangeAndDateLogic() {
        let cal = berlin()
        let sunday = TrainingWeek.days([], now: date(2026, 11, 1, 23, cal), calendar: cal)
        #expect(cal.component(.day, from: sunday[0].date) == 26 && sunday[6].isToday)
        let monday = TrainingWeek.days([], now: date(2026, 11, 2, 0, cal).addingTimeInterval(60), calendar: cal)
        #expect(cal.component(.day, from: monday[0].date) == 2 && monday[0].isToday && cal.component(.day, from: monday[6].date) == 8)
        let newYear = TrainingWeek.days([], now: date(2026, 12, 31, 12, cal), calendar: cal)
        #expect(newYear.map { cal.component(.day, from: $0.date) } == [28, 29, 30, 31, 1, 2, 3])
        #expect(cal.component(.year, from: newYear[6].date) == 2027)
        let dst = TrainingWeek.days([], now: date(2026, 10, 25, 12, cal), calendar: cal)   // clocks go back that Sunday
        #expect(dst.map { cal.component(.day, from: $0.date) } == [19, 20, 21, 22, 23, 24, 25])
        #expect(Set(dst.map(\.date)).count == 7 && dst.allSatisfy { cal.component(.hour, from: $0.date) == 0 })
    }

    /// Dots only for days with trained time (same rule as the activity card), sessions on different weekdays,
    /// nothing from the previous week, nothing for sessions without training time.
    @Test func trainedDaysComeFromRealSessionsOnly() {
        let cal = berlin()
        let now = date(2026, 10, 29, 18, cal)                                  // Thursday
        let sessions = [session(date(2026, 10, 26, 8, cal), activeSeconds: 120),   // Monday
                        session(date(2026, 10, 26, 20, cal), activeSeconds: 30),   // Monday again → one dot
                        session(date(2026, 10, 28, 7, cal), activeSeconds: 0),     // Wednesday, no training time
                        session(date(2026, 10, 29, 9, cal), activeSeconds: 45),    // today
                        session(date(2026, 10, 25, 9, cal), activeSeconds: 300)]   // Sunday of the previous week
        let days = TrainingWeek.days(sessions, now: now, calendar: cal)
        #expect(days.map(\.trained) == [true, false, false, true, false, false, false])
        // Consistent with the activity card's training days for the same sessions.
        let inWeek = sessions.filter { $0.createdAt >= days[0].date && TrainingActivity.activeSeconds($0) > 0 }
        #expect(Set(inWeek.map { cal.startOfDay(for: $0.createdAt) }).count == days.filter(\.trained).count)
    }

    // MARK: Quick list (D1)

    /// Suggested drill first, then the next two in catalog order (wrapping), no duplicates, at most three.
    @Test func quickPicksFollowTheCatalogAfterTheSuggestion() {
        let all = DrillCatalog.all
        func ids(_ suggested: DrillDefinition?) -> [String] { HomeQuickPicks.drills(all, suggested: suggested).map(\.id) }
        #expect(ids(PreciseSaccades.drill) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId])
        #expect(ids(VORCancellation.drill) == [VORCancellation.drillId, SmoothPursuit.drillId, GazeStabilization.drillId])
        #expect(ids(SmoothPursuit.drill) == [SmoothPursuit.drillId, GazeStabilization.drillId, TongueCircles.drillId])
        #expect(ids(GazeStabilization.drill) == [GazeStabilization.drillId, TongueCircles.drillId, AntiSaccades.drillId])
        #expect(ids(TongueCircles.drill) == [TongueCircles.drillId, AntiSaccades.drillId, NeuroBallControl.drillId])
        #expect(ids(AntiSaccades.drill) == [AntiSaccades.drillId, NeuroBallControl.drillId, ThumbPinkySwitch.drillId])
        #expect(ids(NeuroBallControl.drill) == [NeuroBallControl.drillId, ThumbPinkySwitch.drillId, PreciseSaccades.drillId])
        #expect(ids(ThumbPinkySwitch.drill) == [ThumbPinkySwitch.drillId, PreciseSaccades.drillId, Convergence.drillId])
        #expect(ids(nil) == [PreciseSaccades.drillId, Convergence.drillId, PeripheralAttention.drillId])
        for drill in all {
            let picks = ids(drill)
            #expect(picks.count == 3 && Set(picks).count == 3 && picks.first == drill.id, "\(drill.id)")
        }
        #expect(HomeQuickPicks.drills(Array(all.prefix(2)), suggested: all[1]).map(\.id) == [all[1].id, all[0].id])
        #expect(HomeQuickPicks.drills([], suggested: nil).isEmpty)
    }

    // MARK: Compact titles and descriptions (D3, D5)

    private func switchValues(_ source: String, _ property: String) -> [String: String] {
        let block = source.components(separatedBy: "var \(property): String")[1].components(separatedBy: "\n    }\n")[0]
        var result: [String: String] = [:]
        for line in block.components(separatedBy: "\n") where line.contains("drillId: \"") {
            let id = line.components(separatedBy: "case ")[1].components(separatedBy: ".drillId")[0]
            result[id] = line.components(separatedBy: "drillId: \"")[1].components(separatedBy: "\"")[0]
        }
        return result
    }

    /// Compact titles are presentation only, unique and unambiguous; full names, ids and records stay unchanged.
    @Test func compactTitlesAreUniqueAndPresentationOnly() throws {
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        let short = switchValues(names, "homeTitle")
        #expect(short == ["SmoothPursuit": "Daumen-Kreis", "PeripheralAttention": "Peripheres Sehen & Tippen",
                          "VORCancellation": "VOR-Unter\\u{00AD}drückung"])      // soft hyphen only, same visible name
        #expect(names.contains("default: name"))                                // all other drills keep their full name
        let byId = ["SmoothPursuit": SmoothPursuit.drill, "PeripheralAttention": PeripheralAttention.drill,
                    "VORCancellation": VORCancellation.drill]
        var titles = DrillCatalog.all.map(\.name)
        for (type, source) in short {
            let title = source.replacingOccurrences(of: "\\u{00AD}", with: "")   // the soft hyphen is invisible unbroken
            let drill = try #require(byId[type])
            titles[DrillCatalog.all.firstIndex { $0.id == drill.id }!] = title
            // The compact title is part of the full name and names no other drill.
            #expect(drill.name.contains(title.components(separatedBy: " & ")[0]))
            #expect(!DrillCatalog.all.contains { $0.id != drill.id && ($0.name == title || $0.name.contains(title)) })
        }
        #expect(Set(titles).count == DrillCatalog.all.count)
        // Full names unchanged in the data model; ids unchanged.
        #expect(SmoothPursuit.name == "Unendlicher Daumen-Kreis" && PeripheralAttention.name == "Peripheres Sehen & Peripheres Tippen")
        #expect(SmoothPursuit.drillId == "neuro-infinity-thumb" && PeripheralAttention.drillId == "neuro-peripheral-attention")
        // Library, history and introductions keep `drill.name`; Home uses the compact title.
        // Neuro Library 2.0 (Training tab) keeps the full drill name.
        #expect(try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift").contains("Text(drill.name)"))
        #expect(!(try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")).contains("homeTitle"))
        #expect(!(try text("Sources/FocusUI/Screens/SessionHistoryView.swift")).contains("homeTitle"))
        #expect(!(try text("Sources/FocusUI/Design/DrillIntroComponents.swift")).contains("homeTitle"))
        // VoiceOver and the start button name the full drill.
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(card.contains(".accessibilityLabel(drill.name)") && card.contains(".accessibilityLabel(\"\\(drill.name) starten\")"))
    }

    /// One functional sentence per drill: movement only, no effect or brain claims, no diagnosis.
    @Test func homeDescriptionsAreFunctional() throws {
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        let block = names.components(separatedBy: "var homeDescription: String?")[1].components(separatedBy: "\n    }\n")[0]
        let lines = block.components(separatedBy: "\n").filter { $0.contains(".drillId: \"") }
        #expect(lines.count == 11)
        for drill in DrillCatalog.all { #expect(lines.contains { $0.contains(drill.typeName + ".drillId") }, "\(drill.id)") }
        let forbidden = ["Gehirn", "Hirn", "aktiviert", "Aktivierung", "Frontallappen", "Dopamin", "verbessert", "steigert",
                         "Konzentration", "ADHS", "heilt", "Therapie", "neuronal", "Neuro", "Reflex", "trainiert dein"]
        for line in lines {
            let sentence = line.components(separatedBy: "drillId: \"")[1]
            for word in forbidden { #expect(!sentence.localizedCaseInsensitiveContains(word), "\(word): \(sentence)") }
            #expect(sentence.count <= 50, "short: \(sentence)")
        }
        // Protocol checks (see V6 report): Stroop compares word and ink (match vs conflict), not "ignore the word".
        #expect(block.contains("\"Wort und Schriftfarbe vergleichen.\"") && !block.contains("nicht aufs Wort"))
        #expect(block.contains("\"Einer liegenden Acht mit dem Blick folgen.\""))           // lying figure eight, both modes
    }

    // MARK: Home structure

    @Test func homeV6StructureUsesRealDataAndExistingRoutes() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let sections = try text("Sources/FocusUI/Screens/HomeSections.swift")
        // Home Final (02.11.2026): the page replaces week strip and quick list; the suggestion and the drill route stay.
        #expect(home.contains("let suggested = TodaysFocus.suggestion(drills: model.drills, sessions: model.sessions)"))
        #expect(home.contains("router.show(.neuroDrill(drill.id))") && home.contains("neuro: { router.selectedTab = .training }"))
        // Header: one profile button, no history button on Home (history stays in Profil › Daten & Verlauf).
        #expect(home.contains("router.selectedTab = .profile") && !home.contains("\"calendar\""))
        #expect(try text("Sources/FocusUI/Screens/TabScreens.swift").contains("router.show(.history)"))
        // Week strip: not interactive, capped Dynamic Type, one VoiceOver element.
        let strip = sections.components(separatedBy: "struct HomeWeekStrip: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(!strip.contains("Button") && !strip.contains("onTapGesture") && strip.contains(".accessibilityElement(children: .ignore)"))
        #expect(strip.contains(".dynamicTypeSize(...DynamicTypeSize.xxxLarge)"))
        // Quick list: existing drill route, "Alle Übungen" opens the library tab, 44 pt target.
        let list = sections.components(separatedBy: "struct HomeQuickList: View {")[1]
        #expect(list.contains("router.show(.neuroDrill(drill.id))") && list.contains("router.selectedTab = .training"))
        #expect(list.contains("Text(\"Alle Übungen\")") && list.contains(".frame(minHeight: 44)") && list.contains("minHeight: 66"))   // V7.3: 66 pt rows (was 64)
        // Real duration from the definition, never invented minutes.
        #expect(list.contains("Int(drill.nominalDurationSeconds)) s") && !list.contains(" min ·") && !list.contains(" min\""))
        // One colour for all tiles: no blue (measurement) or violet (skill model), no gold.
        for token in ["neuralBlue", "deepViolet", "warmGold"] { #expect(!list.contains(token), "\(token)") }
    }

    /// V6 B5 brand mark: every recommendation shows the same bundled brain – the image never depends on the drill,
    /// no per-drill hero renderings exist, and the drill-specific fallbacks are only reachable without the asset.
    @Test func allSixRecommendationsShowTheSameBrain() throws {
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        let visual = card.components(separatedBy: "private struct TodaysFocusVisual: View {")[1].components(separatedBy: "\n}\n")[0]
        let first = try #require(visual.range(of: "if let hero = NeuroAsset.homeHero {"))
        #expect(visual.range(of: "NeuroAsset.image(visual")!.lowerBound > first.upperBound)        // fallback only
        #expect(card.contains("TodaysFocusVisual(visual: drill.neuroVisual ?? .brain)"))
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("static var homeHero: UIImage? {"))                                  // no drill parameter
        #expect(art.contains("UIImage(named: \"neuro-home-hero\", in: .module, with: nil)"))
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(resources.contains("neuro-home-hero.png") && !resources.contains { $0.hasPrefix("neuro-") && $0 != "neuro-home-hero.png" })
        // Every recommendation of the catalog goes through this one card.
        // Home Final: the recommendation goes through the one Today's Focus card of the page (brain A2, A1 fallback).
        #expect(try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift").contains("RefHeroCard(focus: focus, start: actions.startFocus)"))
        #expect(DrillCatalog.all.count == 11)
    }

    /// D4: active tab by dot (shape), colour and a semibold label.
    @Test func activeTabIsMarkedBeyondColour() throws {
        let bar = try text("Sources/FocusUI/Design/FocusComponents.swift").components(separatedBy: "struct FocusTabBar: View {")[1]
        #expect(bar.contains(".fontWeight(active ? .semibold : .medium)"))
        #expect(bar.contains("if active { Circle().fill(FocusColor.sageGreen).frame(width: 4, height: 4)"))
        #expect(bar.contains(".foregroundStyle(active ? FocusColor.accentText : FocusColor.textMuted)"))
    }
}

private extension DrillDefinition {
    /// Swift type of the drill's namespace (for matching source lines).
    var typeName: String {
        switch id {
        case PreciseSaccades.drillId: "PreciseSaccades"
        case Convergence.drillId: "Convergence"
        case PeripheralAttention.drillId: "PeripheralAttention"
        case StroopClap.drillId: "StroopClap"
        case VORCancellation.drillId: "VORCancellation"
        case SmoothPursuit.drillId: "SmoothPursuit"
        case GazeStabilization.drillId: "GazeStabilization"
        case TongueCircles.drillId: "TongueCircles"
        case AntiSaccades.drillId: "AntiSaccades"
        case NeuroBallControl.drillId: "NeuroBallControl"
        case ThumbPinkySwitch.drillId: "ThumbPinkySwitch"
        default: id
        }
    }
}
