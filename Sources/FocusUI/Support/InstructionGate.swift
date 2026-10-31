#if canImport(UIKit)
import Foundation
import FocusCore

/// Decides per drill and mode whether "Training vorbereiten" / a mode card leads to the instructions (first time, or
/// after a protocol change) or straight to the ready screen (instructions completed before). Local UI preference only.
enum InstructionGate {
    enum Flow: Hashable {
        case saccades(SaccadeMode), convergence, peripheral(PeripheralMode), stroop(StroopMode), vor(VORMode), pursuit(PursuitMode)
        case gaze(GazeStabMode)
        case tongue(TongueVariant)
        case breath(BreathMode)
    }

    static let store: InstructionCompletionStore = {
        #if DEBUG
        // QC fixture runs keep their own preferences; the real "instructions completed" flags stay untouched.
        if let name = QCFixture.requestedName() { return InstructionCompletionStore(defaults: QCFixture.isolatedDefaults(for: name)) }
        #endif
        return InstructionCompletionStore()
    }()

    static func steps(_ flow: Flow) -> [InstructionStep] {
        switch flow {
        case .saccades(let mode): SaccadeInstructions.steps(for: mode)
        case .convergence: ConvergenceIntro.steps
        case .peripheral(let mode): PeripheralIntro.steps[mode] ?? []
        case .stroop(let mode): StroopIntro.steps[mode] ?? []
        case .vor(let mode): VORIntro.steps[mode] ?? []
        case .pursuit(let mode): PursuitIntro.steps[mode] ?? []
        case .gaze(let mode): GazeStabIntro.steps[mode] ?? []
        case .tongue(let variant): TongueIntro.steps(variant)
        case .breath(let mode): BreathIntro.steps(mode)
        }
    }

    /// Protocol identity: drill id, mode, drill version and a fingerprint of all instruction texts.
    static func instructionProtocol(_ flow: Flow) -> InstructionProtocol {
        let texts = steps(flow).flatMap { [$0.title] + $0.paragraphs }
        switch flow {
        case .saccades(let mode):
            return InstructionProtocol(drillId: PreciseSaccades.drillId, mode: mode.rawValue, drillVersion: PreciseSaccades.version, texts: texts)
        case .convergence:
            return InstructionProtocol(drillId: Convergence.drillId, mode: "single", drillVersion: Convergence.version, texts: texts)
        case .peripheral(let mode):
            return InstructionProtocol(drillId: PeripheralAttention.drillId, mode: mode.rawValue, drillVersion: PeripheralAttention.version,
                                       texts: texts)
        case .stroop(let mode):
            return InstructionProtocol(drillId: StroopClap.drillId, mode: mode.rawValue, drillVersion: StroopClap.version, texts: texts)
        case .vor(let mode):
            return InstructionProtocol(drillId: VORCancellation.drillId, mode: mode.rawValue, drillVersion: VORCancellation.version,
                                       texts: texts)
        case .pursuit(let mode):
            return InstructionProtocol(drillId: SmoothPursuit.drillId, mode: mode.rawValue, drillVersion: SmoothPursuit.version,
                                       texts: texts)
        case .gaze(let mode):
            return InstructionProtocol(drillId: GazeStabilization.drillId, mode: mode.rawValue, drillVersion: GazeStabilization.version,
                                       texts: texts)
        case .tongue(let variant):
            return InstructionProtocol(drillId: TongueCircles.drillId, mode: variant.rawValue, drillVersion: TongueCircles.version,
                                       texts: texts)
        case .breath(let mode):
            // Same texts as the visual steps (`BreathIntro` is built from them), defined in FocusCore and tested there.
            return BreathInstructions.instructionProtocol(mode)
        }
    }

    static func instructionsRoute(_ flow: Flow) -> AppRoute {
        switch flow {
        case .saccades(let mode): .saccadePreparation(mode)
        case .convergence: .convergenceInstructions
        case .peripheral(let mode): .peripheralPreparation(mode)
        case .stroop(let mode): .stroopInstructions(mode)
        case .vor(let mode): .vorInstructions(mode)
        case .pursuit(let mode): .pursuitInstructions(mode)
        case .gaze(let mode): .gazeInstructions(mode)
        case .tongue(let variant): .tongueInstructions(variant)
        case .breath(let mode): .breathInstructions(mode)
        }
    }

    static func readyRoute(_ flow: Flow) -> AppRoute {
        switch flow {
        case .saccades(let mode): .saccadeReady(mode)
        case .convergence: .convergenceReady
        case .peripheral(let mode): .peripheralReady(mode)
        case .stroop(let mode): .stroopReady(mode)
        case .vor(let mode): .vorReady(mode)
        case .pursuit(let mode): .pursuitReady(mode)
        case .gaze(let mode): .gazeReady(mode)
        case .tongue(let variant): .tongueReady(variant)
        case .breath(let mode): .breathReady(mode)
        }
    }

    /// Where "prepare" leads now.
    static func entryRoute(_ flow: Flow) -> AppRoute {
        store.isCompleted(instructionProtocol(flow)) ? readyRoute(flow) : instructionsRoute(flow)
    }

    /// Instructions of this flow (current protocol version) were worked through before.
    static func isCompleted(_ flow: Flow) -> Bool { store.isCompleted(instructionProtocol(flow)) }

    /// Only when the last step was finished – never on "Überspringen".
    static func markCompleted(_ flow: Flow) { store.markCompleted(instructionProtocol(flow)) }
}
#endif
