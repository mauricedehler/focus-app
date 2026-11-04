import Foundation

// FOCUS Fortschritt (04.11.2026): the calculations behind the Progress tab, strictly separated into
//   1. training activity (what was done),
//   2. cognitive assessment results (what was measured, F-CPT only so far),
//   3. subjective state ratings (none standardized yet),
//   4. goal fulfilment (the user's own weekly goal).
// Pure functions over stored `SessionRecord`s – nothing is written, nothing is estimated. No composite score, no norms, no
// diagnosis, no claim that training improves an ability. Missing data stays missing (never 0); a comparison is only
// made where the data are comparable, and even then described, not judged.

// MARK: - Analysis window

/// The four windows of the Progress tab. Each ends with today (local calendar) and covers whole days:
/// "7 Tage" = today and the 6 days before; "30 Tage" likewise; "3 Monate" / "1 Jahr" = the same day 3 / 12 months
/// earlier up to today. Earlier windows of the same length are reached with `offset` (1 = the window before, …).
public enum ProgressWindowKind: String, CaseIterable, Sendable, Identifiable {
    case days7, days30, months3, year1

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .days7: "7 Tage"
        case .days30: "30 Tage"
        case .months3: "3 Monate"
        case .year1: "1 Jahr"
        }
    }

    /// Unit of the chart buckets: days for 7 / 30 days, calendar weeks (Mon–Sun) for 3 months, months for 1 year.
    public var bucketUnit: Calendar.Component {
        switch self {
        case .days7, .days30: .day
        case .months3: .weekOfYear
        case .year1: .month
        }
    }

    fileprivate var length: (Calendar.Component, Int) {
        switch self {
        case .days7: (.day, 7)
        case .days30: (.day, 30)
        case .months3: (.month, 3)
        case .year1: (.month, 12)
        }
    }
}

public struct ProgressWindow: Sendable, Equatable {
    public let kind: ProgressWindowKind
    /// 0 = the window ending today; 1 = the window of the same length before it; …
    public let offset: Int
    /// [start, end) in local time; `end` is the start of the day after the window's last day.
    public let interval: DateInterval

    public var start: Date { interval.start }
    public var end: Date { interval.end }
    public var isCurrent: Bool { offset == 0 }

    public static func make(_ kind: ProgressWindowKind, offset: Int = 0, now: Date, calendar base: Calendar = .current) -> ProgressWindow {
        let calendar = CalendarPeriod.calendar(base)
        let (unit, count) = kind.length
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        let steps = max(offset, 0)
        let end = calendar.date(byAdding: unit, value: -count * steps, to: tomorrow) ?? tomorrow
        let start = calendar.date(byAdding: unit, value: -count, to: end) ?? end
        return ProgressWindow(kind: kind, offset: steps, interval: DateInterval(start: start, end: end))
    }

    /// The window of the same length directly before this one.
    public func previous(now: Date, calendar: Calendar = .current) -> ProgressWindow {
        .make(kind, offset: offset + 1, now: now, calendar: calendar)
    }

    public func contains(_ date: Date) -> Bool { date >= start && date < end }

    /// Earlier windows only while they still reach back to recorded activity.
    public func canGoBack(firstActivity: Date?) -> Bool {
        guard let firstActivity else { return false }
        return firstActivity < start
    }

    /// Chart buckets: whole units inside the window; the first and last bucket are clipped to the window.
    public func buckets(calendar base: Calendar = .current) -> [DateInterval] {
        let calendar = CalendarPeriod.calendar(base)
        var result: [DateInterval] = []
        var cursor = start
        while cursor < end {
            let unitEnd = calendar.dateInterval(of: kind.bucketUnit, for: cursor)?.end
                ?? calendar.date(byAdding: .day, value: 1, to: cursor) ?? end
            let next = min(unitEnd, end)
            guard next > cursor else { break }
            result.append(DateInterval(start: cursor, end: next))
            cursor = next
        }
        return result
    }
}

// MARK: - Session roles

/// What a stored session counts as. Training activity counts completed Neuro and Breathwork trainings only; assessments
/// and primers are shown separately and never as regular training sessions.
public enum ProgressSessionRole: String, Sendable, Equatable {
    case neuroTraining, breathwork, assessment, primer, other

    public static func of(_ session: SessionRecord) -> ProgressSessionRole {
        switch session.kind {
        case .assessment: return .assessment
        case .primer: return .primer
        case .transfer: return .other
        case .training: return BreathworkActivity.isBreathwork(session) ? .breathwork : .neuroTraining
        }
    }

    public var isTraining: Bool { self == .neuroTraining || self == .breathwork }
}

public enum ProgressAnalytics {
    /// Every stored session once (a duplicated record with the same id counts once; the first one is kept).
    public static func unique(_ sessions: [SessionRecord]) -> [SessionRecord] {
        var seen = Set<UUID>()
        return sessions.filter { seen.insert($0.id).inserted }
    }
}

// MARK: - 1. Training activity

public struct ProgressActivity: Sendable, Equatable {
    public struct Bucket: Sendable, Equatable, Identifiable {
        public let interval: DateInterval
        /// Completed training sessions (Neuro + Breathwork) started in the bucket.
        public let sessions: Int
        /// Active training minutes (pauses excluded) of training sessions started in the bucket – completed and ended
        /// early alike, as the time was actually trained (the app's existing activity rule).
        public let minutes: Double
        public var id: Date { interval.start }
    }

    public let window: ProgressWindow
    public let neuroSessions: Int
    public let breathworkSessions: Int
    public var trainingSessions: Int { neuroSessions + breathworkSessions }
    /// Shown separately – not training sessions.
    public let assessments: Int
    public let primers: Int
    /// Calendar days with at least one completed training session.
    public let activeDays: Int
    public let trainingMinutes: Double
    public let buckets: [Bucket]

    public var isEmpty: Bool { trainingSessions == 0 && trainingMinutes == 0 && assessments == 0 && primers == 0 }
}

/// Activity of a window compared with the window of the same length before it – a change of training ACTIVITY,
/// never of performance.
public struct ProgressActivityComparison: Sendable, Equatable {
    public let previous: ProgressActivity
    /// Completed training sessions now minus before.
    public let sessionDifference: Int
    /// Percentage change of completed training sessions; nil when the earlier window had none (no division by 0).
    public let sessionPercentChange: Double?
}

extension ProgressAnalytics {
    public static func activity(_ all: [SessionRecord], window: ProgressWindow, calendar base: Calendar = .current) -> ProgressActivity {
        let calendar = CalendarPeriod.calendar(base)
        let sessions = unique(all).filter { window.contains($0.createdAt) }
        let completed = sessions.filter { $0.phase == .completed }
        func count(_ role: ProgressSessionRole) -> Int { completed.filter { ProgressSessionRole.of($0) == role }.count }
        let completedTraining = completed.filter { ProgressSessionRole.of($0).isTraining }
        let timed = sessions.filter { ProgressSessionRole.of($0).isTraining && TrainingActivity.activeSeconds($0) > 0 }
        let buckets = window.buckets(calendar: calendar).map { b in
            ProgressActivity.Bucket(interval: b,
                                    sessions: completedTraining.filter { b.contains($0.createdAt) && $0.createdAt < b.end }.count,
                                    minutes: timed.filter { $0.createdAt >= b.start && $0.createdAt < b.end }
                                        .reduce(0) { $0 + TrainingActivity.activeSeconds($1) } / 60)
        }
        return ProgressActivity(
            window: window,
            neuroSessions: count(.neuroTraining), breathworkSessions: count(.breathwork),
            assessments: count(.assessment), primers: count(.primer),
            activeDays: Set(completedTraining.map { calendar.startOfDay(for: $0.createdAt) }).count,
            trainingMinutes: timed.reduce(0) { $0 + TrainingActivity.activeSeconds($1) } / 60,
            buckets: buckets)
    }

    /// Only when the earlier window is comparable: the app was already in use when it began (first recorded session at
    /// or before its start). Otherwise nil – an empty "before" is not a baseline.
    public static func activityComparison(_ all: [SessionRecord], window: ProgressWindow, now: Date,
                                          calendar: Calendar = .current) -> ProgressActivityComparison? {
        let previousWindow = window.previous(now: now, calendar: calendar)
        guard let first = unique(all).map(\.createdAt).min(), first <= previousWindow.start else { return nil }
        let current = activity(all, window: window, calendar: calendar)
        let previous = activity(all, window: previousWindow, calendar: calendar)
        return ProgressActivityComparison(
            previous: previous,
            sessionDifference: current.trainingSessions - previous.trainingSessions,
            sessionPercentChange: ProgressChange.percent(baseline: Double(previous.trainingSessions),
                                                         current: Double(current.trainingSessions)))
    }
}

// MARK: - Change helpers

public enum ProgressChange {
    /// (current − baseline) / baseline × 100 – only for a positive, finite baseline (ratio-scaled counts and times).
    /// nil when either value is missing or the baseline is 0.
    public static func percent(baseline: Double?, current: Double?) -> Double? {
        guard let baseline, let current, baseline.isFinite, current.isFinite, baseline > 0 else { return nil }
        return (current - baseline) / baseline * 100
    }

    /// current − baseline in the metric's own unit (percentage points for rates, points for rating scales).
    public static func difference(baseline: Double?, current: Double?) -> Double? {
        guard let baseline, let current, baseline.isFinite, current.isFinite else { return nil }
        return current - baseline
    }
}

// MARK: - 4. Weekly goal

/// The user's own weekly goal in completed training sessions, stored on the device only (UserDefaults).
public enum WeeklySessionGoal {
    public static let storageKey = "focus.progress.weeklySessionGoal"
    public static let range = 1...21

    /// The stored goal, or nil when none is set (0 / out of range = none).
    public static func target(from stored: Int) -> Int? { range.contains(stored) ? stored : nil }
}

public struct WeeklyGoalProgress: Sendable, Equatable {
    public enum Status: String, Sendable, Equatable {
        /// The goal is reached (also when exceeded).
        case reached
        /// At least the time-proportional share of the goal is done by the end of yesterday.
        case onTrack
        /// Less than that share – a neutral "noch offen", never a warning.
        case behind
        /// Monday: no full day of the week has passed yet, so no forecast is made.
        case tooEarly
    }

    public let target: Int
    public let completed: Int
    /// The current calendar week, Monday 00:00 to the next Monday 00:00 (local).
    public let week: DateInterval
    public let activeDays: Int
    public let trainingMinutes: Double
    /// Full days of the week before today (0 on Monday … 6 on Sunday).
    public let elapsedDays: Int

    /// completed / target (uncapped – 7 of 5 = 1.4).
    public var fulfilment: Double { Double(completed) / Double(target) }
    /// The ring: at most one full turn; extra sessions are kept in `surplus`.
    public var ringFraction: Double { min(1, fulfilment) }
    public var percent: Int { Int((fulfilment * 100).rounded()) }
    public var surplus: Int { max(0, completed - target) }
    /// Sessions expected by the end of yesterday for an even pace through the week.
    public var expectedByYesterday: Double { Double(target) * Double(elapsedDays) / 7 }

    public var status: Status {
        if completed >= target { return .reached }
        if elapsedDays == 0 { return .tooEarly }
        return Double(completed) >= expectedByYesterday ? .onTrack : .behind
    }
}

extension ProgressAnalytics {
    /// The ring always refers to the current calendar week – independent of the analysis window. nil without a goal.
    public static func weeklyGoal(target: Int?, sessions all: [SessionRecord], now: Date,
                                  calendar base: Calendar = .current) -> WeeklyGoalProgress? {
        guard let target, WeeklySessionGoal.range.contains(target) else { return nil }
        let calendar = CalendarPeriod.calendar(base)
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return nil }
        let inWeek = unique(all).filter { $0.createdAt >= week.start && $0.createdAt < week.end && ProgressSessionRole.of($0).isTraining }
        let completed = inWeek.filter { $0.phase == .completed }
        let elapsed = calendar.dateComponents([.day], from: week.start, to: calendar.startOfDay(for: now)).day ?? 0
        return WeeklyGoalProgress(
            target: target, completed: completed.count, week: week,
            activeDays: Set(completed.map { calendar.startOfDay(for: $0.createdAt) }).count,
            trainingMinutes: inWeek.filter { TrainingActivity.activeSeconds($0) > 0 }.reduce(0) { $0 + TrainingActivity.activeSeconds($1) } / 60,
            elapsedDays: min(max(elapsed, 0), 6))
    }
}

// MARK: - 2. Cognitive assessment results (F-CPT)

/// The F-CPT measures compared on the Progress tab: the clean condition (no distractors) of each test, so tests stay
/// comparable. Reaction-time measures are withheld while reaction times are provisional (device timing not yet
/// validated). Each measure is tagged with the skill of the attention model it describes – a functional tag, no score.
public enum FocusMeasure: String, CaseIterable, Sendable, Identifiable {
    case omissionRate, commissionRate, dPrime, medianReactionTime, reactionTimeVariability

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .omissionRate: "Auslassungen"
        case .commissionRate: "Fehlreaktionen"
        case .dPrime: "Unterscheidungsgüte (d′)"
        case .medianReactionTime: "Reaktionszeit (Median)"
        case .reactionTimeVariability: "Reaktionszeit-Variabilität"
        }
    }

    public enum Unit: String, Sendable { case rate, dPrime, milliseconds, coefficient }

    public var unit: Unit {
        switch self {
        case .omissionRate, .commissionRate: .rate
        case .dPrime: .dPrime
        case .medianReactionTime: .milliseconds
        case .reactionTimeVariability: .coefficient
        }
    }

    /// Which direction is the favourable one – used for wording only, never for a verdict while changes are not
    /// interpretable.
    public var lowerIsBetter: Bool { self != .dPrime }

    public var usesReactionTimes: Bool { self == .medianReactionTime || self == .reactionTimeVariability }

    /// Omissions: missed targets (sustained attention); commissions: responses to no-go stimuli (inhibitory control);
    /// d′: telling targets and non-targets apart over the task (sustained attention).
    public var skill: AttentionSkill {
        switch self {
        case .omissionRate, .dPrime, .medianReactionTime, .reactionTimeVariability: .sustainedAttention
        case .commissionRate: .inhibitoryControl
        }
    }

    func value(_ m: TrialMetrics) -> Double? {
        switch self {
        case .omissionRate:
            m.counts.targets > 0 ? Double(m.counts.omissions) / Double(m.counts.targets) : nil
        case .commissionRate: m.counts.nonTargets > 0 ? m.falseAlarmRate : nil
        case .dPrime: m.signalDetection?.dPrime
        case .medianReactionTime: m.reactionTime?.medianMs
        case .reactionTimeVariability: m.reactionTime?.coefficientOfVariation
        }
    }
}

public struct FocusMeasureSeries: Sendable, Equatable, Identifiable {
    public struct Point: Sendable, Equatable {
        public let sessionId: UUID
        public let date: Date
        public let value: Double
        public init(sessionId: UUID, date: Date, value: Double) { self.sessionId = sessionId; self.date = date; self.value = value }
    }

    public let measure: FocusMeasure
    public let points: [Point]
    public var id: String { measure.rawValue }
    public init(measure: FocusMeasure, points: [Point]) { self.measure = measure; self.points = points }
    public var baseline: Point? { points.first }
    public var latest: Point? { points.last }
    /// latest − baseline in the measure's unit (rates: fraction, shown as percentage points). nil with fewer than 2 tests.
    public var difference: Double? {
        guard points.count >= 2 else { return nil }
        return ProgressChange.difference(baseline: baseline?.value, current: latest?.value)
    }
}

public struct FocusOverview: Sendable, Equatable {
    public enum Interpretation: Sendable, Equatable {
        /// No comparable test yet.
        case noData
        /// Values are shown as measured, without a verdict: no test-retest reliability for this app's F-CPT yet, practice
        /// effects between repeated tests possible.
        case descriptiveOnly
    }

    public enum Exclusion: String, Sendable, Equatable, CaseIterable {
        case notCompleted, dataQuality, otherProtocolVersion
    }

    /// Protocol and version of the compared series (the most recent test's).
    public let protocolId: String?
    public let protocolVersion: Int?
    public let comparableTests: Int
    public let excluded: [Exclusion: Int]
    public let series: [FocusMeasureSeries]
    /// Reaction-time measures exist but are withheld because the reaction times are provisional.
    public let reactionTimesWithheld: Bool
    public let interpretation: Interpretation

    /// All stored tests of the protocol, comparable or not – stored measurements are never shown as missing.
    public var storedTests: Int { comparableTests + excluded.values.reduce(0, +) }

    public init(protocolId: String?, protocolVersion: Int?, comparableTests: Int, excluded: [Exclusion: Int],
                series: [FocusMeasureSeries], reactionTimesWithheld: Bool, interpretation: Interpretation) {
        self.protocolId = protocolId; self.protocolVersion = protocolVersion; self.comparableTests = comparableTests
        self.excluded = excluded; self.series = series; self.reactionTimesWithheld = reactionTimesWithheld
        self.interpretation = interpretation
    }
}

extension ProgressAnalytics {
    public static let fcptProtocolId = "f-cpt"

    public static func focus(_ all: [SessionRecord]) -> FocusOverview {
        let tests = unique(all).filter { $0.kind == .assessment && ($0.assessment?.protocolId ?? $0.drill?.drillId) == fcptProtocolId }
            .sorted { $0.createdAt < $1.createdAt }
        var excluded: [FocusOverview.Exclusion: Int] = [:]
        var usable: [(SessionRecord, SessionAnalysis, FCPTAnalysis)] = []
        for t in tests {
            guard t.phase == .completed else { excluded[.notCompleted, default: 0] += 1; continue }
            guard let analysis = t.analysis, let fcpt = analysis.assessment, analysis.quality.status == .usable else {
                excluded[.dataQuality, default: 0] += 1; continue
            }
            usable.append((t, analysis, fcpt))
        }
        // Comparable = same protocol, protocol version and metric definitions as the most recent usable test.
        guard let reference = usable.last else {
            return FocusOverview(protocolId: nil, protocolVersion: nil, comparableTests: 0, excluded: excluded, series: [],
                                 reactionTimesWithheld: false, interpretation: .noData)
        }
        func key(_ e: (SessionRecord, SessionAnalysis, FCPTAnalysis)) -> String {
            "\(e.0.assessment?.protocolId ?? fcptProtocolId)|\(e.0.assessment?.protocolVersion ?? 0)|\(e.1.metricDefinitionsVersion)"
        }
        let comparable = usable.filter { key($0) == key(reference) }
        excluded[.otherProtocolVersion] = usable.count - comparable.count == 0 ? nil : usable.count - comparable.count
        let provisional = comparable.contains { $0.1.reactionTimesProvisional }
        let series: [FocusMeasureSeries] = FocusMeasure.allCases.compactMap { measure in
            if measure.usesReactionTimes && provisional { return nil }
            let points = comparable.compactMap { e in
                measure.value(e.2.clean).map { FocusMeasureSeries.Point(sessionId: e.0.id, date: e.0.createdAt, value: $0) }
            }
            return points.isEmpty ? nil : FocusMeasureSeries(measure: measure, points: points)
        }
        return FocusOverview(protocolId: reference.0.assessment?.protocolId ?? fcptProtocolId,
                             protocolVersion: reference.0.assessment?.protocolVersion,
                             comparableTests: comparable.count, excluded: excluded, series: series,
                             reactionTimesWithheld: provisional, interpretation: .descriptiveOnly)
    }
}

// MARK: - Test conditions

/// Were the compared tests taken under comparable conditions? Checked from what each record stores; a condition the
/// records do not contain is reported as unknown, never assumed. Even with equal conditions a change is not a reliable
/// performance change (no test-retest reliability yet) – the check only explains how far the tests are alike.
public struct FocusTestConditions: Sendable, Equatable {
    public enum Condition: String, CaseIterable, Sendable {
        case device, systemVersion, input, refreshRate, timingVersion, lowPowerMode, timeOfDay

        public var title: String {
            switch self {
            case .device: "Gleiches Gerät"
            case .systemVersion: "Gleiche iOS-Version"
            case .input: "Gleiche Eingabe (Touch)"
            case .refreshRate: "Gleiche gemessene Bildwiederholrate"
            case .timingVersion: "Gleiche Zeitmessung der App"
            case .lowPowerMode: "Ohne Stromsparmodus"
            case .timeOfDay: "Ähnliche Tageszeit (± 3 Stunden)"
            }
        }
    }

    public enum Result: String, Sendable, Equatable { case same, different, unknown }

    public let tests: Int
    public let results: [Condition: Result]

    public init(tests: Int, results: [Condition: Result]) { self.tests = tests; self.results = results }

    public var differing: [Condition] { Condition.allCases.filter { results[$0] == .different } }
    public var unknown: [Condition] { Condition.allCases.filter { results[$0] == .unknown } }
    public var allSame: Bool { differing.isEmpty && unknown.isEmpty }
}

extension ProgressAnalytics {
    /// Conditions of the compared tests (the sessions behind the overview's series). nil with fewer than 2 tests.
    public static func focusConditions(_ all: [SessionRecord], overview: FocusOverview, calendar base: Calendar = .current) -> FocusTestConditions? {
        let ids = Set(overview.series.flatMap { $0.points.map(\.sessionId) })
        let tests = unique(all).filter { ids.contains($0.id) }
        guard tests.count >= 2 else { return nil }
        func compare<T: Hashable>(_ values: [T?]) -> FocusTestConditions.Result {
            if values.contains(where: { $0 == nil }) { return .unknown }
            return Set(values.compactMap { $0 }).count == 1 ? .same : .different
        }
        let calendar = CalendarPeriod.calendar(base)
        let minutes = tests.map { s -> Int in
            let c = calendar.dateComponents([.hour, .minute], from: s.createdAt)
            return (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
        let spread = (minutes.max() ?? 0) - (minutes.min() ?? 0)
        let lowPower: FocusTestConditions.Result = tests.contains { $0.environment == nil } ? .unknown
            : (tests.allSatisfy { $0.environment?.lowPowerModeAtStart == false } ? .same : .different)
        return FocusTestConditions(tests: tests.count, results: [
            .device: compare(tests.map { Optional($0.device.model) }),
            .systemVersion: compare(tests.map { Optional($0.device.osVersion) }),
            .input: compare(tests.map { Optional($0.device.inputMethod.rawValue) }),
            .refreshRate: compare(tests.map { $0.device.observedRefreshRateHz.map { Int($0.rounded()) } }),
            .timingVersion: compare(tests.map { $0.environment?.timingArchitectureVersion }),
            .lowPowerMode: lowPower,
            .timeOfDay: spread <= 180 ? .same : .different,
        ])
    }
}

// MARK: - 3. Subjective state

/// A standardized subjective rating (e.g. perceived stress 0–10). Bounded scales are compared as a difference in points,
/// never in percent. The app has no standardized stress rating yet, so the summary is unavailable – nothing is derived
/// from the number of breathing sessions.
public struct StateRatingScale: Sendable, Equatable {
    public let name: String
    public let minimum: Int
    public let maximum: Int
}

public enum SubjectiveStateSummary: Sendable, Equatable {
    case unavailable(reason: String)
    case available(scale: StateRatingScale, baseline: Double, latest: Double, ratings: Int)

    /// latest − baseline in scale points.
    public var pointDifference: Double? {
        if case .available(_, let b, let l, _) = self { return l - b }
        return nil
    }
}

extension ProgressAnalytics {
    public static func perceivedStress(_ all: [SessionRecord]) -> SubjectiveStateSummary {
        .unavailable(reason: "Noch keine standardisierte Stress-Selbsteinschätzung erfasst.")
    }
}

// MARK: - Seven skills (prepared, no scores)

/// Which skills of the attention model currently have comparable measurements – coverage only, no score per skill.
public struct SkillCoverage: Sendable, Equatable, Identifiable {
    public let skill: AttentionSkill
    public let measures: [FocusMeasure]
    public let comparableTests: Int
    public var id: String { skill.rawValue }
    public var isMeasured: Bool { !measures.isEmpty && comparableTests > 0 }
}

extension ProgressAnalytics {
    public static func skillCoverage(_ focus: FocusOverview) -> [SkillCoverage] {
        AttentionSkill.allCases.map { skill in
            SkillCoverage(skill: skill, measures: focus.series.map(\.measure).filter { $0.skill == skill },
                          comparableTests: focus.comparableTests)
        }
    }
}
