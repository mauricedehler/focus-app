#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// The golden breath curve of the session (one cycle of the modelled `BreathCurve`): a thin track, the travelled part
/// of the current cycle, faint phase boundaries and a glowing dot. Drawn with layers and updated once per display
/// frame by the session controller from the engine's frame – no animation of its own, no implicit layer animations,
/// no SwiftUI re-render per frame. With Reduce Motion the dot is hidden and the current phase is highlighted instead.
final class BreathCurveView: UIView {
    private let pattern: BreathPattern
    private let baseline = CAShapeLayer()
    private let dividers = CAShapeLayer()
    private let track = CAShapeLayer()
    private let progress = CAShapeLayer()
    private let highlight = CAShapeLayer()
    private let glow = CAGradientLayer()
    private let dot = CALayer()
    private let dotCore = CALayer()
    private(set) var curveLayout: BreathCurveLayout?
    private var last: BreathCurvePresentation?

    /// Brand token `warmGold` (#C9A66B); lighter core for the dot.
    static let gold = UIColor(FocusColor.warmGold)
    static let goldLight = UIColor(red: 0.95, green: 0.87, blue: 0.70, alpha: 1)

    init(pattern: BreathPattern) {
        self.pattern = pattern
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true                                    // the phase text carries the information
        for l in [baseline, dividers, track, progress, highlight] {
            l.fillColor = nil
            l.lineCap = .round
            l.lineJoin = .round
            layer.addSublayer(l)
        }
        baseline.strokeColor = Self.gold.withAlphaComponent(0.12).cgColor
        baseline.lineWidth = 1
        dividers.strokeColor = Self.gold.withAlphaComponent(0.14).cgColor
        dividers.lineWidth = 1
        dividers.lineDashPattern = [2, 5]
        track.strokeColor = Self.gold.withAlphaComponent(0.26).cgColor
        track.lineWidth = 1.5
        progress.strokeColor = Self.gold.cgColor
        progress.lineWidth = 2
        highlight.strokeColor = Self.gold.cgColor
        highlight.lineWidth = 3
        glow.type = .radial
        glow.colors = [Self.gold.withAlphaComponent(0.32).cgColor, Self.gold.withAlphaComponent(0).cgColor]
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        glow.bounds = CGRect(x: 0, y: 0, width: 64, height: 64)
        layer.addSublayer(glow)
        dot.bounds = CGRect(x: 0, y: 0, width: 11, height: 11)
        dot.cornerRadius = 5.5
        dot.backgroundColor = Self.gold.cgColor
        dotCore.bounds = CGRect(x: 0, y: 0, width: 5, height: 5)
        dotCore.cornerRadius = 2.5
        dotCore.backgroundColor = Self.goldLight.cgColor
        dotCore.position = CGPoint(x: 5.5, y: 5.5)
        dot.addSublayer(dotCore)
        layer.addSublayer(dot)
        for l in [glow, dot, progress, highlight] as [CALayer] { l.isHidden = true }
        // No implicit animations anywhere: every change is set per frame from the engine.
        for l in [baseline, dividers, track, progress, highlight, glow, dot, dotCore] as [CALayer] {
            l.actions = ["position": NSNull(), "path": NSNull(), "hidden": NSNull(), "opacity": NSNull(), "bounds": NSNull()]
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Room for the glow above the peak and at both ends.
        let rect = bounds.insetBy(dx: 20, dy: 0).inset(by: UIEdgeInsets(top: 34, left: 0, bottom: 14, right: 0))
        guard rect.width > 0, rect.height > 0 else { return }
        let l = BreathCurveLayout(pattern: pattern, rect: rect)
        curveLayout = l
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        track.path = Self.path(l.samples)
        baseline.path = Self.path([CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.maxY)])
        let d = UIBezierPath()
        for phase in [BreathPhase.topUp, .exhale] {
            let x = l.x(atCycleMs: pattern.startMs(phase))
            d.move(to: CGPoint(x: x, y: rect.minY - 10))
            d.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        dividers.path = d.cgPath
        CATransaction.commit()
        if let last { render(last) }
    }

    /// Called once per display frame (and on pause / resume / end) with the engine-derived presentation.
    func render(_ p: BreathCurvePresentation) {
        last = p
        guard let l = curveLayout else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = p.dimmed ? 0.45 : 1
        if let ms = p.progressMs, ms > 0 {
            progress.path = Self.path(l.progressPoints(upToCycleMs: ms))
            progress.isHidden = false
        } else {
            progress.isHidden = true
        }
        if let phase = p.highlightedPhase {
            highlight.path = Self.path(l.points(of: phase))
            highlight.isHidden = false
        } else {
            highlight.isHidden = true
        }
        if p.showsDot, let ms = p.cycleMs {
            let point = l.point(atCycleMs: ms)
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

    private static func path(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        guard let first = points.first else { return p }
        p.move(to: first)
        for point in points.dropFirst() { p.addLine(to: point) }
        return p
    }
}

struct BreathCurveRepresentable: UIViewRepresentable {
    let view: BreathCurveView
    func makeUIView(context: Context) -> BreathCurveView { view }
    func updateUIView(_ uiView: BreathCurveView, context: Context) {}
}
#endif
