import Foundation

// Home "Deine Fokus-Fähigkeiten" (09.11.2026): the seven skills of the attention model as a radar. Presentation data only.
//
// No validated per-skill value exists yet: the assessment layer defines profiles and metrics but deliberately produces
// no number per skill (FunctionalProfiles.swift), and final weighting or score formulas are not to be invented before they
// are validated empirically (CLAUDE.md). So the current profile is honestly "not measured" for every skill. Once a
// validated value exists for a skill, it enters here – one value per skill, never merged into a global score, and always
// labelled with what it is (capacity, today's performance and readiness are different things and stay separate).

/// What a skill value describes. Capacity ≠ today's performance ≠ readiness – a profile carries exactly one kind.
public enum FocusSkillValueKind: String, Sendable, CaseIterable {
    /// A validated, longer-term estimate from assessments.
    case capacity
    /// Today's performance in a task.
    case today
}

/// The values of the seven skills of one kind; a skill without a value is "not measured".
public struct FocusSkillProfile: Sendable, Equatable {
    public let kind: FocusSkillValueKind
    /// Value per skill on the 0…1 scale of its own validated definition; skills without a value are missing.
    public let values: [AttentionSkill: Double]

    public init(kind: FocusSkillValueKind, values: [AttentionSkill: Double]) {
        self.kind = kind
        // Only finite values inside the scale count; anything else is treated as not measured.
        self.values = values.filter { $0.value.isFinite && (0...1).contains($0.value) }
    }

    /// The seven skills in the order of the attention model (radar order, clockwise from the top).
    public static let skills: [AttentionSkill] = AttentionSkill.allCases

    public func value(_ skill: AttentionSkill) -> Double? { values[skill] }
    public var measuredSkills: [AttentionSkill] { Self.skills.filter { values[$0] != nil } }
    public var isEmpty: Bool { values.isEmpty }
    /// A closed shape is drawn only when every skill has a value; partial profiles show their points only.
    public var isComplete: Bool { measuredSkills.count == Self.skills.count }

    /// No skill measured.
    public static let unmeasured = FocusSkillProfile(kind: .capacity, values: [:])

    /// The profile Home shows. No stored session yields a validated per-skill value yet, so this is `unmeasured` for any
    /// sessions – deliberately: training time, drill counts or raw task metrics are not skill values.
    public static func current(sessions: [SessionRecord]) -> FocusSkillProfile { .unmeasured }
}
