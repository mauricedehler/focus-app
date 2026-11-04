import Foundation

// Product overview data for Home and Progress, derived only from stored sessions. Descriptive, not evaluative:
// no readiness, no score, no performance trend. Training time is not presented as cognitive improvement.

/// Provisional "Today's Focus" suggestion (to be replaced by the personalised training system).
/// Rule: drills never completed come first; otherwise the drill whose last completed session is the oldest.
/// Ties keep the catalog order, so the suggestion is stable and traceable.
public enum TodaysFocus {
    public static func suggestion(drills: [DrillDefinition], sessions: [SessionRecord]) -> DrillDefinition? {
        var lastCompleted: [String: Date] = [:]
        for s in sessions where s.phase == .completed {
            guard let id = s.drill?.drillId else { continue }
            lastCompleted[id] = max(lastCompleted[id] ?? .distantPast, s.createdAt)
        }
        return drills.enumerated().min { a, b in
            let da = lastCompleted[a.element.id] ?? .distantPast, db = lastCompleted[b.element.id] ?? .distantPast
            return da != db ? da < db : a.offset < b.offset
        }?.element
    }
}

/// Home quick access (V6): at most `limit` drills – the suggested drill first, then the following drills in catalog
/// order (wrapping at the end), no duplicates. A shortcut list only: no ranking, no training plan.
public enum HomeQuickPicks {
    public static func drills(_ drills: [DrillDefinition], suggested: DrillDefinition?, limit: Int = 3) -> [DrillDefinition] {
        guard !drills.isEmpty, limit > 0 else { return [] }
        let start = suggested.flatMap { s in drills.firstIndex { $0.id == s.id } } ?? 0
        return (0..<min(limit, drills.count)).map { drills[(start + $0) % drills.count] }
    }
}

/// One day of the Home week strip.
public struct TrainingWeekDay: Sendable, Hashable, Identifiable {
    public let date: Date
    public let isToday: Bool
    public let isFuture: Bool
    /// At least one session with trained time started on this day (same rule as the training days of the activity card).
    public let trained: Bool
    public var id: Date { date }
}

/// The current calendar week, Monday to Sunday, with the days on which training actually happened. Descriptive only:
/// no appointments, no plan, no streak.
public enum TrainingWeek {
    public static func days(_ sessions: [SessionRecord], now: Date, calendar: Calendar = .current) -> [TrainingWeekDay] {
        var calendar = calendar
        calendar.firstWeekday = 2                                         // Monday, independent of the region setting
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        let today = calendar.startOfDay(for: now)
        // Up to the end of today (V7.5, as `WeekActivity`): Home keeps one reference time per day period, so a session
        // saved after it – later today – must still mark today.
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: today) ?? now
        let trainedDays = Set(sessions.filter { TrainingActivity.activeSeconds($0) > 0 && $0.createdAt < endOfToday }
            .map { calendar.startOfDay(for: $0.createdAt) })
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: week.start).map { calendar.startOfDay(for: $0) }
        }.map { day in
            TrainingWeekDay(date: day, isToday: day == today, isFuture: day > today, trained: trainedDays.contains(day))
        }
    }
}

/// Time range of the activity charts.
public enum ActivityRange: String, CaseIterable, Sendable {
    case week, month, threeMonths, year

    /// Bucket unit and count: 7 days, 30 days, 13 weeks, 12 months (the current one last).
    var unit: Calendar.Component {
        switch self {
        case .week, .month: .day
        case .threeMonths: .weekOfYear
        case .year: .month
        }
    }

    var count: Int {
        switch self {
        case .week: 7
        case .month: 30
        case .threeMonths: 13
        case .year: 12
        }
    }
}

public struct ActivityBucket: Sendable, Hashable, Identifiable {
    public let start: Date
    /// Active training time (preparation, pauses and relaxation excluded) of sessions started in this bucket.
    public let activeSeconds: Double
    public var id: Date { start }
}

public enum TrainingActivity {
    /// Active training time of one session as stored by its drill (0 for sessions without such data).
    public static func activeSeconds(_ s: SessionRecord) -> Double {
        let ms = s.preciseSaccades?.activeTrainingMs ?? s.convergence?.activeTrainingMs ?? s.nearFarFocus?.activeTrainingMs ?? s.peripheralAttention?.activeTrainingMs
            ?? s.stroopClap?.activeTrainingMs ?? s.vorCancellation?.activeTrainingMs
            ?? s.smoothPursuit?.activeTrainingMs ?? s.gazeStabilization?.activeTrainingMs ?? s.tongueCircles?.activeTrainingMs ?? s.antiSaccades?.activeTrainingMs ?? s.ballControl?.activeTrainingMs ?? s.thumbPinkySwitch?.activeTrainingMs ?? s.stroopNaming?.activeTrainingMs ?? s.breathwork?.activeTrainingMs ?? s.breathFocus?.activeTrainingMs ?? 0
        return ms / 1000
    }

    /// Chronological buckets ending with the one containing `now`. Completed and ended-early sessions both count:
    /// the time was actually trained.
    public static func buckets(_ sessions: [SessionRecord], range: ActivityRange, now: Date,
                               calendar: Calendar = .current) -> [ActivityBucket] {
        guard let current = calendar.dateInterval(of: range.unit, for: now)?.start else { return [] }
        let starts = (0..<range.count).reversed().compactMap { calendar.date(byAdding: range.unit, value: -$0, to: current) }
        var totals = [Date: Double]()
        for s in sessions {
            guard let start = calendar.dateInterval(of: range.unit, for: s.createdAt)?.start else { continue }
            totals[start, default: 0] += activeSeconds(s)
        }
        return starts.map { ActivityBucket(start: $0, activeSeconds: totals[$0] ?? 0) }
    }

    public static func total(_ buckets: [ActivityBucket]) -> Double { buckets.reduce(0) { $0 + $1.activeSeconds } }

    /// Most recent session that ended regularly (completed), any active drill. Read-only.
    public static func lastCompleted(_ sessions: [SessionRecord]) -> SessionRecord? {
        sessions.filter { $0.phase == .completed }.max { $0.createdAt < $1.createdAt }
    }

    /// Sessions (completed or ended early, with trained time) and distinct training days inside the buckets' range.
    public static func summary(_ sessions: [SessionRecord], range: ActivityRange, now: Date,
                               calendar: Calendar = .current) -> (sessions: Int, activeDays: Int) {
        guard let first = buckets([], range: range, now: now, calendar: calendar).first?.start else { return (0, 0) }
        let inRange = sessions.filter { $0.createdAt >= first && $0.createdAt <= now && activeSeconds($0) > 0 }
        return (inRange.count, Set(inRange.map { calendar.startOfDay(for: $0.createdAt) }).count)
    }

    /// "4:30 min" / "45 s".
    public static func durationText(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s < 60 ? "\(s) s" : String(format: "%d:%02d min", s / 60, s % 60)
    }
}
