import Foundation
import Observation
import FocusCore

/// Every destination of the app. New flows (readiness, drills, focus session, results)
/// are added here in later phases.
public enum AppRoute: Hashable, Sendable {
    case history
    case sessionDetail(UUID)
    case about
    /// Entry of a neuro drill (by DrillDefinition id), e.g. the mode selection of Präzise Sakkaden.
    case neuroDrill(String)
    /// Session history of one neuro drill, separated by mode.
    case neuroDrillHistory(String)
    case saccadePreparation(SaccadeMode)
    case saccadeSession(SaccadeModeConfiguration)
    /// Konvergenz & Divergenz: training (preparation → training → optional relaxation → result).
    case convergenceSession(ConvergenceConfiguration)
    /// Peripheres Sehen & Peripheres Tippen: preparation of one mode, then the training.
    case peripheralPreparation(PeripheralMode)
    case peripheralSession(PeripheralModeConfiguration)
    #if DEBUG && canImport(UIKit)
    /// Developer-only timing check. Not compiled into release builds.
    case timingDiagnostics
    #endif
}

/// Single navigation stack, so flows can be pushed/reset programmatically.
@MainActor
@Observable
public final class AppRouter {
    public var path: [AppRoute] = []

    public init() {}

    public func show(_ route: AppRoute) { path.append(route) }
    public func popToRoot() { path.removeAll() }
}
