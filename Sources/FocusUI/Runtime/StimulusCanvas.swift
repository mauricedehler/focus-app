#if canImport(UIKit)
import SwiftUI

/// SwiftUI host for a `StimulusCanvasView`. The view instance is owned by the caller,
/// so the same object can be handed to `DisplayLinkTrialRunner` as presenter.
public struct StimulusCanvas: UIViewRepresentable {
    public let view: StimulusCanvasView

    public init(view: StimulusCanvasView) {
        self.view = view
    }

    public func makeUIView(context: Context) -> StimulusCanvasView { view }
    public func updateUIView(_ uiView: StimulusCanvasView, context: Context) {}
}
#endif
