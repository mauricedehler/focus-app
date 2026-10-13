import Foundation

/// Dimensions along which difficulty can change (brief §18).
public enum ProgressionVariable: String, Codable, Sendable, CaseIterable {
    case duration
    case stimulusRate
    case targetFrequency
    case stimulusSimilarity
    case distractorLoad
    case ruleComplexity
    case cognitiveLoad
    case temporalPredictability
    case environmentalRealism
    case physicalLoad
}

/// Structural rules only. Mastery criteria (when to progress) are intentionally not defined yet —
/// they must come from validated data, not from invented thresholds.
public struct ProgressionRules: Codable, Sendable, Hashable {
    /// Variables this drill may progress along.
    public var allowedVariables: [ProgressionVariable]
    /// Prefer one-variable progression; set false only with an explicit reason.
    public var requireSingleVariableSteps: Bool
    /// Adapt block-by-block, never trial-by-trial.
    public var adaptationGranularity: AdaptationGranularity

    public init(allowedVariables: [ProgressionVariable], requireSingleVariableSteps: Bool = true, adaptationGranularity: AdaptationGranularity = .block) {
        self.allowedVariables = allowedVariables
        self.requireSingleVariableSteps = requireSingleVariableSteps
        self.adaptationGranularity = adaptationGranularity
    }

    /// Which progression variables differ between two difficulty levels.
    /// Task-rule fields (anticipation threshold, response-ends-trial) count as `.ruleComplexity`.
    public static func changedVariables(from a: DifficultyConfiguration, to b: DifficultyConfiguration) -> Set<ProgressionVariable> {
        var changed: Set<ProgressionVariable> = []
        if a.structure != b.structure { changed.insert(.duration) }

        let aMid = (a.timing.minForeperiodMs + a.timing.maxForeperiodMs) / 2
        let bMid = (b.timing.minForeperiodMs + b.timing.maxForeperiodMs) / 2
        let aWidth = a.timing.maxForeperiodMs - a.timing.minForeperiodMs
        let bWidth = b.timing.maxForeperiodMs - b.timing.minForeperiodMs
        if aMid != bMid || a.timing.stimulusDurationMs != b.timing.stimulusDurationMs
            || a.timing.responseWindowMs != b.timing.responseWindowMs {
            changed.insert(.stimulusRate)
        }
        if aWidth != bWidth { changed.insert(.temporalPredictability) }
        if a.timing.anticipationThresholdMs != b.timing.anticipationThresholdMs
            || a.timing.responseEndsTrial != b.timing.responseEndsTrial {
            changed.insert(.ruleComplexity)
        }

        if a.stimulusSet.targetProbability != b.stimulusSet.targetProbability { changed.insert(.targetFrequency) }
        if a.stimulusSet.targetStimulus != b.stimulusSet.targetStimulus
            || a.stimulusSet.nonTargetStimulus != b.stimulusSet.nonTargetStimulus {
            changed.insert(.stimulusSimilarity)
        }
        if a.distractors != b.distractors { changed.insert(.distractorLoad) }
        return changed
    }
}

public enum AdaptationGranularity: String, Codable, Sendable {
    case block
    case session
}
