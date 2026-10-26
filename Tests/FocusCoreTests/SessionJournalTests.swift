import Foundation
import Testing
@testable import FocusCore

/// D-016: "Alle Sessions" as a journal – grouping by day, day totals, day band position, duration texts.
@Suite struct SessionJournalTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()

    private func date(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: d, hour: h, minute: m))!
    }

    private func session(at date: Date, activeMs: Double?) -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        if let activeMs {
            var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
            r.activeTrainingMs = activeMs
            s.convergence = r
        }
        return s
    }

    @Test func groupsByCalendarDayNewestFirst() {
        let a = session(at: date(25, 9, 34), activeMs: 45_000)
        let b = session(at: date(25, 18, 52), activeMs: 40_000)
        let c = session(at: date(26, 0, 14), activeMs: 30_000)   // just after midnight → its own day
        let d = session(at: date(24, 23, 57), activeMs: nil)      // no active time stored → counts 0 s
        let days = SessionJournal.days([a, d, c, b], calendar: calendar)

        #expect(days.map(\.start) == [date(26, 0), date(25, 0), date(24, 0)])
        #expect(days[1].sessions.map(\.id) == [b.id, a.id])      // newest first inside the day
        #expect(days[1].activeSeconds == 85)
        #expect(days[2].activeSeconds == 0)
        #expect(days.flatMap(\.sessions).count == 4)             // nothing dropped, nothing invented
    }

    @Test func emptyInputHasNoDays() {
        #expect(SessionJournal.days([], calendar: calendar).isEmpty)
    }

    @Test func dayFractionMapsWallClockTime() {
        #expect(SessionJournal.dayFraction(date(20, 0), calendar: calendar) == 0)
        #expect(abs(SessionJournal.dayFraction(date(20, 12), calendar: calendar) - 0.5) < 1e-9)
        #expect(abs(SessionJournal.dayFraction(date(20, 18), calendar: calendar) - 0.75) < 1e-9)
        // 25 Oct 2026 has 25 hours (end of daylight saving time in Berlin): 12:00 still sits in the middle.
        #expect(abs(SessionJournal.dayFraction(date(25, 12), calendar: calendar) - 0.5) < 1e-9)
    }

    @Test func durationTexts() {
        #expect(SessionJournal.clockText(40) == "0:40")
        #expect(SessionJournal.clockText(370) == "6:10")
        #expect(SessionJournal.clockText(3900) == "1:05:00")
        #expect(SessionJournal.totalText(45) == "45 s")
        #expect(SessionJournal.totalText(120) == "2 min")
        #expect(SessionJournal.totalText(370) == "6 min 10 s")
        #expect(SessionJournal.totalText(3900) == "1 h 05 min")
    }
}
