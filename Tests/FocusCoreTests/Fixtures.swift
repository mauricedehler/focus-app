import Foundation
@testable import FocusCore

/// Test-only fixtures. These are NOT product drills and carry no validated parameters.
enum Fixtures {
    static let sessionId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    static let userId = UUID(uuidString: "00000000-0000-0000-0000-0000000000AA")!
    static let device = DeviceContext(model: "test", osVersion: "0", inputMethod: .touch, displayRefreshRateHz: 60)
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    static func level(_ level: Int, trialsPerBlock: Int = 10, targetProbability: Double = 0.8) -> DifficultyConfiguration {
        DifficultyConfiguration(
            level: level,
            structure: TrialStructure(practiceTrials: 0, blockCount: 2, trialsPerBlock: trialsPerBlock),
            timing: TrialTiming(minForeperiodMs: 200, maxForeperiodMs: 400, stimulusDurationMs: 250,
                                responseWindowMs: 900, anticipationThresholdMs: 100, responseEndsTrial: false),
            stimulusSet: StimulusSet(targetStimulus: .circle, nonTargetStimulus: .triangle, targetProbability: targetProbability)
        )
    }

    static func drill(
        paradigm: TaskParadigm = .goNoGo,
        levels: [DifficultyConfiguration] = [level(1), level(2, trialsPerBlock: 20)],
        allowed: [ProgressionVariable] = [.duration],
        scoring: MetricConfiguration? = MetricConfiguration(lapseThreshold: .fixed(ms: 600), slowTailFraction: 0.1, signalDetectionCorrection: .logLinear)
    ) -> DrillDefinition {
        DrillDefinition(
            id: "test-fixture", version: 1, name: "Test Fixture", category: .attentionEndurance,
            primarySkill: .sustainedAttention, secondarySkills: [.inhibitoryControl], phase: .sustain,
            paradigm: paradigm,
            evidence: EvidenceMetadata(tier: .e0Experimental, neuroRoles: [.none],
                                       functionalTarget: "test only", rationale: "fixture"),
            safety: .standard, nominalDurationSeconds: 60, difficultyLevels: levels,
            progression: ProgressionRules(allowedVariables: allowed), scoring: scoring, transferTargets: []
        )
    }

    /// Builds a trial with onset at `onset` ms; `rt` nil = no response.
    static func trial(
        _ index: Int, block: Int = 0, target: Bool = true, onset: Double? = nil, rt: Double? = nil,
        plannedLag: Double = 0, invalid: Bool = false, practice: Bool = false, frameMs: Double? = nil
    ) -> TrialRecord {
        let actualOnset = onset ?? Double(index) * 1_000 + 300
        let response = rt.map { actualOnset + $0 }
        let outcome: TrialOutcome = invalid ? .invalid
            : target ? (response == nil ? .omission : .hit)
            : (response == nil ? .correctRejection : .commission)
        return TrialRecord(
            sessionId: sessionId, userId: userId, drillId: "test-fixture", drillVersion: 1,
            trialIndex: index, block: block, difficultyLevel: 1, isPractice: practice,
            stimulusId: "\(index)", stimulusType: target ? .circle : .triangle,
            targetClass: target ? .target : .nonTarget,
            trialStartMs: actualOnset - 300, plannedStimulusOnsetMs: actualOnset - plannedLag,
            onsetPresentation: invalid ? nil : frameMs.map {
                PresentationTiming(callbackMs: actualOnset - $0 + 1, targetTimestampMs: actualOnset, frameDurationMs: $0)
            } ?? .simulated(displayAtMs: actualOnset),
            rawResponseTimestampsMs: response.map { [$0] } ?? [], responseTimestampMs: response,
            outcome: outcome
        )
    }
}
