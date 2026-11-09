import Foundation

// FOCUS Home: the quiet line under the greeting – today's date – and the slot for the daily saying (Spruch) below it.

public enum HomeDateLine {
    /// "Dienstag, 3. November" – German, without the year.
    public static func text(for date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return formatter.string(from: date)
    }
}

/// The collection of daily sayings for Home (provided by Maurice). Until it is filled, no saying is shown – the app
/// never invents one. One saying per calendar day, the same all day long, in a fixed rotation through the collection.
///
/// Rules for new sayings (CLAUDE.md): no neuro claims or promised effects ("aktiviert …", "Dopamin …"), no diagnosis,
/// no pressure (streaks, "du musst …"). Short – one or two lines on the phone.
public enum HomeSayings {
    public static let all: [String] = [
        "Worrying doesn't take away tomorrow's troubles, it takes away today's peace.",
    ]

    /// The saying of the given day, or nil while the collection is empty.
    public static func saying(for date: Date, calendar: Calendar = .current, in sayings: [String] = all) -> String? {
        let usable = sayings.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !usable.isEmpty else { return nil }
        let day = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0)),
                                          to: calendar.startOfDay(for: date)).day ?? 0
        return usable[((day % usable.count) + usable.count) % usable.count]
    }

    /// The line of the new Home (09.11.2026): for now one fixed placeholder, worded by Maurice – no rotation and no
    /// invented saying. Once the collection is curated for the new Home, this returns its line instead; the page only ever
    /// asks here, so the content stays in this file.
    public static let placeholder = "Konzentration schafft Klarheit.\nKlarheit schafft Leistung."

    public static func homeLine(for date: Date) -> String { placeholder }
}
