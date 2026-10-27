import Foundation

/// BREATH-001 instructions (UNDERSTAND) as data: title and paragraphs per step. The UI adds the visuals; the
/// instruction fingerprint (`InstructionProtocol`) is computed from exactly these texts, so any text change makes the
/// instructions required again. The safety step is always last.
public enum BreathInstructions {
    public struct Step: Sendable, Hashable {
        public let title: String
        public let paragraphs: [String]
        public let isSafety: Bool
    }

    public static func steps(_ mode: BreathMode) -> [Step] {
        [
            Step(title: BreathTexts.positionTitle, paragraphs: [BreathTexts.position, BreathTexts.modeInstruction(mode)], isSafety: false),
            Step(title: BreathTexts.phaseName(.inhale), paragraphs: [BreathTexts.phaseInstruction(.inhale), BreathTexts.inhaleNote],
                 isSafety: false),
            Step(title: BreathTexts.phaseName(.topUp), paragraphs: [BreathTexts.phaseInstruction(.topUp), BreathTexts.topUpNote],
                 isSafety: false),
            Step(title: BreathTexts.phaseName(.exhale),
                 paragraphs: [BreathTexts.phaseInstruction(.exhale), BreathTexts.exhaleNote, BreathTexts.ownPace], isSafety: false),
            Step(title: BreathTexts.safetyTitle, paragraphs: BreathTexts.safetyItems, isSafety: true),
        ]
    }

    /// Protocol identity per mode (same flattening as `InstructionGate`: title, then paragraphs, per step).
    public static func instructionProtocol(_ mode: BreathMode) -> InstructionProtocol {
        InstructionProtocol(drillId: PhysiologicalSigh.drillId, mode: mode.rawValue, drillVersion: PhysiologicalSigh.version,
                            texts: steps(mode).flatMap { [$0.title] + $0.paragraphs })
    }
}
