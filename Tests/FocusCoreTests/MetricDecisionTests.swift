import Foundation
import Testing
@testable import FocusCore

@Suite struct LapseThresholdTests {
    @Test func madIsUnscaledMedianAbsoluteDeviation() {
        // median 300; |dev| = 20, 10, 0, 10, 300 → MAD 10
        #expect(Statistics.medianAbsoluteDeviation([280, 290, 300, 310, 600]) == 10)
    }

    @Test func floorAppliesWhenMedianPlusMadIsLower() throws {
        let s = try #require(MetricCalculator.lapseSummary(
            strategy: .provisionalPrototype, hitRTs: [280, 290, 300, 310, 600], omissions: 1, targets: 6))
        #expect(s.basisMedianMs == 300 && s.basisMadMs == 10)
        #expect(s.thresholdMs == 500) // max(500, 300 + 2.5 × 10 = 325)
        #expect(s.count == 2)         // 600 ms + 1 omission
        #expect(s.rate == 2.0 / 6.0)
        #expect(s.isProvisional && s.basisCount == 5)
    }

    @Test func adaptivePartWinsForSlowerResponders() throws {
        // median 470; |dev| = 70, 60, 20, 20, 30, 90 → MAD 45 → 470 + 2.5 × 45 = 582.5 > 500
        let rts: [Double] = [400, 410, 450, 490, 500, 560]
        let s = try #require(MetricCalculator.lapseSummary(strategy: .provisionalPrototype, hitRTs: rts, omissions: 0, targets: 6))
        #expect(s.basisMedianMs == 470 && s.basisMadMs == 45)
        #expect(s.thresholdMs == 582.5)
        #expect(s.count == 0)
    }

    @Test func fixedStrategyAndMissingBasis() throws {
        let fixed = try #require(MetricCalculator.lapseSummary(strategy: .fixed(ms: 400), hitRTs: [300, 450], omissions: 0, targets: 2))
        #expect(fixed.thresholdMs == 400 && fixed.count == 1 && fixed.basisMedianMs == nil)
        #expect(MetricCalculator.lapseSummary(strategy: .provisionalPrototype, hitRTs: [], omissions: 3, targets: 3) == nil)
    }

    @Test func practiceAndInvalidTrialsDoNotInfluenceThreshold() {
        let config = MetricConfiguration(lapseThreshold: .provisionalPrototype, slowTailFraction: nil, signalDetectionCorrection: .logLinear)
        let scored = (0..<5).map { Fixtures.trial($0, block: 1, rt: 300 + Double($0) * 10) } // 300…340
        let noise = [
            Fixtures.trial(5, block: 0, rt: 2_000, practice: true),
            Fixtures.trial(6, block: 1, rt: 1_800, invalid: true),
        ]
        let withNoise = MetricCalculator.compute(trials: scored + noise, configuration: config, displayRefreshRateHz: nil)
        let clean = MetricCalculator.compute(trials: scored, configuration: config, displayRefreshRateHz: nil)
        #expect(withNoise.lapses == clean.lapses)
        #expect(withNoise.counts.practice == 1 && withNoise.counts.invalid == 1)
        #expect(withNoise.reactionTime == clean.reactionTime)
    }
}

@Suite struct SignalDetectionDecisionTests {
    @Test func logLinearKeepsRawAndCorrectedRates() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 48, targets: 48, falseAlarms: 0, nonTargets: 12, correction: .logLinear))
        #expect(s.correction == .logLinear)
        #expect(s.signalTrials == 48 && s.noiseTrials == 12)
        #expect(s.rawHitRate == 1 && s.rawFalseAlarmRate == 0)
        #expect(s.correctedHitRate == 48.5 / 49 && s.correctedFalseAlarmRate == 0.5 / 13)
        let zh = Statistics.inverseNormalCDF(48.5 / 49), zf = Statistics.inverseNormalCDF(0.5 / 13)
        #expect(abs(s.dPrime - (zh - zf)) < 1e-12)
        #expect(abs(s.criterion - (-0.5 * (zh + zf))) < 1e-12)
    }

    @Test func uncorrectedUsesRawRates() throws {
        let s = try #require(MetricCalculator.signalDetection(hits: 6, targets: 8, falseAlarms: 1, nonTargets: 4, correction: .none))
        #expect(s.correctedHitRate == s.rawHitRate && s.correctedFalseAlarmRate == s.rawFalseAlarmRate)
    }
}

@Suite struct DrillCatalogTests {
    @Test func allCatalogDrillsAreValidAndRegister() throws {
        for drill in DrillCatalog.all {
            #expect(drill.validationIssues().isEmpty, "\(drill.id): \(drill.validationIssues())")
        }
        let registry = try DrillCatalog.registry()
        #expect(registry.drills.count == 4) // incl. the F-CPT assessment
    }

    @Test func approvedRolesAndScoring() {
        #expect(DrillCatalog.centralFixationStability.evidence.neuroRoles == [.neuroPrimer, .neuroSupport])
        #expect(DrillCatalog.centralFixationStability.paradigm == .fixation)
        #expect(DrillCatalog.centralFixationStability.safety.loadedModalities == [.visual])
        #expect(DrillCatalog.stableResponse.evidence.neuroRoles == [.cognitiveCore])
        #expect(DrillCatalog.continuousShapes.evidence.neuroRoles == [.cognitiveCore])
        #expect(DrillCatalog.continuousShapes.category == .attentionEndurance)
        for drill in [DrillCatalog.stableResponse, DrillCatalog.continuousShapes] {
            #expect(drill.scoring?.lapseThreshold == .provisionalPrototype)
            #expect(drill.scoring?.signalDetectionCorrection == .logLinear)
        }
    }

    @Test func noBrainRegionClaimsInDescriptions() {
        let banned = ["cortex", "frontal", "dopamine", "midbrain", "pons", "adhd", "activates"]
        for drill in DrillCatalog.all {
            let text = (drill.evidence.functionalTarget + " " + drill.evidence.rationale).lowercased()
            let words = Set(text.split { !$0.isLetter }.map(String.init))
            for word in banned { #expect(!words.contains(word), "\(drill.id) contains '\(word)'") }
        }
    }
}
