import Foundation

// Local UI preference: which instructions (drill × mode × protocol version) the user has worked through completely.
// Stored in UserDefaults only – never part of a session, never exported, no data model change. A skipped instruction is
// never recorded. The protocol version combines the drill version with a fingerprint of the instruction texts, so any
// change to the protocol texts makes the instruction required again.

public struct InstructionProtocol: Sendable, Hashable {
    public let drillId: String
    /// Mode raw value ("display", "real-world"), or "single" for drills with one mode.
    public let mode: String
    public let drillVersion: Int
    /// FNV-1a 64 over the step titles and paragraphs (hex).
    public let fingerprint: String

    public init(drillId: String, mode: String, drillVersion: Int, texts: [String]) {
        self.drillId = drillId
        self.mode = mode
        self.drillVersion = drillVersion
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in texts.joined(separator: "\u{1F}").utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        fingerprint = String(hash, radix: 16)
    }

    /// e.g. "v1-3f2a…".
    public var version: String { "v\(drillVersion)-\(fingerprint)" }
    public var key: String { "focus.instructions.completed.\(drillId).\(mode).\(version)" }
}

public struct InstructionCompletionStore: @unchecked Sendable {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public func isCompleted(_ p: InstructionProtocol) -> Bool { defaults.bool(forKey: p.key) }

    /// Call only when the user reached the end of the instructions (not on skip).
    public func markCompleted(_ p: InstructionProtocol) { defaults.set(true, forKey: p.key) }
}

// MARK: - Store v2 (Neuro Library 2.0, Step E2)

/// Completed instructions per drill × mode as an explicit version number (`InstructionRequirement.version`), so editorial
/// text changes no longer reset the status. Separate keys from the legacy flags; the legacy flags are never changed or
/// deleted (rollback stays possible). Local UI preference only – never part of a session.
public struct InstructionStatusStore: @unchecked Sendable {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public static func key(drillId: String, mode: String) -> String { "focus.instructions.v2.\(drillId).\(mode)" }

    /// Highest instructions version worked through completely, nil = never.
    public func completedVersion(drillId: String, mode: String) -> Int? {
        defaults.object(forKey: Self.key(drillId: drillId, mode: mode)) as? Int
    }

    /// Call only when the user reached the end of the instructions (never on skip). Never lowers a stored version.
    public func markCompleted(_ requirement: InstructionRequirement) {
        let current = completedVersion(drillId: requirement.drillId, mode: requirement.mode) ?? 0
        defaults.set(max(current, requirement.version), forKey: Self.key(drillId: requirement.drillId, mode: requirement.mode))
    }

    /// One-time, idempotent migration of a legacy flag. Taken over only when it provably stands for the complete,
    /// content-compatible instructions: `legacy` must be the protocol of the *current* instruction texts of exactly this
    /// drill × mode × drill version (same text fingerprint), it must be set, and the requirement must still be the
    /// version those texts represent. Anything else – other fingerprint, other drill version, unknown key – stays
    /// unmigrated (→ LEARN). Does nothing once a v2 status exists.
    @discardableResult
    public func migrateLegacyIfNeeded(_ requirement: InstructionRequirement, legacy: InstructionProtocol,
                                      legacyStore: InstructionCompletionStore) -> Bool {
        guard completedVersion(drillId: requirement.drillId, mode: requirement.mode) == nil,
              legacy.drillId == requirement.drillId, legacy.mode == requirement.mode,
              requirement.version == InstructionRequirement.legacyCompatibleVersion,
              legacyStore.isCompleted(legacy) else { return false }
        defaults.set(InstructionRequirement.legacyCompatibleVersion, forKey: Self.key(drillId: requirement.drillId, mode: requirement.mode))
        return true
    }

    /// Stage of a drill × mode on the adaptive entry: migrates first (once), then applies `TrainingStage.resolve`.
    public func stage(_ requirement: InstructionRequirement, legacy: InstructionProtocol, legacyStore: InstructionCompletionStore,
                      sessions: [SessionRecord]) -> TrainingStage {
        migrateLegacyIfNeeded(requirement, legacy: legacy, legacyStore: legacyStore)
        return TrainingStage.resolve(
            completedInstructionVersion: completedVersion(drillId: requirement.drillId, mode: requirement.mode),
            requiredInstructionVersion: requirement.version,
            completedSessions: TrainingExperience.completedSessions(drillId: requirement.drillId, mode: requirement.mode, in: sessions))
    }
}
