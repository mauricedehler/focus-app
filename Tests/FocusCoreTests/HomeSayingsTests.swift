import Foundation
import Testing
@testable import FocusCore

/// Home: the date under the greeting and the slot for the daily saying – nothing invented while the collection is empty.
@Suite struct HomeSayingsTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func dateLineIsGermanWithoutYear() {
        #expect(HomeDateLine.text(for: date(2026, 11, 3), calendar: calendar) == "Dienstag, 3. November")
        #expect(HomeDateLine.text(for: date(2026, 1, 1), calendar: calendar) == "Donnerstag, 1. Januar")
    }

    @Test func noSayingWhileTheCollectionIsEmpty() {
        #expect(HomeSayings.saying(for: date(2026, 11, 3), calendar: calendar, in: []) == nil)
        #expect(HomeSayings.saying(for: date(2026, 11, 3), calendar: calendar, in: ["  ", ""]) == nil)
    }

    @Test func oneSayingPerDayInAFixedRotation() {
        let sayings = ["A", "B", "C"]
        let morning = HomeSayings.saying(for: date(2026, 11, 3, 7), calendar: calendar, in: sayings)
        let evening = HomeSayings.saying(for: date(2026, 11, 3, 23), calendar: calendar, in: sayings)
        #expect(morning != nil && morning == evening)                       // the same all day
        let week = (3...8).map { HomeSayings.saying(for: date(2026, 11, $0), calendar: calendar, in: sayings)! }
        #expect(week[0] != week[1] && week[0] == week[3])                    // next day the next one, every 3 days again
        #expect(Set(week) == Set(sayings))
    }
}
