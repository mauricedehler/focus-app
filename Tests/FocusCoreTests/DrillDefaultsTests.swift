import Foundation
import Testing
@testable import FocusCore

/// Short V1 product defaults (not a validated optimum); longer variants stay available as level 2.
@Suite struct DrillDefaultsTests {
    private let sr = DrillCatalog.stableResponse

    @Test func stableResponseV3IsShort() {
        #expect(sr.version == 3)
        let s = sr.difficulty(level: 1)!.structure
        #expect(s.practiceTrials == 5)
        #expect(s.scoredTrials == 20)
        #expect(sr.difficulty(level: 2)!.structure.scoredTrials == 80) // longer variant kept
        // Timing characteristics unchanged.
        let t = sr.difficulty(level: 1)!.timing
        #expect((t.minForeperiodMs, t.maxForeperiodMs, t.responseWindowMs) == (1_000, 4_000, 1_500))
    }

    @Test func nominalDurationMatchesConfiguration() {
        let srEstimate = sr.difficulty(level: 1)!.estimatedMainDurationSeconds()
        #expect(abs(srEstimate - 55) < 1)                           // 20 × (2 500 + 250) ms
        #expect(abs(Double(sr.nominalDurationSeconds) - srEstimate) / srEstimate < 0.1)
        let cs = DrillCatalog.continuousShapes
        let csEstimate = cs.difficulty(level: 1)!.estimatedMainDurationSeconds()
        #expect(abs(csEstimate - 46) < 1)                           // 40 × (250 + 900) ms
        #expect(abs(Double(cs.nominalDurationSeconds) - csEstimate) / csEstimate < 0.1)
    }

    @Test func continuousShapesUnchanged() {
        let cs = DrillCatalog.continuousShapes
        #expect(cs.version == 3)
        let d = cs.difficulty(level: 1)!
        #expect(d.structure.practiceTrials == 5 && d.structure.scoredTrials == 40)
        let plan = TrialScheduler.schedule(d, seed: 1).filter { !$0.isPractice }
        #expect(plan.filter { $0.targetClass == .target }.count == 32)
        #expect(plan.filter { $0.targetClass == .nonTarget }.count == 8)
    }
}
