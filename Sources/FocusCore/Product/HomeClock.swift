import Foundation

/// V7.5: one reference time for the whole Home screen (date line, greeting, week strip, hero status, activity card).
/// Home keeps a single `now` and renews it only when something visible can change: at the next greeting boundary or
/// midnight (one scheduled wake-up, no polling timer), on a system time change (midnight, time zone, clock) and when the
/// app becomes active again. All values are derived from that one `now` in the device's current calendar and time zone.
public enum HomeClock {
    /// Time of day of the Home greeting.
    public enum Period: Sendable, Equatable {
        case morning, day, evening
    }

    /// Local hours at which a Home text changes: midnight (date, today, week) and the greeting (05:00, 11:00, 18:00).
    public static let boundaryHours = [0, 5, 11, 18]

    public static func period(for date: Date, calendar: Calendar = .current) -> Period {
        switch calendar.component(.hour, from: date) {
        case 5..<11: .morning
        case 11..<18: .day
        default: .evening
        }
    }

    /// The next local time after `now` at which Home must be renewed (the earliest of the boundary hours, today or
    /// tomorrow). DST-safe: computed with the calendar, never by adding fixed seconds.
    public static func nextRefresh(after now: Date, calendar: Calendar = .current) -> Date {
        let candidates = boundaryHours.compactMap { hour in
            calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: 0, second: 0),
                              matchingPolicy: .nextTime, repeatedTimePolicy: .first, direction: .forward)
        }
        return candidates.min() ?? calendar.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
    }

    /// Day-based "when" for Home: "heute", "gestern", "vor 3 Tagen" (up to six days), otherwise the short date
    /// ("19. Okt."). Day granularity on purpose – it only changes at midnight, exactly when Home renews its `now`.
    /// Localized by the system formatters.
    public static func dayText(_ date: Date, now: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        guard (0...6).contains(days) else {
            var style = Date.FormatStyle.dateTime.day().month(.abbreviated)
            style.calendar = calendar
            style.timeZone = calendar.timeZone
            return date.formatted(style.locale(locale))
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        formatter.locale = locale
        formatter.calendar = calendar
        return formatter.localizedString(from: DateComponents(day: -days))
    }

    /// Whether a Home rendered for `shown` is out of date at `now`: another local day (and so possibly another week)
    /// or another greeting period. Time-zone changes are covered because both dates are read in `calendar`.
    public static func isStale(shown: Date, now: Date, calendar: Calendar = .current) -> Bool {
        !calendar.isDate(shown, inSameDayAs: now) || period(for: shown, calendar: calendar) != period(for: now, calendar: calendar)
    }
}
