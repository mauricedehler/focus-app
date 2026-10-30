import Foundation

/// V8: a calendar period of the activity views – a calendar week (Monday to Sunday), a calendar month or a calendar
/// year – in the device's current calendar and time zone. Boundaries come from calendar arithmetic only (never fixed
/// second counts), so daylight-saving changes, month ends, leap years and weeks across New Year are handled by the
/// calendar. The interval is half-open: `start` belongs to the period, `end` (the next period's start) does not.
public struct CalendarPeriod: Sendable, Hashable {
    public enum Kind: String, Sendable, CaseIterable {
        case week, month, year

        var component: Calendar.Component {
            switch self {
            case .week: .weekOfYear
            case .month: .month
            case .year: .year
            }
        }

        /// Bars of the period: days (week, month) or months (year).
        public var bucketUnit: Calendar.Component { self == .year ? .month : .day }
    }

    public let kind: Kind
    public let interval: DateInterval

    public var start: Date { interval.start }
    public var end: Date { interval.end }

    /// The calendar all periods are computed in: the given one with Monday as first weekday (as the Home week strip,
    /// independent of the region setting).
    public static func calendar(_ base: Calendar = .current) -> Calendar {
        var c = base
        c.firstWeekday = 2
        return c
    }

    /// The period of `kind` that contains `date`.
    public static func containing(_ date: Date, kind: Kind, calendar: Calendar = .current) -> CalendarPeriod {
        let cal = Self.calendar(calendar)
        let interval = cal.dateInterval(of: kind.component, for: date)
            ?? DateInterval(start: cal.startOfDay(for: date), duration: 86_400)
        return CalendarPeriod(kind: kind, interval: interval)
    }

    /// The period of `kind` that contains today.
    public static func current(_ kind: Kind, now: Date, calendar: Calendar = .current) -> CalendarPeriod {
        containing(now, kind: kind, calendar: calendar)
    }

    public func contains(_ date: Date) -> Bool { date >= start && date < end }

    public func isCurrent(now: Date) -> Bool { contains(now) }

    /// The period of the same kind directly before this one.
    public func previous(calendar: Calendar = .current) -> CalendarPeriod {
        let cal = Self.calendar(calendar)
        let earlier = cal.date(byAdding: kind.component, value: -1, to: start) ?? start.addingTimeInterval(-1)
        return Self.containing(earlier, kind: kind, calendar: cal)
    }

    /// The period of the same kind directly after this one, or nil when that would lie in the future (no navigation
    /// into periods that have not started yet).
    public func next(now: Date, calendar: Calendar = .current) -> CalendarPeriod? {
        guard end <= now else { return nil }
        return Self.containing(end, kind: kind, calendar: calendar)
    }

    /// Whether the previous period can still contain stored activity: never before the period of the first stored
    /// session (no endless stepping into empty time), never without any session.
    public func canGoBack(firstActivity: Date?) -> Bool {
        guard let first = firstActivity else { return false }
        return first < start
    }

    /// Switching the kind keeps the reference day: today while the current period is shown, otherwise the first day
    /// of the shown period (e.g. "last week" → the month of that week).
    public func switching(to kind: Kind, now: Date, calendar: Calendar = .current) -> CalendarPeriod {
        Self.containing(isCurrent(now: now) ? now : start, kind: kind, calendar: calendar)
    }

    /// Start of every bar: each day (week, month) or each month (year), in calendar order.
    public func bucketStarts(calendar: Calendar = .current) -> [Date] {
        let cal = Self.calendar(calendar)
        var starts: [Date] = []
        var cursor = start
        while cursor < end {
            starts.append(cursor)
            guard let next = cal.date(byAdding: kind.bucketUnit, value: 1, to: cursor), next > cursor else { break }
            cursor = next
        }
        return starts
    }
}
