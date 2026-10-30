import Foundation

/// V8: training volume of one `CalendarPeriod` – the one aggregation behind Home ("Diese Woche", via `WeekActivity`),
/// the Progress tab and the breathwork progress card, so the same period can never show different values.
/// Descriptive only – no goal, no streak, no score, no percentage.
///
/// Rules (V7.4/V8, docs/design/V8_PROGRESS.md §13):
/// - Time is the active training time each drill stored (`TrainingActivity.activeSeconds`, pauses and preparation
///   excluded). Sessions of every phase count with that stored time; nothing is estimated.
/// - A session belongs to the local calendar day on which it was created (`createdAt`), with its whole active time
///   (the stored data cannot split a session across midnight).
/// - Window: the period, but not beyond the end of today (sessions can never lie in the future).
/// - Sessions = completed sessions (`phase == .completed`, also with 0 s). Ended-early or still open sessions with
///   time are only counted separately (`notCompletedSessions`), never as completed.
/// - Training day = local calendar day with positive active time.
public struct PeriodActivity: Sendable, Equatable {
    public struct Bucket: Sendable, Hashable, Identifiable {
        /// Start of the day (week, month) or month (year).
        public let start: Date
        public let activeSeconds: Double
        /// The bucket containing today.
        public let isCurrent: Bool
        /// Starts after today (shown dimmed, never counted).
        public let isFuture: Bool
        public var hasTime: Bool { activeSeconds > 0 }
        public var id: Date { start }
    }

    /// Active time of one drill in the period (descriptive distribution).
    public struct DrillTime: Sendable, Equatable, Identifiable {
        public let drillId: String
        public let activeSeconds: Double
        public let isBreathwork: Bool
        public var id: String { drillId }
    }

    public let period: CalendarPeriod
    public let buckets: [Bucket]
    public let activeSeconds: Double
    public let neuroSeconds: Double
    public let breathworkSeconds: Double
    public let completedSessions: Int
    public let notCompletedSessions: Int
    public let trainingDays: Int
    /// Full breathing cycles of the breathwork sessions in the period (an interrupted cycle never counts).
    public let completedCycles: Int
    /// Drills with time in the period, most time first (ties by id, stable).
    public let drills: [DrillTime]

    /// Nothing at all: no time and no completed session.
    public var isEmpty: Bool { activeSeconds == 0 && completedSessions == 0 }
    /// Neurodrills and breathwork both have time (only then is the split shown).
    public var showsSplit: Bool { neuroSeconds > 0 && breathworkSeconds > 0 }

    public init(_ sessions: [SessionRecord], period: CalendarPeriod, now: Date, calendar: Calendar = .current) {
        let cal = CalendarPeriod.calendar(calendar)
        let today = cal.startOfDay(for: now)
        let endOfToday = cal.date(byAdding: .day, value: 1, to: today) ?? now
        let windowEnd = min(period.end, endOfToday)
        let inPeriod = sessions.filter { $0.createdAt >= period.start && $0.createdAt < windowEnd }
        let starts = period.bucketStarts(calendar: cal)

        var perBucket = [Date: Double](), perDay = [Date: Double](), perDrill = [String: (Double, Bool)]()
        var neuro = 0.0, breath = 0.0, cycles = 0
        for s in inPeriod {
            let seconds = TrainingActivity.activeSeconds(s)
            guard seconds > 0 else { continue }
            let isBreath = BreathworkActivity.isBreathwork(s)
            let day = cal.startOfDay(for: s.createdAt)
            perDay[day, default: 0] += seconds
            if let bucket = starts.last(where: { $0 <= s.createdAt }) { perBucket[bucket, default: 0] += seconds }
            if let id = s.drill?.drillId { perDrill[id] = ((perDrill[id]?.0 ?? 0) + seconds, isBreath) }
            if isBreath { breath += seconds; cycles += s.breathwork?.completedCycles ?? 0 } else { neuro += seconds }
        }
        self.period = period
        buckets = starts.enumerated().map { index, start in
            let bucketEnd = index + 1 < starts.count ? starts[index + 1] : period.end
            return Bucket(start: start, activeSeconds: perBucket[start] ?? 0,
                          isCurrent: now >= start && now < bucketEnd, isFuture: start > today)
        }
        neuroSeconds = neuro
        breathworkSeconds = breath
        activeSeconds = neuro + breath
        completedSessions = inPeriod.filter { $0.phase == .completed }.count
        notCompletedSessions = inPeriod.filter { $0.phase != .completed && TrainingActivity.activeSeconds($0) > 0 }.count
        trainingDays = perDay.values.filter { $0 > 0 }.count
        completedCycles = cycles
        drills = perDrill.map { DrillTime(drillId: $0.key, activeSeconds: $0.value.0, isBreathwork: $0.value.1) }
            .sorted { $0.activeSeconds != $1.activeSeconds ? $0.activeSeconds > $1.activeSeconds : $0.drillId < $1.drillId }
    }

    /// Creation date of the earliest stored session that counts for activity (trained time or a regular completion):
    /// the lower bound of the period navigation.
    public static func firstActivity(_ sessions: [SessionRecord]) -> Date? {
        sessions.filter { $0.phase == .completed || TrainingActivity.activeSeconds($0) > 0 }.map(\.createdAt).min()
    }
}
