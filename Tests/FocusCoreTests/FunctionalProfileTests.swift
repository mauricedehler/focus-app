import Foundation
import Testing
@testable import FocusCore

/// Functional profile framework V1: static definitions only, no classification.
@Suite struct FunctionalProfileTests {
    let all = FunctionalProfileCatalog.all
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func swiftFiles(_ dir: String) -> [URL] {
        FileManager.default.enumerator(at: root.appendingPathComponent(dir), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }

    // 1
    @Test func exactlySevenProfileDefinitions() {
        #expect(all.count == 7)
        #expect(all.map(\.profileType) == FunctionalProfileType.allCases)
        #expect(all.allSatisfy { $0.status == .conceptDefined })
    }

    // 2–5
    @Test func definitionsHaveNoClassificationProbabilityScoreOrRank() throws {
        let labels = Mirror(reflecting: all[0]).children.compactMap(\.label).map { $0.lowercased() }
        for forbidden in ["match", "confidence", "probability", "percent", "rank", "score", "dominant", "classif", "assigned"] {
            #expect(!labels.contains { $0.contains(forbidden) }, "\(forbidden)")
        }
        let lineLabels = Mirror(reflecting: all[0].evidenceLines[0]).children.compactMap(\.label)
        #expect(Set(lineLabels) == ["family", "source", "role", "indicator"])
        // No evaluator, rule engine or classification type exists yet, and nothing evaluates a session.
        let code = try swiftFiles("Sources").map { try String(contentsOf: $0, encoding: .utf8) }.joined()
        for type in ["struct ProfileClassification", "enum ProfileClassification", "ProfileRuleEngine {", "ProfileEvidenceEvaluator {",
                     "func classifyProfile", "func assignProfile"] {
            #expect(!code.contains(type), "\(type)")
        }
        let profileCode = try source("Sources/FocusCore/Assessment/FunctionalProfiles.swift")
        #expect(!profileCode.contains("SessionRecord") && !profileCode.contains("SustainedAttentionAnalysis)"))
    }

    // 6–11
    @Test func everyProfileIsFullyDefined() {
        for p in all {
            #expect(p.functionalDefinition.count > 40, "\(p.profileType)")
            #expect(!p.relevantSubdimensions.isEmpty)
            #expect(!p.minimumDataRequirements.requiredFamilies.isEmpty && !p.minimumDataRequirements.minimums.isEmpty)
            #expect(!p.minimumDataRequirements.limitedWhen.isEmpty && !p.minimumDataRequirements.notDerivableWhen.isEmpty)
            #expect(p.alternativeExplanations.count >= 3)
            #expect(!p.limitations.isEmpty && !p.futureDataNeeded.isEmpty && !p.scientificNote.isEmpty)
            #expect(!p.conflictingIndicators.isEmpty && !p.conflictingSignalFamilies.isEmpty)
            #expect(!p.primarySignalFamilies.isEmpty)
            for m in p.minimumDataRequirements.minimums { #expect(m.limitedAt <= m.sufficientAt) }
        }
    }

    @Test func noProfileRestsOnASingleEvidenceLine() {
        for p in all {
            // A pattern needs at least two supporting lines (different families or different sources).
            let lines = Set(p.supportingLines.map { "\($0.family)|\($0.source)" })
            #expect(lines.count >= 2, "\(p.profileType)")
            // Required families must actually be part of the supporting evidence.
            #expect(Set(p.minimumDataRequirements.requiredFamilies).isSubset(of: Set(p.supportingLines.map(\.family))))
        }
    }

    // 12–18
    @Test func signalFamiliesGroupMetricsWithoutDuplicates() {
        #expect(SignalFamily.allCases.count == 10)
        let dataAmount: Set<SubdimensionMetricKey> = [.cleanValidReactionTimesCount, .cleanValidTrialsCount, .cleanTaskSpanSeconds,
                                                      .probesAnsweredCount, .recoveryEventsCount]
        for key in SubdimensionMetricKey.allCases {
            #expect((key.signalFamily == nil) == dataAmount.contains(key), "\(key)")
        }
        func family(_ keys: [SubdimensionMetricKey], _ f: SignalFamily) { for k in keys { #expect(k.signalFamily == f, "\(k)") } }
        family([.cleanRTCoefficientOfVariation, .cleanRTStandardDeviationMs, .cleanRTInterquartileRangeMs,
                .cleanRTMedianAbsoluteDeviationMs], .responseVariability)
        family([.cleanLapseCount, .cleanLapseRate, .cleanSlowHitCount, .consecutiveLapsePairsCount, .longestLapseRunCount,
                .cleanRTP90Ms, .cleanRTP95Ms], .lapseSlowTail)
        family([.cleanFalseAlarmRate, .cleanCommissionCount, .cleanCriterion, .cleanPrematureResponsesCount], .responseInhibition)
        family([.probesMindWanderingCount, .probesMindBlankCount, .probesTaskRelatedThoughtsCount, .probesInternalOffTaskCount,
                .selfReportMindWandering], .internalAttention)
        family([.costMedianRTMs, .costFalseAlarmRate, .ringTrialMedianRTMs, .probesExternalDistractionCount,
                .selfReportDistractorInterference], .externalDistraction)
        family([.afterProbeFirstHitRTMedianMs, .afterProbeFollowingRTMedianMs, .afterProbeDeltaVsLocalBaselineMedianMs], .recovery)
        #expect(SubdimensionMetricKey.probesMindBlankCount != .probesMindWanderingCount)    // stored separately
        #expect(SignalFamily.responseVariability.overlaps(.lapseSlowTail) && SignalFamily.lapseSlowTail.overlaps(.responseVariability))
        #expect(SignalFamily.recovery.overlaps(.internalAttention) && SignalFamily.externalDistraction.overlaps(.timeOnTask))
    }

    // 19
    @Test func readinessIsOnlyContextual() {
        #expect(SignalFamily.readinessContext.readinessItems == ReadinessItemID.allCases)
        for p in all {
            for line in p.evidenceLines where line.role == .conflicting { #expect(p.independence(of: line) == nil) }
            for line in p.evidenceLines where line.family == .readinessContext {
                #expect(line.role == .contextual && p.independence(of: line) == .contextualSignal, "\(p.profileType)")
            }
            #expect(!p.minimumDataRequirements.requiredFamilies.contains(.readinessContext))
        }
    }

    @Test func overlappingLinesAreNotCountedAsIndependent() {
        let instability = FunctionalProfileCatalog.definition(.stateInstabilityFastLapse)
        let variability = try! #require(instability.evidenceLines.first { $0.family == .responseVariability && $0.role == .primary })
        #expect(instability.independence(of: variability) == .overlappingSignal)
        let overload = FunctionalProfileCatalog.definition(.overloadFastFatigue)
        #expect(overload.supportingLines.allSatisfy { overload.independence(of: $0) == .overlappingSignal })
        let external = FunctionalProfileCatalog.definition(.externalDistractibility)
        #expect(external.supportingLines.allSatisfy { external.independence(of: $0) == .independentSignal })   // behavior vs. self-report
    }

    // 20–24
    @Test func currentMeasurabilityMatrix() {
        let expected: [FunctionalProfileType: ProfileMeasurability] = [
            .lowArousal: .weaklyMeasurable, .underloadBoredom: .notYetMeasurable, .overloadFastFatigue: .weaklyMeasurable,
            .mindWanderingDominant: .weaklyMeasurable, .externalDistractibility: .weaklyMeasurable,
            .inhibitionLimited: .partiallyMeasurable, .stateInstabilityFastLapse: .reasonablyMeasurable,
        ]
        for p in all { #expect(p.currentMeasurability == expected[p.profileType], "\(p.profileType)") }
        // Not yet measurable ⇔ a REQUIRED minimum is not recorded by F-CPT v1 at all.
        for p in all {
            let missing = p.minimumDataRequirements.minimums.contains { $0.required && !$0.kind.availableInFCPTv1 }
            if p.profileType == .externalDistractibility { continue }   // counterbalancing missing → confounded, not absent data
            #expect(missing == (p.currentMeasurability == .notYetMeasurable), "\(p.profileType)")
        }
        #expect(all.filter { $0.futureRuleReadiness == .sufficientForFutureRule }.map(\.profileType) == [.stateInstabilityFastLapse])
    }

    @Test func underloadIsNotTreatedAsMeasuredBoredom() {
        let p = FunctionalProfileCatalog.definition(.underloadBoredom)
        #expect(p.currentMeasurability == .notYetMeasurable && p.evidenceStrength == .notYetMeasured)
        #expect(p.minimumDataRequirements.minimums.contains { $0.kind == .boredomSelfReport && $0.required })
        #expect(!DataMinimumKind.boredomSelfReport.availableInFCPTv1)
        #expect(p.limitations.contains { $0.contains("NOT measured directly") })
    }

    @Test func externalDistractibilityIsFlaggedAsOrderConfounded() {
        let p = FunctionalProfileCatalog.definition(.externalDistractibility)
        #expect(p.evidenceStrength == .exploratory)
        #expect(p.limitations.contains { $0.contains("fixed order") })
        #expect(p.minimumDataRequirements.minimums.contains { $0.kind == .counterbalancedConditions && !$0.kind.availableInFCPTv1 })
    }

    @Test func mindWanderingIsLimitedByThreeProbes() throws {
        let p = FunctionalProfileCatalog.definition(.mindWanderingDominant)
        let probes = try #require(p.minimumDataRequirements.minimums.first { $0.kind == .answeredThoughtProbes })
        let v1Probes = DrillCatalog.fCPT.difficulty(level: 1)!.thoughtProbes!.blocks.count
        #expect(v1Probes >= probes.limitedAt && v1Probes < probes.sufficientAt)
        #expect(p.limitations.contains { $0.contains("3 thought probes") })
    }

    @Test func inhibitionIsLimitedByFewNoGoTrials() throws {
        let p = FunctionalProfileCatalog.definition(.inhibitionLimited)
        let noGo = try #require(p.minimumDataRequirements.minimums.first { $0.kind == .validNoGoTrials })
        let config = DrillCatalog.fCPT.difficulty(level: 1)!
        let perBlock = config.structure.trialsPerBlock
        let noGoPerBlock = perBlock - Int((Double(perBlock) * config.stimulusSet.targetProbability).rounded())
        let cleanNoGo = noGoPerBlock * config.blockConditions!.filter { $0 == .clean }.count
        #expect(cleanNoGo >= noGo.limitedAt && cleanNoGo < noGo.sufficientAt)
        #expect(p.alternativeExplanations.contains { $0.contains("speed") } && p.alternativeExplanations.contains { $0.contains("Accidental") })
    }

    // 25
    @Test func noDiagnosticOrDeficitWording() throws {
        let text = try source("Sources/FocusCore/Assessment/FunctionalProfiles.swift")
            + source("Sources/FocusUI/Assessment/FunctionalProfileModelView.swift")
        for word in ["ADHD", "ADHS", "disorder", "dysfunction", "impaired", "deficien", "deficit", "abnormal", "diagnos",
                     "Störung", "Defizit", "patient", "symptom", "norm value", "percentile"] {
            #expect(!text.localizedCaseInsensitiveContains(word), "\(word)")
        }
    }

    // 26
    @Test func noUserFacingProfileOutput() throws {
        for file in swiftFiles("Sources/FocusUI") {
            let text = try String(contentsOf: file, encoding: .utf8)
            for phrase in ["Dein Profil", "dein Profil", "Du bist", "Profil-Typ", "Your profile"] {
                #expect(!text.contains(phrase), "\(file.lastPathComponent): \(phrase)")
            }
            if file.lastPathComponent != "FunctionalProfileModelView.swift" && text.contains("FunctionalProfile") {
                // Only referenced inside a DEBUG block.
                let before = text.components(separatedBy: "FunctionalProfileModelView()")[0]
                #expect(before.components(separatedBy: "#if DEBUG").count > before.components(separatedBy: "#endif").count,
                        "\(file.lastPathComponent)")
            }
        }
        #expect(try source("Sources/FocusUI/Assessment/FunctionalProfileModelView.swift").hasPrefix("#if DEBUG"))
    }

    // 27, 29, 30
    @Test func sessionsAnalysisAndPersistenceAreUnaffected() throws {
        let f = FCPTTests()
        let (m, probes) = try f.run(respond: f.standardResponder)
        let s = try f.session(trials: m.completed, probes: probes)
        let analysisLabels = Set(Mirror(reflecting: try #require(s.analysis)).children.compactMap(\.label))
        #expect(analysisLabels == ["metricDefinitionsVersion", "computedAt", "metrics", "timeOnTask", "quality",
                                   "reactionTimesProvisional", "assessment", "sustainedAttention"])
        let json = String(decoding: try FocusJSON.encoder().encode(s), as: UTF8.self)
        for word in ["functionalProfile", "profileType", "lowArousal", "signalFamily"] { #expect(!json.contains(word)) }
        let decoded = try FocusJSON.decoder().decode(SessionRecord.self, from: try FocusJSON.encoder().encode(s))
        #expect(decoded == s)
        // Phase-9 analysis unchanged.
        #expect(SustainedAttentionAnalysis.modelVersion == 1 && SubdimensionMetricKey.allCases.count == Self.phase9MetricCount)
        let profile = try #require(s.analysis?.sustainedAttention)
        #expect(profile.subdimensions.map(\.evidenceStatus) == [.direct, .partial, .direct, .partial, .exploratory, .direct, .exploratory])
        #expect(profile == s.sustainedAttentionAnalysis)
    }

    /// Number of Phase-9 subdimension metric keys (pinned).
    static let phase9MetricCount = 62

    // 28
    @Test func fCPTFingerprintUnchanged() {
        let config = DrillCatalog.fCPT.difficulty(level: 1)!
        let ref = DrillReference(drillId: DrillCatalog.fCPT.id, drillVersion: 1, difficultyLevel: 1, stimulusSeed: 1, difficulty: config)
        #expect(ref.configurationFingerprint == SustainedAttentionTests.fCPTV1Fingerprint)
    }

    // MARK: Phase 10.1 — neutral naming (logic unchanged)

    static let displayNamesV1 = ["Low Activation Pattern", "Low-Stimulation Decline", "Early Performance Decline",
                                 "Internally Directed Attention Pattern", "External Distraction Sensitivity",
                                 "Response Inhibition Pattern", "State Instability / Lapse Pattern"]
    static let oldDisplayNames = ["Low Arousal", "Underload / Boredom", "Overload / Fast Fatigue", "Mind-Wandering Dominant",
                                  "External Distractibility", "Inhibition-Limited", "State Instability / Fast Lapse"]

    @Test func neutralDisplayNamesInOrder() {
        #expect(all.count == 7 && all.map(\.displayName) == Self.displayNamesV1)
        for name in all.map(\.displayName) {
            for word in ["Dominant", "Limited", "Fast Fatigue", "Fatigue", "Boredom", "Arousal", "Overload", "Underload",
                         "Distractibility", "deficit", "impaired", "weak", "poor"] {
                #expect(!name.localizedCaseInsensitiveContains(word), "\(name): \(word)")
            }
        }
    }

    @Test func oldDisplayNamesAreGoneFromSourcesAndDeveloperUI() throws {
        let files = swiftFiles("Sources")
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for old in Self.oldDisplayNames { #expect(!text.contains("\"\(old)\""), "\(file.lastPathComponent): \(old)") }
        }
        let view = try source("Sources/FocusUI/Assessment/FunctionalProfileModelView.swift")
        #expect(view.contains("p.displayName") && !Self.oldDisplayNames.contains { view.contains($0) })
    }

    @Test func technicalIdsAreStable() {
        #expect(FunctionalProfileType.allCases.map(\.rawValue) == [
            "lowArousal", "underloadBoredom", "overloadFastFatigue", "mindWanderingDominant", "externalDistractibility",
            "inhibitionLimited", "stateInstabilityFastLapse"])
    }

    @Test func logicIsUnchangedByTheNamingCleanup() {
        // FNV-1a 64 of the snapshots taken before the cleanup (names and free text excluded).
        #expect(Self.fnv(Self.familySnapshot()) == "da8371ec0ebf9a80")
        #expect(Self.fnv(Self.logicSnapshot()) == "5760264c6aa85716")
    }

    @Test func noTrainingRecommendationOrRuleLogic() throws {
        let code = try source("Sources/FocusCore/Assessment/FunctionalProfiles.swift")
            + source("Sources/FocusUI/Assessment/FunctionalProfileModelView.swift")
        // String literals only (comments state what is NOT done; identifiers like FocusCore are not text).
        let text = code.split(separator: "\"", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset % 2 == 1 }.map(\.element).joined(separator: " ")
        #expect(text.count > 2_000)
        for word in ["recommend", "Empfehl", "you should", "du solltest", "train with", "assign", "isMatched", "probability",
                     "confidence", "percentile", "score"] {
            #expect(!text.localizedCaseInsensitiveContains(word), "\(word)")
        }
    }

    static func fnv(_ s: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in s.utf8 { hash ^= UInt64(byte); hash = hash &* 0x0000_0100_0000_01b3 }
        return String(hash, radix: 16)
    }

    // MARK: Snapshots of the logic (names excluded), pinned before the Phase-10.1 naming cleanup.

    /// metric → family for every Phase-9 metric key.
    static func familySnapshot() -> String {
        SubdimensionMetricKey.allCases.map { "\($0.rawValue):\($0.signalFamily?.rawValue ?? "-")" }.joined(separator: ",")
    }

    /// Everything a future rule could depend on, per profile (ids, roles, families, sources, requirements, ratings).
    static func logicSnapshot() -> String {
        FunctionalProfileCatalog.all.map { p in
            let lines = p.evidenceLines.map { "\($0.role.rawValue)/\($0.family.rawValue)/\($0.source.rawValue)" }.joined(separator: ";")
            let mins = p.minimumDataRequirements.minimums.map { "\($0.kind.rawValue)/\($0.limitedAt)/\($0.sufficientAt)/\($0.required)" }
                .joined(separator: ";")
            return [p.profileType.rawValue, p.relevantSubdimensions.map(\.rawValue).joined(separator: ";"), lines,
                    p.minimumDataRequirements.requiredFamilies.map(\.rawValue).joined(separator: ";"), mins,
                    p.currentMeasurability.rawValue, p.evidenceStrength.rawValue, p.futureRuleReadiness.rawValue,
                    "\(p.alternativeExplanations.count)/\(p.limitations.count)/\(p.futureDataNeeded.count)/\(p.conflictingIndicators.count)"]
                .joined(separator: "|")
        }.joined(separator: "#")
    }
}
