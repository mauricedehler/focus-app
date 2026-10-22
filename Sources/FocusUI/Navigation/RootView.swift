import SwiftUI
import FocusCore

/// Entry view: one NavigationStack, destinations resolved centrally.
/// Expects `AppModel` and `AppRouter` in the environment (owned by the app entry point).
public struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router

    public init() {}

    public var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .history: SessionHistoryView()
                    case .sessionDetail(let id): SessionDetailView(sessionId: id)
                    case .about: AboutView()
                    #if canImport(UIKit)
                    case .neuroDrill(Convergence.drillId): ConvergencePreparationView()
                    case .neuroDrill: PreciseSaccadesModeSelectionView()
                    case .neuroDrillHistory(Convergence.drillId): ConvergenceHistoryView()
                    case .neuroDrillHistory: PreciseSaccadesHistoryView()
                    case .saccadePreparation(.display): DisplaySaccadePreparationView()
                    case .saccadePreparation(.realWorld): RealWorldSaccadePreparationView()
                    case .saccadeSession(let configuration): SaccadeSessionView(configuration: configuration)
                    case .convergenceSession(let configuration): ConvergenceSessionView(configuration: configuration)
                    #else
                    case .neuroDrill, .neuroDrillHistory, .saccadePreparation, .saccadeSession, .convergenceSession: Text("Nur auf iOS verfügbar.")
                    #endif
                    #if DEBUG && canImport(UIKit)
                    case .timingDiagnostics: TimingDiagnosticsView()
                    #endif
                    }
                }
        }
        .task {
            model.load()
            #if DEBUG && canImport(UIKit)
            if TimingDiagnosticsController.autorunConfiguration != nil, router.path.isEmpty {
                router.show(.timingDiagnostics)
            }
            #endif
        }
    }
}
