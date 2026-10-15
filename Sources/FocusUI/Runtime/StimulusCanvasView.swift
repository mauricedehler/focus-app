#if canImport(UIKit)
import UIKit
import FocusCore

/// Anything that can make a stimulus visible / invisible *immediately* (within the current frame).
@MainActor
public protocol StimulusPresenter: AnyObject {
    func show(_ stimulus: StimulusKind)
    /// Symbol stimuli (e.g. digits). Default: shape only.
    func show(_ stimulus: StimulusKind, symbol: String?)
    func hide()
}

public extension StimulusPresenter {
    func show(_ stimulus: StimulusKind, symbol: String?) { show(stimulus) }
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
    /// Peripheral visual distractor (assessment only). Separate layer, never the main stimulus.
    private let distractorLayer = CAShapeLayer()

    override public init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        isMultipleTouchEnabled = false
        shapeLayer.isHidden = true
        layer.addSublayer(shapeLayer)
        distractorLayer.isHidden = true
        distractorLayer.fillColor = nil
        distractorLayer.lineWidth = 2
        layer.addSublayer(distractorLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override public func layoutSubviews() {
        super.layoutSubviews()
        withoutAnimation {
            shapeLayer.frame = bounds
            distractorLayer.frame = bounds
        }
    }

    public func show(_ stimulus: StimulusKind) {
        show(stimulus, symbol: nil)
    }

    public func show(_ stimulus: StimulusKind, symbol: String?) {
        withoutAnimation {
            shapeLayer.fillColor = UIColor.label.resolvedColor(with: traitCollection).cgColor
            shapeLayer.path = symbol.flatMap { symbolPath($0) } ?? path(for: stimulus)
            shapeLayer.isHidden = false
        }
    }

    public func hide() {
        withoutAnimation { shapeLayer.isHidden = true }
    }

    /// Small neutral ring at a peripheral position ("top", "right", "bottom", "left"). No animation, no flicker.
    public func showDistractor(position: String?, distance: CGFloat, size: CGFloat) {
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let center: CGPoint = switch position {
        case "top": CGPoint(x: c.x, y: c.y - distance)
        case "bottom": CGPoint(x: c.x, y: c.y + distance)
        case "left": CGPoint(x: c.x - distance, y: c.y)
        default: CGPoint(x: c.x + distance, y: c.y)
        }
        withoutAnimation {
            distractorLayer.strokeColor = UIColor.secondaryLabel.resolvedColor(with: traitCollection).cgColor
            distractorLayer.path = UIBezierPath(ovalIn: CGRect(x: center.x - size / 2, y: center.y - size / 2,
                                                               width: size, height: size)).cgPath
            distractorLayer.isHidden = false
        }
    }

    public func hideDistractor() {
        withoutAnimation { distractorLayer.isHidden = true }
    }

    /// Vector outline of a symbol (bold system font), centred — drawn by the same shape layer as other stimuli.
    private func symbolPath(_ symbol: String) -> CGPath? {
        let font = CTFontCreateWithName(UIFont.systemFont(ofSize: stimulusSize, weight: .semibold).fontName as CFString,
                                        stimulusSize, nil)
        let characters = Array(symbol.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        guard CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count) else { return nil }
        let combined = CGMutablePath()
        var x: CGFloat = 0
        for glyph in glyphs {
            if let g = CTFontCreatePathForGlyph(font, glyph, nil) {
                combined.addPath(g, transform: CGAffineTransform(translationX: x, y: 0))
            }
            var advance = CGSize.zero
            CTFontGetAdvancesForGlyphs(font, .horizontal, [glyph], &advance, 1)
            x += advance.width
        }
        let box = combined.boundingBoxOfPath
        guard !box.isNull, !box.isEmpty else { return nil }
        // Glyph paths are y-up; flip and centre on the canvas.
        var transform = CGAffineTransform(translationX: bounds.midX - box.midX, y: bounds.midY + box.midY).scaledBy(x: 1, y: -1)
        return combined.copy(using: &transform)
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
