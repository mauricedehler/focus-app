#if canImport(UIKit)
import SwiftUI
import UIKit

/// Keeps a pushed page steady sideways (04.11.2026): since iOS 26 a pushed page can be dragged back from anywhere on its
/// content, so a slightly diagonal scroll moves the whole page to the side. While the page is visible this switches off
/// only that full-width gesture; the swipe from the left edge and the back button keep working. Restored on leaving the
/// page, so every other screen keeps the system behaviour.
struct ContentPopGestureLock: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); setContentPop(enabled: false) }
        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); setContentPop(enabled: false) }
        override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); setContentPop(enabled: true) }

        private func setContentPop(enabled: Bool) {
            if #available(iOS 26.0, *) {
                navigationController?.interactiveContentPopGestureRecognizer?.isEnabled = enabled
            }
        }
    }
}

extension View {
    /// The page does not move sideways with a drag on its content (edge swipe and back button stay).
    func steadySideways() -> some View {
        background(ContentPopGestureLock().frame(width: 0, height: 0).accessibilityHidden(true))
    }
}
#endif
