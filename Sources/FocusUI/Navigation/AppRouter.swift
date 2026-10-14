import Foundation
import Observation

/// Every destination of the app. New flows (readiness, drills, focus session, results)
/// are added here in later phases.
public enum AppRoute: Hashable, Sendable {
    case history
    /// Descriptive history of one drill (by DrillDefinition id).
    case drillHistory(String)
    case sessionDetail(UUID)
    case about
    /// Run a trial-based drill (by DrillDefinition id).
    case trialDrill(String)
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
