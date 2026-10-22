#if canImport(UIKit)
import UIKit

/// App-wide interface orientation lock. The app is portrait except where a screen asks for something else
/// (the Präzise-Sakkaden display training runs in landscape for a wider distance between the targets).
/// The app delegate returns `mask`; `set(_:)` also asks the window scene to rotate right away.
@MainActor
public enum OrientationLock {
    public private(set) static var mask: UIInterfaceOrientationMask = .portrait

    static func set(_ newMask: UIInterfaceOrientationMask) {
        guard newMask != mask else { return }
        mask = newMask
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: newMask)) { _ in }
        }
    }
}

/// Supplies the orientation lock to UIKit. Used by the app entry point via `UIApplicationDelegateAdaptor`.
public final class FocusAppDelegate: NSObject, UIApplicationDelegate {
    public func application(_ application: UIApplication,
                            supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        MainActor.assumeIsolated { OrientationLock.mask }
    }
}
#endif
