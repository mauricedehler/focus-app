import Foundation

// BREATH-001 Phase C3: breathwork in the existing history and progress views. Built on `TrainingActivity` (same
// active-time rule, same buckets) and the `DrillRegistry` – no second history, no score. Breathwork is training
// volume only; it never enters attention, cognitive or neuro performance values (none exist yet, and none may use it).

extension DrillRegistry {
    /// The one place that resolves a session's drill – every active drill, breathwork included. (`AppModel.drills`
    /// deliberately leaves breathwork out, so lists of sessions must not look drills up there.)
    public func drill(for session: SessionRecord) -> DrillDefinition? {
        session.drill.flatMap { drill(id: $0.drillId) }
    }
}

public enum BreathworkActivity {
    /// Activity category shown with breathwork sessions ("Alle Sessions", progress, home).
    public static let categoryName = "Breathwork"

    /// Professional classification – independent of whether an exercise is already in the catalog (catalog = being
    /// findable, not the training domain). A session is breathwork if it carries a breathwork record (`breathwork`,
    /// `breathFocus`) or belongs to a breathwork drill, catalogued or not yet (Breath & Focus). So a missing catalog
    /// entry can never turn a breathwork session into neuro training.
    public static func isBreathwork(_ s: SessionRecord) -> Bool {
        if s.breathwork != nil || s.breathFocus != nil { return true }
        return s.drill.map { domainDrillIds.contains($0.drillId) } ?? false
    }

    /// Every breathwork drill by domain: the catalogued ones and the Breath & Focus exercises.
    public static var domainDrillIds: Set<String> {
        DrillCatalog.breathworkDrillIds.union(BreathFocusFamily.exercises.map(\.drillId))
    }

    /// Breathwork volume in a range. Ended-early sessions count with the time and the full cycles actually done (the
    /// existing activity rule), but never as completed.
    public struct Summary: Sendable, Equatable {
        /// Sessions with breathing time in the range (completed or ended early).
        public let sessions: Int
        /// Regularly completed sessions only.
        public let completedSessions: Int
        /// Not regularly completed (ended early, or still open after an app end), with breathing time.
        public let notCompletedSessions: Int
        /// Full cycles (an interrupted cycle is not counted).
        public let completedCycles: Int
        /// Active breathing time (pauses excluded).
        public let activeSeconds: Double
        public var isEmpty: Bool { sessions == 0 }
    }

    /// Breathwork sessions of the range, same window as `TrainingActivity.summary`.
    public static func sessions(_ all: [SessionRecord], range: ActivityRange, now: Date, calendar: Calendar = .current) -> [SessionRecord] {
        guard let first = TrainingActivity.buckets([], range: range, now: now, calendar: calendar).first?.start else { return [] }
        return all.filter { isBreathwork($0) && $0.createdAt >= first && $0.createdAt <= now && TrainingActivity.activeSeconds($0) > 0 }
    }

    public static func summary(_ all: [SessionRecord], range: ActivityRange, now: Date, calendar: Calendar = .current) -> Summary {
        let s = sessions(all, range: range, now: now, calendar: calendar)
        let completed = s.filter { $0.phase == .completed }.count
        return Summary(sessions: s.count, completedSessions: completed, notCompletedSessions: s.count - completed,
                       completedCycles: s.reduce(0) { $0 + ($1.breathwork?.completedCycles ?? 0) },
                       activeSeconds: s.reduce(0) { $0 + TrainingActivity.activeSeconds($1) })
    }

    /// Breathing time per day / week / month (the progress chart's buckets, breathwork sessions only).
    public static func buckets(_ all: [SessionRecord], range: ActivityRange, now: Date, calendar: Calendar = .current) -> [ActivityBucket] {
        TrainingActivity.buckets(all.filter(isBreathwork), range: range, now: now, calendar: calendar)
    }

    /// V8: breathwork volume of a calendar period (week Mon–Sun, month, year) for the Progress tab – the same
    /// aggregation as the training activity (`PeriodActivity`, breathwork sessions only), so both can never differ.
    /// Ended-early sessions add their real breathing time and full cycles but never count as completed sessions.
    /// Additive: the range-based functions above stay unchanged for their callers and tests.
    public static func summary(_ all: [SessionRecord], in period: CalendarPeriod, now: Date, calendar: Calendar = .current) -> PeriodActivity {
        PeriodActivity(all.filter(isBreathwork), period: period, now: now, calendar: calendar)
    }

    /// Distribution row name: breathwork keeps its category in front, e.g. "Breathwork · Physiologischer Seufzer".
    public static func distributionName(_ drill: DrillDefinition) -> String {
        domainDrillIds.contains(drill.id) ? "\(categoryName) · \(drill.name)" : drill.name
    }

    /// Home "Zuletzt trainiert" second line, e.g. "Gestern · 5:08 min · Breathwork".
    public static func lastTrainedLine(_ s: SessionRecord, relativeDate: String) -> String {
        var parts = [relativeDate, TrainingActivity.durationText(TrainingActivity.activeSeconds(s))]
        if isBreathwork(s) { parts.append(categoryName) }
        return parts.joined(separator: " · ")
    }

    /// Interruptions of a breathwork session for the detail view, e.g. "2 (App im Hintergrund, Pause)".
    public static func interruptionsText(_ r: BreathRecord) -> String {
        guard !r.pauses.isEmpty else { return "Keine" }
        let reasons = r.pauses.map { p -> String in
            switch p.reason {
            case .userPaused: "Pause"
            case .appBackgrounded: "App im Hintergrund"
            case .systemAlert: "Systemhinweis"
            }
        }
        return "\(r.pauses.count) (\(reasons.joined(separator: ", ")))"
    }
}
