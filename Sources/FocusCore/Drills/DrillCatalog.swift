import Foundation

/// Active drill catalog of the neuro-athletic library (rebuilt after the full neuro reset). Infrastructure
/// (timing engine, metrics, persistence) is unaffected.
public enum DrillCatalog {
    /// Shared provisional scoring for RT tasks (approved prototype decisions).
    public static let provisionalScoring = MetricConfiguration(
        lapseThreshold: .provisionalPrototype,
        slowTailFraction: 0.1,
        signalDetectionCorrection: .logLinear
    )

    /// Assessments (stored as `SessionKind.assessment`). None are active.
    public static let assessmentDrillIds: Set<String> = []

    /// Drills offered by the app (neuro-athletic library).
    public static let all: [DrillDefinition] = [PreciseSaccades.drill, Convergence.drill, PeripheralAttention.drill, StroopClap.drill,
                                                   VORCancellation.drill, SmoothPursuit.drill, GazeStabilization.drill,
                                                   TongueCircles.drill, AntiSaccades.drill, NeuroBallControl.drill,
                                                   ThumbPinkySwitch.drill]

    /// Breathwork drills: active (registered, so their sessions are visible), but offered in the Breathwork tab only –
    /// never in the neuro-athletic library above, the Training tab or Today's Focus.
    public static let breathwork: [DrillDefinition] = [PhysiologicalSigh.drill, BoxBreathing.drill, FourSevenEight.drill]
    public static var breathworkDrillIds: Set<String> { Set(breathwork.map(\.id)) }

    /// Registry with all active drills (each validated on registration).
    public static func registry() throws -> DrillRegistry {
        var registry = DrillRegistry()
        for drill in all + breathwork { try registry.register(drill) }
        return registry
    }

    /// Registered breathwork drills in breathwork catalog order.
    public static func breathworkDrills(in registry: DrillRegistry) -> [DrillDefinition] {
        breathwork.compactMap { registry.drill(id: $0.id) }
    }
}

/// RETIRED drill and assessment definitions (Stable Response, Continuous Shapes, Central Fixation, F-CPT v1).
/// Not offered anywhere in the app since the full neuro reset. Kept unchanged so stored sessions remain
/// interpretable (ids, versions, configurations, fingerprints) and as fixtures for the infrastructure tests.
/// All numeric parameters were provisional pilot values, not validated norms.
public enum LegacyDrills {
    static let provisionalScoring = DrillCatalog.provisionalScoring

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

    /// F-CPT v1 — Focus Continuous Performance Task. An **assessment** of sustained attention (not a training
    /// drill, not a diagnostic or clinical test). SART-like digit task: tap every digit except 3. Block 0 practice,
    /// blocks 1–3 clean, blocks 4–5 with a subtle peripheral visual distractor; 3 thought probes.
    /// All parameters are a provisional V1 product compromise (≈ 4 min task, ≈ 5–6 min in total), not a validated protocol.
    public static let fCPT = DrillDefinition(
        id: "f-cpt",
        version: 1,
        name: "F-CPT",
        category: .attentionEndurance,
        primarySkill: .sustainedAttention,
        secondarySkills: [.inhibitoryControl, .selectiveAttention, .focusRecovery],
        phase: .sustain,
        paradigm: .goNoGo,
        evidence: EvidenceMetadata(
            tier: .e2ResearchSupported,
            neuroRoles: [.none],
            functionalTarget: "Assessment of sustained attention: response stability, lapses, response control, "
                + "time-on-task, distractor cost and self-reported task focus.",
            rationale: "Continuous-performance / SART-type tasks and thought probes are established research methods. "
                + "This short V1 protocol is a product compromise; it is not validated and has no diagnostic use.",
            references: ["Robertson et al. (1997), Neuropsychologia 35(6)",
                         "Smallwood & Schooler (2015), Annual Review of Psychology 66"]
        ),
        safety: SafetyMetadata(loadedModalities: [.visual], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        // Clean 120 + distractor 80 trials × ≈ 1.2 s mean (foreperiod 200–400 ms + 900 ms window) ≈ 240 s.
        nominalDurationSeconds: 240,
        difficultyLevels: [fCPTLevel1],
        progression: ProgressionRules(allowedVariables: []),
        scoring: provisionalScoring,
        transferTargets: [],
        primaryTarget: .attentionEndurance,
        secondaryTargets: [.attentionStability, .responseControl, .lapseControl, .distractionResistance,
                           .focusRecovery, .internalFocusControl]
    )

    static let fCPTLevel1 = DifficultyConfiguration(
        level: 1,
        structure: TrialStructure(practiceTrials: 10, blockCount: 5, trialsPerBlock: 40),
        timing: TrialTiming(minForeperiodMs: 200, maxForeperiodMs: 400, stimulusDurationMs: 250,
                            responseWindowMs: 900, anticipationThresholdMs: 100, responseEndsTrial: false),
        // Go share 0.86 → 34 go / 6 no-go per block of 40. Provisional, not an established optimum.
        stimulusSet: StimulusSet(targetStimulus: .digit, nonTargetStimulus: .digit, targetProbability: 0.86,
                                 sizePoints: 96, targetSymbols: ["1", "2", "4", "5", "6", "7", "8", "9"],
                                 nonTargetSymbols: ["3"]),
        distractors: DistractorConfiguration(
            // Starts 150 ms before the digit for 100 ms (ends 50 ms before it). With foreperiods ≥ 200 ms it is always
            // ≥ 50 ms after trial start, i.e. after the runner's close grace + 1 frame (see DrillValidation).
            modality: .visual, type: "peripheralRing", probability: 0.4, onsetOffsetMs: -150, durationMs: 100,
            positions: ["top", "right", "bottom", "left"], distanceFromCenterPoints: 130, sizePoints: 22),
        blockConditions: [.clean, .clean, .clean, .distractor, .distractor],
        thoughtProbes: ThoughtProbeSchedule(blocks: [2, 3, 5], minTrialInBlock: 10, maxTrialInBlock: 30)
    )

    /// Retired assessment ids (F-CPT v1).
    public static let assessmentDrillIds: Set<String> = [fCPT.id]

    /// All retired definitions (for reading old data only).
    public static let all: [DrillDefinition] = [centralFixationStability, stableResponse, continuousShapes, fCPT]

    /// Registry of the retired definitions (validation fixtures only; never used by the app).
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
