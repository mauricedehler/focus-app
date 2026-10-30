#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

// V9 premium breathing figures (docs/design/V9_DESIGN_STUDY.md §2a, §12). They develop the existing figures – the breath
// curve of BREATH-001 and the breathing square of BREATH-002 – and draw exactly the same engine-derived presentation
// (`BreathCurvePresentation`, `BoxSquarePresentation`): no clock, no animation and no state of their own beyond the last
// drawn frame, no implicit layer animations, every change set per display frame by `BreathworkSessionController`.
// Reduce Motion: no moving point; the current phase (curve) or side (square) is highlighted instead.
// The spatial look is static per layout (floor, depth echo, glass slab); the soft halo is a wide, faint stroke – no
// real-time blur.

private enum PremiumFigureStyle {
    static let mint = UIColor(FocusColor.accentText)
    static let sage = UIColor(FocusColor.accentPrimary)

    static func shape(_ color: UIColor, width: CGFloat, alpha: CGFloat = 1) -> CAShapeLayer {
        let l = CAShapeLayer()
        l.fillColor = nil
        l.strokeColor = color.withAlphaComponent(alpha).cgColor
        l.lineWidth = width
        l.lineCap = .round
        l.lineJoin = .round
        return l
    }

    static func noActions(_ layers: [CALayer]) {
        for l in layers {
            l.actions = ["position": NSNull(), "path": NSNull(), "hidden": NSNull(), "opacity": NSNull(), "bounds": NSNull(), "frame": NSNull()]
        }
    }

    static func path(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        guard let first = points.first else { return p }
        p.move(to: first)
        for point in points.dropFirst() { p.addLine(to: point) }
        return p
    }

    /// Light point: white core, mint ring, faint radial glow.
    static func makeDot(into layer: CALayer) -> (dot: CALayer, glow: CAGradientLayer) {
        let glow = CAGradientLayer()
        glow.type = .radial
        glow.colors = [mint.withAlphaComponent(0.45).cgColor, mint.withAlphaComponent(0).cgColor]
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        glow.bounds = CGRect(x: 0, y: 0, width: 40, height: 40)
        layer.addSublayer(glow)
        let dot = CALayer()
        dot.bounds = CGRect(x: 0, y: 0, width: 14, height: 14)
        dot.cornerRadius = 7
        dot.borderWidth = 1.2
        dot.borderColor = mint.cgColor
        let core = CALayer()
        core.bounds = CGRect(x: 0, y: 0, width: 9, height: 9)
        core.cornerRadius = 4.5
        core.backgroundColor = UIColor.white.cgColor
        core.position = CGPoint(x: 7, y: 7)
        dot.addSublayer(core)
        layer.addSublayer(dot)
        noActions([glow, dot, core])
        return (dot, glow)
    }
}

/// BREATH-001 · Premium 3D Breathing Wave: the existing breath curve (`BreathCurveLayout` – inhale rises to a first hill,
/// top-up rises a second time, exhale falls over the longer exhale) as a mint light line with a thin bright core, a
/// soft light curtain under the travelled part, a faint depth echo, a receding floor and a quiet reflection.
final class PremiumBreathWaveView: UIView, BreathFigureView {
    let pattern: BreathPattern
    private let floor = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 1, alpha: 0.07)
    private let baseline = PremiumFigureStyle.shape(.white, width: 1, alpha: 0.18)
    private let echo = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 1, alpha: 0.14)
    private let reflection = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 1.5, alpha: 0.08)
    private let dividers = PremiumFigureStyle.shape(.white, width: 1, alpha: 0.12)
    private let track = PremiumFigureStyle.shape(.white, width: 1.5, alpha: 0.22)
    private let curtain = CAGradientLayer()
    private let curtainMask = CAShapeLayer()
    private let halo = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 8, alpha: 0.16)
    private let progress = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 2.6)
    private let core = PremiumFigureStyle.shape(.white, width: 0.9, alpha: 0.75)
    private let highlight = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 3.2)
    private var dot = CALayer()
    private var glow = CAGradientLayer()
    private(set) var curveLayout: BreathCurveLayout?
    private var last: BreathCurvePresentation?

    init(pattern: BreathPattern) {
        self.pattern = pattern
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true                                    // the phase text carries the information
        dividers.lineDashPattern = [3, 4]
        curtain.colors = [PremiumFigureStyle.mint.withAlphaComponent(0.22).cgColor, PremiumFigureStyle.mint.withAlphaComponent(0.02).cgColor]
        curtain.startPoint = CGPoint(x: 0.5, y: 0)
        curtain.endPoint = CGPoint(x: 0.5, y: 1)
        curtain.mask = curtainMask
        for l in [floor, baseline, echo, reflection, dividers, track] as [CALayer] { layer.addSublayer(l) }
        layer.addSublayer(curtain)
        for l in [halo, highlight, progress, core] as [CALayer] { layer.addSublayer(l) }
        (dot, glow) = PremiumFigureStyle.makeDot(into: layer)
        PremiumFigureStyle.noActions([floor, baseline, echo, reflection, dividers, track, curtain, curtainMask, halo, progress, core, highlight])
        for l in [curtain, halo, progress, core, highlight, dot, glow] as [CALayer] { l.isHidden = true }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func render(_ frame: BreathFrame, style: BreathCurvePresentation.Style) {
        draw(BreathCurvePresentation(frame: frame, pattern: pattern, style: style))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Room for the point's glow above the peak, the floor and the reflection below the baseline.
        let rect = bounds.insetBy(dx: 20, dy: 0).inset(by: UIEdgeInsets(top: 28, left: 0, bottom: 52, right: 0))
        guard rect.width > 0, rect.height > 0 else { return }
        let l = BreathCurveLayout(pattern: pattern, rect: rect)
        curveLayout = l
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let base = rect.maxY
        track.path = PremiumFigureStyle.path(l.samples)
        echo.path = PremiumFigureStyle.path(l.samples.map { CGPoint(x: $0.x + 9, y: $0.y - 8) })
        reflection.path = PremiumFigureStyle.path(l.samples.map { CGPoint(x: $0.x, y: base + (base - $0.y) * 0.22) })
        baseline.path = PremiumFigureStyle.path([CGPoint(x: rect.minX, y: base), CGPoint(x: rect.maxX, y: base)])
        let f = CGMutablePath()
        for i in 0...6 {
            let x = rect.minX + rect.width * CGFloat(i) / 6
            f.move(to: CGPoint(x: x, y: base))
            f.addLine(to: CGPoint(x: rect.midX + (x - rect.midX) * 1.3, y: base + 44))
        }
        for j in 1...2 {
            let y = base + CGFloat(j) * 16, spread = 1 + 0.3 * CGFloat(j) / 2
            f.move(to: CGPoint(x: rect.midX - rect.width / 2 * spread, y: y))
            f.addLine(to: CGPoint(x: rect.midX + rect.width / 2 * spread, y: y))
        }
        floor.path = f
        let d = CGMutablePath()
        for phase in [BreathPhase.topUp, .exhale] {
            let x = l.x(atCycleMs: pattern.startMs(phase))
            d.move(to: CGPoint(x: x, y: rect.minY - 6))
            d.addLine(to: CGPoint(x: x, y: base))
        }
        dividers.path = d
        curtain.frame = CGRect(x: 0, y: rect.minY, width: bounds.width, height: base - rect.minY)
        CATransaction.commit()
        if let last { draw(last) }
    }

    private func draw(_ p: BreathCurvePresentation) {
        last = p
        guard let l = curveLayout else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = p.dimmed ? 0.45 : 1
        if let ms = p.progressMs, ms > 0 {
            let points = l.progressPoints(upToCycleMs: ms)
            let path = PremiumFigureStyle.path(points)
            for line in [halo, progress, core] { line.path = path; line.isHidden = false }
            // Light curtain under the travelled part, in the curtain layer's coordinates.
            let top = curtain.frame.minY, base = curtain.frame.maxY
            let c = CGMutablePath()
            if let first = points.first, let lastPoint = points.last {
                c.move(to: CGPoint(x: first.x, y: first.y - top))
                for pt in points.dropFirst() { c.addLine(to: CGPoint(x: pt.x, y: pt.y - top)) }
                c.addLine(to: CGPoint(x: lastPoint.x, y: base - top))
                c.addLine(to: CGPoint(x: first.x, y: base - top))
                c.closeSubpath()
            }
            curtainMask.path = c
            curtain.isHidden = false
        } else {
            for line in [halo, progress, core] { line.isHidden = true }
            curtain.isHidden = true
        }
        if let phase = p.highlightedPhase {
            highlight.path = PremiumFigureStyle.path(l.points(of: phase))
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
}

/// BREATH-002 · Premium 3D Breathing Square: the existing square and motion (`BoxSquarePresentation`: clockwise from
/// the bottom left – inhale up the left side, hold along the top, exhale down the right side, hold back along the
/// bottom) on a shallow glass slab: a faint face, a back plane joined at the corners, the current side as a mint light
/// edge, finished sides faint, skipped 0-s holds dashed, corner marks where each phase begins and the four side names
/// outside the square (the current one bold). Sage/mint green only – no gold (gold belongs to BREATH-001's history).
final class PremiumBoxSquareView: UIView, BreathFigureView {
    private let pattern: BoxPattern
    private let face = CAGradientLayer()
    private let faceMask = CAShapeLayer()
    private let back = PremiumFigureStyle.shape(.white, width: 1, alpha: 0.10)
    private let joins = PremiumFigureStyle.shape(.white, width: 1, alpha: 0.10)
    private let track = PremiumFigureStyle.shape(.white, width: 1.5, alpha: 0.28)
    private let skipped = PremiumFigureStyle.shape(.white, width: 1, alpha: 0.18)
    private let completed = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 1.5, alpha: 0.45)
    private let halo = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 8, alpha: 0.18)
    private let current = PremiumFigureStyle.shape(PremiumFigureStyle.mint, width: 2.6)
    private let currentCore = PremiumFigureStyle.shape(.white, width: 0.9, alpha: 0.7)
    private let corners = CAShapeLayer()
    private var dot = CALayer()
    private var glow = CAGradientLayer()
    private var labels: [BreathPhase: UILabel] = [:]
    private var square: CGRect = .zero
    private var last: BoxSquarePresentation?

    init(pattern: BoxPattern) {
        self.pattern = pattern
        super.init(frame: .zero)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true                                    // phase and countdown text carry the information
        face.colors = [PremiumFigureStyle.mint.withAlphaComponent(0.08).cgColor, UIColor.white.withAlphaComponent(0.02).cgColor]
        face.startPoint = CGPoint(x: 0, y: 0)
        face.endPoint = CGPoint(x: 1, y: 1)
        face.mask = faceMask
        layer.addSublayer(face)
        skipped.lineDashPattern = [2, 5]
        corners.fillColor = UIColor.white.withAlphaComponent(0.45).cgColor
        for l in [back, joins, track, skipped, completed, halo, current, currentCore, corners] as [CALayer] { layer.addSublayer(l) }
        (dot, glow) = PremiumFigureStyle.makeDot(into: layer)
        PremiumFigureStyle.noActions([face, faceMask, back, joins, track, skipped, completed, halo, current, currentCore, corners])
        for l in [halo, current, currentCore, dot, glow] as [CALayer] { l.isHidden = true }
        for phase in BoxBreathing.allPhases {
            let label = UILabel()
            label.text = BoxBreathingTexts.phaseName(phase)
            label.adjustsFontForContentSizeCategory = false                  // capped: the names sit beside the square
            label.textColor = UIColor.white.withAlphaComponent(0.55)
            label.font = .systemFont(ofSize: 12)
            label.textAlignment = .center
            // Sized once for the bold (current) weight, so switching the weight never truncates the name.
            let bold = (label.text ?? "").size(withAttributes: [.font: UIFont.systemFont(ofSize: 12, weight: .bold)])
            label.bounds = CGRect(x: 0, y: 0, width: ceil(bold.width) + 2, height: ceil(bold.height))
            addSubview(label)
            labels[phase] = label
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The square: centred, room around it for the depth offset and the side names.
    static func squareRect(in bounds: CGRect) -> CGRect {
        let side = max(0, min(bounds.width, bounds.height) - 64)
        return CGRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2 + 4, width: side, height: side)
    }

    func viewPoint(_ p: CGPoint) -> CGPoint { CGPoint(x: square.minX + p.x * square.width, y: square.minY + p.y * square.height) }

    override func layoutSubviews() {
        super.layoutSubviews()
        square = Self.squareRect(in: bounds)
        guard square.width > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let backRect = square.offsetBy(dx: 10, dy: -10)
        face.frame = bounds
        faceMask.path = UIBezierPath(roundedRect: square, cornerRadius: 4).cgPath
        back.path = UIBezierPath(roundedRect: backRect, cornerRadius: 4).cgPath
        let j = CGMutablePath(), c = CGMutablePath()
        for unit in [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)] {
            let p = viewPoint(unit)
            j.move(to: p)
            j.addLine(to: CGPoint(x: p.x + 10, y: p.y - 10))
            c.addEllipse(in: CGRect(x: p.x - 2.5, y: p.y - 2.5, width: 5, height: 5))
        }
        joins.path = j
        corners.path = c
        CATransaction.commit()
        placeLabels()
        if let last { draw(last) }
    }

    private func placeLabels() {
        for (phase, label) in labels {
            let s = BoxSquarePresentation.side(phase)
            let mid = viewPoint(CGPoint(x: (s.from.x + s.to.x) / 2, y: (s.from.y + s.to.y) / 2))
            let gap: CGFloat = 16
            switch phase {
            case .inhale, .topUp:
                label.transform = CGAffineTransform(rotationAngle: -.pi / 2)
                label.center = CGPoint(x: mid.x - gap, y: mid.y)
            case .exhale:
                label.transform = CGAffineTransform(rotationAngle: .pi / 2)
                label.center = CGPoint(x: mid.x + gap, y: mid.y)
            case .holdFull:
                label.transform = .identity
                label.center = CGPoint(x: mid.x, y: mid.y - gap - 4)
            case .holdEmpty:
                label.transform = .identity
                label.center = CGPoint(x: mid.x, y: mid.y + gap)
            }
        }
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
        track.path = sidesPath(Set(BoxBreathing.allPhases).subtracting(p.skippedSides))
        completed.path = sidesPath(p.completedSides)
        if let side = p.highlightedSide {
            let s = BoxSquarePresentation.side(side)
            let path = UIBezierPath()
            path.move(to: viewPoint(s.from))
            // Animated: the travelled part of the current side up to the point; Reduce Motion: the whole side.
            path.addLine(to: viewPoint(p.dot ?? s.to))
            for l in [halo, current, currentCore] { l.path = path.cgPath; l.isHidden = false }
        } else {
            for l in [halo, current, currentCore] { l.isHidden = true }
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
        for (phase, label) in labels {
            let isCurrent = phase == p.highlightedSide
            label.font = .systemFont(ofSize: 12, weight: isCurrent ? .bold : .regular)
            label.textColor = isCurrent ? PremiumFigureStyle.mint : UIColor.white.withAlphaComponent(p.skippedSides.contains(phase) ? 0.3 : 0.55)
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

/// Any breathing figure (curve, square or their premium versions) in SwiftUI.
struct BreathFigureRepresentable: UIViewRepresentable {
    let view: BreathFigureView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif
