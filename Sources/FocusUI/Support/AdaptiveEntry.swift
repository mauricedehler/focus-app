#if canImport(UIKit)
import Foundation
import FocusCore

// Neuro Library 2.0, Step E3: the one place that turns the training stage of a drill × mode into a route. Every entry
// point reaches it through `InstructionGate.entryRoute` – mode cards, "Weitertrainieren", the detail page – so they all
// use the same status. Only flows with an `InstructionRequirement` are adaptive (rollout: Präzise Sakkaden); every other
// flow keeps the previous gate exactly. Decides which existing screen comes next – never touches a training.
/// Stack hygiene of the adaptive flow (E5): a screen that leads on *replaces* itself instead of stacking up, so going
/// back never shows a second ready screen or reminder. If the screen below is already the target (e.g. the mode
/// selection the ready screen was opened from), it simply goes back to it.
enum AdaptiveNavigation {
    @MainActor static func replaceTop(with route: AppRoute, router: AppRouter) {
        var path = router.path
        if !path.isEmpty { path.removeLast() }
        if path.last != route { path.append(route) }
        router.path = path
    }
}

enum AdaptiveEntry {
    /// Stage of an adaptive flow (migrates a compatible legacy flag once); nil = flow on the previous gate.
    static func stage(_ flow: InstructionGate.Flow, sessions: [SessionRecord]) -> TrainingStage? {
        guard let requirement = InstructionGate.requirement(flow) else { return nil }
        return InstructionGate.statusStore.stage(requirement, legacy: InstructionGate.instructionProtocol(flow),
                                                 legacyStore: InstructionGate.store, sessions: sessions)
    }

    static func route(_ flow: InstructionGate.Flow, sessions: [SessionRecord]) -> AppRoute {
        switch stage(flow, sessions: sessions) {
        case .learn:
            // Required instructions, without "Überspringen" until they were worked through (SaccadeInstructionsView).
            return InstructionGate.instructionsRoute(flow)
        case .remember:
            // The short reminder (E4) where approved texts exist; it only ever continues to the ready screen with its
            // full safety notice – never into a training.
            return InstructionGate.rememberRoute(flow) ?? InstructionGate.readyRoute(flow)
        case .train:
            return InstructionGate.readyRoute(flow)
        case nil:
            // Previous gate, unchanged: instructions once (current text fingerprint), then the ready screen.
            return InstructionGate.store.isCompleted(InstructionGate.instructionProtocol(flow))
                ? InstructionGate.readyRoute(flow) : InstructionGate.instructionsRoute(flow)
        }
    }
}
#endif
