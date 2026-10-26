import Foundation

// "Alle Sessions" as a journal (D-016): sessions grouped by calendar day, newest first. Purely descriptive and derived
// from the stored sessions on demand – nothing is stored, no streaks, no empty days, no evaluation.

public struct JournalDay: Sendable, Hashable, Identifiable {
    /// Start of the calendar day.
    public let start: Date
    /// Sessions of this day, newest first.
    public let sessions: [SessionRecord]
    /// Active training time of the day (same rule as the activity overview: `TrainingActivity.activeSeconds`).
    public let activeSeconds: Double
    public var id: Date { start }
}

public enum SessionJournal {
    /// Days that contain at least one session, newest day first; sessions inside a day newest first.
    public static func days(_ sessions: [SessionRecord], calendar: Calendar = .current) -> [JournalDay] {
        Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.createdAt) }
            .map { start, items in
                let sorted = items.sorted { $0.createdAt > $1.createdAt }
                return JournalDay(start: start, sessions: sorted,
                                  activeSeconds: sorted.reduce(0) { $0 + TrainingActivity.activeSeconds($1) })
            }
            .sorted { $0.start > $1.start }
    }

    /// Position of a session start on the day band's clock axis, 0 (00:00) … 1 (24:00). Uses the wall-clock time,
    /// so 12:00 sits in the middle even on days with a daylight-saving change (23 or 25 hours).
    public static func dayFraction(_ date: Date, calendar: Calendar = .current) -> Double {
        let c = calendar.dateComponents([.hour, .minute, .second], from: date)
        let seconds = Double((c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0))
        return min(max(seconds / 86_400, 0), 1)
    }

    /// Short duration for a journal row or day header: "0:40" (under an hour) / "1:05:00".
    public static func clockText(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s < 3600 ? String(format: "%d:%02d", s / 60, s % 60)
                        : String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }

    /// Day total in words: "45 s" / "6 min 10 s" / "2 min" / "1 h 05 min".
    public static func totalText(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        if s < 60 { return "\(s) s" }
        if s < 3600 { return s % 60 == 0 ? "\(s / 60) min" : "\(s / 60) min \(s % 60) s" }
        return String(format: "%d h %02d min", s / 3600, (s % 3600) / 60)
    }
}
