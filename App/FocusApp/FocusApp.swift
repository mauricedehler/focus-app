import SwiftUI
import FocusUI

/// iOS app entry point. Intentionally thin: everything lives in FocusUI / FocusCore.
/// Owns the long-lived app objects and injects them into the environment.
@main
struct FocusApp: App {
    /// Portrait everywhere except screens that request otherwise (see `OrientationLock`).
    @UIApplicationDelegateAdaptor(FocusAppDelegate.self) private var appDelegate
    @State private var model = AppModel.live()
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(router)
        }
    }
}
