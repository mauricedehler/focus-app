import Foundation

/// Internal evidence ladder. Controls how a drill may be described to users.
public enum EvidenceTier: String, Codable, Sendable, CaseIterable, Comparable {
    /// Concept only / insufficient evidence.
    case e0Experimental = "E0"
    /// Biologically plausible, transfer uncertain.
    case e1Mechanistic = "E1"
    /// Controlled research exists for a similar function.
    case e2ResearchSupported = "E2"
    /// Our exact implementation has demonstrated reliability and transfer.
    case e3AppValidated = "E3"

    private var rank: Int {
        switch self {
        case .e0Experimental: 0
        case .e1Mechanistic: 1
        case .e2ResearchSupported: 2
        case .e3AppValidated: 3
        }
    }

    public static func < (lhs: EvidenceTier, rhs: EvidenceTier) -> Bool { lhs.rank < rhs.rank }
}

/// How a drill relates to the neuroathletic layer ("best drill wins").
public enum NeuroRole: String, Codable, Sendable, CaseIterable {
    case neuroCore
    case neuroPrimer
    case neuroSupport
    case experimental
    /// Cognitive/behavioral core drill — chosen because it trains the target more directly
    /// than any available neuro drill ("best drill wins").
    case cognitiveCore
    /// No meaningful neuro drill exists for this target.
    case none
}

/// Per-user response to a primer or drill (later established via N-of-1 comparison).
/// Deliberately not a "type" of person.
public enum IndividualResponse: String, Codable, Sendable, CaseIterable {
    case positive
    case neutral
    case unclear
}

public struct EvidenceMetadata: Codable, Sendable, Hashable {
    public var tier: EvidenceTier
    /// Primary role first; a drill may serve several (e.g. primer and support).
    public var neuroRoles: [NeuroRole]
    /// Functional description of what is trained — no brain-region activation claims.
    public var functionalTarget: String
    /// Short rationale for the tier, e.g. which kind of research supports a similar function.
    public var rationale: String
    public var references: [String]

    public init(tier: EvidenceTier, neuroRoles: [NeuroRole], functionalTarget: String, rationale: String, references: [String] = []) {
        self.tier = tier
        self.neuroRoles = neuroRoles
        self.functionalTarget = functionalTarget
        self.rationale = rationale
        self.references = references
    }
}
