#if canImport(UIKit)
import UIKit
import FocusCore

/// Anything that can make a stimulus visible / invisible *immediately* (within the current frame).
@MainActor
public protocol StimulusPresenter: AnyObject {
    func show(_ stimulus: StimulusKind)
    func hide()
}

/// Rendering only: draws one stimulus with Core Animation layers and reports raw touch timestamps.
/// No timing decisions are made here. Layer changes are applied without implicit animations,
/// because SwiftUI/UIKit animations have no defined onset time.
public final class StimulusCanvasView: UIView, StimulusPresenter {
    /// Called for every touch-down with `UITouch.timestamp` (host seconds, same base as CACurrentMediaTime).
    public var onTouchDown: ((TimeInterval) -> Void)?

    /// Visual size of the main stimulus in points.
    public var stimulusSize: CGFloat = 96

    private let shapeLayer = CAShapeLayer()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        isMultipleTouchEnabled = false
        shapeLayer.isHidden = true
        layer.addSublayer(shapeLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override public func layoutSubviews() {
        super.layoutSubviews()
        withoutAnimation { shapeLayer.frame = bounds }
    }

    public func show(_ stimulus: StimulusKind) {
        withoutAnimation {
            shapeLayer.fillColor = UIColor.label.resolvedColor(with: traitCollection).cgColor
            shapeLayer.path = path(for: stimulus)
            shapeLayer.isHidden = false
        }
    }

    public func hide() {
        withoutAnimation { shapeLayer.isHidden = true }
    }

    override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { onTouchDown?(touch.timestamp) }
    }

    private func withoutAnimation(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    private func path(for stimulus: StimulusKind) -> CGPath? {
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let s = stimulusSize
        func centered(_ size: CGFloat) -> CGRect { CGRect(x: c.x - size / 2, y: c.y - size / 2, width: size, height: size) }

        switch stimulus {
        case .circle:
            return UIBezierPath(ovalIn: centered(s)).cgPath
        case .dot:
            return UIBezierPath(ovalIn: centered(s * 0.3)).cgPath
        case .fixationTarget:
            return UIBezierPath(ovalIn: centered(12)).cgPath
        case .square:
            return UIBezierPath(rect: centered(s * 0.9)).cgPath
        case .triangle:
            let p = UIBezierPath()
            let h = s * 0.866
            p.move(to: CGPoint(x: c.x, y: c.y - h / 2))
            p.addLine(to: CGPoint(x: c.x + s / 2, y: c.y + h / 2))
            p.addLine(to: CGPoint(x: c.x - s / 2, y: c.y + h / 2))
            p.close()
            return p.cgPath
        case .digit, .tone:
            return nil // not drawn by this canvas
        }
    }
}
#endif
