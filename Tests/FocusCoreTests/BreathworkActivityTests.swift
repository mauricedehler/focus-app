import Foundation
import Testing
@testable import FocusCore

/// BREATH-001 Phase C3: breathwork in "Alle Sessions", progress, home and the session detail – registry-based drill
/// resolution, volume only, ended-early sessions never counted as completed.
@Suite struct BreathworkActivityTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()
    let now: Date

    init() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        now = c.date(from: DateComponents(year: 2026, month: 10, day: 27, hour: 20))!
    }

    private func day(_ offset: Int, hour: Int = 9) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now)!)!
    }

    /// A real breathwork session from the session logic: `seconds` of breathing, then completed or aborted.
    private func breath(_ c: BreathModeConfiguration, at date: Date, abortAfterMs: Double? = nil) throws -> SessionRecord {
        var r = BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: date)
        try r.start(at: date)
        var t = 0.0
        while !r.isEnded && t < 400_000 {
            if let a = abortAfterMs, t >= a { r.abort(atMs: t, at: date); break }
            _ = r.advance(toMs: t, at: date)
            t += 1000.0 / 60
        }
        return r.session
    }

    private func neuro(at date: Date, activeMs: Double) -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
        r.activeTrainingMs = activeMs
        s.convergence = r
        return s
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Drill resolution

    @Test func registryResolvesEveryActiveDrillIncludingBreathwork() throws {
        let registry = try DrillCatalog.registry()
        let b = try breath(.quickReset(.init()), at: day(0))
        let n = neuro(at: day(0), activeMs: 30_000)
        #expect(registry.drill(for: b)?.id == PhysiologicalSigh.drillId && registry.drill(for: b)?.name == "Physiologischer Seufzer")
        #expect(registry.drill(for: n)?.id == Convergence.drillId)
        var unknown = n
        unknown.drill = DrillReference(drillId: "retired", drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil)
        #expect(registry.drill(for: unknown) == nil)
        // The journal looks drills up in the registry, never in the training-only list.
        let journal = try text("Sources/FocusUI/Screens/SessionHistoryView.swift")
        #expect(journal.contains("JournalRow(session: session, drill: model.drillRegistry.drill(for: session))"))
        #expect(!journal.contains("model.drills.first"))
        #expect(try text("Sources/FocusUI/AppModel.swift").contains("!DrillCatalog.breathworkDrillIds.contains($0.id)"))
    }

    @Test func journalShowsNameSymbolAndCategory() throws {
        let journal = try text("Sources/FocusUI/Screens/SessionHistoryView.swift")
        #expect(journal.contains("Image(systemName: drill.breathworkSymbol)"))
        #expect(journal.contains("[BreathworkActivity.categoryName, detail?.mode]"))
        #expect(BreathworkActivity.categoryName == "Breathwork")
        let b = try breath(.quickReset(.init()), at: day(0)), n = neuro(at: day(0), activeMs: 1)
        #expect(BreathworkActivity.isBreathwork(b) && !BreathworkActivity.isBreathwork(n))
        let registry = try DrillCatalog.registry()
        let breathDrill = try #require(registry.drill(for: b)), neuroDrill = try #require(registry.drill(for: n))
        #expect(BreathworkActivity.distributionName(breathDrill) == "Breathwork · Physiologischer Seufzer")
        #expect(BreathworkActivity.distributionName(neuroDrill) == Convergence.name)   // neuro unchanged
    }

    // MARK: History per mode, time and cycles

    @Test func historyAndVolumePerMode() throws {
        let quick = try breath(.quickReset(.init(cycles: 3)), at: day(0, hour: 8))
        let daily = try breath(.dailyRegulation(.init()), at: day(-1))
        let all = [quick, daily, neuro(at: day(0), activeMs: 40_000)]
        #expect(BreathHistory.entries(all, mode: .quickReset).map(\.completedCycles) == [3])
        #expect(BreathHistory.entries(all, mode: .dailyRegulation).map(\.completedCycles) == [35])
        let s = BreathworkActivity.summary(all, range: .week, now: now, calendar: calendar)
        #expect(s.sessions == 2 && s.completedSessions == 2 && s.notCompletedSessions == 0)
        #expect(s.completedCycles == 38)
        #expect(abs(s.activeSeconds - (26.4 + 308)) < 1e-6)                      // breathing time only, no neuro time
        // The overall training activity contains breathwork as training volume.
        #expect(abs(TrainingActivity.total(TrainingActivity.buckets(all, range: .week, now: now, calendar: calendar)) - (26.4 + 308 + 40)) < 1e-6)
    }

    @Test func historicalDevelopmentOverDaysAndWeeks() throws {
        let all = [try breath(.quickReset(.init()), at: day(0)), try breath(.quickReset(.init(cycles: 2)), at: day(-2)),
                   try breath(.quickReset(.init()), at: day(-9)), neuro(at: day(-2), activeMs: 60_000)]
        let week = BreathworkActivity.buckets(all, range: .week, now: now, calendar: calendar)
        #expect(week.count == 7 && abs(week.last!.activeSeconds - 8.8) < 1e-6 && abs(week[4].activeSeconds - 17.6) < 1e-6)
        let months = BreathworkActivity.buckets(all, range: .threeMonths, now: now, calendar: calendar)
        #expect(abs(TrainingActivity.total(months) - 35.2) < 1e-6)                // weeks: all three sessions, no neuro time
        #expect(BreathworkActivity.summary(all, range: .week, now: now, calendar: calendar).sessions == 2)
    }

    // MARK: Ended early

    @Test func endedEarlyIsNeverCountedAsCompleted() throws {
        let aborted = try breath(.dailyRegulation(.init()), at: day(0, hour: 18), abortAfterMs: 3000 + 20_000)
        let completed = try breath(.quickReset(.init()), at: day(0, hour: 7))
        #expect(aborted.phase == .aborted && !SessionOutcome(aborted).isRegularlyCompleted)
        #expect(aborted.breathwork?.completedCycles == 2 && abs((aborted.breathwork?.activeTrainingMs ?? 0) - 20_000) < 20)
        let s = BreathworkActivity.summary([aborted, completed], range: .week, now: now, calendar: calendar)
        #expect(s.sessions == 2 && s.completedSessions == 1 && s.notCompletedSessions == 1 && s.completedCycles == 3)
        // Home shows the last *completed* session – the later aborted one never replaces it.
        #expect(TrainingActivity.lastCompleted([aborted, completed])?.id == completed.id)
        // Aborted during the preparation: no breathing time, not counted at all.
        let early = try breath(.quickReset(.init()), at: day(0, hour: 19), abortAfterMs: 1000)
        #expect(BreathworkActivity.summary([early], range: .week, now: now, calendar: calendar).isEmpty)
    }

    // MARK: Home

    @Test func homeShowsBreathworkButTodaysFocusStaysWithoutIt() throws {
        let b = try breath(.dailyRegulation(.init()), at: day(0, hour: 10))
        let n = neuro(at: day(-1), activeMs: 30_000)
        #expect(TrainingActivity.lastCompleted([b, n])?.id == b.id)                // the completed breathwork session
        #expect(BreathworkActivity.lastTrainedLine(b, relativeDate: "Heute") == "Heute · 5:08 min · Breathwork")
        #expect(BreathworkActivity.lastTrainedLine(n, relativeDate: "Gestern") == "Gestern · 30 s")   // neuro unchanged
        let registry = try DrillCatalog.registry()
        let training = registry.drills.values.filter { !DrillCatalog.breathworkDrillIds.contains($0.id) }
        #expect(TodaysFocus.suggestion(drills: Array(training), sessions: [b, n])?.id != PhysiologicalSigh.drillId)
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        // V7.4: Home's "Zuletzt" footer (HomeActivityCard) names breathwork for VoiceOver; its visible line uses the drill.
        let card = try text("Sources/FocusUI/Screens/HomeActivityCard.swift")
        #expect(card.contains("last.isBreathwork ? \"\\(BreathworkActivity.categoryName), \" : \"\""))
        #expect(home.contains("TodaysFocus.suggestion(drills: model.drills"))     // unchanged: training drills only
    }

    // MARK: No scoring

    @Test func progressIsVolumeOnly() throws {
        let labels = Mirror(reflecting: BreathworkActivity.summary([], range: .week, now: now)).children.compactMap(\.label)
        #expect(labels == ["sessions", "completedSessions", "notCompletedSessions", "completedCycles", "activeSeconds"])
        // Code and user-facing strings only (the doc comments may say "no score").
        let card = try text("Sources/FocusUI/Breathwork/BreathworkProgressViews.swift").split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        for forbidden in ["score", "Score", "%", "Leistungswert:", "Fokus-Wert", "Bewertung"] { #expect(!card.contains(forbidden)) }
        #expect(card.contains("Trainingsvolumen, kein Leistungswert."))
        // V8: the card takes the calendar period of the Progress tab.
        #expect(try text("Sources/FocusUI/Screens/TabScreens.swift").contains("BreathworkActivityCard(period: "))
    }

    // MARK: V8 calendar periods

    @Test func calendarPeriodsUseTheSharedAggregationForBreathworkOnly() throws {
        var c = calendar
        c.firstWeekday = 2
        let completed = try breath(.quickReset(.init()), at: day(0, hour: 7))
        let aborted = try breath(.dailyRegulation(.init()), at: day(-1, hour: 18), abortAfterMs: 3000 + 20_000)
        let lastWeek = try breath(.quickReset(.init()), at: day(-14))
        let n = neuro(at: day(0), activeMs: 40_000)
        let all = [completed, aborted, lastWeek, n]
        let week = CalendarPeriod.current(.week, now: now, calendar: c)
        let s = BreathworkActivity.summary(all, in: week, now: now, calendar: c)
        // Breathing time of both sessions this week (the aborted one with its real time), no neuro time.
        let expected = TrainingActivity.activeSeconds(completed) + TrainingActivity.activeSeconds(aborted)
        #expect(abs(s.activeSeconds - expected) < 1e-9 && s.neuroSeconds == 0 && s.breathworkSeconds == s.activeSeconds)
        // Unified definition: only the completed session counts; the aborted one keeps its time and full cycles.
        #expect(s.completedSessions == 1 && s.notCompletedSessions == 1)
        #expect(s.completedCycles == (completed.breathwork?.completedCycles ?? 0) + (aborted.breathwork?.completedCycles ?? 0))
        // Same values as the training aggregation restricted to breathwork.
        let training = PeriodActivity(all, period: week, now: now, calendar: c)
        #expect(abs(training.breathworkSeconds - s.activeSeconds) < 1e-9 && training.completedCycles == s.completedCycles)
        // The rolling range functions are unchanged (still: sessions with time, completed and not completed).
        let rolling = BreathworkActivity.summary(all, range: .week, now: now, calendar: calendar)
        #expect(rolling.sessions == 2 && rolling.completedSessions == 1 && rolling.notCompletedSessions == 1)
        // The card no longer names ended-early sessions; the data stay.
        let card = try text("Sources/FocusUI/Breathwork/BreathworkProgressViews.swift")
        #expect(!card.contains("nicht regulär abgeschlossen") && card.contains("BreathworkActivity.summary(model.sessions, in: period, now: now)"))
        #expect(card.contains("let period: CalendarPeriod") && !card.contains("ActivityRange"))
    }

    // MARK: Session detail

    @Test func detailShowsModeDurationCyclesStatusAndInterruptions() throws {
        var r = BreathSessionRun(configuration: .dailyRegulation(.init()), userId: Fixtures.userId, appVersion: "0.1.0",
                                 device: Fixtures.device, createdAt: day(0))
        try r.start(at: day(0))
        for t in stride(from: 0.0, through: 10_000, by: 1000.0 / 60) { _ = r.advance(toMs: t, at: day(0)) }
        r.pause(atMs: 10_000, reason: .appBackgrounded, at: day(0))
        r.resume(atMs: 15_000, at: day(0))
        r.pause(atMs: 16_000, reason: .userPaused, at: day(0))
        r.abort(atMs: 20_000, at: day(0))
        let rec = try #require(r.record)
        #expect(BreathworkActivity.interruptionsText(rec) == "2 (App im Hintergrund, Pause)")
        #expect(BreathworkActivity.interruptionsText(BreathRecord(configuration: .quickReset(.init()))) == "Keine")
        let detail = try text("Sources/FocusUI/Screens/SessionDetailView.swift")
        #expect(detail.contains("(\"Kategorie\", BreathworkActivity.categoryName), (\"Trainingsmodus\", mode), (\"Status\", status)"))
        #expect(detail.contains("(\"Unterbrechungen\", BreathworkActivity.interruptionsText(r))"))
        // No self-report exists for breathwork: the section is hidden, not shown as "nothing saved".
        #expect(detail.contains("hasSelfReport = false") && detail.contains("if !detail.hasSelfReport {"))
        // Frame-rate values only in debug builds, inside the technical details.
        let debugBlock = try #require(detail.components(separatedBy: "#if DEBUG").last?.components(separatedBy: "#endif").first)
        #expect(debugBlock.contains("Beobachtete Bildrate") && debugBlock.contains("session.breathwork?.rendering"))
    }

    // MARK: Backward compatibility

    @Test func existingSessionsAreUnaffected() throws {
        let n = neuro(at: day(0), activeMs: 45_000)
        #expect(!BreathworkActivity.isBreathwork(n) && BreathworkActivity.summary([n], range: .week, now: now, calendar: calendar).isEmpty)
        #expect(TrainingActivity.activeSeconds(n) == 45)
        let data = try FocusJSON.encoder().encode(n)
        let back = try FocusJSON.decoder().decode(SessionRecord.self, from: data)
        #expect(back == n && back.breathwork == nil && back.schemaVersion == 3)
        var noDrill = n
        noDrill.drill = nil
        let registry = try DrillCatalog.registry()
        #expect(!BreathworkActivity.isBreathwork(noDrill) && registry.drill(for: noDrill) == nil)
    }
}
