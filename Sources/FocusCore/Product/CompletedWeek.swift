import Foundation

/// Home "Deine Woche" (approved 02.11.2026): this calendar week's activity from **completed** sessions only – activity,
/// never performance, health or ability. Unlike `PeriodActivity` (time of every session, also ended early), only
/// regularly completed sessions count here, exactly as approved:
/// - wheel: completed training minutes per weekday (Monday … Sunday, local calendar, `createdAt` day);
/// - Neuro / Breathwork: completed seconds of the area;
/// - Sessions: number of completed sessions;
/// - Trainingstage: days with at least one completed session.
public struct CompletedWeek: Sendable, Equatable {
    /// Monday … Sunday of the week containing `now`.
    public let days: [Date]
    /// Completed active seconds per day, aligned with `days`.
    public let daySeconds: [Double]
    public let neuroSeconds: Double
    public let breathworkSeconds: Double
    public let sessions: Int
    public let trainingDays: Int

    public var totalSeconds: Double { neuroSeconds + breathworkSeconds }

    public init(_ records: [SessionRecord], now: Date, calendar: Calendar = .current) {
        let cal = CalendarPeriod.calendar(calendar)
        let week = CalendarPeriod.current(.week, now: now, calendar: calendar)
        let starts = week.bucketStarts(calendar: cal)
        let completed = records.filter { $0.phase == .completed && week.contains($0.createdAt) }
        var perDay = [Date: Double](), activeDays = Set<Date>()
        var neuro = 0.0, breath = 0.0
        for s in completed {
            let day = cal.startOfDay(for: s.createdAt)
            activeDays.insert(day)
            let seconds = TrainingActivity.activeSeconds(s)
            perDay[day, default: 0] += seconds
            if BreathworkActivity.isBreathwork(s) { breath += seconds } else { neuro += seconds }
        }
        days = starts
        daySeconds = starts.map { perDay[$0] ?? 0 }
        neuroSeconds = neuro
        breathworkSeconds = breath
        sessions = completed.count
        trainingDays = activeDays.count
    }

    /// Whole minutes for display ("18 min"); rounded.
    public static func minutes(_ seconds: Double) -> Int { Int((seconds / 60).rounded()) }
}
