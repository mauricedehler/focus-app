import Foundation

public enum TaskParadigm: String, Codable, Sendable, CaseIterable {
    /// Every stimulus is a target; respond as consistently as possible.
    case simpleReaction
    /// Respond to targets, withhold to non-targets.
    case goNoGo
    /// Maintain gaze on a target for a duration; no trials.
    case fixation
    /// Untimed real-world focus block (reading, writing …); no trials.
    case realWorldFocus
    /// Guided or self-paced gaze shifts between fixation targets; no trials, no responses scored.
    case guidedSaccades
    /// Self-paced near-fixation movement with a real-world target (e.g. fingertip towards the nose and back);
    /// no trials, no responses scored.
    case vergence
    /// Central fixation with peripheral targets (display: tap the target; real world: self-paced hand movements);
    /// no trial difficulty levels, no scoring.
    case peripheralTargets
    /// Stroop-based congruency decision on colour words (display: MATCH / KONFLIKT buttons; real world: one clap on
    /// conflict, hands still on match). Self-contained engine; no trial difficulty levels, no scoring.
    case stroopCongruency
    /// VOR cancellation: fixating a target that moves together with the head (head, trunk and target turn slowly
    /// together); self-paced. Display mode records the device motion only; no trial difficulty levels, no scoring.
    case vorCancellation
    /// Smooth pursuit: following a continuously moving target (display: a dot on a lying figure eight; real world: the
    /// own thumb drawing a lying eight). No trial difficulty levels, no scoring.
    case smoothPursuit
    /// VOR-×1-like gaze stabilisation: the head moves slowly (horizontal, then vertical), the target stays still (display:
    /// a green anchor in the centre of a phone standing still; real world: the own thumb). Nothing is measured; no trial
    /// difficulty levels, no scoring.
    case vorGazeStabilization
    /// Orofacial sensorimotor task: slow self-paced tongue-tip circles in the oral vestibule (real world only), in phases
    /// clockwise / counter-clockwise, optionally with a real-world fixation point. Nothing is measured; no scoring.
    case tongueCircles
    /// Anti-saccades: fixate the centre, a peripheral target briefly rotates, look deliberately to the opposite target and
    /// back (display: pseudo-random cue sequence on the session clock; real world: a partner moves a finger). Eye
    /// movements are not measured; no trial difficulty levels, no scoring.
    case antiSaccades
    /// Visuomotor ball task: self-paced throwing and catching of a soft ball (real world only) in sections – right / left
    /// hand, between the hands, one eye covered, one-leg stance – with confirmed setup changes. Nothing is measured.
    case ballControl
    /// Bimanual finger coordination: both fists in front of the chest, thumb and little finger switch between the hands
    /// at the same time (real world only, self-paced). Nothing is measured; no scoring.
    case thumbPinkySwitch
    /// Guided breathing pattern along a modelled breath curve (breathwork); self-paced, breathing is not measured.
    /// No trials, no difficulty levels, no scoring.
    case pacedBreathing
    /// Breath-based attention practice (Breath & Focus, BREATH-003): the natural breath is an anchor for the attention –
    /// it is never paced, held or counted. Time-based (preparation, training time, end); no phases, no cycles, no trials,
    /// no difficulty levels, no scoring.
    case breathFocusedAttention

    public var isTrialBased: Bool { self == .simpleReaction || self == .goNoGo }
}

/// Declarative description of a drill. New drills are added as data plus — if the paradigm is new —
/// one runtime for that paradigm; never as one-off hard-coded screens.
public struct DrillDefinition: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    /// Bump whenever task logic or parameters change; stored on every trial.
    public let version: Int
    public var name: String
    public var category: DrillCategory
    public var primarySkill: AttentionSkill
    public var secondarySkills: [AttentionSkill]
    public var phase: TrainingPhase
    public var paradigm: TaskParadigm
    public var evidence: EvidenceMetadata
    public var safety: SafetyMetadata
    /// Planned dosage for one run.
    public var nominalDurationSeconds: Int
    /// Ordered difficulty levels; empty for non-trial paradigms.
    public var difficultyLevels: [DifficultyConfiguration]
    public var progression: ProgressionRules
    /// How metrics are computed for this drill. Required for trial-based paradigms.
    public var scoring: MetricConfiguration?
    public var transferTargets: [TransferDomain]
    /// Sub-target trained first and foremost (e.g. attention stability); nil if not specified.
    public var primaryTarget: SustainedAttentionTarget?
    public var secondaryTargets: [SustainedAttentionTarget]

    public init(
        id: String, version: Int, name: String, category: DrillCategory,
        primarySkill: AttentionSkill, secondarySkills: [AttentionSkill], phase: TrainingPhase,
        paradigm: TaskParadigm, evidence: EvidenceMetadata, safety: SafetyMetadata,
        nominalDurationSeconds: Int, difficultyLevels: [DifficultyConfiguration],
        progression: ProgressionRules, scoring: MetricConfiguration?, transferTargets: [TransferDomain],
        primaryTarget: SustainedAttentionTarget? = nil, secondaryTargets: [SustainedAttentionTarget] = []
    ) {
        self.id = id
        self.version = version
        self.name = name
        self.category = category
        self.primarySkill = primarySkill
        self.secondarySkills = secondarySkills
        self.phase = phase
        self.paradigm = paradigm
        self.evidence = evidence
        self.safety = safety
        self.nominalDurationSeconds = nominalDurationSeconds
        self.difficultyLevels = difficultyLevels
        self.progression = progression
        self.scoring = scoring
        self.transferTargets = transferTargets
        self.primaryTarget = primaryTarget
        self.secondaryTargets = secondaryTargets
    }

    public func difficulty(level: Int) -> DifficultyConfiguration? {
        difficultyLevels.first { $0.level == level }
    }
}
