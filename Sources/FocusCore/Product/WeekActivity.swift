import Foundation

/// Home V7.4 "Diese Woche": training volume of the current calendar week, Monday to Sunday in the user's local
/// calendar (the same week as the Home week strip). Descriptive only – no goal, no streak, no score, no percentage.
///
/// Rules (docs/design/V7_4_ACTIVITY.md):
/// - Time is the active training time each drill stored (`TrainingActivity.activeSeconds`, pauses and preparation
///   excluded). Sessions of every phase count with that stored time, as in all activity views: an ended-early session
///   with 2 min counts 2 min. Nothing is estimated.
/// - A session belongs to the local calendar day on which it was created (`createdAt`), with its whole active time.
///   The stored data have no active-time timeline that would allow splitting a session across midnight.
/// - Completed sessions = `phase == .completed`, including sessions with 0 s (they add 0 s). Sessions that were not
///   completed but have trained time are counted separately, never as completed.
/// - A training day is a day with positive active time (a completed 0 s session alone does not make one).
public struct WeekActivity: Sendable, Equatable {
    public struct Day: Sendable, Hashable, Identifiable {
        /// Start of the local calendar day.
        public let date: Date
        public let activeSeconds: Double
        public let isToday: Bool
        public let isFuture: Bool
        public var isTrainingDay: Bool { activeSeconds > 0 }
        public var id: Date { date }
    }

    /// The last regularly completed session of any drill (all time, not only this week).
    public struct LastSession: Sendable, Equatable {
        public let id: UUID
        public let drillId: String?
        public let date: Date
        public let activeSeconds: Double
        public let isBreathwork: Bool
    }

    /// Monday … Sunday of the week containing `now`.
    public let days: [Day]
    public let activeSeconds: Double
    public let neuroSeconds: Double
    public let breathworkSeconds: Double
    public let completedSessions: Int
    /// Ended early or still open, with trained time (their time counts; never counted as completed, not named on Home).
    public let notCompletedSessions: Int
    public let trainingDays: Int
    /// Any stored session with trained time or a regular completion, in any week.
    public let hasAnyTraining: Bool
    public let last: LastSession?

    /// Nothing at all this week: no time and no completed session.
    public var isEmptyWeek: Bool { activeSeconds == 0 && completedSessions == 0 }
    /// Neurodrills and breathwork both have time this week (only then is the split shown).
    public var showsSplit: Bool { neuroSeconds > 0 && breathworkSeconds > 0 }

    public init(_ sessions: [SessionRecord], now: Date, calendar: Calendar = .current) {
        let week = TrainingWeek.days([], now: now, calendar: calendar)
        let start = week.first?.date ?? calendar.startOfDay(for: now)
        // Up to the end of today: a stored session can never lie in the future, and the value stays valid all day.
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        let inWeek = sessions.filter { $0.createdAt >= start && $0.createdAt < endOfToday }

        var perDay = [Date: Double]()
        var neuro = 0.0, breath = 0.0
        for s in inWeek {
            let seconds = TrainingActivity.activeSeconds(s)
            guard seconds > 0 else { continue }
            perDay[calendar.startOfDay(for: s.createdAt), default: 0] += seconds
            if BreathworkActivity.isBreathwork(s) { breath += seconds } else { neuro += seconds }
        }
        days = week.map { Day(date: $0.date, activeSeconds: perDay[$0.date] ?? 0, isToday: $0.isToday, isFuture: $0.isFuture) }
        neuroSeconds = neuro
        breathworkSeconds = breath
        activeSeconds = neuro + breath
        completedSessions = inWeek.filter { $0.phase == .completed }.count
        notCompletedSessions = inWeek.filter { $0.phase != .completed && TrainingActivity.activeSeconds($0) > 0 }.count
        trainingDays = days.filter(\.isTrainingDay).count
        hasAnyTraining = sessions.contains { $0.phase == .completed || TrainingActivity.activeSeconds($0) > 0 }
        last = TrainingActivity.lastCompleted(sessions).map {
            LastSession(id: $0.id, drillId: $0.drill?.drillId, date: $0.createdAt,
                        activeSeconds: TrainingActivity.activeSeconds($0), isBreathwork: BreathworkActivity.isBreathwork($0))
        }
    }
}

/// Short, consistent durations for the Home activity: "45 s", "1 min", "1 min 30 s", "12 min", "1 h 5 min".
/// Whole seconds (rounded); from one hour on, whole minutes. The unit symbols are the same in German and English.
public enum ActivityDuration {
    public static func text(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        if total < 60 { return "\(total) s" }
        if total < 3600 {
            let m = total / 60, s = total % 60
            return s == 0 ? "\(m) min" : "\(m) min \(s) s"
        }
        let minutes = Int((Double(total) / 60).rounded())
        let h = minutes / 60, m = minutes % 60
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }
}
