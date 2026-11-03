import Foundation

/// The seven functionally separable abilities of the global focus model.
/// They overlap neurologically but stay separate for assessment, scoring, training and personalization.
/// v0.1 only trains `.sustainedAttention`; the others exist so data and drills can be tagged correctly.
public enum AttentionSkill: String, Codable, Sendable, CaseIterable {
    case arousalControl
    case selectiveAttention
    case sustainedAttention
    case inhibitoryControl
    case workingMemory
    case cognitiveFlexibility
    case focusRecovery
}

/// Core training loop: REGULATE -> STABILIZE -> SUSTAIN -> RESIST -> RECOVER -> TRANSFER.
public enum TrainingPhase: String, Codable, Sendable, CaseIterable {
    case regulate, stabilize, sustain, resist, recover, transfer
}

/// Drill families (currently those defined for sustained attention).
public enum DrillCategory: String, Codable, Sendable, CaseIterable {
    case attentionEndurance
    case vigilance
    case attentionStability
    case focusedAttention
    case visualAttentionControl
    case auditoryAttentionControl
    case distractionResistance
    case focusRecovery
    case realWorldDeepFocus
    /// Neuro-athletic oculomotor control (e.g. deliberate saccades between fixation targets).
    case oculomotorControl
    /// Neuro-athletic visual control (e.g. binocular near fixation with changing vergence demand).
    case visualControl
    /// Neuro-athletic vestibulo-ocular coordination (e.g. VOR cancellation: target and head move together).
    case vestibuloOcularCoordination
    /// Neuro-athletic orofacial sensorimotor control (e.g. slow tongue-tip circles with attention to the touch).
    case orofacialSensorimotor
    /// Neuro-athletic visuomotor coordination / cognitive-motor control (e.g. throwing and catching a soft ball, optionally
    /// with a spoken hand rule).
    case visuomotorCoordination
    /// Neuro-athletic finger coordination (e.g. bimanual thumb / little finger switch).
    case fingerCoordination
    /// Breathwork: guided breathing patterns for self-regulation (e.g. the physiological sigh). Breathwork tab only.
    case breathRegulation
}

/// Role of a session in ASSESS -> PRIME -> TRAIN -> TRANSFER -> MEASURE.
public enum SessionKind: String, Codable, Sendable, CaseIterable {
    case assessment
    case primer
    case training
    case transfer
}

/// Functional sub-targets of sustained attention (brief §11). Used to tag what a drill trains;
/// no weighting or composite score is attached to them.
public enum SustainedAttentionTarget: String, Codable, Sendable, CaseIterable {
    case attentionStability
    case attentionEndurance
    case lapseControl
    case internalFocusControl
    case distractionResistance
    case responseControl
    case focusRecovery
}

/// Real-world transfer domains a drill or session can target.
public enum TransferDomain: String, Codable, Sendable, CaseIterable {
    case reading
    case studying
    case writing
    case deepWork
    case sport
    case digitalSelfControl
}

public enum SensoryModality: String, Codable, Sendable, CaseIterable {
    case visual
    case auditory
    case tactile
    case vestibular
    case proprioceptive
}
