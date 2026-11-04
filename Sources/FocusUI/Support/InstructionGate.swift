#if canImport(UIKit)
import Foundation
import FocusCore

/// Decides per drill and mode whether "Training vorbereiten" / a mode card leads to the instructions (first time, or
/// after a protocol change) or straight to the ready screen (instructions completed before). Local UI preference only.
enum InstructionGate {
    enum Flow: Hashable {
        case saccades(SaccadeMode), convergence, nearFar, peripheral(PeripheralMode), stroop(StroopMode), vor(VORMode), pursuit(PursuitVariant)
        case gaze(GazeStabMode)
        case tongue(TongueVariant)
        case antiSaccade(AntiSaccadeMode)
        case ball(BallControlVariant)
        case thumbPinky(ThumbPinkyLevel)
        case breath(BreathMode)
        case stroopNaming(StroopNamingSelection)
    }

    /// Both stores on one preferences domain, created once. QC fixture runs keep their own (cleared once per run); the
    /// real "instructions completed" flags stay untouched.
    private static let stores: (legacy: InstructionCompletionStore, status: InstructionStatusStore) = {
        var defaults = UserDefaults.standard
        #if DEBUG
        if let name = QCFixture.requestedName() { defaults = QCFixture.isolatedDefaults(for: name) }
        #endif
        return (InstructionCompletionStore(defaults: defaults), InstructionStatusStore(defaults: defaults))
    }()

    /// Legacy flags (drill × mode × text fingerprint): every drill not yet on the adaptive entry, and the source of the
    /// one-time migration.
    static var store: InstructionCompletionStore { stores.legacy }

    /// v2 status (drill × mode × explicit version) of the drills on the adaptive entry (Step E).
    static var statusStore: InstructionStatusStore { stores.status }

    /// The explicit instruction requirement of this flow, nil = previous gate (rollout: Präzise Sakkaden only).
    static func requirement(_ flow: Flow) -> InstructionRequirement? {
        switch flow {
        case .saccades(let mode): InstructionRequirement.requirement(drillId: PreciseSaccades.drillId, mode: mode.rawValue)
        default: nil
        }
    }

    static func steps(_ flow: Flow) -> [InstructionStep] {
        switch flow {
        case .saccades(let mode): SaccadeInstructions.steps(for: mode)
        case .convergence: ConvergenceIntro.steps
        case .nearFar: NearFarIntro.steps
        case .peripheral(let mode): PeripheralIntro.steps[mode] ?? []
        case .stroop(let mode): StroopIntro.steps[mode] ?? []
        case .stroopNaming(let selection): StroopNamingIntro.steps(selection)
        case .vor(let mode): VORIntro.steps[mode] ?? []
        case .pursuit(let variant): PursuitIntro.steps(variant)
        case .gaze(let mode): GazeStabIntro.steps[mode] ?? []
        case .tongue(let variant): TongueIntro.steps(variant)
        case .antiSaccade(let mode): AntiSaccadeIntro.steps[mode] ?? []
        case .ball(let variant): BallControlIntro.steps(variant)
        case .thumbPinky(let level): ThumbPinkyIntro.steps(level)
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
        case .nearFar:
            return InstructionProtocol(drillId: Convergence.drillId, mode: ConvergenceVariant.nearFar.rawValue, drillVersion: Convergence.version,
                                       texts: texts)
        case .peripheral(let mode):
            return InstructionProtocol(drillId: PeripheralAttention.drillId, mode: mode.rawValue, drillVersion: PeripheralAttention.version,
                                       texts: texts)
        case .stroopNaming(let s):
            return InstructionProtocol(drillId: StroopClap.drillId, mode: s.variant.rawValue + (s.movement.map { "-" + $0.rawValue } ?? ""),
                                       drillVersion: StroopClap.version, texts: texts)
        case .stroop(let mode):
            return InstructionProtocol(drillId: StroopClap.drillId, mode: mode.rawValue, drillVersion: StroopClap.version, texts: texts)
        case .vor(let mode):
            return InstructionProtocol(drillId: VORCancellation.drillId, mode: mode.rawValue, drillVersion: VORCancellation.version,
                                       texts: texts)
        case .pursuit(let variant):
            // The original modes keep their keys ("display" / "real-world").
            return InstructionProtocol(drillId: SmoothPursuit.drillId, mode: variant.modeKey, drillVersion: SmoothPursuit.version,
                                       texts: texts)
        case .gaze(let mode):
            return InstructionProtocol(drillId: GazeStabilization.drillId, mode: mode.rawValue, drillVersion: GazeStabilization.version,
                                       texts: texts)
        case .tongue(let variant):
            return InstructionProtocol(drillId: TongueCircles.drillId, mode: variant.rawValue, drillVersion: TongueCircles.version,
                                       texts: texts)
        case .antiSaccade(let mode):
            return InstructionProtocol(drillId: AntiSaccades.drillId, mode: mode.rawValue, drillVersion: AntiSaccades.version,
                                       texts: texts)
        case .ball(let variant):
            return InstructionProtocol(drillId: NeuroBallControl.drillId, mode: variant.rawValue, drillVersion: NeuroBallControl.version,
                                       texts: texts)
        case .thumbPinky(let level):
            return InstructionProtocol(drillId: ThumbPinkySwitch.drillId, mode: level.rawValue, drillVersion: ThumbPinkySwitch.version,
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
        case .nearFar: .nearFarInstructions
        case .peripheral(let mode): .peripheralPreparation(mode)
        case .stroop(let mode): .stroopInstructions(mode)
        case .stroopNaming(let selection): .stroopNamingInstructions(selection)
        case .vor(let mode): .vorInstructions(mode)
        case .pursuit(let variant): .pursuitInstructions(variant)
        case .gaze(let mode): .gazeInstructions(mode)
        case .tongue(let variant): .tongueInstructions(variant)
        case .antiSaccade(let mode): .antiSaccadeInstructions(mode)
        case .ball(let variant): .ballInstructions(variant)
        case .thumbPinky(let level): .thumbPinkyInstructions(level)
        case .breath(let mode): .breathInstructions(mode)
        }
    }

    static func readyRoute(_ flow: Flow) -> AppRoute {
        switch flow {
        case .saccades(let mode): .saccadeReady(mode)
        case .convergence: .convergenceReady
        case .nearFar: .nearFarReady
        case .peripheral(let mode): .peripheralReady(mode)
        case .stroop(let mode): .stroopReady(mode)
        case .stroopNaming(let selection): .stroopNamingReady(selection)
        case .vor(let mode): .vorReady(mode)
        case .pursuit(let variant): .pursuitReady(variant)
        case .gaze(let mode): .gazeReady(mode)
        case .tongue(let variant): .tongueReady(variant)
        case .antiSaccade(let mode): .antiSaccadeReady(mode)
        case .ball(let variant): .ballReady(variant)
        case .thumbPinky(let level): .thumbPinkyReady(level)
        case .breath(let mode): .breathReady(mode)
        }
    }

    /// REMEMBER screen of a flow, nil = none (the stage then leads to the ready screen). Only flows whose profile has
    /// approved reminder texts for this mode (rollout: Präzise Sakkaden, both modes).
    static func rememberRoute(_ flow: Flow) -> AppRoute? {
        switch flow {
        case .saccades(let mode):
            ExerciseProfile.saccades.reminder(mode: mode.rawValue) != nil ? .saccadeRemember(mode) : nil
        default: nil
        }
    }

    /// The mode raw value of a flow, as in the reminder texts and the session records.
    static func modeKey(_ flow: Flow) -> String { instructionProtocol(flow).mode }

    /// Where "prepare" leads now – for every entry point (mode cards, Weitertrainieren, detail page): `AdaptiveEntry`.
    /// `sessions`: the stored sessions (needed for the stage of adaptive flows; ignored by the previous gate).
    static func entryRoute(_ flow: Flow, sessions: [SessionRecord] = []) -> AppRoute {
        AdaptiveEntry.route(flow, sessions: sessions)
    }

    /// The required instructions of this flow were worked through completely (adaptive: current explicit version,
    /// after the one-time migration; previous gate: current text fingerprint).
    static func isCompleted(_ flow: Flow) -> Bool {
        if let requirement = requirement(flow) {
            statusStore.migrateLegacyIfNeeded(requirement, legacy: instructionProtocol(flow), legacyStore: store)
            return (statusStore.completedVersion(drillId: requirement.drillId, mode: requirement.mode) ?? 0) >= requirement.version
        }
        return store.isCompleted(instructionProtocol(flow))
    }

    /// Only when the last step was finished – never on "Überspringen". Adaptive flows record the explicit version and
    /// keep writing the legacy flag as well (rollback stays possible).
    static func markCompleted(_ flow: Flow) {
        if let requirement = requirement(flow) { statusStore.markCompleted(requirement) }
        store.markCompleted(instructionProtocol(flow))
    }
}
#endif
