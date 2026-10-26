#if canImport(UIKit)
import SwiftUI

// D-005 – spatial continuity: a drill card (library, Today's Focus) zooms into the drill introduction, swipe back
// shrinks it into the card again (system zoom transition, iOS 18+). Only card → introduction; never on the way into a
// training (EXECUTE) screen. With Reduce Motion the regular navigation is used.

/// One namespace per navigation stack, so cards of other tabs are never used as the source.
struct DrillZoomScope: ViewModifier {
    @Namespace private var namespace
    func body(content: Content) -> some View {
        content.environment(\.drillZoomNamespace, namespace)
    }
}

private struct DrillZoomNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    var drillZoomNamespace: Namespace.ID? {
        get { self[DrillZoomNamespaceKey.self] }
        set { self[DrillZoomNamespaceKey.self] = newValue }
    }
}

/// Marks a drill card as the source of the zoom into its introduction.
private struct DrillZoomSource: ViewModifier {
    let drillId: String
    let cornerRadius: CGFloat
    @Environment(\.drillZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace {
            content.matchedTransitionSource(id: drillId, in: namespace) { source in
                source.clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        } else {
            content
        }
    }
}

/// Applies the zoom to the introduction of a drill (route `.neuroDrill`) – all other routes keep the push.
private struct DrillZoomDestination: ViewModifier {
    let route: AppRoute
    @Environment(\.drillZoomNamespace) private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), !reduceMotion, let namespace, case .neuroDrill(let drillId) = route {
            content.navigationTransition(.zoom(sourceID: drillId, in: namespace))
        } else {
            content
        }
    }
}

extension View {
    func drillZoomSource(_ drillId: String, cornerRadius: CGFloat = FocusRadius.card) -> some View {
        modifier(DrillZoomSource(drillId: drillId, cornerRadius: cornerRadius))
    }

    func drillZoomDestination(for route: AppRoute) -> some View {
        modifier(DrillZoomDestination(route: route))
    }
}
#endif
