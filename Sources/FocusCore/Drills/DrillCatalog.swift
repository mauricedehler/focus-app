import Foundation

/// v0.1 drill definitions. All numeric parameters are **provisional pilot values**, not validated
/// norms; change them only together with a `version` bump.
public enum DrillCatalog {
    /// Shared provisional scoring for v0.1 RT drills (approved prototype decisions).
    public static let provisionalScoring = MetricConfiguration(
        lapseThreshold: .provisionalPrototype,
        slowTailFraction: 0.1,
        signalDetectionCorrection: .logLinear
    )

    /// Short visual primer before attention training. Primary function: stable visual target binding
    /// (gaze on a central point). Not an attention measure; no metrics without eye tracking.
    /// v2: category visual attention control; no arousal/regulation tag; used as primer before Stable Response.
    public static let centralFixationStability = DrillDefinition(
        id: "central-fixation-stability",
        version: 2,
        name: "Central Fixation",
        category: .visualAttentionControl,
        primarySkill: .sustainedAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .fixation,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroPrimer, .neuroSupport],
            functionalTarget: "Stable maintenance of gaze on a central visual target.",
            rationale: "Plausible short visual primer; transfer to sustained attention is not established. "
                + "Benefit must be checked per user (keep only if it helps, N-of-1)."
        ),
        safety: SafetyMetadata(
            loadedModalities: [.visual],
            stopCriteria: SafetyStopCriterion.allCases,
            neverDuring: UnsafeContext.allCases
        ),
        nominalDurationSeconds: FixationConfiguration.defaultDurationSeconds,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: [.duration]),
        scoring: nil,
        transferTargets: []
    )

    /// PVT-like. Instruction: respond as fast as possible without unnecessary premature responses.
    /// v2: targets attention stability (primary) and response control (secondary).
    /// v3: short V1 product default (level 1: 5 practice + 2 × 10 main trials); level 2 keeps the longer
    /// 4 × 20 variant. Timing parameters unchanged. Lengths are product defaults, not a validated optimum.
    public static let stableResponse = DrillDefinition(
        id: "stable-response",
        version: 3,
        name: "Stable Response",
        category: .attentionStability,
        primarySkill: .sustainedAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .simpleReaction,
        evidence: EvidenceMetadata(
            tier: .e2ResearchSupported,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Consistent responding to temporally unpredictable stimuli; response stability and lapse control.",
            rationale: "Psychomotor-vigilance-type tasks are well-researched measures of sustained attention and lapses. "
                + "This implementation and its trainability/transfer are not validated.",
            references: ["Dinges & Powell (1985), Behavior Research Methods, Instruments, & Computers 17(6)"]
        ),
        safety: .standard,
        // Main part of level 1: 20 trials × ≈ 2.75 s mean (foreperiod 1–4 s + response) ≈ 55 s.
        nominalDurationSeconds: 55,
        difficultyLevels: [
            stableResponseLevel(1, blocks: 2, trialsPerBlock: 10),
            stableResponseLevel(2, blocks: 4, trialsPerBlock: 20),
        ],
        progression: ProgressionRules(allowedVariables: [.duration, .temporalPredictability]),
        scoring: provisionalScoring,
        transferTargets: [.deepWork, .studying],
        primaryTarget: .attentionStability,
        secondaryTargets: [.responseControl]
    )

    /// Continuous go/no-go: circle = respond, triangle = withhold. Frequent go, rare no-go.
    /// v2: secondary targets response control + lapse control, explicit shape size; first runnable version.
    /// v3: short V1 product default (level 1: 5 practice + 2 × 20 main trials); level 2 keeps the longer
    /// 5 × 60 variant. Lengths are product defaults, not a validated optimum.
    public static let continuousShapes = DrillDefinition(
        id: "continuous-shapes",
        version: 3,
        name: "Continuous Shapes",
        category: .attentionEndurance,
        primarySkill: .sustainedAttention,
        secondarySkills: [.inhibitoryControl],
        phase: .sustain,
        paradigm: .goNoGo,
        evidence: EvidenceMetadata(
            tier: .e2ResearchSupported,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Sustained responding to frequent targets while withholding responses to rare non-targets.",
            rationale: "Continuous-performance / go-no-go paradigms are established research tasks for sustained attention "
                + "and response control. This implementation and its transfer are not validated.",
            references: ["Robertson et al. (1997), Neuropsychologia 35(6)"]
        ),
        safety: .standard,
        // Main part of level 1: 40 trials × ≈ 1.15 s mean (foreperiod 150–350 ms + 900 ms window).
        nominalDurationSeconds: 46,
        difficultyLevels: [
            continuousShapesLevel(1, practice: 5, blocks: 2, trialsPerBlock: 20),
            continuousShapesLevel(2, practice: 10, blocks: 5, trialsPerBlock: 60),
        ],
        progression: ProgressionRules(allowedVariables: [.duration, .targetFrequency, .stimulusRate, .stimulusSimilarity]),
        scoring: provisionalScoring,
        transferTargets: [.reading, .deepWork],
        primaryTarget: .attentionEndurance,
        secondaryTargets: [.responseControl, .lapseControl]
    )

    public static let all: [DrillDefinition] = [centralFixationStability, stableResponse, continuousShapes]

    /// Registry with all catalog drills (each validated on registration).
    public static func registry() throws -> DrillRegistry {
        var registry = DrillRegistry()
        for drill in all { try registry.register(drill) }
        return registry
    }

    private static func stableResponseLevel(_ level: Int, blocks: Int, trialsPerBlock: Int) -> DifficultyConfiguration {
        DifficultyConfiguration(
            level: level,
            structure: TrialStructure(practiceTrials: 5, blockCount: blocks, trialsPerBlock: trialsPerBlock),
            timing: TrialTiming(minForeperiodMs: 1_000, maxForeperiodMs: 4_000, stimulusDurationMs: nil,
                                responseWindowMs: 1_500, anticipationThresholdMs: 100, responseEndsTrial: true),
            stimulusSet: StimulusSet(targetStimulus: .dot, nonTargetStimulus: nil, targetProbability: 1)
        )
    }

    private static func continuousShapesLevel(_ level: Int, practice: Int, blocks: Int, trialsPerBlock: Int) -> DifficultyConfiguration {
        DifficultyConfiguration(
            level: level,
            structure: TrialStructure(practiceTrials: practice, blockCount: blocks, trialsPerBlock: trialsPerBlock),
            timing: TrialTiming(minForeperiodMs: 150, maxForeperiodMs: 350, stimulusDurationMs: 250,
                                responseWindowMs: 900, anticipationThresholdMs: 100, responseEndsTrial: false),
            // Go share 0.8 and 96 pt shapes are provisional prototype values, not an established optimum.
            stimulusSet: StimulusSet(targetStimulus: .circle, nonTargetStimulus: .triangle, targetProbability: 0.8,
                                     sizePoints: 96)
        )
    }
}
