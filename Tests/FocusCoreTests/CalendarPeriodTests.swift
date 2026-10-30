import Foundation
import Testing
@testable import FocusCore

/// V8 unified calendar activity (docs/design/V8_PROGRESS.md §11–13): calendar week (Mon–Sun), month and year in the
/// local calendar; navigation bounds; one aggregation for Home and Progress; the V7 session rules.
@Suite struct CalendarPeriodTests {
    static func calendar(_ zone: String, firstWeekday: Int = 2) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        c.firstWeekday = firstWeekday
        return c
    }

    let berlin = Self.calendar("Europe/Berlin")

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0, in calendar: Calendar? = nil) -> Date {
        (calendar ?? berlin).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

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
        default: break
        }
        return s
    }

    private func breath(at date: Date, abortAfterMs: Double? = nil) throws -> SessionRecord {
        // Quick Reset (completed) or Daily Regulation ended early (as in BreathworkActivityTests).
        let configuration: BreathModeConfiguration = abortAfterMs == nil ? .quickReset(.init()) : .dailyRegulation(.init())
        var r = BreathSessionRun(configuration: configuration, userId: Fixtures.userId, appVersion: "0.1.0",
                                 device: Fixtures.device, createdAt: date)
        try r.start(at: date)
        var t = 0.0
        while !r.isEnded && t < 400_000 {
            if let a = abortAfterMs, t >= a { r.abort(atMs: t, at: date); break }
            _ = r.advance(toMs: t, at: date)
            t += 1000.0 / 60
        }
        return r.session
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Boundaries

    @Test func weeksRunMondayToSundayInEveryRegionAndZone() {
        for zone in ["Europe/Berlin", "America/New_York", "Asia/Tokyo"] {
            for firstWeekday in [1, 2] {
                let cal = Self.calendar(zone, firstWeekday: firstWeekday)
                let week = CalendarPeriod.current(.week, now: date(2026, 10, 29, 12, in: cal), calendar: cal)
                #expect(week.start == date(2026, 10, 26, in: cal) && week.end == date(2026, 11, 2, in: cal), "\(zone)")
                let days = week.bucketStarts(calendar: cal)
                #expect(days.count == 7 && days.map { cal.component(.weekday, from: $0) } == [2, 3, 4, 5, 6, 7, 1], "\(zone)")
            }
        }
        // Sunday 23:59 and Monday 00:00 belong to different weeks.
        #expect(CalendarPeriod.current(.week, now: date(2026, 11, 1, 23, 59), calendar: berlin).start == date(2026, 10, 26))
        #expect(CalendarPeriod.current(.week, now: date(2026, 11, 2, 0, 0), calendar: berlin).start == date(2026, 11, 2))
    }

    @Test func monthsAndLeapYearsHaveTheirRealLength() {
        let cases: [(Int, Int, Int)] = [(2026, 10, 31), (2026, 11, 30), (2027, 2, 28), (2028, 2, 29), (2026, 12, 31)]
        for (y, m, days) in cases {
            let month = CalendarPeriod.current(.month, now: date(y, m, 15, 9), calendar: berlin)
            #expect(month.start == date(y, m, 1) && month.bucketStarts(calendar: berlin).count == days, "\(y)-\(m)")
            #expect(month.end == berlin.date(byAdding: .month, value: 1, to: date(y, m, 1)))
        }
        let year = CalendarPeriod.current(.year, now: date(2028, 2, 29, 9), calendar: berlin)
        #expect(year.start == date(2028, 1, 1) && year.end == date(2029, 1, 1) && year.bucketStarts(calendar: berlin).count == 12)
        let leap = PeriodActivity([try! neuro(at: date(2028, 2, 29, 8), seconds: 60)], period: year, now: date(2028, 3, 5), calendar: berlin)
        #expect(leap.buckets[1].activeSeconds == 60 && leap.trainingDays == 1)
    }

    @Test func aWeekAcrossNewYearStaysOneWeek() {
        let week = CalendarPeriod.current(.week, now: date(2027, 1, 1, 10), calendar: berlin)
        #expect(week.start == date(2026, 12, 28) && week.end == date(2027, 1, 4))
        #expect(CalendarPeriod.current(.year, now: date(2027, 1, 1, 10), calendar: berlin).start == date(2027, 1, 1))
        #expect(week.previous(calendar: berlin).start == date(2026, 12, 21))
    }

    @Test func daylightSavingChangesKeepSevenLocalDays() {
        // 29 Mar 2026 (23 h) and 25 Oct 2026 (25 h) in Berlin.
        for now in [date(2026, 3, 29, 12), date(2026, 10, 25, 12)] {
            let week = CalendarPeriod.current(.week, now: now, calendar: berlin)
            let days = week.bucketStarts(calendar: berlin)
            #expect(days.count == 7 && days.allSatisfy { berlin.component(.hour, from: $0) == 0 })
            #expect(days.last == berlin.startOfDay(for: now))
        }
        #expect(CalendarPeriod.current(.month, now: date(2026, 3, 29, 12), calendar: berlin).bucketStarts(calendar: berlin).count == 31)
    }

    @Test func timeZonesMoveTheBoundaries() throws {
        // Monday 2 Nov 03:00 in Berlin is Sunday 1 Nov 21:00 in New York.
        let instant = date(2026, 11, 2, 3)
        let ny = Self.calendar("America/New_York")
        #expect(CalendarPeriod.current(.week, now: instant, calendar: berlin).start == date(2026, 11, 2))
        #expect(CalendarPeriod.current(.week, now: instant, calendar: ny).start == date(2026, 10, 26, in: ny))
        // 31 Oct 23:30 in New York is already November in Berlin.
        let s = try neuro(at: date(2026, 10, 31, 23, 30, in: ny), seconds: 45)
        let nyOct = PeriodActivity([s], period: .current(.month, now: date(2026, 10, 31, 23, 45, in: ny), calendar: ny),
                                   now: date(2026, 11, 2, in: ny), calendar: ny)
        let berlinNov = PeriodActivity([s], period: .current(.month, now: instant, calendar: berlin), now: instant, calendar: berlin)
        #expect(nyOct.activeSeconds == 45 && berlinNov.activeSeconds == 45 && berlinNov.buckets[0].activeSeconds == 45)
    }

    // MARK: Navigation

    @Test func navigationNeverEntersTheFutureNorEmptyTimeBeforeTheFirstSession() throws {
        let now = date(2026, 10, 30, 9)
        let current = CalendarPeriod.current(.week, now: now, calendar: berlin)
        #expect(current.next(now: now, calendar: berlin) == nil && current.isCurrent(now: now))
        let last = current.previous(calendar: berlin)
        #expect(last.start == date(2026, 10, 19) && last.end == current.start && !last.isCurrent(now: now))
        #expect(last.next(now: now, calendar: berlin) == current)
        // Back only while earlier periods can hold stored activity.
        let first = try neuro(at: date(2026, 10, 20, 8), seconds: 30)
        let firstDate = PeriodActivity.firstActivity([first])
        #expect(current.canGoBack(firstActivity: firstDate) && !last.canGoBack(firstActivity: firstDate))
        #expect(!current.canGoBack(firstActivity: nil))
        // Sessions that never count (aborted before any training) do not extend the navigation.
        let empty = try neuro(at: date(2026, 9, 1, 8), seconds: 0, phase: .aborted)
        #expect(PeriodActivity.firstActivity([empty, first]) == date(2026, 10, 20, 8))
        // Months and years step by calendar units.
        let month = CalendarPeriod.current(.month, now: now, calendar: berlin)
        #expect(month.previous(calendar: berlin).start == date(2026, 9, 1) && month.next(now: now, calendar: berlin) == nil)
        #expect(CalendarPeriod.current(.year, now: now, calendar: berlin).previous(calendar: berlin).start == date(2025, 1, 1))
    }

    @Test func switchingTheKindKeepsTheReferenceDay() {
        let now = date(2026, 10, 30, 9)
        let current = CalendarPeriod.current(.week, now: now, calendar: berlin)
        #expect(current.switching(to: .month, now: now, calendar: berlin).start == date(2026, 10, 1))
        // "Last week" of 28 Sep – 4 Oct → September (its first day).
        let crossing = CalendarPeriod.containing(date(2026, 10, 2), kind: .week, calendar: berlin)
        #expect(crossing.start == date(2026, 9, 28))
        #expect(crossing.switching(to: .month, now: now, calendar: berlin).start == date(2026, 9, 1))
        #expect(crossing.switching(to: .year, now: now, calendar: berlin).start == date(2026, 1, 1))
        // Back from an old month to weeks: the week of its first day; from the current month: this week.
        let september = CalendarPeriod.containing(date(2026, 9, 10), kind: .month, calendar: berlin)
        #expect(september.switching(to: .week, now: now, calendar: berlin).start == date(2026, 8, 31))
        #expect(CalendarPeriod.current(.month, now: now, calendar: berlin).switching(to: .week, now: now, calendar: berlin) == current)
    }

    // MARK: Aggregation

    @Test func homeAndProgressComputeTheSameWeek() throws {
        var sessions: [SessionRecord] = []
        for (offset, hour, seconds, phase) in [(-20, 9, 30.0, SessionPhase.completed), (-8, 23, 45, .completed), (-6, 0, 20, .aborted),
                                               (-3, 12, 0, .completed), (-2, 7, 90, .completed), (-1, 23, 15, .running), (0, 8, 60, .completed)] {
            sessions.append(try neuro(at: berlin.date(byAdding: .day, value: offset, to: date(2026, 10, 30, hour))!, seconds: seconds, phase: phase))
        }
        sessions.append(try breath(at: date(2026, 10, 27, 19)))
        // Every hour of three weeks around the DST change: Home's week == Progress' current week.
        var now = date(2026, 10, 12)
        while now < date(2026, 11, 2) {
            let home = WeekActivity(sessions, now: now, calendar: berlin)
            let progress = PeriodActivity(sessions, period: .current(.week, now: now, calendar: berlin), now: now, calendar: berlin)
            #expect(home.days.map(\.date) == progress.buckets.map(\.start))
            #expect(home.days.map(\.activeSeconds) == progress.buckets.map(\.activeSeconds))
            #expect(home.days.map(\.isToday) == progress.buckets.map(\.isCurrent) && home.days.map(\.isFuture) == progress.buckets.map(\.isFuture))
            #expect(home.activeSeconds == progress.activeSeconds && home.completedSessions == progress.completedSessions)
            #expect(home.trainingDays == progress.trainingDays && home.neuroSeconds == progress.neuroSeconds
                    && home.breathworkSeconds == progress.breathworkSeconds && home.notCompletedSessions == progress.notCompletedSessions)
            now = berlin.date(byAdding: .hour, value: 5, to: now)!
        }
        let week = try text("Sources/FocusCore/Product/WeekActivity.swift")
        #expect(week.contains("let week = PeriodActivity(sessions, period: .current(.week, now: now, calendar: calendar)"))
    }

    @Test func sessionRulesMatchV7() throws {
        let now = date(2026, 10, 30, 12)
        let period = CalendarPeriod.current(.month, now: now, calendar: berlin)
        let zero = try neuro(at: date(2026, 10, 5, 9), seconds: 0)
        let aborted = try neuro(at: date(2026, 10, 6, 9), seconds: 20, phase: .aborted)
        let open = try neuro(at: date(2026, 10, 7, 9), seconds: 15, phase: .running)
        let late = try neuro(at: date(2026, 10, 8, 23, 58), seconds: 300)                // over midnight: start day
        let later = try neuro(at: date(2026, 10, 30, 18), seconds: 40)                   // after `now`, still today
        let future = try neuro(at: date(2026, 10, 31, 9), seconds: 40)                   // tomorrow: never counted
        let a = PeriodActivity([zero, aborted, open, late, later, future], period: period, now: now, calendar: berlin)
        #expect(a.completedSessions == 3 && a.notCompletedSessions == 2)               // zero, late, later
        #expect(a.activeSeconds == 20 + 15 + 300 + 40 && a.trainingDays == 4)
        #expect(a.buckets[7].activeSeconds == 300 && a.buckets[8].activeSeconds == 0)   // 8 Oct, not 9 Oct
        #expect(a.buckets[29].activeSeconds == 40 && a.buckets[29].isCurrent && a.buckets[30].isFuture && a.buckets[30].activeSeconds == 0)
        #expect(!a.isEmpty && PeriodActivity([], period: period, now: now, calendar: berlin).isEmpty)
        #expect(PeriodActivity([zero], period: period, now: now, calendar: berlin).isEmpty == false)  // a completed 0 s session
    }

    @Test func splitDistributionAndCyclesComeFromTheSameSessions() throws {
        let now = date(2026, 10, 30, 12)
        let b1 = try breath(at: date(2026, 10, 27, 19))
        let b2 = try breath(at: date(2026, 10, 28, 19), abortAfterMs: 3000 + 20_000)          // ended early: time + cycles, not completed
        let n1 = try neuro(at: date(2026, 10, 26, 8), seconds: 120, drillId: StroopClap.drillId)
        let n2 = try neuro(at: date(2026, 10, 29, 8), seconds: 60, drillId: Convergence.drillId)
        let n3 = try neuro(at: date(2026, 10, 29, 9), seconds: 60, drillId: PreciseSaccades.drillId)
        let a = PeriodActivity([b1, b2, n1, n2, n3], period: .current(.week, now: now, calendar: berlin), now: now, calendar: berlin)
        let breathTime = TrainingActivity.activeSeconds(b1) + TrainingActivity.activeSeconds(b2)
        #expect(a.neuroSeconds == 240 && abs(a.breathworkSeconds - breathTime) < 1e-9 && a.showsSplit)
        #expect(b2.phase == .aborted && TrainingActivity.activeSeconds(b2) > 0)
        #expect(a.completedSessions == 4 && a.notCompletedSessions == 1)
        #expect(a.completedCycles == (b1.breathwork?.completedCycles ?? 0) + (b2.breathwork?.completedCycles ?? 0))
        #expect(a.drills.first?.drillId == StroopClap.drillId)
        #expect(a.drills.filter { !$0.isBreathwork }.map(\.drillId) == [StroopClap.drillId, Convergence.drillId, PreciseSaccades.drillId])
        #expect(a.drills.contains { $0.drillId == PhysiologicalSigh.drillId && $0.isBreathwork })
        #expect(abs(a.drills.map(\.activeSeconds).reduce(0, +) - a.activeSeconds) < 1e-9)
    }

    @Test func theAppCachesPeriodsPerSessionStateDayAndZone() throws {
        let model = try text("Sources/FocusUI/AppModel.swift")
        #expect(model.contains("didSet { weekActivityCache = nil; periodActivityCache = [:]; firstActivityCache = nil }"))
        #expect(model.contains("PeriodKey(period: period, day: calendar.startOfDay(for: now), timeZone: calendar.timeZone)"))
    }
}
