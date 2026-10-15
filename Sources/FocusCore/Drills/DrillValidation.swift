import Foundation

public struct DrillValidationIssue: Hashable, Sendable, CustomStringConvertible {
    public let drillId: String
    public let message: String

    public var description: String { "\(drillId): \(message)" }
}

extension DrillDefinition {
    /// Structural consistency checks. Says nothing about scientific validity.
    public func validationIssues() -> [DrillValidationIssue] {
        var issues: [String] = []
        if id.isEmpty { issues.append("id is empty") }
        if version < 1 { issues.append("version must be >= 1") }
        if nominalDurationSeconds <= 0 { issues.append("nominal duration must be > 0") }
        if secondarySkills.contains(primarySkill) { issues.append("primary skill repeated in secondary skills") }
        if evidence.neuroRoles.isEmpty { issues.append("at least one neuro role required") }
        if let primaryTarget, secondaryTargets.contains(primaryTarget) { issues.append("primary target repeated in secondary targets") }

        if let scoring {
            if let f = scoring.slowTailFraction, !(f > 0 && f <= 1) { issues.append("slow tail fraction outside (0, 1]") }
            switch scoring.lapseThreshold {
            case .fixed(let ms) where ms <= 0:
                issues.append("fixed lapse threshold must be > 0")
            case .adaptive(let floor, let k, let scale) where floor <= 0 || k <= 0 || scale <= 0:
                issues.append("adaptive lapse threshold parameters must be > 0")
            default:
                break
            }
        }

        if paradigm.isTrialBased {
            if difficultyLevels.isEmpty { issues.append("trial-based drill needs at least one difficulty level") }
            if scoring == nil { issues.append("trial-based drill needs a scoring configuration") }
        } else if !difficultyLevels.isEmpty {
            issues.append("\(paradigm.rawValue) drills have no trial difficulty levels")
        }

        let levels = difficultyLevels.map(\.level)
        if Set(levels).count != levels.count { issues.append("duplicate difficulty levels") }
        if levels != levels.sorted() { issues.append("difficulty levels must be in ascending order") }

        for d in difficultyLevels {
            let p = "level \(d.level):"
            if d.structure.blockCount < 1 || d.structure.trialsPerBlock < 1 { issues.append("\(p) needs >= 1 block and trial") }
            if d.structure.practiceTrials < 0 { issues.append("\(p) practice trials must be >= 0") }
            if let duration = d.timing.stimulusDurationMs, duration <= 0 || duration > d.timing.responseWindowMs {
                issues.append("\(p) stimulus duration must be in (0, response window]")
            }
            if d.timing.minForeperiodMs < 0 || d.timing.minForeperiodMs > d.timing.maxForeperiodMs {
                issues.append("\(p) foreperiod range invalid")
            }
            if d.timing.responseWindowMs <= d.timing.anticipationThresholdMs {
                issues.append("\(p) response window must exceed anticipation threshold")
            }
            if !(0...1).contains(d.stimulusSet.targetProbability) { issues.append("\(p) target probability outside 0...1") }
            if d.stimulusSet.targetProbability < 1, d.stimulusSet.nonTargetStimulus == nil {
                issues.append("\(p) non-targets planned but no non-target stimulus")
            }
            if paradigm == .simpleReaction, d.stimulusSet.targetProbability != 1 {
                issues.append("\(p) simple reaction requires target probability 1")
            }
            if let dist = d.distractors, !(0...1).contains(dist.probability) {
                issues.append("\(p) distractor probability outside 0...1")
            }
            // A distractor planned in the first ms of a trial cannot be shown on time (the trial only becomes active
            // after the previous trial's close grace of 20 ms plus up to one frame).
            if let dist = d.distractors, let offset = dist.onsetOffsetMs,
               d.timing.minForeperiodMs + offset < DrillValidation.minimumDistractorLeadAfterTrialStartMs {
                issues.append("\(p) distractor may start before the trial is active")
            }
            if let conditions = d.blockConditions, conditions.count != d.structure.blockCount {
                issues.append("\(p) block conditions must list every scored block")
            }
            if let probes = d.thoughtProbes,
               probes.blocks.contains(where: { $0 < 1 || $0 > d.structure.blockCount }) || probes.minTrialInBlock > probes.maxTrialInBlock {
                issues.append("\(p) thought probe schedule invalid")
            }
        }

        if progression.requireSingleVariableSteps {
            for (a, b) in zip(difficultyLevels, difficultyLevels.dropFirst()) {
                let changed = ProgressionRules.changedVariables(from: a, to: b)
                if changed.count > 1 {
                    let names = changed.map(\.rawValue).sorted().joined(separator: ", ")
                    issues.append("level \(a.level) -> \(b.level) changes several variables: \(names)")
                }
                let disallowed = changed.subtracting(progression.allowedVariables)
                if !disallowed.isEmpty {
                    let names = disallowed.map(\.rawValue).sorted().joined(separator: ", ")
                    issues.append("level \(a.level) -> \(b.level) changes non-allowed variables: \(names)")
                }
            }
        }
        return issues.map { DrillValidationIssue(drillId: id, message: $0) }
    }
}

/// Lookup for all available drills. Empty in Phase 1 — drills are added in Phase 2.
public struct DrillRegistry: Sendable {
    public private(set) var drills: [String: DrillDefinition] = [:]

    public init() {}

    /// Registers a drill only if it is structurally valid and its id is unique.
    public mutating func register(_ drill: DrillDefinition) throws {
        let issues = drill.validationIssues()
        guard issues.isEmpty else { throw DrillRegistryError.invalidDrill(issues) }
        guard drills[drill.id] == nil else { throw DrillRegistryError.duplicateId(drill.id) }
        drills[drill.id] = drill
    }

    public func drill(id: String) -> DrillDefinition? { drills[id] }

    public func drills(for skill: AttentionSkill) -> [DrillDefinition] {
        drills.values.filter { $0.primarySkill == skill }.sorted { $0.id < $1.id }
    }
}

public enum DrillRegistryError: Error, Equatable {
    case invalidDrill([DrillValidationIssue])
    case duplicateId(String)
}

public enum DrillValidation {
    /// Earliest planned distractor onset after trial start: 20 ms close grace + one 60-Hz frame + margin.
    public static let minimumDistractorLeadAfterTrialStartMs: Double = 40
}
