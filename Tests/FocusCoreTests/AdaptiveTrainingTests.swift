import Foundation
import Testing
@testable import FocusCore

/// Step E1: stage rules, explicit instruction versions and the session count per drill × mode.
@Suite struct AdaptiveTrainingTests {
    private func session(_ drillId: String, saccade mode: SaccadeMode? = nil, at offset: TimeInterval = 0,
                         end: (SessionRecord) throws -> SessionRecord) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: Fixtures.device,
                              timingClock: .machAbsoluteTime)
        if let mode {
            s.preciseSaccades = PreciseSaccadesRecord(configuration: mode == .display ? .display(DisplaySaccadeConfiguration())
                                                                                      : .realWorld(RealWorldSaccadeConfiguration()))
        }
        try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
        return try end(s)
    }
    private func completed(_ s: SessionRecord) throws -> SessionRecord {
        var s = s; try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(33), sessionTimeMs: 33_000); return s
    }
    private func aborted(_ reason: AbortReason) -> (SessionRecord) throws -> SessionRecord {
        { s in
            var s = s
            try s.lifecycle.abort(at: s.createdAt.addingTimeInterval(10), sessionTimeMs: 10_000, reason: reason,
                                  safetyCriterion: reason == .safetyStop ? SafetyStopCriterion.allCases.first : nil)
            return s
        }
    }

    @Test func theInstructionVersionAlwaysWins() {
        for sessions in [0, 1, 2, 50] {
            #expect(TrainingStage.resolve(completedInstructionVersion: nil, requiredInstructionVersion: 1, completedSessions: sessions) == .learn)
            // A newer required version (safety/execution change) brings back LEARN, whatever the experience.
            #expect(TrainingStage.resolve(completedInstructionVersion: 1, requiredInstructionVersion: 2, completedSessions: sessions) == .learn)
        }
        #expect(TrainingStage.resolve(completedInstructionVersion: 1, requiredInstructionVersion: 1, completedSessions: 0) == .remember)
        #expect(TrainingStage.resolve(completedInstructionVersion: 1, requiredInstructionVersion: 1, completedSessions: 1) == .remember)
        #expect(TrainingStage.resolve(completedInstructionVersion: 1, requiredInstructionVersion: 1, completedSessions: 2) == .train)
        #expect(TrainingStage.resolve(completedInstructionVersion: 3, requiredInstructionVersion: 2, completedSessions: 7) == .train)
        #expect(TrainingStage.sessionsForTrain == 2)
    }

    @Test func onlyPreciseSaccadesIsOnTheAdaptiveEntry() {
        #expect(InstructionRequirement.all.map(\.drillId) == [PreciseSaccades.drillId, PreciseSaccades.drillId])
        #expect(InstructionRequirement.all.map(\.mode) == ["display", "real-world"] && InstructionRequirement.all.allSatisfy { $0.version == 1 })
        #expect(InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: "display")?.version == 1)
        // The other seven drills (and breathwork) keep the previous gate: no requirement, whatever the mode.
        for drill in DrillCatalog.all + DrillCatalog.breathwork where drill.id != PreciseSaccades.drillId {
            for mode in ["display", "real-world", "single", "quick-reset", "classic-box"] {
                #expect(InstructionRequirement.requirement(drillId: drill.id, mode: mode) == nil, "\(drill.id) \(mode)")
            }
        }
        #expect(InstructionRequirement.legacyCompatibleVersion == 1)
    }

    @Test func onlyValidCompletedSessionsOfTheSameDrillAndModeCount() throws {
        let id = PreciseSaccades.drillId
        let sessions = [
            try session(id, saccade: .display, end: completed),
            try session(id, saccade: .display, at: 60, end: completed),
            try session(id, saccade: .display, at: 120, end: aborted(.userCancelled)),        // ended early
            try session(id, saccade: .display, at: 180, end: aborted(.safetyStop)),           // safety stop
            try session(id, saccade: .display, at: 240, end: aborted(.appTerminated)),        // recovered / incomplete
            try session(id, saccade: .realWorld, at: 300, end: completed),                     // other mode
            try session(Convergence.drillId, at: 360, end: completed),                         // other drill
            try session(PhysiologicalSigh.drillId, at: 420, end: completed),                   // breathwork
            try session(id, at: 480, end: completed),                                          // no mode stored: never guessed
        ]
        #expect(TrainingExperience.completedSessions(drillId: id, mode: "display", in: sessions) == 2)
        #expect(TrainingExperience.completedSessions(drillId: id, mode: "real-world", in: sessions) == 1)
        #expect(TrainingExperience.completedSessions(drillId: id, mode: "display", in: []) == 0)
        // Deleted sessions are not part of the list the app passes (trash lives apart) – removing one lowers the count.
        #expect(TrainingExperience.completedSessions(drillId: id, mode: "display", in: Array(sessions.dropFirst())) == 1)
        #expect(TrainingExperience.modeKey(of: sessions[5]) == "real-world" && TrainingExperience.modeKey(of: sessions[8]) == nil)
    }

    @Test func modeKeysMatchTheInstructionKeysOfEveryDrill() throws {
        // Same spelling as the instruction flags (InstructionGate: mode.rawValue, Konvergenz "single").
        let conv = try session(Convergence.drillId) { s in var s = s; s.convergence = ConvergenceRecord(configuration: ConvergenceConfiguration()); return s }
        #expect(TrainingExperience.modeKey(of: conv) == "single")
        let gate = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/FocusUI/Support/InstructionGate.swift"), encoding: .utf8)
        #expect(gate.contains("InstructionProtocol(drillId: Convergence.drillId, mode: \"single\""))
        #expect(gate.contains("InstructionProtocol(drillId: PreciseSaccades.drillId, mode: mode.rawValue"))
    }
}
