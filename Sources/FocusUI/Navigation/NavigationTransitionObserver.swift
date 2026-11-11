#if canImport(UIKit)
import SwiftUI
import UIKit

/// Reports the real end of a running navigation transition (11.11.2026): a zero-size controller placed in a stack's root
/// finds the `UINavigationController` behind the SwiftUI `NavigationStack` and asks its transition coordinator, which
/// UIKit calls once the transition has completed (or was cancelled). The end is never guessed from appear/disappear events.
@MainActor
final class NavigationTransitionObserver {
    fileprivate weak var anchor: UIViewController?

    /// Calls `found` with whether a running transition was found (now, or one run loop later: a pop started by changing
    /// the path begins after the update), and `finished` once that transition has ended. Without a transition `finished`
    /// is never called – the caller keeps its own time limit.
    func observeRunningTransition(found: @escaping (Bool) -> Void, finished: @escaping () -> Void) {
        if register(finished) { found(true); return }
        DispatchQueue.main.async { [weak self] in
            found(self?.register(finished) ?? false)
        }
    }

    private func register(_ finished: @escaping () -> Void) -> Bool {
        guard let coordinator = anchor?.navigationController?.transitionCoordinator else { return false }
        coordinator.animate(alongsideTransition: nil) { _ in
            // One run loop later, so the navigation controller has fully settled before the next push.
            DispatchQueue.main.async { finished() }
        }
        return true
    }
}

/// The zero-size anchor of a `NavigationTransitionObserver` – place it in the background of a stack's root view.
struct NavigationTransitionAnchor: UIViewControllerRepresentable {
    let observer: NavigationTransitionObserver

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        controller.view.isUserInteractionEnabled = false
        controller.view.isHidden = true
        observer.anchor = controller
        return controller
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        observer.anchor = controller
    }
}
#endif
