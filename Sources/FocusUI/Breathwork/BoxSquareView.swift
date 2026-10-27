#if DEBUG && canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// The breathing square of a BREATH-002 session (B3, DEBUG until the drill is released): a quiet square track, the
/// current side highlighted, the sides done in this cycle faint, skipped 0-s holds dashed, a schematic light fill inside
/// and a glowing Sage Green dot moving clockwise. Drawn with layers and updated once per display frame by the session
/// controller from the engine's frame (`BoxSquarePresentation`) – no animation of its own, no implicit layer
/// animations, no SwiftUI re-render per frame. Reduce Motion: static square, current side highlighted, no dot, no fill.
/// No gold: the gold exception belongs to BREATH-001 only.
final class BoxSquareView: UIView, BreathFigureView {
    private let pattern: BoxPattern
    private let track = CAShapeLayer()
    private let skipped = CAShapeLayer()
    private let completed = CAShapeLayer()
    private let current = CAShapeLayer()
    private let fill = CAGradientLayer()
    private let fillEdge = CAShapeLayer()
    private let fillMask = CAShapeLayer()
    private let glow = CAGradientLayer()
    private let dot = CALayer()
    private let dotCore = CALayer()
    private var square: CGRect = .zero
    private var last: BoxSquarePresentation?

    /// Brand token Sage Green (`accentPrimary`); lighter core for the dot.
    static let sage = UIColor(FocusColor.accentPrimary)
    static let sageLight = UIColor(FocusColor.accentHighlight)

    init(pattern: BoxPattern) {
        self.pattern = pattern
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true                                    // phase and countdown text carry the information
        fill.colors = [Self.sage.withAlphaComponent(0.16).cgColor, Self.sage.withAlphaComponent(0.04).cgColor]
        fill.startPoint = CGPoint(x: 0.5, y: 0)
        fill.endPoint = CGPoint(x: 0.5, y: 1)
        fill.mask = fillMask
        layer.addSublayer(fill)
        fillEdge.strokeColor = Self.sage.withAlphaComponent(0.32).cgColor
        fillEdge.lineWidth = 1
        layer.addSublayer(fillEdge)
        for (l, alpha, width) in [(track, 0.18, 1.5), (skipped, 0.16, 1.0), (completed, 0.42, 1.5), (current, 1.0, 2.5)] {
            l.fillColor = nil
            l.lineCap = .round
            l.lineJoin = .round
            l.strokeColor = Self.sage.withAlphaComponent(alpha).cgColor
            l.lineWidth = width
            layer.addSublayer(l)
        }
        skipped.lineDashPattern = [2, 5]
        glow.type = .radial
        glow.colors = [Self.sage.withAlphaComponent(0.30).cgColor, Self.sage.withAlphaComponent(0).cgColor]
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        glow.bounds = CGRect(x: 0, y: 0, width: 60, height: 60)
        layer.addSublayer(glow)
        dot.bounds = CGRect(x: 0, y: 0, width: 11, height: 11)
        dot.cornerRadius = 5.5
        dot.backgroundColor = Self.sage.cgColor
        dotCore.bounds = CGRect(x: 0, y: 0, width: 5, height: 5)
        dotCore.cornerRadius = 2.5
        dotCore.backgroundColor = Self.sageLight.cgColor
        dotCore.position = CGPoint(x: 5.5, y: 5.5)
        dot.addSublayer(dotCore)
        layer.addSublayer(dot)
        // No implicit animations anywhere: every change is set per frame from the engine.
        for l in [track, skipped, completed, current, fill, fillEdge, fillMask, glow, dot, dotCore] as [CALayer] {
            l.actions = ["position": NSNull(), "path": NSNull(), "hidden": NSNull(), "opacity": NSNull(), "bounds": NSNull(), "frame": NSNull()]
        }
        for l in [fill, fillEdge, glow, dot, current] as [CALayer] { l.isHidden = true }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The square: centred, as large as fits, with room for the glow around the corners.
    static func squareRect(in bounds: CGRect) -> CGRect {
        let side = max(0, min(bounds.width, bounds.height) - 36)
        return CGRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2, width: side, height: side)
    }

    /// Unit-square point → view point.
    func viewPoint(_ p: CGPoint) -> CGPoint { CGPoint(x: square.minX + p.x * square.width, y: square.minY + p.y * square.height) }

    override func layoutSubviews() {
        super.layoutSubviews()
        square = Self.squareRect(in: bounds)
        guard square.width > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        track.path = UIBezierPath(rect: square).cgPath
        fillMask.path = UIBezierPath(rect: square.insetBy(dx: 1, dy: 1)).cgPath
        fill.frame = bounds
        CATransaction.commit()
        if let last { draw(last) }
    }

    func render(_ frame: BreathFrame, style: BreathCurvePresentation.Style) {
        let p = BoxSquarePresentation(frame: frame, pattern: pattern, style: style)
        guard p != last else { return }
        last = p
        draw(p)
    }

    private func draw(_ p: BoxSquarePresentation) {
        guard square.width > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = p.dimmed ? 0.45 : 1
        skipped.path = sidesPath(p.skippedSides)
        // The skipped sides are not part of the track (they stay dashed only).
        track.path = sidesPath(Set(BoxBreathing.allPhases).subtracting(p.skippedSides))
        completed.path = sidesPath(p.completedSides)
        if let side = p.highlightedSide {
            let s = BoxSquarePresentation.side(side)
            let path = UIBezierPath()
            path.move(to: viewPoint(s.from))
            // Animated: the travelled part of the current side up to the dot; Reduce Motion: the whole side.
            path.addLine(to: viewPoint(p.dot ?? s.to))
            current.path = path.cgPath
            current.lineWidth = p.dot == nil ? 3 : 2.5
            current.isHidden = false
        } else {
            current.isHidden = true
        }
        if let level = p.fillLevel, level > 0.002 {
            let top = square.maxY - CGFloat(level) * square.height
            let body = CGRect(x: square.minX, y: top, width: square.width, height: square.maxY - top)
            fillMask.path = UIBezierPath(rect: body.insetBy(dx: 1, dy: 0)).cgPath
            let edge = UIBezierPath()
            edge.move(to: CGPoint(x: square.minX + 1, y: top))
            edge.addLine(to: CGPoint(x: square.maxX - 1, y: top))
            fillEdge.path = edge.cgPath
            fill.isHidden = false
            fillEdge.isHidden = false
        } else {
            fill.isHidden = true
            fillEdge.isHidden = true
        }
        if let d = p.dot {
            let point = viewPoint(d)
            dot.position = point
            glow.position = point
            dot.isHidden = false
            glow.isHidden = false
        } else {
            dot.isHidden = true
            glow.isHidden = true
        }
        CATransaction.commit()
    }

    private func sidesPath(_ phases: Set<BreathPhase>) -> CGPath {
        let path = UIBezierPath()
        for phase in BoxBreathing.allPhases where phases.contains(phase) {
            let s = BoxSquarePresentation.side(phase)
            path.move(to: viewPoint(s.from))
            path.addLine(to: viewPoint(s.to))
        }
        return path.cgPath
    }
}

struct BoxSquareRepresentable: UIViewRepresentable {
    let view: BreathFigureView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif
