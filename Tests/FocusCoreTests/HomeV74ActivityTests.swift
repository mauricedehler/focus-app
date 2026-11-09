import Foundation
import Testing
@testable import FocusCore

/// V7.4 Premium Activity (docs/design/V7_4_ACTIVITY.md): this calendar week Monday–Sunday from stored sessions only,
/// completed vs. not completed kept apart, 0 s sessions kept, start-day rule at midnight, consistent durations, and
/// the Home card wired to it (one card, last session as footer, no QC switches).
@Suite struct HomeV74ActivityTests {
    static func calendar(_ zone: String, firstWeekday: Int = 2) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        c.firstWeekday = firstWeekday
        return c
    }

    let berlin = Self.calendar("Europe/Berlin")

    /// Thursday, 29 Oct 2026 – the week is Mon 26 Oct … Sun 1 Nov.
    private func date(_ day: Int, _ hour: Int = 9, minute: Int = 0, month: Int = 10, in calendar: Calendar? = nil) -> Date {
        (calendar ?? berlin).date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private var now: Date { date(29, 12) }

    private func neuro(at date: Date, seconds: Double, phase: SessionPhase = .completed, drillId: String = Convergence.drillId) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
        r.activeTrainingMs = seconds * 1000
        s.convergence = r
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        switch phase {
        case .completed: try s.lifecycle.complete(at: date.addingTimeInterval(seconds + 10), sessionTimeMs: (seconds + 10) * 1000)
        case .aborted: try s.lifecycle.abort(at: date.addingTimeInterval(seconds + 5), sessionTimeMs: (seconds + 5) * 1000, reason: .userCancelled)
        default: break                                                    // still running: open after an app end
        }
        return s
    }

    /// A real breathwork session from the session logic (completed).
    private func breath(at date: Date) throws -> SessionRecord {
        var r = BreathSessionRun(configuration: .quickReset(.init()), userId: Fixtures.userId, appVersion: "0.1.0",
                                 device: Fixtures.device, createdAt: date)
        try r.start(at: date)
        var t = 0.0
        while !r.isEnded && t < 400_000 { _ = r.advance(toMs: t, at: date); t += 1000.0 / 60 }
        return r.session
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Week

    @Test func weekRunsMondayToSundayInTheLocalCalendar() throws {
        let week = WeekActivity([], now: now, calendar: berlin)
        #expect(week.days.count == 7)
        #expect(week.days.first?.date == date(26, 0) && week.days.last?.date == date(1, 0, month: 11))
        #expect(week.days.map { berlin.component(.weekday, from: $0.date) } == [2, 3, 4, 5, 6, 7, 1])
        #expect(week.days.filter(\.isToday).map(\.date) == [date(29, 0)])
        #expect(week.days.filter(\.isFuture).count == 3)
        // A region whose week starts on Sunday still gets Monday–Sunday (same week as the Home week strip).
        let us = WeekActivity([], now: now, calendar: Self.calendar("Europe/Berlin", firstWeekday: 1))
        #expect(us.days.map(\.date) == week.days.map(\.date))
        #expect(week.days.map(\.date) == TrainingWeek.days([], now: now, calendar: berlin).map(\.date))
        // Week of the October 2026 DST change (Sunday 25 Oct has 25 hours): still seven distinct local days.
        let dst = WeekActivity([], now: date(25, 12), calendar: berlin)
        #expect(Set(dst.days.map(\.date)).count == 7 && dst.days.last?.date == date(25, 0) && dst.days.first?.date == date(19, 0))
    }

    @Test func aNewWeekStartsEmpty() throws {
        let sunday = try neuro(at: date(25, 23, minute: 30), seconds: 90)
        let thursday = try neuro(at: date(29, 8), seconds: 30)
        // On Sunday the session belongs to that week …
        let old = WeekActivity([sunday], now: date(25, 23, minute: 50), calendar: berlin)
        #expect(old.activeSeconds == 90 && old.days.last?.activeSeconds == 90)
        // … on Monday 00:05 a new week begins, without carrying anything over.
        let monday = WeekActivity([sunday], now: date(26, 0, minute: 5), calendar: berlin)
        #expect(monday.activeSeconds == 0 && monday.isEmptyWeek && monday.days.first?.isToday == true && monday.hasAnyTraining)
        #expect(monday.last?.id == sunday.id)                                                  // last session stays
        let both = WeekActivity([sunday, thursday], now: now, calendar: berlin)
        #expect(both.activeSeconds == 30 && both.completedSessions == 1 && both.trainingDays == 1)
    }

    @Test func daysFollowTheUsersTimeZone() throws {
        // Monday 26 Oct 03:00 in Berlin is Sunday 25 Oct 22:00 in New York – a different calendar week there.
        let s = try neuro(at: date(26, 3), seconds: 45)
        let berlinWeek = WeekActivity([s], now: now, calendar: berlin)
        let newYork = Self.calendar("America/New_York")
        let newYorkWeek = WeekActivity([s], now: now, calendar: newYork)
        #expect(berlinWeek.activeSeconds == 45 && berlinWeek.days[0].activeSeconds == 45)
        #expect(newYorkWeek.activeSeconds == 0 && newYorkWeek.isEmptyWeek)
        let tokyoWeek = WeekActivity([s], now: now, calendar: Self.calendar("Asia/Tokyo"))
        #expect(tokyoWeek.days[0].activeSeconds == 45)                                        // Mon 10:00 in Tokyo
    }

    @Test func aSessionOverMidnightCountsOnItsStartDay() throws {
        // Started Wednesday 23:58 with 5 min active time: no split is estimated – the whole time stays on Wednesday.
        let s = try neuro(at: date(28, 23, minute: 58), seconds: 300)
        let week = WeekActivity([s], now: now, calendar: berlin)
        #expect(week.days[2].activeSeconds == 300 && week.days[3].activeSeconds == 0)
        #expect(week.trainingDays == 1 && week.activeSeconds == 300)
        // Sunday 23:58 → stays in the old week even though it ended on Monday.
        let late = try neuro(at: date(25, 23, minute: 58), seconds: 300)
        #expect(WeekActivity([late], now: now, calendar: berlin).activeSeconds == 0)
    }

    // MARK: Session kinds

    @Test func zeroSecondSessionsStayButAddNoTimeAndNoTrainingDay() throws {
        let zero = try neuro(at: date(29, 8), seconds: 0)
        let week = WeekActivity([zero], now: now, calendar: berlin)
        #expect(week.completedSessions == 1 && week.activeSeconds == 0 && week.trainingDays == 0)
        #expect(!week.isEmptyWeek && week.hasAnyTraining && week.last?.id == zero.id && week.last?.activeSeconds == 0)
        // Next to a real session it is counted, but the day only counts once and only because of positive time.
        let real = try neuro(at: date(27, 8), seconds: 40)
        let mixed = WeekActivity([zero, real], now: now, calendar: berlin)
        #expect(mixed.completedSessions == 2 && mixed.trainingDays == 1 && mixed.activeSeconds == 40)
        #expect(mixed.days[3].activeSeconds == 0 && !mixed.days[3].isTrainingDay)
    }

    @Test func endedEarlySessionsCountTheirTimeButNeverAsCompleted() throws {
        let aborted = try neuro(at: date(28, 8), seconds: 20, phase: .aborted)
        let open = try neuro(at: date(27, 8), seconds: 15, phase: .running)
        let nothing = try neuro(at: date(29, 8), seconds: 0, phase: .aborted)
        let week = WeekActivity([aborted, open, nothing], now: now, calendar: berlin)
        #expect(week.activeSeconds == 35 && week.completedSessions == 0 && week.notCompletedSessions == 2)
        #expect(week.trainingDays == 2 && week.last == nil)
        // Aborted before any training: no time, no session, nothing to show.
        let empty = WeekActivity([nothing], now: now, calendar: berlin)
        #expect(empty.isEmptyWeek && !empty.hasAnyTraining && empty.notCompletedSessions == 0)
        // The stored semantics are unchanged: aborted is not completed.
        #expect(aborted.phase == .aborted && TrainingActivity.lastCompleted([aborted]) == nil)
    }

    @Test func neurodrillsAndBreathworkAreSplitOnlyWhenBothExist() throws {
        let n = try neuro(at: date(27, 8), seconds: 120)
        let b = try breath(at: date(28, 19))
        let breathSeconds = TrainingActivity.activeSeconds(b)
        #expect(breathSeconds > 0)
        let week = WeekActivity([n, b], now: now, calendar: berlin)
        #expect(week.neuroSeconds == 120 && week.breathworkSeconds == breathSeconds)
        #expect(week.activeSeconds == 120 + breathSeconds && week.showsSplit && week.completedSessions == 2)
        #expect(!WeekActivity([n], now: now, calendar: berlin).showsSplit && !WeekActivity([b], now: now, calendar: berlin).showsSplit)
        #expect(WeekActivity([b], now: now, calendar: berlin).last?.isBreathwork == true)
    }

    @Test func lastIsTheNewestCompletedSessionOfAnyDrillAndAnyWeek() throws {
        let older = try neuro(at: date(20, 8), seconds: 60, drillId: StroopClap.drillId)
        let newer = try neuro(at: date(22, 8), seconds: 45, drillId: SmoothPursuit.drillId)
        let abortedLater = try neuro(at: date(29, 8), seconds: 30, phase: .aborted)
        let week = WeekActivity([older, abortedLater, newer], now: now, calendar: berlin)
        #expect(week.last?.id == newer.id && week.last?.drillId == SmoothPursuit.drillId && week.last?.activeSeconds == 45)
        #expect(week.last?.date == date(22, 8) && week.last?.isBreathwork == false)
    }

    // MARK: Empty states

    @Test func emptyStatesComeFromTheData() throws {
        let none = WeekActivity([], now: now, calendar: berlin)
        #expect(!none.hasAnyTraining && none.last == nil && none.isEmptyWeek && none.days.allSatisfy { $0.activeSeconds == 0 })
        let one = WeekActivity([try neuro(at: date(29, 7), seconds: 30)], now: now, calendar: berlin)
        #expect(one.completedSessions == 1 && one.trainingDays == 1 && one.activeSeconds == 30 && one.days[3].isTrainingDay)
        let earlier = WeekActivity([try neuro(at: date(20, 18), seconds: 60), try neuro(at: date(18, 8), seconds: 45)],
                                   now: now, calendar: berlin)
        #expect(earlier.isEmptyWeek && earlier.hasAnyTraining && earlier.last != nil && earlier.completedSessions == 0)
        let several = WeekActivity([try neuro(at: date(26, 8), seconds: 30), try neuro(at: date(26, 18), seconds: 40),
                                    try neuro(at: date(28, 8), seconds: 50)], now: now, calendar: berlin)
        #expect(several.trainingDays == 2 && several.completedSessions == 3 && several.days[0].activeSeconds == 70)
    }

    // MARK: Durations

    @Test func durationsAreShortAndConsistent() {
        let cases: [(Double, String)] = [(0, "0 s"), (0.4, "0 s"), (45, "45 s"), (59.4, "59 s"), (59.6, "1 min"), (60, "1 min"),
                                         (90, "1 min 30 s"), (720, "12 min"), (3599, "59 min 59 s"), (3600, "1 h"),
                                         (3900, "1 h 5 min"), (3929, "1 h 5 min"), (-3, "0 s")]
        for (seconds, expected) in cases { #expect(ActivityDuration.text(seconds) == expected, "\(seconds)") }
    }

    // MARK: Updates

    @Test func newSessionsAndNewDaysAreNeverServedFromAStaleCache() throws {
        let first = try neuro(at: date(27, 8), seconds: 30)
        let before = WeekActivity([first], now: now, calendar: berlin)
        let after = WeekActivity([first, try neuro(at: date(29, 11), seconds: 40)], now: now, calendar: berlin)
        #expect(before.activeSeconds == 30 && after.activeSeconds == 70 && after.completedSessions == 2 && before != after)
        // A session saved later today (after the card's reference time) still belongs to today.
        let later = try neuro(at: date(29, 18), seconds: 20)
        #expect(WeekActivity([later], now: now, calendar: berlin).days[3].activeSeconds == 20)
        let model = try text("Sources/FocusUI/AppModel.swift")
        #expect(model.contains("didSet { weekActivityCache = nil; periodActivityCache = [:]; firstActivityCache = nil }"))                          // new/changed sessions
        #expect(model.contains("cache.day == day, cache.timeZone == calendar.timeZone"))       // day, week, time zone
        #expect(model.contains("@ObservationIgnored private var weekActivityCache"))
        let card = try text("Sources/FocusUI/Screens/HomeActivityCard.swift")
        #expect(card.contains("model.weekActivity(now: now)"))
        // V7.5: the refresh moved to Home's shared reference time (HomeV75Tests); the card receives `now`.
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let refresh = try text("Sources/FocusUI/Design/ReferenceTimeRefresh.swift")
        #expect(home.contains(".referenceTimeRefresh($now)") && refresh.contains("UIApplication.significantTimeChangeNotification") && refresh.contains("phase == .active"))
        #expect(card.contains("let now: Date") && !card.contains("@State private var now"))
    }

    // MARK: Home wiring

    @Test func homeShowsOneActivityCardWithTheLastSessionAsFooter() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let card = try text("Sources/FocusUI/Screens/HomeActivityCard.swift")
        // Home Final replaced the activity card by "Deine Woche"; the new Home (09.11.2026) shows neither – activity is in Fortschritt.
        #expect(!home.contains("CompletedWeek(") && !home.contains("LastTrainedCard") && !home.contains("activityCard"))
        #expect(!home.contains("rangeMenu") && !home.contains("FocusChart("))
        // Debug study removed: no preview, no QC switches on the Home path.
        let preview = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/FocusUI/Screens/HomeActivityPreview.swift")
        #expect(!FileManager.default.fileExists(atPath: preview.path))
        for source in [home, card] {
            #expect(!source.contains("FOCUS_QC_ACTIVITY") && !source.contains("FOCUS_QC_SCROLL") && !source.contains("defaultScrollAnchor"))
            for word in ["Streak", "Serie", "Ziel", "Score", "%", "Rekord", "Super", "verpasst"] {
                #expect(!source.contains(word), "\(word)")
            }
        }
        // Footer: the stored last completed session, opening its existing detail view.
        #expect(card.contains("if let last = week.last { lastLine(last) }") && card.contains("router.show(.sessionDetail(last.id))"))
        #expect(card.contains("\"Zuletzt trainiert: "))
        // V7.5: no "nicht abgeschlossen" note on Home; ended-early time still counts (WeekActivity keeps the value).
        #expect(!card.contains("nicht abgeschlossen") && !card.contains("notCompletedSessions"))
        // The hero's "Zuletzt" stays the recommended drill only (unchanged).
        let hero = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(hero.contains("TodaysFocusStatus(drillId: drill.id, sessions: model.sessions)"))
        // Approved empty states, no oversized zero.
        #expect(card.contains("\"Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.\""))
        #expect(card.contains("\"Diese Woche noch keine Trainingszeit.\""))
        #expect(card.contains("} else if week.activeSeconds == 0 {"))
        // Accessibility: range below the title at AX sizes, bars as one readable element, today not by colour alone.
        #expect(card.contains("if dynamicTypeSize.isAccessibilitySize {") && card.contains("ActivityBars(items: items, accessibilityText: Self.barsSpoken(week)"))
        // V8: the bars are the shared ActivityBars (Home = Progress): bold label + underline for today, one VoiceOver element.
        let bars = try text("Sources/FocusUI/Design/ActivityComponents.swift")
        #expect(bars.contains("fontWeight(item.isCurrent ? .bold : .regular)") && bars.contains("Capsule().fill(item.isCurrent ? FocusColor.accentText : .clear)"))
        #expect(bars.contains(".accessibilityElement(children: .ignore)") && bars.contains(".accessibilityLabel(accessibilityText)"))
        #expect(!card.contains("withAnimation") && !card.contains(".animation(") && !card.contains(".shadow("))
        // Localized system formatters instead of fixed German date formats.
        #expect(card.contains("veryShortStandaloneWeekdaySymbols") && card.contains("HomeClock.dayText(") && !card.contains("de_DE"))
    }
}
