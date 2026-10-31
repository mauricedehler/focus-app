import Foundation
import Testing
@testable import FocusCore

/// Step E2: the v2 instruction status (explicit version per drill × mode) and the safe, idempotent migration of the
/// legacy text-fingerprint flags.
@Suite struct InstructionStatusMigrationTests {
    private func defaults() -> UserDefaults {
        let name = "focus.tests.instructions.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }
    private let display = InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: "display")!
    private let realWorld = InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: "real-world")!
    private func legacy(_ mode: String, texts: [String] = ["Gerät ausrichten", "Halte dein Gerät waagerecht."], drillVersion: Int = 1) -> InstructionProtocol {
        InstructionProtocol(drillId: PreciseSaccades.drillId, mode: mode, drillVersion: drillVersion, texts: texts)
    }

    @Test func aCompatibleLegacyFlagIsTakenOverOnceAndNothingIsDeleted() {
        let d = defaults(), old = InstructionCompletionStore(defaults: d), store = InstructionStatusStore(defaults: d)
        let current = legacy("display")
        old.markCompleted(current)
        #expect(store.migrateLegacyIfNeeded(display, legacy: current, legacyStore: old))
        #expect(store.completedVersion(drillId: PreciseSaccades.drillId, mode: "display") == 1)
        // Idempotent: a second run changes nothing; the legacy flag is still there (rollback).
        #expect(!store.migrateLegacyIfNeeded(display, legacy: current, legacyStore: old))
        #expect(store.completedVersion(drillId: PreciseSaccades.drillId, mode: "display") == 1 && old.isCompleted(current))
        // The other mode is separate.
        #expect(store.completedVersion(drillId: PreciseSaccades.drillId, mode: "real-world") == nil)
    }

    @Test func incompatibleOrUnknownLegacyFlagsLeadToLearn() {
        let d = defaults(), old = InstructionCompletionStore(defaults: d), store = InstructionStatusStore(defaults: d)
        let current = legacy("display")
        // A flag for other (older) texts – not provably compatible with the current instructions.
        old.markCompleted(legacy("display", texts: ["Alte Fassung"]))
        // A flag of another drill version.
        old.markCompleted(legacy("display", drillVersion: 0))
        // Another mode's flag never counts for this mode.
        old.markCompleted(legacy("real-world"))
        #expect(!store.migrateLegacyIfNeeded(display, legacy: current, legacyStore: old))
        #expect(store.stage(display, legacy: current, legacyStore: old, sessions: []) == .learn)
        // Wrong pairing (protocol of the other mode) is refused.
        #expect(!store.migrateLegacyIfNeeded(display, legacy: legacy("real-world"), legacyStore: old))
        // No legacy flag at all, e.g. instructions skipped back then: LEARN once, whatever the sessions say.
        #expect(store.stage(display, legacy: current, legacyStore: InstructionCompletionStore(defaults: defaults()), sessions: []) == .learn)
    }

    @Test func noMigrationForANewerRequiredVersion() {
        let d = defaults(), old = InstructionCompletionStore(defaults: d), store = InstructionStatusStore(defaults: d)
        let current = legacy("display")
        old.markCompleted(current)
        let v2 = InstructionRequirement(drillId: PreciseSaccades.drillId, mode: "display", version: 2)
        #expect(!store.migrateLegacyIfNeeded(v2, legacy: current, legacyStore: old))
        #expect(store.stage(v2, legacy: current, legacyStore: old, sessions: []) == .learn)
    }

    @Test func editorialChangesKeepTheStatusAndAVersionBumpBringsBackLearn() {
        let d = defaults(), old = InstructionCompletionStore(defaults: d), store = InstructionStatusStore(defaults: d)
        store.markCompleted(display)
        // Reworded texts → other legacy fingerprint, but the v2 status does not depend on texts.
        #expect(store.stage(display, legacy: legacy("display", texts: ["Neu formuliert"]), legacyStore: old, sessions: []) == .remember)
        let bumped = InstructionRequirement(drillId: PreciseSaccades.drillId, mode: "display", version: 2)
        #expect(store.stage(bumped, legacy: legacy("display"), legacyStore: old, sessions: []) == .learn)
        store.markCompleted(bumped)
        #expect(store.completedVersion(drillId: PreciseSaccades.drillId, mode: "display") == 2)
        store.markCompleted(display)                                                          // never lowers
        #expect(store.completedVersion(drillId: PreciseSaccades.drillId, mode: "display") == 2)
    }

    @Test func stagesFollowTheSessionsOfTheSameMode() throws {
        let d = defaults(), old = InstructionCompletionStore(defaults: d), store = InstructionStatusStore(defaults: d)
        store.markCompleted(display)
        func done(_ mode: SaccadeMode, _ offset: TimeInterval) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: Fixtures.device,
                                  timingClock: .machAbsoluteTime)
            s.preciseSaccades = PreciseSaccadesRecord(configuration: mode == .display ? .display(DisplaySaccadeConfiguration())
                                                                                      : .realWorld(RealWorldSaccadeConfiguration()))
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(33), sessionTimeMs: 33_000)
            return s
        }
        let one = [try done(.display, 0)], two = one + [try done(.display, 60)], other = [try done(.realWorld, 0), try done(.realWorld, 60)]
        #expect(store.stage(display, legacy: legacy("display"), legacyStore: old, sessions: []) == .remember)
        #expect(store.stage(display, legacy: legacy("display"), legacyStore: old, sessions: one) == .remember)
        #expect(store.stage(display, legacy: legacy("display"), legacyStore: old, sessions: two) == .train)
        #expect(store.stage(display, legacy: legacy("display"), legacyStore: old, sessions: other) == .remember)   // other mode
        // Real-world: two sessions, but its instructions were never completed → LEARN.
        #expect(store.stage(realWorld, legacy: legacy("real-world"), legacyStore: old, sessions: other) == .learn)
    }

    @Test func v2KeysAreSeparateFromLegacyKeys() {
        let key = InstructionStatusStore.key(drillId: PreciseSaccades.drillId, mode: "display")
        #expect(key == "focus.instructions.v2.neuro-precise-saccades.display")
        #expect(!legacy("display").key.hasPrefix("focus.instructions.v2.") && legacy("display").key.hasPrefix("focus.instructions.completed."))
    }
}
