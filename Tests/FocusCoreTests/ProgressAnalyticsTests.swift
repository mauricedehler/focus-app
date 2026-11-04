import Foundation
import Testing
@testable import FocusCore

/// FOCUS Fortschritt: the analytics engine – activity, weekly goal, F-CPT comparison and subjective state strictly
/// separated; real sessions only; missing data never becomes 0; no verdicts without comparable, interpretable data.
@Suite struct ProgressAnalyticsTests {
    // A fixed Berlin calendar (DST changes inside the year) so boundaries are reproducible.
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
    /// Wednesday 4 Nov 2026, 15:00.
    private var now: Date { date(2026, 11, 4, 15) }

    private func training(_ drillId: String = Convergence.drillId, at createdAt: Date, complete: Bool = true,
                          activeMs: Double = 60_000, kind: SessionKind = .training, id: UUID = UUID()) throws -> SessionRecord {
        var s = SessionRecord(id: id, userId: Fixtures.userId, kind: kind,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: createdAt, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        if drillId == PhysiologicalSigh.drillId || drillId == BoxBreathing.drillId {
            var b = BreathRecord(configuration: .quickReset(.init()))
            b.activeTrainingMs = activeMs
            s.breathwork = b
        } else {
            var r = ConvergenceRecord(configuration: ConvergenceConfiguration()); r.activeTrainingMs = activeMs
            s.convergence = r
        }
        try s.lifecycle.run(at: createdAt, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: createdAt.addingTimeInterval(60), sessionTimeMs: 60_000) }
        return s
    }

    // MARK: Windows

    @Test func windowsCoverWholeLocalDaysEndingToday() {
        let w7 = ProgressWindow.make(.days7, now: now, calendar: calendar)
        #expect(w7.start == date(2026, 10, 29, 0) && w7.end == date(2026, 11, 5, 0))
        #expect(w7.buckets(calendar: calendar).count == 7)
        let w30 = ProgressWindow.make(.days30, now: now, calendar: calendar)
        #expect(w30.buckets(calendar: calendar).count == 30)
        // DST change on 25 Oct inside the window: still whole days, no 23/25-hour drift in the boundaries.
        #expect(w30.start == date(2026, 10, 6, 0))
        let m3 = ProgressWindow.make(.months3, now: now, calendar: calendar)
        #expect(m3.start == date(2026, 8, 5, 0) && m3.end == date(2026, 11, 5, 0))
        let y1 = ProgressWindow.make(.year1, now: now, calendar: calendar)
        #expect(y1.start == date(2025, 11, 5, 0) && y1.buckets(calendar: calendar).count == 13)  // clipped first/last month
        // Week buckets are calendar weeks (Mon–Sun), clipped to the window, gapless.
        let weeks = m3.buckets(calendar: calendar)
        #expect(weeks.first?.start == m3.start && weeks.last?.end == m3.end)
        #expect(zip(weeks, weeks.dropFirst()).allSatisfy { $0.end == $1.start })
    }

    @Test func earlierWindowsHaveTheSameLengthAndFollowActivity() {
        let w = ProgressWindow.make(.days7, now: now, calendar: calendar)
        let p = w.previous(now: now, calendar: calendar)
        #expect(p.end == w.start && p.start == date(2026, 10, 22, 0) && p.offset == 1 && !p.isCurrent)
        #expect(!w.canGoBack(firstActivity: nil))
        #expect(!w.canGoBack(firstActivity: date(2026, 11, 1)) && w.canGoBack(firstActivity: date(2026, 10, 20)))
    }

    // MARK: Activity

    @Test func noSessionsGiveAnEmptyActivityNotZeroPerformance() {
        let a = ProgressAnalytics.activity([], window: .make(.days7, now: now, calendar: calendar), calendar: calendar)
        #expect(a.isEmpty && a.trainingSessions == 0 && a.activeDays == 0 && a.buckets.allSatisfy { $0.sessions == 0 })
        #expect(ProgressAnalytics.activityComparison([], window: .make(.days7, now: now, calendar: calendar), now: now,
                                                     calendar: calendar) == nil)
    }

    @Test func rolesCountCompletedTrainingOnlyAndKeepAssessmentsAndPrimersSeparate() throws {
        let w = ProgressWindow.make(.days7, now: now, calendar: calendar)
        let neuro = try training(at: date(2026, 11, 2))
        let sigh = try training(PhysiologicalSigh.drillId, at: date(2026, 11, 3))
        let aborted = try training(at: date(2026, 11, 3, 18), complete: false)                     // time yes, session no
        let primer = try training("central-fixation-stability", at: date(2026, 11, 4, 9), kind: .primer)
        let assessment = try training("f-cpt", at: date(2026, 11, 4, 10), kind: .assessment)
        let duplicate = neuro                                                                        // same id twice
        let outside = try training(at: date(2026, 10, 28, 23, 59))                                  // one minute before the window
        let a = ProgressAnalytics.activity([neuro, sigh, aborted, primer, assessment, duplicate, outside], window: w, calendar: calendar)
        #expect(a.neuroSessions == 1 && a.breathworkSessions == 1 && a.trainingSessions == 2)
        #expect(a.assessments == 1 && a.primers == 1)
        #expect(a.activeDays == 2)
        #expect(a.trainingMinutes == 3)                                                              // 3 training sessions × 1 min
        #expect(a.buckets.map(\.sessions).reduce(0, +) == 2)
        #expect(ProgressSessionRole.of(sigh) == .breathwork && ProgressSessionRole.of(neuro) == .neuroTraining
                && ProgressSessionRole.of(primer) == .primer && ProgressSessionRole.of(assessment) == .assessment)
    }

    @Test func boundariesAreHalfOpen() throws {
        let w = ProgressWindow.make(.days7, now: now, calendar: calendar)
        let first = try training(at: w.start)                                                        // 00:00 of day 1: inside
        let tomorrow = try training(at: w.end)                                                       // 00:00 tomorrow: outside
        let a = ProgressAnalytics.activity([first, tomorrow], window: w, calendar: calendar)
        #expect(a.trainingSessions == 1 && a.buckets.first?.sessions == 1)
    }

    @Test func activityChangeNeedsAComparableEarlierWindow() throws {
        let w = ProgressWindow.make(.days7, now: now, calendar: calendar)
        // App first used inside the current window: no comparison (an empty "before" is not a baseline).
        let onlyNow = [try training(at: date(2026, 11, 3))]
        #expect(ProgressAnalytics.activityComparison(onlyNow, window: w, now: now, calendar: calendar) == nil)
        // In use before: 2 sessions before, 3 now → +1, +50 %.
        let before = [try training(at: date(2026, 10, 20)), try training(at: date(2026, 10, 23)), try training(at: date(2026, 10, 24))]
        let current = [try training(at: date(2026, 10, 30)), try training(at: date(2026, 11, 1)), try training(at: date(2026, 11, 2))]
        let c = try #require(ProgressAnalytics.activityComparison(before + current, window: w, now: now, calendar: calendar))
        #expect(c.previous.trainingSessions == 2 && c.sessionDifference == 1 && c.sessionPercentChange == 50)
        // Baseline 0 (in use, but nothing completed before): a difference, no percentage.
        let zero = [try training(at: date(2026, 10, 10), complete: false)] + current
        let z = try #require(ProgressAnalytics.activityComparison(zero, window: w, now: now, calendar: calendar))
        #expect(z.sessionDifference == 3 && z.sessionPercentChange == nil)
    }

    // MARK: Change helpers

    @Test func percentChangeOnlyWithAPositiveBaseline() {
        #expect(ProgressChange.percent(baseline: 4, current: 6) == 50)
        #expect(ProgressChange.percent(baseline: 4, current: 3) == -25)
        #expect(ProgressChange.percent(baseline: 0, current: 3) == nil)
        #expect(ProgressChange.percent(baseline: nil, current: 3) == nil && ProgressChange.percent(baseline: 3, current: nil) == nil)
        #expect(ProgressChange.difference(baseline: 0.1, current: 0.04).map { abs($0 + 0.06) < 1e-12 } == true)
        #expect(ProgressChange.difference(baseline: nil, current: 1) == nil)
    }

    // MARK: Weekly goal

    @Test func noGoalNoRing() throws {
        let s = [try training(at: date(2026, 11, 3))]
        #expect(ProgressAnalytics.weeklyGoal(target: nil, sessions: s, now: now, calendar: calendar) == nil)
        #expect(ProgressAnalytics.weeklyGoal(target: 0, sessions: s, now: now, calendar: calendar) == nil)
        #expect(WeeklySessionGoal.target(from: 0) == nil && WeeklySessionGoal.target(from: 5) == 5 && WeeklySessionGoal.target(from: 99) == nil)
    }

    @Test func goalRefersToTheCurrentMondayToSundayWeek() throws {
        // Week of Wed 4 Nov: Mon 2 Nov – Sun 8 Nov. Sunday 1 Nov belongs to the previous week.
        let s = [try training(at: date(2026, 11, 1, 20)), try training(at: date(2026, 11, 2, 8)),
                 try training(PhysiologicalSigh.drillId, at: date(2026, 11, 3)), try training(at: date(2026, 11, 3, 19), complete: false),
                 try training("f-cpt", at: date(2026, 11, 4, 9), kind: .assessment)]
        let g = try #require(ProgressAnalytics.weeklyGoal(target: 5, sessions: s, now: now, calendar: calendar))
        #expect(g.week.start == date(2026, 11, 2, 0) && g.week.end == date(2026, 11, 9, 0))
        #expect(g.completed == 2 && g.activeDays == 2 && g.elapsedDays == 2)
        #expect(g.percent == 40 && g.ringFraction == 0.4 && g.surplus == 0)
        // 5 × 2/7 ≈ 1.43 sessions expected by the end of Tuesday; 2 done → on track.
        #expect(g.status == .onTrack)
        let behind = try #require(ProgressAnalytics.weeklyGoal(target: 14, sessions: s, now: now, calendar: calendar))
        #expect(behind.status == .behind)
    }

    @Test func goalAbove100PercentKeepsTheExtraSessions() throws {
        let s = try (0..<7).map { try training(at: date(2026, 11, 2, 8 + $0)) }
        let g = try #require(ProgressAnalytics.weeklyGoal(target: 5, sessions: s, now: now, calendar: calendar))
        #expect(g.percent == 140 && g.ringFraction == 1 && g.surplus == 2 && g.status == .reached)
    }

    @Test func mondayMakesNoForecast() throws {
        let monday = date(2026, 11, 2, 10)
        let g = try #require(ProgressAnalytics.weeklyGoal(target: 5, sessions: [], now: monday, calendar: calendar))
        #expect(g.elapsedDays == 0 && g.status == .tooEarly && g.completed == 0)
    }

    // MARK: F-CPT

    private func fcpt(at offset: TimeInterval, complete: Bool = true, version: Int? = nil, input: InputMethod = .touch) throws -> SessionRecord {
        let base = FCPTTests()
        let (m, probes) = try base.run(respond: base.standardResponder)
        var device = DeviceContext(model: "iPhone17,1", osVersion: "27.0", inputMethod: input, displayRefreshRateHz: 120)
        device.observedRefreshRateHz = 120
        var s = SessionRecord(id: UUID(), userId: Fixtures.userId, kind: .assessment,
                              drill: DrillReference(drillId: base.drill.id, drillVersion: base.drill.version, difficultyLevel: 1,
                                                    stimulusSeed: base.seed, difficulty: base.config),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: device,
                              timingClock: .machAbsoluteTime, trials: m.completed)
        var record = AssessmentRecord(protocolId: base.drill.id, protocolVersion: version ?? base.drill.version,
                                      plannedProbeTrialIndices: probes.map(\.beforeTrialIndex))
        record.thoughtProbes = probes
        s.assessment = record
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(420), sessionTimeMs: 420_000) }
        s.analysis = SessionAnalysis.analyze(s, configuration: base.drill.scoring!, at: s.createdAt)
        return s
    }

    @Test func missingAssessmentsAreNoData() {
        let f = ProgressAnalytics.focus([])
        #expect(f.interpretation == .noData && f.series.isEmpty && f.comparableTests == 0)
        #expect(ProgressAnalytics.skillCoverage(f).allSatisfy { !$0.isMeasured } && ProgressAnalytics.skillCoverage(f).count == 7)
    }

    @Test func oneTestIsABaselineWithoutChange() throws {
        let f = ProgressAnalytics.focus([try fcpt(at: 0)])
        #expect(f.comparableTests == 1 && f.interpretation == .descriptiveOnly)
        #expect(!f.series.isEmpty && f.series.allSatisfy { $0.difference == nil && $0.baseline != nil })
    }

    @Test func comparableTestsGiveDescriptiveDifferencesAndWithholdProvisionalReactionTimes() throws {
        let a = try fcpt(at: 0), b = try fcpt(at: 86_400)
        let f = ProgressAnalytics.focus([b, a])                                                     // order of storage irrelevant
        #expect(f.comparableTests == 2 && f.protocolId == "f-cpt" && f.interpretation == .descriptiveOnly)
        let omissions = try #require(f.series.first { $0.measure == .omissionRate })
        #expect(omissions.points.map(\.date) == [a.createdAt, b.createdAt] && omissions.difference == 0)   // same run → 0
        // Reaction times are still provisional (device timing not validated): no RT measures at all.
        #expect(a.analysis?.reactionTimesProvisional == true)
        #expect(f.reactionTimesWithheld && !f.series.contains { $0.measure.usesReactionTimes })
        #expect(Set(f.series.map(\.measure)) == [.omissionRate, .commissionRate, .dPrime])
        // Skill coverage: functional tags only.
        let coverage = ProgressAnalytics.skillCoverage(f)
        #expect(coverage.first { $0.skill == .sustainedAttention }?.isMeasured == true)
        #expect(coverage.first { $0.skill == .inhibitoryControl }?.measures == [.commissionRate])
        #expect(coverage.first { $0.skill == .workingMemory }?.isMeasured == false)
    }

    @Test func incompleteAndOtherVersionTestsAreNotCompared() throws {
        let current = try fcpt(at: 3_000), older = try fcpt(at: 1_000, version: 0), unfinished = try fcpt(at: 2_000, complete: false)
        let f = ProgressAnalytics.focus([older, unfinished, current])
        #expect(f.comparableTests == 1 && f.protocolVersion == current.assessment?.protocolVersion)
        #expect(f.excluded[.notCompleted] == 1 && f.excluded[.otherProtocolVersion] == 1)
    }

    @Test func poorQualityTestsAreExcluded() throws {
        let synthetic = try fcpt(at: 0, input: .synthetic)
        let f = ProgressAnalytics.focus([synthetic])
        #expect(synthetic.analysis?.quality.status != .usable)
        #expect(f.comparableTests == 0 && f.excluded[.dataQuality] == 1 && f.interpretation == .noData)
    }

    @Test func storedTestsAreNeverShownAsMissing() throws {
        // A stored but unfinished test: not comparable, but counted as stored.
        let f = ProgressAnalytics.focus([try fcpt(at: 0, complete: false), try fcpt(at: 100, input: .synthetic)])
        #expect(f.comparableTests == 0 && f.storedTests == 2 && f.series.isEmpty)
        #expect(ProgressAnalytics.focus([]).storedTests == 0)
        // The dashboard distinguishes all four states and takes "stored" from this count.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let ui = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Progress/ProgressDashboardView.swift"), encoding: .utf8)
        #expect(ui.contains("if f.storedTests == 0 { self = .noData }") && ui.contains("case .storedNotComparable:")
                && ui.contains("case .baselineOnly, .comparable:"))
        // Synthetic Fokus values exist only behind the DEBUG switch.
        let debug = try #require(ui.range(of: "#if DEBUG && canImport(UIKit)\n/// Synthetic Fokus-card states"))
        let sample = try #require(ui.range(of: "series(.omissionRate, [0.04, 0.03])"))
        #expect(debug.lowerBound < sample.lowerBound)
    }

    @Test func testConditionsAreCheckedNotAssumed() throws {
        let a = try fcpt(at: 0), b = try fcpt(at: 3_600)
        let f = ProgressAnalytics.focus([a, b])
        let c = try #require(ProgressAnalytics.focusConditions([a, b], overview: f))
        #expect(c.tests == 2 && c.results[.device] == .same && c.results[.input] == .same && c.results[.timeOfDay] == .same)
        // The test records carry no runtime environment: timing version and low-power mode are unknown, not "same".
        #expect(c.results[.timingVersion] == .unknown && c.results[.lowPowerMode] == .unknown && !c.allSame)
        // Different time of day (> 3 h) is reported as different.
        let late = try fcpt(at: 8 * 3_600)
        let d = try #require(ProgressAnalytics.focusConditions([a, late], overview: ProgressAnalytics.focus([a, late])))
        #expect(d.results[.timeOfDay] == .different && d.differing.contains(.timeOfDay))
        // One test: nothing to compare.
        #expect(ProgressAnalytics.focusConditions([a], overview: ProgressAnalytics.focus([a])) == nil)
        // The card wording: "Veränderung seit dem ersten Test", never a verdict.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let ui = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Progress/ProgressDashboardView.swift"), encoding: .utf8)
        #expect(ui.contains("\"Veränderung seit dem ersten Test: \"") && ui.contains("Beschreibend, keine Bewertung"))
        // Pages behind the dashboard don't move sideways; the dashboard scrolls vertically only.
        #expect(ui.contains("ProgressInsightView(focus: focus).steadySideways()") && ui.contains("ProgressPeriodDetailView().steadySideways()")
                && ui.contains("ProgressFocusDetailView(focus: focus, conditions: conditions, earlierTest: earlierTest).steadySideways()") && ui.contains("ScrollView(.vertical)"))
        for verdict in ["verbessert", "Verbesserung", "verschlechtert", "besser geworden"] { #expect(!ui.contains("\"\(verdict)"), "\(verdict)") }
    }

    @Test func earlierTestsOfRetiredDrillsAreShownButNeverCountedAsTraining() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let ui = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/Progress/ProgressDashboardView.swift"), encoding: .utf8)
        let model = try String(contentsOf: root.appendingPathComponent("Sources/FocusUI/AppModel.swift"), encoding: .utf8)
        // The model keeps the retired sessions apart from the visible ones.
        #expect(model.contains("retiredSessions = result.sessions.filter { !visibleIds.contains($0.id) }"))
        // Only the attention-test card reads them; activity and goal use the visible sessions only.
        #expect(ui.contains("return ProgressAnalytics.focus(sessions + model.retiredSessions)"))
        #expect(ui.contains("ProgressAnalytics.activity(sessions, window: window)") && ui.contains("sessions: sessions, now: now)"))
        #expect(!ui.contains("activity(sessions + model.retiredSessions") && !ui.contains("weeklyGoal(target: WeeklySessionGoal.target(from: storedGoal), sessions: sessions + "))
        // The chart info explains the minutes (active time only; why minutes and sessions can differ).
        #expect(ui.contains("Warum Minuten und Sessions abweichen können") && ui.contains("Vorbereitung, Anleitung und Pausen zählen nicht mit."))
        // They are labelled as coming from the earlier test.
        #expect(ui.contains("Aus einem früheren Test der App"))
    }

    // MARK: Subjective state

    @Test func stressIsNeverDerivedFromBreathwork() throws {
        let many = try (0..<10).map { try training(PhysiologicalSigh.drillId, at: date(2026, 11, 3, 8 + $0)) }
        let s = ProgressAnalytics.perceivedStress(many)
        #expect(s.pointDifference == nil)
        if case .available = s { Issue.record("a stress change must not come from session counts") }
    }

    @Test func boundedScalesUsePointsNotPercent() {
        let s = SubjectiveStateSummary.available(scale: StateRatingScale(name: "Wahrgenommener Stress", minimum: 0, maximum: 10),
                                                 baseline: 6, latest: 4, ratings: 5)
        #expect(s.pointDifference == -2)
    }

    // MARK: Performance

    @Test func manySessionsStayFast() throws {
        let base = date(2025, 11, 5)
        let sessions = try (0..<3_000).map { try training(at: base.addingTimeInterval(Double($0) * 10_000)) }
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            for kind in ProgressWindowKind.allCases {
                _ = ProgressAnalytics.activity(sessions, window: .make(kind, now: now, calendar: calendar), calendar: calendar)
            }
        }
        #expect(elapsed < .seconds(2))
    }
}
