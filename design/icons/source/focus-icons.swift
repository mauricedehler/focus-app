// FOCUS icon sources (V7.3.1). Editable vector source of the custom symbols: each icon is drawn on a 24-unit grid with
// round 2.1-unit strokes (R2 design), converted to filled outlines (custom SF Symbols need fills) and written as an
// SF Symbols template (Regular-M; Xcode derives the other weights/scales by scaling, no interpolation).
// Run: swift design/icons/source/focus-icons.swift <out-dir>
import CoreGraphics
import Foundation

let stroke: CGFloat = 2.1
func line(_ pts: [CGPoint]) -> CGPath { let p = CGMutablePath(); p.addLines(between: pts); return p }
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
func outline(_ p: CGPath) -> CGPath { p.copy(strokingWithWidth: stroke, lineCap: .round, lineJoin: .round, miterLimit: 4) }
func disc(_ c: CGPoint, _ r: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r), transform: nil) }

/// Präzise Sakkaden R2 (polished): two fixation targets, a quick targeted jump – the arc ends in a solid arrowhead that
/// points clearly at the filled target, with a visible gap before it.
func saccades() -> [CGPath] {
    let arc = CGMutablePath(); arc.move(to: P(6.2, 11.6)); arc.addQuadCurve(to: P(16.2, 9.6), control: P(11.4, 3.2))
    let head = CGMutablePath()                                     // tip at the end of the arc's tangent, filled
    head.addLines(between: [P(18.9, 12.6), P(13.9, 10.7), P(17.9, 7.3)]); head.closeSubpath()
    return [outline(CGPath(ellipseIn: CGRect(x: 1.8, y: 12.4, width: 5.6, height: 5.6), transform: nil)), disc(P(19.6, 16.6), 2.6),
            outline(arc), head, head.copy(strokingWithWidth: 1.0, lineCap: .round, lineJoin: .round, miterLimit: 4)]
}

/// Konvergenz & Divergenz R2: two eyes, visual axes converging on a near target; the far direction above.
func convergence() -> [CGPath] {
    func eye(_ c: CGPoint) -> CGPath { outline(CGPath(ellipseIn: CGRect(x: c.x - 2.5, y: c.y - 2.5, width: 5, height: 5), transform: nil)) }
    return [eye(P(5.5, 18.2)), eye(P(18.5, 18.2)), outline(line([P(6.9, 15.7), P(10.8, 9.9)])), outline(line([P(17.1, 15.7), P(13.2, 9.9)])),
            disc(P(12, 7.9), 2.3), outline(line([P(12, 3.4), P(12, 3.5)]))]
}

/// Peripheres Sehen & Tippen R2: fixation cross in the centre, dashed visual field, a stimulus at the edge.
func peripheral() -> [CGPath] {
    let field = CGPath(ellipseIn: CGRect(x: 3.2, y: 3.2, width: 17.6, height: 17.6), transform: nil)
        .copy(dashingWithPhase: 0, lengths: [3.1, 2.6])
    return [outline(field), outline(line([P(12, 9), P(12, 15)])), outline(line([P(9, 12), P(15, 12)])), disc(P(18.6, 5.4), 2.6)]
}

/// Unendlicher Daumen-Kreis R2 (polished): a lying figure eight with a target moving along it – the line is cut out
/// around the target (clear gap), so the dot reads on its own at 20 pt without adding weight.
func pursuit() -> [CGPath] {
    let eight = CGMutablePath(); eight.move(to: P(12, 12))
    eight.addCurve(to: P(2.8, 12), control1: P(9.2, 7.2), control2: P(2.8, 7.2))
    eight.addCurve(to: P(12, 12), control1: P(2.8, 16.8), control2: P(9.2, 16.8))
    eight.addCurve(to: P(21.2, 12), control1: P(14.8, 7.2), control2: P(21.2, 7.2))
    eight.addCurve(to: P(12, 12), control1: P(21.2, 16.8), control2: P(14.8, 16.8))
    let target = P(17.2, 8.5)
    let cut = outline(eight).subtracting(disc(target, 4.0), using: .winding)
    return [cut, disc(target, 2.4)]
}

/// Stroop B: word card (stimulus) above the two answers "passt" ✓ / "Konflikt" ✕.
func stroop() -> [CGPath] {
    let card = CGPath(roundedRect: CGRect(x: 3.4, y: 3.8, width: 17.2, height: 7), cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
    return [outline(card), outline(line([P(7.6, 7.3), P(16.4, 7.3)])),
            outline(line([P(4.8, 17.4), P(6.8, 19.3), P(10, 15.6)])),
            outline(line([P(15.2, 15.5), P(19, 19.3)])), outline(line([P(19, 15.5), P(15.2, 19.3)]))]
}

/// VOR B: head and target joined as one unit, a rotation arrow above (they turn together).
func vor() -> [CGPath] {
    let arc = CGMutablePath(); arc.move(to: P(3.6, 7)); arc.addQuadCurve(to: P(20.4, 7), control: P(12, 1.4))
    return [outline(arc), outline(line([P(17.6, 5.9), P(20.4, 7), P(18.2, 9.2)])),
            outline(CGPath(ellipseIn: CGRect(x: 3.4, y: 10.6, width: 7.4, height: 7.4), transform: nil)),
            outline(line([P(10.8, 14.3), P(15.4, 14.3)])), disc(P(18, 14.3), 2.5)]
}

/// Blickstabilisation (VOR × 1): a stationary target above the head; the head turns between the two side arrows while
/// the target stays still.
func stabilization() -> [CGPath] {
    let head = CGPath(ellipseIn: CGRect(x: 7.6, y: 11.2, width: 8.8, height: 8.8), transform: nil)
    return [disc(P(12, 4.4), 2.6), outline(head), outline(line([P(12, 11.2), P(12, 9.6)])),
            outline(line([P(5, 12.6), P(2.6, 15.6), P(5, 18.6)])), outline(line([P(19, 12.6), P(21.4, 15.6), P(19, 18.6)]))]
}

/// Zungen-Kreis: closed lips (outline with the lip line) and a circular arrow around them – the tongue tip circles in
/// the oral vestibule.
func tongue() -> [CGPath] {
    let lips = CGPath(ellipseIn: CGRect(x: 6.2, y: 9.4, width: 11.6, height: 6.4), transform: nil)
    let arc = CGMutablePath(); arc.addArc(center: P(12, 12.6), radius: 9.2, startAngle: .pi * 1.15, endAngle: .pi * 2.75, clockwise: false)
    let end = P(12 + 9.2 * cos(.pi * 2.75), 12.6 + 9.2 * sin(.pi * 2.75))
    return [outline(lips), outline(line([P(8.4, 12.6), P(15.6, 12.6)])), outline(arc),
            outline(line([P(end.x - 0.6, end.y - 2.9), end, P(end.x + 2.5, end.y - 1.4)]))]
}

/// Anti-Sakkaden: a rotating target on the left (ring with rotation tick), the centre point and the arrow to the still
/// target on the right.
func antiSaccade() -> [CGPath] {
    let arc = CGMutablePath(); arc.addArc(center: P(5, 12), radius: 3.6, startAngle: .pi * 1.25, endAngle: .pi * 2.6, clockwise: false)
    return [outline(arc), disc(P(5, 12), 1.1), disc(P(11.2, 12), 1.7),
            outline(line([P(13.8, 12), P(16.4, 12)])), outline(line([P(15.0, 10.4), P(16.6, 12), P(15.0, 13.6)])),
            outline(CGPath(ellipseIn: CGRect(x: 18.2, y: 9.8, width: 4.4, height: 4.4), transform: nil))]
}

/// Neuro Ball Control: an open, slightly cupped hand, the ball above it and a dashed flight arc from the hand up to the
/// ball (low, controlled throw).
func ballControl() -> [CGPath] {
    let hand = CGMutablePath(); hand.move(to: P(4.2, 15.4)); hand.addQuadCurve(to: P(19.8, 15.4), control: P(12, 22.6))
    let arc = CGMutablePath(); arc.move(to: P(18.4, 12.6)); arc.addQuadCurve(to: P(15.4, 5.4), control: P(19.6, 7.2))
    return [outline(hand), disc(P(11.4, 6.4), 2.8), outline(arc.copy(dashingWithPhase: 0, lengths: [1.6, 2.4])),
            outline(line([P(12, 18.8), P(12, 21.2)]))]
}

/// Thumb–Pinky Switch: two upright fists side by side; the left one with the little finger out (outer side), the right one
/// with the thumb out (inner side) – position A.
func thumbPinky() -> [CGPath] {
    func fist(_ x: CGFloat) -> CGPath {
        outline(CGPath(roundedRect: CGRect(x: x, y: 11, width: 8.4, height: 10), cornerWidth: 2.6, cornerHeight: 2.6, transform: nil))
    }
    return [fist(2.4), fist(13.2), outline(line([P(4.2, 10.2), P(4.2, 3.6)])), outline(line([P(13.8, 13.6), P(12.4, 6.2)]))]
}

func union(_ parts: [CGPath]) -> CGPath { parts.dropFirst().reduce(parts[0]) { $0.union($1, using: .winding) } }

func svgPath(_ path: CGPath, scale s: CGFloat, dx: CGFloat, dy: CGFloat) -> String {
    var d = ""
    func f(_ p: CGPoint) -> String { String(format: "%.3f %.3f", p.x * s + dx, p.y * s + dy) }
    path.applyWithBlock { e in
        let pts = e.pointee.points
        switch e.pointee.type {
        case .moveToPoint: d += "M\(f(pts[0]))"
        case .addLineToPoint: d += "L\(f(pts[0]))"
        case .addQuadCurveToPoint: d += "Q\(f(pts[0])) \(f(pts[1]))"
        case .addCurveToPoint: d += "C\(f(pts[0])) \(f(pts[1])) \(f(pts[2]))"
        case .closeSubpath: d += "Z"
        @unknown default: break
        }
    }
    return d
}

// Template geometry (SF Symbols template, units = points at 100 pt): baseline M at y 1126, cap height 70.46.
// The 24-unit box is scaled to 125 units (≈ 1.25 × the point size – optically equal to the SF symbols in the tile) and
// centred on the cap height.
let scale: CGFloat = 5.2, leftMargin: CGFloat = 1391, baselineM: CGFloat = 1126, capM: CGFloat = 1055.54
let top = (baselineM + capM) / 2 - 12 * scale

func template(_ name: String, _ parts: [CGPath]) -> String {
    let d = svgPath(union(parts), scale: scale, dx: 0, dy: top - baselineM)
    return """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">
    <svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">
     <!-- FOCUS custom symbol \(name) – generated by design/icons/source/focus-icons.swift, do not edit by hand -->
     <g id="Notes"><text x="263" y="292">Template v.4.0</text><text x="263" y="322">\(name)</text></g>
     <g id="Guides">
      <line id="Baseline-S" x1="263" x2="3036" y1="696" y2="696" stroke="#27AAE1"/>
      <line id="Capline-S" x1="263" x2="3036" y1="625.541" y2="625.541" stroke="#27AAE1"/>
      <line id="Baseline-M" x1="263" x2="3036" y1="1126" y2="1126" stroke="#27AAE1"/>
      <line id="Capline-M" x1="263" x2="3036" y1="1055.54" y2="1055.54" stroke="#27AAE1"/>
      <line id="Baseline-L" x1="263" x2="3036" y1="1556" y2="1556" stroke="#27AAE1"/>
      <line id="Capline-L" x1="263" x2="3036" y1="1485.54" y2="1485.54" stroke="#27AAE1"/>
      <line id="left-margin-Regular-M" x1="\(leftMargin)" x2="\(leftMargin)" y1="1030.79" y2="1150.12" stroke="#00AEEF"/>
      <line id="right-margin-Regular-M" x1="\(leftMargin + 24 * scale)" x2="\(leftMargin + 24 * scale)" y1="1030.79" y2="1150.12" stroke="#00AEEF"/>
     </g>
     <g id="Symbols">
      <g id="Regular-M" transform="matrix(1 0 0 1 \(leftMargin) \(baselineM))">
       <path d="\(d)"/>
      </g>
     </g>
    </svg>
    """
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
for (name, parts) in [("focus.saccades.jump", saccades()), ("focus.convergence.near", convergence()),
                      ("focus.peripheral.field", peripheral()), ("focus.stroop.conflict", stroop()),
                      ("focus.vor.movingtarget", vor()), ("focus.pursuit.eight", pursuit()),
                      ("focus.vor.stabilization", stabilization()), ("focus.tongue.circle", tongue()),
                      ("focus.antisaccade.opposite", antiSaccade()), ("focus.ball.control", ballControl()),
                      ("focus.thumb.pinky", thumbPinky())] {
    try! template(name, parts).write(to: out.appendingPathComponent("\(name).svg"), atomically: true, encoding: .utf8)
    print("wrote", name)
}
