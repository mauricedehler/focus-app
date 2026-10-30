import Foundation
import Testing
@testable import FocusCore

/// V9 time-of-day landscape: 05:00–17:59 sunrise, 18:00–04:59 sunset, local device time, fixed for a session.
@Suite struct BreathworkLandscapeTests {
    static func calendar(_ zone: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    let berlin = Self.calendar("Europe/Berlin")

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0, _ s: Int = 0, in cal: Calendar? = nil) -> Date {
        (cal ?? berlin).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min, second: s))!
    }

    @Test func boundariesAreFiveAndEighteenLocalTime() {
        #expect(BreathworkLandscapeSchedule.sunriseStartHour == 5 && BreathworkLandscapeSchedule.sunsetStartHour == 18)
        let cases: [(Int, Int, Int, BreathworkLandscape)] = [
            (4, 59, 59, .sunset), (5, 0, 0, .sunrise), (12, 0, 0, .sunrise), (17, 59, 59, .sunrise),
            (18, 0, 0, .sunset), (23, 59, 59, .sunset), (0, 0, 0, .sunset), (2, 30, 0, .sunset),
        ]
        for (h, m, s, expected) in cases {
            #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 10, 30, h, m, s), calendar: berlin) == expected, "\(h):\(m):\(s)")
        }
    }

    @Test func midnightStaysSunsetOnBothSides() {
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 10, 30, 23, 59, 59), calendar: berlin) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 10, 31, 0, 0, 0), calendar: berlin) == .sunset)
        // New Year and a 31st → 1st change do not matter: only the local hour counts.
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2027, 1, 1, 0, 30), calendar: berlin) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2027, 1, 1, 5, 0), calendar: berlin) == .sunrise)
    }

    @Test func theLocalTimeZoneDecides() {
        // 06:00 UTC: 07:00 in Berlin (sunrise), 01:00 in New York (sunset), 15:00 in Tokyo (sunrise).
        let instant = date(2026, 10, 30, 6, in: Self.calendar("UTC"))
        #expect(BreathworkLandscapeSchedule.landscape(at: instant, calendar: Self.calendar("Europe/Berlin")) == .sunrise)
        #expect(BreathworkLandscapeSchedule.landscape(at: instant, calendar: Self.calendar("America/New_York")) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: instant, calendar: Self.calendar("Asia/Tokyo")) == .sunrise)
        // 17:30 UTC: 18:30 in Berlin (sunset), 13:30 in New York (sunrise).
        let evening = date(2026, 10, 30, 17, 30, in: Self.calendar("UTC"))
        #expect(BreathworkLandscapeSchedule.landscape(at: evening, calendar: Self.calendar("Europe/Berlin")) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: evening, calendar: Self.calendar("America/New_York")) == .sunrise)
    }

    @Test func daylightSavingChangesFollowTheWallClock() {
        // 29 Mar 2026: 02:00 → 03:00; 25 Oct 2026: 03:00 → 02:00 (Berlin). The rule reads the local hour only.
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 3, 29, 4, 59), calendar: berlin) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 3, 29, 5, 0), calendar: berlin) == .sunrise)
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 10, 25, 4, 59), calendar: berlin) == .sunset)
        #expect(BreathworkLandscapeSchedule.landscape(at: date(2026, 10, 25, 5, 0), calendar: berlin) == .sunrise)
    }

    @Test func theRuleIsPureAndUsesNoLocationOrService() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("Sources/FocusCore/Product/BreathworkLandscape.swift"), encoding: .utf8)
        for forbidden in ["CoreLocation", "CLLocation", "URLSession", "WeatherKit", "Date()", ".now"] {
            #expect(!source.contains(forbidden), "\(forbidden)")
        }
        #expect(BreathworkLandscape.allCases == [.sunrise, .sunset])
    }
}
