import Foundation
import Testing
@testable import FocusCore

/// Sustained-attention subdimensions V1 on F-CPT data: mapping, sufficiency rules, comparability, wording.
@Suite struct SustainedAttentionTests {
    let f = FCPTTests()

    private func standard(input: InputMethod = .touch, complete: Bool = true, observed: Double = 120,
                          version: Int? = nil, offset: TimeInterval = 0) throws -> SessionRecord {
        let (m, probes) = try f.run(respond: f.standardResponder)
        return try f.session(trials: m.completed, probes: probes, observed: observed, input: input, complete: complete,
                             version: version, offset: offset)
    }

    private func profile(_ s: SessionRecord) throws -> SustainedAttentionAnalysis {
        try #require(s.analysis?.sustainedAttention)
    }

    private func sub(_ s: SessionRecord, _ d: SustainedAttentionSubdimension) throws -> SubdimensionAnalysis {
        try #require(try profile(s).subdimension(d))
    }

    /// Copy with its own id (fixture sessions share one) and optional changes to the device.
    private func copy(_ s: SessionRecord, model: String? = nil) -> SessionRecord {
        var device = s.device
        if let model { device.model = model }
        var c = SessionRecord(id: UUID(), userId: s.userId, kind: s.kind, drill: s.drill, createdAt: s.createdAt,
                              appVersion: s.appVersion, device: device, timingClock: s.timingClock, trials: s.trials)
        c.lifecycle = s.lifecycle
        c.assessment = s.assessment
        c.analysis = s.analysis
        return c
    }

    // 1
    @Test func allSevenSubdimensionsAreGeneratedInOrder() throws {
        let p = try profile(try standard())
        #expect(p.subdimensions.map(\.subdimension) == SustainedAttentionSubdimension.allCases)
        #expect(p.modelVersion == SustainedAttentionAnalysis.modelVersion)
        #expect(p.sourceProtocolId == DrillCatalog.fCPT.id && p.sourceAssessmentVersion == DrillCatalog.fCPT.version)
        for s in p.subdimensions { #expect(!s.primaryMetrics.isEmpty && !s.limitations.isEmpty) }
    }

    // 2, 20
    @Test func noOverallScoreOrScaledValueExists() throws {
        let p = try profile(try standard())
        let labels = Set(Mirror(reflecting: p).children.compactMap(\.label))
        #expect(labels == ["modelVersion", "sourceProtocolId", "sourceAssessmentVersion", "subdimensions", "probeWindows"])
        let subLabels = Set(Mirror(reflecting: p.subdimensions[0]).children.compactMap(\.label))
        #expect(subLabels == ["subdimension", "evidenceStatus", "dataSufficiency", "sufficiencyReasons", "primaryMetrics",
                              "secondaryMetrics", "contextMetrics", "interpretation", "limitations"])
        let json = String(decoding: try FocusJSON.encoder().encode(p), as: UTF8.self).lowercased()
        for word in ["score", "overall", "percentile", "grade", "rating", "rank", "norm", "total"] {
            #expect(!json.contains(word), "\(word)")
        }
        #expect(!SubdimensionMetricKey.allCases.contains { $0.rawValue.lowercased().contains("score") })
    }

    @Test func noMetricIsPrimaryInMoreThanOneSubdimension() throws {
        let p = try profile(try standard())
        let primary = p.subdimensions.flatMap { $0.primaryMetrics.map(\.key) }
        #expect(primary.count == Set(primary).count)
        let secondary = p.subdimensions.flatMap { $0.secondaryMetrics.map(\.key) }
        #expect(secondary.count == Set(secondary).count)
        #expect(Set(primary).isDisjoint(with: Set(secondary)))
    }

    // 3
    @Test func stabilityUsesCleanRTVariability() throws {
        let s = try standard()
        let st = try sub(s, .attentionStability)
        let rt = try #require(s.analysis?.assessment?.clean.reactionTime)
        #expect(st.primaryMetrics.map(\.key) == [.cleanRTCoefficientOfVariation, .cleanRTStandardDeviationMs,
                                                 .cleanRTInterquartileRangeMs, .cleanRTMedianAbsoluteDeviationMs,
                                                 .cleanRTP90Ms, .cleanRTP95Ms])
        #expect(st.value(.cleanRTCoefficientOfVariation) == rt.coefficientOfVariation && st.value(.cleanRTP95Ms) == rt.p95Ms)
        #expect(st.value(.cleanRTMedianAbsoluteDeviationMs) == rt.madMs && st.value(.cleanRTInterquartileRangeMs) == rt.iqrMs)
        let notCore: Set<SubdimensionMetricKey> = [.cleanCommissionCount, .probesNotFullyOnTaskCount, .costMedianRTMs]
        #expect(Set(st.primaryMetrics.map(\.key)).isDisjoint(with: notCore))
        #expect(st.evidenceStatus == .direct && st.dataSufficiency == .sufficient)
    }

    // 4
    @Test func enduranceUsesTimeOnTaskOfTheCleanPart() throws {
        let s = try standard()
        let e = try sub(s, .attentionEndurance)
        let tot = try #require(s.analysis?.assessment?.cleanTimeOnTask)
        #expect(e.value(.medianRTChangeLateVsEarlyMs) == tot.medianRTChangeLateVsEarlyMs)
        #expect(e.value(.rtSlopeMsPerMinute) == tot.rtSlopeMsPerMinute)
        #expect(e.value(.cleanSegmentMedianRTLateMs) == tot.segments[2].reactionTime?.medianMs)
        #expect(e.value(.omissionChangeLateVsEarlyCount) == Double(tot.segments[2].omissions - tot.segments[0].omissions))
        #expect(e.evidenceStatus == .partial)
        // ~2½ min clean task is below the endurance span rule → limited, never "sufficient".
        #expect(e.dataSufficiency == .limited && e.sufficiencyReasons.contains(.shortObservationPeriod))
    }

    // 5
    @Test func lapseControlUsesLapseMetrics() throws {
        let s = try standard()
        let l = try sub(s, .lapseControl)
        let lapses = try #require(s.analysis?.assessment?.clean.lapses)
        #expect(l.value(.cleanLapseCount) == Double(lapses.count) && l.metric(.cleanLapseCount)?.outOf == s.analysis?.assessment?.clean.counts.targets)
        #expect(l.value(.cleanLapseRate) == lapses.rate && l.value(.cleanLapseThresholdMs) == lapses.thresholdMs)
        #expect(l.limitations.contains(.provisionalLapseThreshold))
        #expect(l.primaryMetrics.allSatisfy { ![.cleanRTP90Ms, .cleanRTP95Ms].contains($0.key) })
    }

    @Test func lapseRunsCountAdjacentLapses() {
        func go(_ i: Int, _ rt: Double?) -> TrialRecord {
            var t = Fixtures.trial(i, rt: rt)
            t.condition = .clean
            return t
        }
        let trials = [go(0, 300), go(1, nil), go(2, 900), go(3, nil), go(4, 300), go(5, 800)]
        let r = SustainedAttentionAnalyzer.lapseRuns(trials, thresholdMs: 700)
        #expect(r.pairs == 2 && r.longest == 3)
    }

    // 6, 10
    @Test func internalFocusUsesThoughtProbesAndIsLimitedWithFewProbes() throws {
        let s = try standard()
        let i = try sub(s, .internalFocusControl)
        let n = f.probeCount
        #expect(i.value(.probesAnsweredCount) == Double(n) && i.value(.probesNotFullyOnTaskCount) == Double(n - 1))
        #expect(i.value(.probesMindWanderingCount) == Double(n - 1) && i.value(.probesInternalOffTaskCount) == Double(n - 1))
        #expect(i.evidenceStatus == .partial && i.dataSufficiency == .limited && i.sufficiencyReasons == [.fewThoughtProbes])
        #expect(i.primaryMetrics.allSatisfy { $0.key != .afterProbeFirstHitRTMedianMs })

        let (m, _) = try f.run(probes: false, respond: f.standardResponder)
        let none = try sub(try f.session(trials: m.completed, probes: []), .internalFocusControl)
        #expect(none.dataSufficiency == .insufficient && none.interpretation == .notAvailable)
    }

    // 7
    @Test func distractionResistanceUsesConditionDifferencesAndStaysExploratory() throws {
        let s = try standard()
        let d = try sub(s, .distractionResistance)
        let cost = try #require(s.analysis?.assessment?.distractorCost)
        #expect(d.value(.costMedianRTMs) == cost.medianRTMs && d.value(.costFalseAlarmRate) == cost.commissionRate)
        #expect(d.value(.costAccuracy) == cost.accuracy && d.value(.costDPrime) == cost.dPrime && d.value(.costOmissionRate) == cost.omissionRate)
        #expect(d.evidenceStatus == .exploratory && d.limitations.contains(.sequentialConditions))
        #expect(d.dataSufficiency == .limited && d.sufficiencyReasons.contains(.fewNoGoTrials))
        #expect(d.value(.ringTrialMedianRTMs) != nil && d.value(.noRingTrialMedianRTMs) != nil)

        let cleanOnly = s.trials.filter { $0.condition != .distractor }
        let single = try sub(try f.session(trials: cleanOnly, probes: []), .distractionResistance)
        #expect(single.dataSufficiency == .insufficient && single.sufficiencyReasons.contains(.singleCondition))
    }

    // 8, 11
    @Test func responseControlUsesCleanCommissionsAndCriterionAndIsLimitedWithFewNoGo() throws {
        let s = try standard()
        let r = try sub(s, .responseControl)
        let c = try #require(s.analysis?.assessment?.clean)
        #expect(r.value(.cleanCommissionCount) == Double(c.counts.commissions) && r.metric(.cleanCommissionCount)?.outOf == c.counts.nonTargets)
        #expect(r.value(.cleanFalseAlarmRate) == c.falseAlarmRate && r.value(.cleanCriterion) == c.signalDetection?.criterion)
        #expect(r.secondaryMetrics.map(\.key) == [.cleanPrematureResponsesCount])
        #expect(c.counts.nonTargets < SustainedAttentionThresholds.responseSufficientNoGoTrials)
        #expect(r.dataSufficiency == .limited && r.sufficiencyReasons == [.fewNoGoTrials])
    }

    // 9
    @Test func focusRecoveryKeepsRawIndicatorsAndIsExploratoryAndInsufficient() throws {
        let s = try standard()
        let r = try sub(s, .focusRecovery)
        let p = try profile(s)
        #expect(r.evidenceStatus == .exploratory && r.dataSufficiency == .insufficient && r.interpretation == .rawValuesOnly)
        #expect(r.sufficiencyReasons == [.fewRecoveryEvents] && r.limitations.contains(.rawIndicatorsOnly))
        #expect(p.probeWindows.count == f.probeCount)
        let scored = s.trials.filter { !$0.isPractice }.sorted { $0.trialIndex < $1.trialIndex }
        for w in p.probeWindows {
            let after = scored.filter { $0.trialIndex >= w.beforeTrialIndex }
            let first = try #require(after.first { $0.isValid && $0.outcome == .hit })
            #expect(w.firstValidHitRTMs == first.reactionTimeMs)
            #expect(w.followingValidHitRTsMs.count <= SustainedAttentionThresholds.followingHitsAfterProbe)
            let pre = scored.filter { $0.trialIndex < w.beforeTrialIndex }.suffix(SustainedAttentionThresholds.probeWindowTrials)
            #expect(w.preWindowHitRTsMs == pre.filter { $0.outcome == .hit }.compactMap(\.reactionTimeMs))
            #expect(w.firstHitDeltaVsLocalBaselineMs == w.localBaselineMedianMs.flatMap { b in w.firstValidHitRTMs.map { $0 - b } })
        }
    }

    // 12
    @Test func incompleteSessionIsInsufficientEverywhere() throws {
        let (m, probes) = try f.run(respond: f.standardResponder)
        let s = try f.session(trials: m.completed, probes: probes, complete: false)
        for d in try profile(s).subdimensions {
            #expect(d.dataSufficiency == .insufficient && d.sufficiencyReasons.contains(.sessionNotCompleted))
        }
    }

    // 13, 23
    @Test func invalidDataIsInsufficientAndMissingMetricsStayNil() throws {
        let (m, probes) = try f.run { _ in nil }                              // no response at all
        let s = try f.session(trials: m.completed, probes: probes)
        #expect(s.analysis?.quality.status == .invalid)
        let p = try profile(s)
        for d in p.subdimensions { #expect(d.dataSufficiency == .insufficient && d.sufficiencyReasons.contains(.dataInvalid)) }
        let st = try #require(p.subdimension(.attentionStability))
        #expect(st.primaryMetrics.allSatisfy { $0.value == nil } && st.interpretation == .notAvailable)
        #expect(p.subdimension(.focusRecovery)?.value(.afterProbeFirstHitRTMedianMs) == nil)
    }

    @Test func interruptionsAndSyntheticInputCapAtLimited() throws {
        let synthetic = try standard(input: .synthetic)
        for d in try profile(synthetic).subdimensions {
            #expect(d.dataSufficiency != .sufficient && d.sufficiencyReasons.contains(.simulatorOrSynthetic))
        }
        let (m, probes) = try f.run(respond: f.standardResponder)
        var s = try f.session(trials: m.completed, probes: probes, complete: false)
        try s.lifecycle.interrupt(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 60_000, reason: .appBackgrounded)
        try s.lifecycle.run(at: Fixtures.t0.addingTimeInterval(70), sessionTimeMs: 60_000)
        try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(420), sessionTimeMs: 420_000)
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.fCPT.scoring!, at: Fixtures.t0)
        let stability = try sub(s, .attentionStability)
        #expect(stability.dataSufficiency == .limited && stability.sufficiencyReasons.contains(.interrupted))
    }

    // 14–17 + personal baseline modes
    @Test func comparisonUsesOnlyEarlierComparableSessions() throws {
        let current = copy(try standard(offset: 5_000))
        let synthetic = copy(try standard(input: .synthetic, offset: 1_000))
        let otherConfig = copy(try standard(version: 0, offset: 2_000))
        let otherDevice = copy(try standard(offset: 3_000), model: "iPhone15,2")
        let sixty = copy(try standard(observed: 60, offset: 4_000))
        let excluded = [synthetic, otherConfig, otherDevice, sixty]

        let alone = SustainedAttentionComparison.build(for: current, sessions: excluded + [current])
        #expect(alone.mode == .singleSession && alone.series.count == 1)

        let matching = copy(try standard(offset: 500))
        let later = copy(try standard(offset: 9_000))
        let pair = SustainedAttentionComparison.build(for: current, sessions: excluded + [matching, current, later])
        #expect(pair.mode == .change && pair.series.count == 2 && pair.previous == matching.sustainedAttentionAnalysis)

        let many = try (1...4).map { copy(try standard(offset: Double($0) * 100)) }
        #expect(SustainedAttentionComparison.build(for: current, sessions: many + [current]).mode == .trendAvailable)

        let syntheticSelf = SustainedAttentionComparison.build(for: synthetic, sessions: [matching, synthetic])
        #expect(syntheticSelf.mode == .notComparable([.syntheticResponses]) && syntheticSelf.series.isEmpty)
        #expect(SustainedAttentionComparison.comparedMetric(.focusRecovery) == nil
                && SustainedAttentionComparison.comparedMetric(.distractionResistance) == nil)
    }

    // 21
    @Test func oldFCPTSessionsStillLoadAndDeriveTheProfile() throws {
        let s = try standard()
        var json = try JSONSerialization.jsonObject(with: try FocusJSON.encoder().encode(s)) as! [String: Any]
        var analysis = json["analysis"] as! [String: Any]
        analysis.removeValue(forKey: "sustainedAttention")
        json["analysis"] = analysis
        let old = try FocusJSON.decoder().decode(SessionRecord.self, from: try JSONSerialization.data(withJSONObject: json))
        #expect(old.analysis?.sustainedAttention == nil)
        #expect(old.sustainedAttentionAnalysis == s.analysis?.sustainedAttention)
    }

    // 22
    @Test func nonAssessmentSessionsHaveNoProfile() throws {
        var s = SessionRecord(id: UUID(), userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: DrillCatalog.stableResponse.id, drillVersion: 1, difficultyLevel: 1, stimulusSeed: 1),
                              createdAt: Fixtures.t0, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime,
                              trials: (0..<30).map { Fixtures.trial($0, rt: 300 + Double($0)) })
        try s.lifecycle.run(at: Fixtures.t0, sessionTimeMs: 0)
        try s.lifecycle.complete(at: Fixtures.t0.addingTimeInterval(60), sessionTimeMs: 60_000)
        s.analysis = SessionAnalysis.analyze(s, configuration: DrillCatalog.stableResponse.scoring!, at: Fixtures.t0)
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: try FocusJSON.encoder().encode(s))
        #expect(decoded.analysis?.sustainedAttention == nil && decoded.sustainedAttentionAnalysis == nil)
        #expect(!String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self).contains("sustainedAttention"))
    }

    // 24
    @Test func profileSurvivesPersistence() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("sa-\(UUID().uuidString)")
        let repo = FileSessionRepository(directory: dir)
        let s = try standard()
        try repo.save(s)
        let loaded = try #require(try FileSessionRepository(directory: dir).allSessions().sessions.first)
        #expect(loaded.analysis?.sustainedAttention == s.analysis?.sustainedAttention)
        #expect(loaded.analysis?.sustainedAttention != nil)
    }

    // 25
    @Test func configurationFingerprintIsUnchanged() {
        let config = DrillCatalog.fCPT.difficulty(level: 1)!
        let ref = DrillReference(drillId: DrillCatalog.fCPT.id, drillVersion: 1, difficultyLevel: 1, stimulusSeed: 1, difficulty: config)
        #expect(ref.configurationFingerprint == Self.fCPTV1Fingerprint)
    }

    /// Fingerprint of F-CPT v1 (10/120/80) as stored by the validated device session; must not change.
    static let fCPTV1Fingerprint = "f-cpt|v1|L1|edb429421e8275cc"

    // 18, 19
    @Test func profileTextsAreNeitherDiagnosticNorNormativeNorEvaluative() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/FocusUI/Assessment/SustainedAttentionViews.swift")
        let text = try String(contentsOf: file, encoding: .utf8)
        let literals = text.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset % 2 == 1 }.map { String($0.element) }
        #expect(literals.count > 50)
        // Whole words (case-insensitive), so "Prozentpunkte" or "gut" inside other words are not flagged.
        let forbidden = ["stark", "stärker", "schwach", "schwächer", "gut", "besser", "schlecht", "schlechter", "Defizit",
                         "gestört", "Störung", "auffällig", "normal", "unnormal", "klinisch", "ADHS", "ADHD", "Diagnose",
                         "Durchschnitt", "durchschnittlich", "Bevölkerung", "Perzentil", "Prozentrang", "Norm", "Normen",
                         "Score", "Punkte", "Note", "Ampel", "Fatigue", "Ermüdungsdiagnose", "Gesamtwert", "anderen Nutzern"]
        for literal in literals {
            let words = Set(literal.lowercased().split { !$0.isLetter }.map(String.init))
            for word in forbidden where words.contains(word.lowercased()) || (word.contains(" ") && literal.contains(word)) {
                let negated = literal.lowercased().range(of: word.lowercased()).map { literal.lowercased()[..<$0.lowerBound].suffix(30).contains("kein") } ?? false
                if !negated { Issue.record("\"\(literal)\" contains \(word)") }
            }
        }
        for scale in ["/ 100", "/100", "von 100", "0–100"] { #expect(!text.contains(scale)) }
    }
}
