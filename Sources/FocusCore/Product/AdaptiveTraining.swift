import Foundation

// Neuro Library 2.0, Step E (E1): the adaptive entry LEARN → REMEMBER → TRAIN, as pure, testable rules. Two separate
// facts decide the stage: whether the required instructions (drill × mode × explicit version) were worked through
// completely, and how many valid, fully completed sessions exist for that drill × mode. Nothing here is stored in a
// session; TRAIN describes familiarity with the procedure, not a measured improvement.

/// Where a drill × mode entry leads. Rollout: only drills with an `InstructionRequirement` use it (Präzise Sakkaden);
/// every other drill keeps its previous instruction gate unchanged.
public enum TrainingStage: String, Sendable, CaseIterable {
    /// The required instructions (current version) were not worked through completely: full instructions, no skip.
    case learn
    /// Instructions done, fewer than two valid sessions: a short reminder before the ready screen (E4).
    case remember
    /// Instructions done, at least two valid sessions: straight to the ready screen.
    case train

    /// Sessions needed for TRAIN.
    public static let sessionsForTrain = 2

    /// The instructions version always wins over the session count.
    public static func resolve(completedInstructionVersion: Int?, requiredInstructionVersion: Int,
                               completedSessions: Int) -> TrainingStage {
        guard let done = completedInstructionVersion, done >= requiredInstructionVersion else { return .learn }
        return completedSessions >= sessionsForTrain ? .train : .remember
    }
}

/// The instructions a drill × mode requires, with an explicit version. Raise `version` only when execution- or
/// safety-relevant content changes – editorial rewording keeps it, so completed instructions stay valid.
public struct InstructionRequirement: Sendable, Hashable {
    public let drillId: String
    /// Mode raw value, as in the session record and the legacy instruction key ("display", "real-world").
    public let mode: String
    public let version: Int

    /// Drills × modes on the adaptive entry (rollout: Präzise Sakkaden only).
    public static let all: [InstructionRequirement] = [
        InstructionRequirement(drillId: PreciseSaccades.drillId, mode: SaccadeMode.display.rawValue, version: 1),
        InstructionRequirement(drillId: PreciseSaccades.drillId, mode: SaccadeMode.realWorld.rawValue, version: 1),
    ]

    public static func requirement(drillId: String, mode: String) -> InstructionRequirement? {
        all.first { $0.drillId == drillId && $0.mode == mode }
    }

    /// Version whose content the legacy text-fingerprint flags represent (the instructions as they are at the switch).
    public static let legacyCompatibleVersion = 1
}

/// Training experience from the stored sessions only (no counters of its own).
public enum TrainingExperience {
    /// Mode of a session as stored in its drill record (nil for sessions without one), in the spelling of the
    /// instruction keys: Konvergenz & Divergenz has one mode, keyed "single" there (its record says "real-world").
    public static func modeKey(of session: SessionRecord) -> String? {
        switch session.drill?.drillId {
        case PreciseSaccades.drillId: session.preciseSaccades?.modeId.rawValue
        case Convergence.drillId: session.nearFarFocus != nil ? ConvergenceVariant.nearFar.rawValue : session.convergence.map { _ in "single" }
        case PeripheralAttention.drillId: session.peripheralAttention?.modeId.rawValue
        case StroopClap.drillId: session.stroopClap?.modeId.rawValue ?? session.stroopNaming?.variant.rawValue
        case VORCancellation.drillId: session.vorCancellation?.modeId.rawValue
        case SmoothPursuit.drillId: session.smoothPursuit?.configuration.variant.modeKey
        case GazeStabilization.drillId: session.gazeStabilization?.modeId.rawValue
        case TongueCircles.drillId: session.tongueCircles?.variant.rawValue
        case AntiSaccades.drillId: session.antiSaccades?.modeId.rawValue
        case NeuroBallControl.drillId: session.ballControl?.variant.rawValue
        case ThumbPinkySwitch.drillId: session.thumbPinkySwitch?.level.rawValue
        default: nil
        }
    }

    /// Valid, fully completed sessions of exactly this drill and mode. Aborted, ended early, safety stops and recovered
    /// sessions are `aborted` and do not count; sessions in the trash are not part of `sessions`.
    public static func completedSessions(drillId: String, mode: String, in sessions: [SessionRecord]) -> Int {
        sessions.filter { $0.phase == .completed && $0.drill?.drillId == drillId && modeKey(of: $0) == mode }.count
    }
}

/// The last known mode choice of a drill (Step E5) – deliberately separate from `TrainingExperience`: it describes the
/// user's last choice, not their experience, so a session that ended early may set it (it never changes the stage
/// count). Not a clearance to train again: every entry still goes through the stage and the ready screen.
public enum LastUsedMode {
    /// Mode of the most recent *ended* session (completed or aborted) of the drill whose record stores a mode that is
    /// still one of `validModes`. Unfinished sessions (open recovery), sessions without a stored mode or with an unknown
    /// mode are skipped; sessions in the trash are not part of `sessions`. nil = no reliable last choice.
    public static func mode(drillId: String, validModes: Set<String>, sessions: [SessionRecord]) -> String? {
        sessions
            .filter { $0.drill?.drillId == drillId && $0.phase.isTerminal }
            .sorted { $0.createdAt > $1.createdAt }
            .lazy.compactMap { TrainingExperience.modeKey(of: $0) }
            .first { validModes.contains($0) }
    }

    /// Präzise Sakkaden: the last valid saccade mode.
    public static func saccadeMode(sessions: [SessionRecord]) -> SaccadeMode? {
        mode(drillId: PreciseSaccades.drillId, validModes: Set(SaccadeMode.allCases.map(\.rawValue)), sessions: sessions)
            .flatMap(SaccadeMode.init(rawValue:))
    }
}
