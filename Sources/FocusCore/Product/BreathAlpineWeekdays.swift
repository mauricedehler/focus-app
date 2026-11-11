import Foundation

/// Two-letter German weekdays of the last 7 calendar days (oldest first, today last) for the Breathwork week bars
/// (11.11.2026) – in the given calendar and its time zone, like `BreathworkActivity.buckets`.
public enum BreathAlpineWeekdays {
    static let names = ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"]

    public static func labels(now: Date, calendar: Calendar = .current) -> [String] {
        (0..<7).map { i in
            let day = calendar.date(byAdding: .day, value: i - 6, to: now) ?? now
            return names[calendar.component(.weekday, from: day) - 1]
        }
    }
}
