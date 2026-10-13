import Foundation

/// Green Zone safety rules attached to every drill.
public struct SafetyMetadata: Codable, Sendable, Hashable {
    public var loadedModalities: [SensoryModality]
    /// Symptoms that stop or regress the drill.
    public var stopCriteria: [SafetyStopCriterion]
    /// Situations in which the drill must never be performed.
    public var neverDuring: [UnsafeContext]
    public var notes: String?

    public init(loadedModalities: [SensoryModality], stopCriteria: [SafetyStopCriterion], neverDuring: [UnsafeContext], notes: String? = nil) {
        self.loadedModalities = loadedModalities
        self.stopCriteria = stopCriteria
        self.neverDuring = neverDuring
        self.notes = notes
    }

    /// Baseline rules from the brief, applicable to any drill.
    public static let standard = SafetyMetadata(
        loadedModalities: [],
        stopCriteria: SafetyStopCriterion.allCases,
        neverDuring: UnsafeContext.allCases
    )
}

public enum SafetyStopCriterion: String, Codable, Sendable, CaseIterable {
    case meaningfulDizziness
    case nausea
    case doubleVision
    case strongHeadache
    case significantVisualDiscomfort
    case unusualNeurologicalSymptoms
    case worseningWellbeing
}

public enum UnsafeContext: String, Codable, Sendable, CaseIterable {
    case driving
    case cyclingInTraffic
    case operatingMachinery
    case unsafeMovementEnvironment
}
