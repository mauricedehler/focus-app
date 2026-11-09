import Foundation
import Testing
@testable import FocusCore
#if canImport(AppKit)
import AppKit
#endif

/// V7.5 final Home fixes (docs/design/V7_5_HOME_AUDIT.md): one shared reference time for date line, greeting, week strip,
/// hero status and activity card; day change, return from the background, Sunday → Monday and time-zone changes;
/// soft hyphen for "Blickfolgebewegung"; the two meanings of "zuletzt"; no wrong drill for an unknown id.
@Suite struct HomeV75Tests {
    static func calendar(_ zone: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    let berlin = Self.calendar("Europe/Berlin")
    let german = Locale(identifier: "de_DE")

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0, month: Int = 10, in calendar: Calendar? = nil) -> Date {
        (calendar ?? berlin).date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private func session(at date: Date, seconds: Double = 30) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
        r.activeTrainingMs = seconds * 1000
        s.convergence = r
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        try s.lifecycle.complete(at: date.addingTimeInterval(seconds + 10), sessionTimeMs: (seconds + 10) * 1000)
        return s
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Everything Home derives from one `now` (the same functions the views call).
    private struct HomeState: Equatable {
        let today: Date?
        let weekStart: Date?
        let activityToday: Date?
        let period: HomeClock.Period
        let lastText: String
    }

    private func state(_ sessions: [SessionRecord], now: Date, calendar: Calendar) -> HomeState {
        let week = TrainingWeek.days(sessions, now: now, calendar: calendar)
        let activity = WeekActivity(sessions, now: now, calendar: calendar)
        return HomeState(today: week.first(where: \.isToday)?.date, weekStart: week.first?.date,
                         activityToday: activity.days.first(where: \.isToday)?.date,
                         period: HomeClock.period(for: now, calendar: calendar),
                         lastText: activity.last.map { HomeClock.dayText($0.date, now: now, calendar: calendar, locale: german) } ?? "")
    }

    // MARK: Refresh moments

    @Test func homeRenewsAtTheGreetingBoundariesAndAtMidnightOnly() {
        #expect(HomeClock.nextRefresh(after: date(29, 23, 30), calendar: berlin) == date(30, 0))
        #expect(HomeClock.nextRefresh(after: date(30, 0), calendar: berlin) == date(30, 5))
        #expect(HomeClock.nextRefresh(after: date(30, 4, 59), calendar: berlin) == date(30, 5))
        #expect(HomeClock.nextRefresh(after: date(30, 10), calendar: berlin) == date(30, 11))
        #expect(HomeClock.nextRefresh(after: date(30, 17, 59), calendar: berlin) == date(30, 18))
        #expect(HomeClock.nextRefresh(after: date(30, 18, 1), calendar: berlin) == date(31, 0))
        // DST end (Sun 25 Oct 2026, 03:00 → 02:00): still the next local midnight / boundary, never a fixed 24 h step.
        #expect(HomeClock.nextRefresh(after: date(24, 22), calendar: berlin) == date(25, 0))
        #expect(HomeClock.nextRefresh(after: date(25, 1), calendar: berlin) == date(25, 5))
        #expect(HomeClock.period(for: date(30, 4, 59), calendar: berlin) == .evening && HomeClock.period(for: date(30, 5), calendar: berlin) == .morning)
        #expect(HomeClock.period(for: date(30, 11), calendar: berlin) == .day && HomeClock.period(for: date(30, 18), calendar: berlin) == .evening)
        // Within one period nothing visible changes – no re-render.
        #expect(!HomeClock.isStale(shown: date(30, 11, 5), now: date(30, 17, 50), calendar: berlin))
        #expect(HomeClock.isStale(shown: date(30, 17, 50), now: date(30, 18, 0), calendar: berlin))
    }

    @Test func dayChangeWhileTheAppIsOpenMovesEveryHomePartTogether() throws {
        let sessions = [try session(at: date(29, 20))]
        let before = state(sessions, now: date(29, 23, 59), calendar: berlin)
        let wake = HomeClock.nextRefresh(after: date(29, 23, 59), calendar: berlin)
        #expect(wake == date(30, 0) && HomeClock.isStale(shown: date(29, 23, 59), now: wake, calendar: berlin))
        let after = state(sessions, now: wake, calendar: berlin)
        #expect(before.today == date(29, 0) && before.activityToday == before.today && before.lastText == "heute")
        #expect(after.today == date(30, 0) && after.activityToday == after.today && after.lastText == "gestern")
    }

    @Test func returningFromTheBackgroundNextMorningRenewsEverything() throws {
        let sessions = [try session(at: date(29, 20))]
        let shown = date(29, 21)                                                 // last rendered in the evening
        let back = date(30, 8)                                                   // app becomes active next morning
        #expect(HomeClock.isStale(shown: shown, now: back, calendar: berlin))
        let old = state(sessions, now: shown, calendar: berlin), new = state(sessions, now: back, calendar: berlin)
        #expect(old != new && new.today == date(30, 0) && new.activityToday == new.today)
        #expect(new.period == .morning && new.lastText == "gestern")
        // Same day, same period: nothing to renew.
        #expect(!HomeClock.isStale(shown: date(30, 8), now: date(30, 10, 30), calendar: berlin))
    }

    @Test func sundayToMondayStartsTheNewWeekEverywhere() throws {
        let sunday = try session(at: date(1, 21, month: 11), seconds: 60)
        let lateSunday = state([sunday], now: date(1, 23, 59, month: 11), calendar: berlin)
        let monday = state([sunday], now: date(2, 0, 1, month: 11), calendar: berlin)
        #expect(lateSunday.weekStart == date(26, 0) && monday.weekStart == date(2, 0, month: 11))
        #expect(monday.today == monday.weekStart && monday.activityToday == monday.today)
        #expect(WeekActivity([sunday], now: date(2, 0, 1, month: 11), calendar: berlin).isEmptyWeek)
        #expect(HomeClock.nextRefresh(after: date(1, 23, 59, month: 11), calendar: berlin) == date(2, 0, month: 11))
    }

    @Test func aTimeZoneChangeRecomputesAllPartsInTheNewZone() throws {
        // Monday 2 Nov 03:00 in Berlin is Sunday 1 Nov 21:00 in New York – another day and another week there.
        let instant = date(2, 3, month: 11)
        let newYork = Self.calendar("America/New_York")
        let s = try session(at: date(1, 20, month: 11, in: newYork))                // trained Sunday evening in New York
        let inBerlin = state([s], now: instant, calendar: berlin), inNewYork = state([s], now: instant, calendar: newYork)
        #expect(inBerlin.today == date(2, 0, month: 11) && inBerlin.weekStart == date(2, 0, month: 11))
        #expect(inNewYork.today == date(1, 0, month: 11, in: newYork) && inNewYork.weekStart == date(26, 0, in: newYork))
        #expect(inNewYork.activityToday == inNewYork.today && inBerlin.activityToday == inBerlin.today)
        #expect(inNewYork.lastText == "heute" && inBerlin.lastText == "heute")      // 02:00 Berlin = same Monday
        #expect(inBerlin.period == .evening && inNewYork.period == .evening)
        // The activity cache is keyed by day and time zone (AppModel), so the new zone never reuses old values.
        #expect(try text("Sources/FocusUI/AppModel.swift").contains("cache.day == day, cache.timeZone == calendar.timeZone"))
    }

    @Test func aSessionSavedAfterTheReferenceTimeStillMarksToday() throws {
        // Home keeps `now` from 08:00; training at 09:30 must still show today's dot and time.
        let later = try session(at: date(30, 9, 30))
        let week = TrainingWeek.days([later], now: date(30, 8), calendar: berlin)
        #expect(week.first(where: \.isToday)?.trained == true)
        #expect(WeekActivity([later], now: date(30, 8), calendar: berlin).activeSeconds == 30)
        // Future days stay empty.
        #expect(TrainingWeek.days([try session(at: date(31, 9))], now: date(30, 8), calendar: berlin).allSatisfy { !$0.trained })
    }

    // MARK: Shared reference time in the views

    @Test func everyHomePartReadsTheSameReferenceTime() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let card = try text("Sources/FocusUI/Screens/HomeActivityCard.swift")
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(home.components(separatedBy: "@State private var now").count == 2)            // exactly one
        // Greeting and the line below it read the one reference time (new Home 09.11.2026: no week card).
        for use in ["HomeGreeting.lines(HomeClock.period(for: now), name: name)", "HomeSayings.homeLine(for: now)"] {
            #expect(home.contains(use), "\(use)")
        }
        // `.now` only where the reference time is renewed – never read directly by a Home part.
        let body = home.components(separatedBy: "var body: some View {")[1].components(separatedBy: "/// Dialog text for an unfinished session.")[0]
        let renewals = ["{ _ in now = .now }", "now: .now) { now = .now }", "timeIntervalSince(.now)", "{ now = .now }"]
        var rest = body
        for r in renewals { rest = rest.replacingOccurrences(of: r, with: "") }
        #expect(!rest.contains(".now"), "Home body reads .now outside the refresh")
        #expect(!home.contains("Date.now.formatted") && !home.contains("greeting(for: .now)"))
        // V8: the renewal lives in the shared ReferenceTimeRefresh (Home + Progress).
        let refresh = try text("Sources/FocusUI/Design/ReferenceTimeRefresh.swift")
        #expect(home.contains(".referenceTimeRefresh($now)"))
        #expect(refresh.contains("UIApplication.significantTimeChangeNotification") && refresh.contains("HomeClock.isStale(shown: now, now: .now)"))
        #expect(refresh.contains(".task(id: now)") && refresh.contains("HomeClock.nextRefresh(after: now)") && !refresh.contains("Timer."))
        #expect(home.contains("HomeGreeting.salutation(HomeClock.period(for: date, calendar: calendar))"))
        for (source, name) in [(card, "card"), (hero, "hero")] {
            #expect(source.contains("let now: Date"), "\(name)")
            #expect(!source.contains("Date.now") && !source.contains("@State private var now") && !source.contains(".relative(presentation"), "\(name)")
        }
    }

    // MARK: Texts

    @Test func dayTextsAreDayBasedAndLocalized() {
        let now = date(30, 9)
        #expect(HomeClock.dayText(date(30, 7), now: now, calendar: berlin, locale: german) == "heute")
        #expect(HomeClock.dayText(date(30, 23), now: now, calendar: berlin, locale: german) == "heute")      // later today
        #expect(HomeClock.dayText(date(29, 23), now: now, calendar: berlin, locale: german) == "gestern")
        #expect(HomeClock.dayText(date(27, 9), now: now, calendar: berlin, locale: german) == "vor 3 Tagen")
        #expect(HomeClock.dayText(date(24, 9), now: now, calendar: berlin, locale: german) == "vor 6 Tagen")
        #expect(HomeClock.dayText(date(19, 9), now: now, calendar: berlin, locale: german) == "19. Okt.")
        #expect(HomeClock.dayText(date(29, 9), now: now, calendar: berlin, locale: Locale(identifier: "en_US")) == "yesterday")
    }

    @Test func bothZuletztTextsSayWhatTheyMean() throws {
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        let card = try text("Sources/FocusUI/Screens/HomeActivityCard.swift")
        // Hero: the recommended drill only (unchanged data logic).
        #expect(hero.contains("\"Diese Übung zuletzt: \" + HomeClock.dayText(date, now: now)"))
        #expect(hero.contains("sessions.filter { $0.phase == .completed && $0.drill?.drillId == drillId }"))
        // Card: the last completed session of any drill; label above the details at accessibility sizes.
        #expect(card.contains("Text(\"Zuletzt trainiert\")") && card.contains("if dynamicTypeSize.isAccessibilitySize {\n                    VStack(alignment: .leading, spacing: 2) { label; info }"))
        #expect(card.contains("HStack(alignment: .firstTextBaseline, spacing: 8) { label; info }"))
        // Below AX: one line when it fits, otherwise stacked (no dangling duration at .xxLarge).
        #expect(card.contains("ViewThatFits(in: .horizontal) {\n                        HStack(alignment: .firstTextBaseline, spacing: 8) { label; info }\n                        VStack(alignment: .leading, spacing: 2) { label; info }"))
        #expect(!card.contains("Text(\"Zuletzt\")") && !hero.contains("\"Zuletzt \" +"))
        let activity = try text("Sources/FocusCore/Product/WeekActivity.swift")
        #expect(activity.contains("last = TrainingActivity.lastCompleted(sessions)"))
    }

    @Test func blickfolgebewegungBreaksAtTheWordJointAtLargeSizes() throws {
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        #expect(names.contains("case SmoothPursuit.drillId: \"Blickfolge\\u{00AD}bewegung\""))
        let shown = "Blickfolge\u{00AD}bewegung"
        #expect(shown.replacingOccurrences(of: "\u{00AD}", with: "") == "Blickfolgebewegung")   // visible text unchanged
        #if canImport(AppKit)
        // In one line the soft hyphen is invisible: same width as before (normal layouts unchanged).
        let font = NSFont.systemFont(ofSize: 13, weight: .regular)
        let plain = NSAttributedString(string: "40 s · Blickfolgebewegung", attributes: [.font: font]).size().width
        let soft = NSAttributedString(string: "40 s · \(shown)", attributes: [.font: font]).size().width
        #expect(abs(plain - soft) < 0.5, "\(plain) vs \(soft)")
        #endif
    }

    // MARK: Router

    @Test func anUnknownDrillIdNeverOpensAnotherDrill() throws {
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let ios = root.components(separatedBy: "private func destination(_ route: AppRoute) -> some View {")[1]
            .components(separatedBy: "#else")[0]
        // No catch-all that silently opens the saccade introduction or history.
        #expect(!ios.contains("case .neuroDrill: ") && !ios.contains("case .neuroDrillHistory: "))
        #expect(ios.contains("case .neuroDrill(PreciseSaccades.drillId): ExerciseDetailView(profile: .saccades)"))
        #expect(ios.contains("case .neuroDrillHistory(PreciseSaccades.drillId): PreciseSaccadesHistoryView()"))
        // Every active drill has its own entry, before the safe fallback.
        let known: [(String, String)] = [("PreciseSaccades", PreciseSaccades.drillId), ("Convergence", Convergence.drillId),
                                         ("PeripheralAttention", PeripheralAttention.drillId), ("StroopClap", StroopClap.drillId),
                                         ("VORCancellation", VORCancellation.drillId), ("SmoothPursuit", SmoothPursuit.drillId),
                                         ("GazeStabilization", GazeStabilization.drillId), ("TongueCircles", TongueCircles.drillId),
                                         ("AntiSaccades", AntiSaccades.drillId), ("NeuroBallControl", NeuroBallControl.drillId),
                                         ("ThumbPinkySwitch", ThumbPinkySwitch.drillId),
                                         ("BoxBreathing", BoxBreathing.drillId), ("PhysiologicalSigh", PhysiologicalSigh.drillId),
                                         ("FourSevenEight", FourSevenEight.drillId)]
        let registry = try DrillCatalog.registry()
        #expect(Set(registry.drills.keys) == Set(known.map(\.1)), "a new drill needs its own route")
        let fallback = try #require(ios.range(of: "case .neuroDrill(let id): UnavailableDrillView(drillId: id)"))
        let historyFallback = try #require(ios.range(of: "case .neuroDrillHistory(let id): UnavailableDrillView(drillId: id)"))
        for (type, _) in known {
            let entry = try #require(ios.range(of: "case .neuroDrill(\(type).drillId):"), "\(type)")
            #expect(entry.lowerBound < fallback.lowerBound, "\(type)")
        }
        for type in ["PreciseSaccades", "Convergence", "PeripheralAttention", "StroopClap", "VORCancellation", "SmoothPursuit",
                     "GazeStabilization", "TongueCircles", "AntiSaccades", "NeuroBallControl", "ThumbPinkySwitch"] {
            let entry = try #require(ios.range(of: "case .neuroDrillHistory(\(type).drillId):"), "\(type)")
            #expect(entry.lowerBound < historyFallback.lowerBound, "\(type)")
        }
        // The fallback starts and saves nothing; the normal back navigation stays.
        let view = root.components(separatedBy: "struct UnavailableDrillView: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(view.contains("ContentUnavailableView(\"Übung nicht verfügbar\"") && !view.contains("router.") && !view.contains("model."))
        #expect(!view.contains("navigationBarBackButtonHidden"))
    }
}
