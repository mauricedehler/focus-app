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
