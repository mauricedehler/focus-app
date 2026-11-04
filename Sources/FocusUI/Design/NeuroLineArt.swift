#if canImport(UIKit)
import SwiftUI
import UIKit
import AVFoundation
import FocusCore

// Scientific line art for the neuro drills (Neuro Design V3, interim solution for larger illustrations).
// Drawn in a fixed design space and scaled to fit; every line has the same 1 pt width regardless of size. Depth comes
// from three line intensities, very faint shaded surfaces and one soft light from the top left – no glow effects.
// No region of the brain is ever highlighted as "active": the drawings show anatomy and gaze geometry only.
//
// Replacing with renderings later (see docs/neuro-hero-assets.md), no code change needed:
// - `neuro-<visual>.png`        replaces the line art wherever `NeuroIllustration` is used (cards, steps)
// - `neuro-<visual>-hero.png`   replaces the hero composition (`NeuroHero`: introduction, Today's Focus)
// - `neuro-<visual>-motion.mov` (HEVC with alpha) replaces a step demonstration (`NeuroMotionClip`)
// Put the files into `Sources/FocusUI/Resources/`.

enum NeuroVisual: String, CaseIterable {
    case saccades, convergence, peripheral, brain
    /// Instruction visuals: device in landscape at reading distance; thumbs as targets (optionally with distance).
    case deviceLandscape, thumbs, thumbsDistance
    /// Peripheral vision: phone with central cross and an edge target; fixation cross with the visual field only;
    /// a target with its three-second time window (`PeripheralDisplayConfiguration.targetTimeoutSeconds`).
    case peripheralDevice, fixationField, peripheralTimeout
    /// Peripheral tapping: side view (upright posture, gaze to the wall point); top views of head, visual field and
    /// hands (finger movement at the field edge; index finger to the nose and back, left then right).
    case wallFixation, handsField, handsToNose
    /// Stroop-Klatschen: phone with a conflict word and the two answer buttons (hero); the two examples MATCH / KONFLIKT
    /// with the correct button highlighted; the device standing in front with two hands for the clap rule.
    case stroop, stroopExamples, stroopClap
    /// Stroop Classic / Movement: the device with one conflict word (no answer buttons – the colour is named, not tapped)
    /// and a speech mark for "name the ink"; Movement adds a seated figure lifting one knee.
    case stroopNaming, stroopMovement
    /// VOR-Unterdrückung: top view of head, trunk and phone turning together (gaze line to the dot fixed); the same with
    /// the hands and thumb in front of the face.
    case vor, vorThumb
    /// Unendlicher Daumen-Kreis: the lying figure eight with the moving dot (display); the thumb drawing it (real world).
    case infinity, infinityThumb
    /// Smooth Pursuit 2.0: the oval of Variable Speed Tracking (closer dashes where the target is slow), the smooth
    /// Lissajous 2:3 path of Directional Tracking, and Real-World Pursuit – a thumb on a gentle open arc (no fixed figure).
    case pursuitOval, pursuitDirectional, pursuitRealWorld
    /// Near-Far Focus: side view of an eye, a pen at about arm's length (near) and a distant object (far), the two gaze
    /// lines (solid to the active target, dashed to the other).
    case nearFar
    /// Blickstabilisation (VOR × 1): top view of the head turning left / right while the target stays still – the phone
    /// on a stand (display) or the still thumb (real world); side view of the head nodding with the target ahead.
    case gazeStab, gazeStabThumb, gazeStabNod
    /// Zungen-Kreis (schematic pictogram, no anatomical rendering): frontal view of the mouth with lips, the two tooth
    /// rows slightly apart and the oral vestibule between them as the circle path; the tongue tip on the path with the
    /// direction (clockwise / counter-clockwise); the same with a stationary real-world point for the fixation phases.
    case tongueCircle, tongueCircleReverse, tongueFixation
    /// Anti-Sakkaden: centre point, the left target rotating (cue) and the gaze arrow to the still right target; the
    /// real-world version with two fingers held by a partner.
    case antiSaccade, antiSaccadeFingers
    /// Neuro Ball Control (pictograms, no measurement): one open hand with the ball on a low vertical path (right / left
    /// hand); two hands with the ball on a low arc between them (cross-hand); a head in side view – the visible eye is the
    /// covered one (eye patch with strap, marked "L" / "R"), the profile faces so that the covered side faces the viewer –
    /// with a low throw in front; a standing figure on one leg (frontal: the person's right leg is on the viewer's left)
    /// with a support in reach; the cross-hand arc with the side view of the covered left eye; the seven parts of the
    /// complete session as a row of tiles (width = duration).
    case ballTracking, ballCrossBody, ballEyePatchLeft, ballEyePatchRight, ballOneLeg, ballEyePatchCross, ballCompleteSession
    /// Thumb–Pinky Switch (pictogram, the user's own view): two upright fists side by side in front of the chest, palms
    /// towards the user, touching at the thumb side; index, middle and ring finger curled. Position A: left little finger
    /// and right thumb out; position B: left thumb and right little finger out; the pair A ⇄ B for the switch.
    case thumbPinkyA, thumbPinkyB, thumbPinkySwitch
    /// Physiologischer Seufzer: one cycle of the modelled breath curve (hero); the same curve with one phase highlighted
    /// (instructions). Drawn from `BreathCurve` – a modelled guide, never a measurement.
    case breathCurve, breathInhale, breathTopUp, breathExhale
    /// Box Breathing (BREATH-002, static preview): the breathing square – left side up = inhale, top = hold after the
    /// inhale, right side down = exhale, bottom = hold after the exhale (hero; one side highlighted for the instructions).
    /// The side lengths never stand for durations; the session animation follows later (B3).
    case boxSquare, boxInhale, boxHoldFull, boxExhale, boxHoldEmpty
    /// Box Breathing, Science Layer hero only: the same square, small and in the top right, so the title block bottom
    /// left stays free (the shared hero geometry is unchanged).
    case boxSquareCompact
}

enum NeuroAsset {
    static func image(_ visual: NeuroVisual, _ suffix: String = "") -> UIImage? {
        UIImage(named: "neuro-\(visual.rawValue)\(suffix)", in: .module, with: nil)
    }

    /// A1 Home hero (docs/design/FOCUS_V5_ASSETS.md): the anatomical brain rendering of the Today's Focus card.
    /// DEBUG only: `FOCUS_QC_HERO_IMAGE=<file path>` previews a candidate rendering from disk without bundling it.
    static var homeHero: UIImage? {
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["FOCUS_QC_HERO_IMAGE"], let candidate = UIImage(contentsOfFile: path) {
            return candidate
        }
        #endif
        return UIImage(named: "neuro-home-hero", in: .module, with: nil)
    }

    static func motionURL(_ visual: NeuroVisual) -> URL? {
        for ext in ["mov", "mp4"] {
            if let url = Bundle.module.url(forResource: "neuro-\(visual.rawValue)-motion", withExtension: ext) { return url }
        }
        return nil
    }
}

struct NeuroIllustration: View {
    let visual: NeuroVisual
    var tint: Color = FocusColor.accentPrimary
    /// Saccades only: which of the two stationary targets is currently fixated (0 = left, 1 = right).
    var fixatedTarget: Int = 0
    /// Demonstration state of the other visuals (convergence: near-point stage 0…2; peripheral: target position 0…3).
    var demoStep: Int = 0

    var body: some View {
        Group {
            if let asset = NeuroAsset.image(visual) {
                Image(uiImage: asset).resizable().interpolation(.high).scaledToFit()
            } else {
                NeuroLineArtCanvas(visual: visual, tint: tint, fixatedTarget: fixatedTarget, demoStep: demoStep)
                    .aspectRatio(NeuroLineArtCanvas.designSize(visual).width / NeuroLineArtCanvas.designSize(visual).height,
                                 contentMode: .fit)
            }
        }
        .accessibilityHidden(true)
    }
}

/// BREATH-002 static breathing square (B2 preview): one side highlighted (or none) and the holds of 0 s – not part of
/// the chosen pattern – drawn faint and dashed. Sage Green, no gold; no animation (the session figure follows in B3).
struct BoxSquareFigure: View {
    var highlight: BreathPhase? = nil
    var skipped: Set<BreathPhase> = []

    static func visual(_ phase: BreathPhase?) -> NeuroVisual {
        switch phase {
        case .inhale: .boxInhale
        case .holdFull: .boxHoldFull
        case .exhale: .boxExhale
        case .holdEmpty: .boxHoldEmpty
        case .topUp, nil: .boxSquare
        }
    }

    var body: some View {
        let visual = Self.visual(highlight)
        NeuroLineArtCanvas(visual: visual, tint: FocusColor.accentPrimary, skippedPhases: skipped)
            .aspectRatio(NeuroLineArtCanvas.designSize(visual).width / NeuroLineArtCanvas.designSize(visual).height, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// Tab-bar icon of the Training area: the anatomical lateral view reduced to its essentials (outline, lateral
/// fissure, central sulcus, cerebellum, brainstem). Same visual weight as the light SF Symbols next to it; the colour
/// comes from `foregroundStyle` (grey inactive, green active).
struct NeuroTabGlyph: View {
    /// Marker used by the tab bar instead of an SF Symbol name.
    static let name = "neuro.lateral"
    var lineWidth: CGFloat = 1.3

    var body: some View {
        Canvas { context, size in
            let d = CGSize(width: 200, height: 150)
            let s = min(size.width / d.width, size.height / d.height)
            let t = CGAffineTransform(translationX: (size.width - d.width * s) / 2, y: (size.height - d.height * s) / 2).scaledBy(x: s, y: s)
            let style = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            context.stroke(Self.outline.applying(t), with: .foreground, style: style)
            context.stroke(Self.details.applying(t), with: .foreground, style: StrokeStyle(lineWidth: lineWidth * 0.85, lineCap: .round))
        }
        .accessibilityHidden(true)
    }

    static let outline = Path { p in
        p.move(to: CGPoint(x: 22, y: 78))
        p.addCurve(to: CGPoint(x: 62, y: 22), control1: CGPoint(x: 18, y: 50), control2: CGPoint(x: 36, y: 28))
        p.addCurve(to: CGPoint(x: 132, y: 17), control1: CGPoint(x: 86, y: 14), control2: CGPoint(x: 110, y: 11))
        p.addCurve(to: CGPoint(x: 178, y: 60), control1: CGPoint(x: 157, y: 23), control2: CGPoint(x: 176, y: 40))
        p.addCurve(to: CGPoint(x: 176, y: 90), control1: CGPoint(x: 181, y: 72), control2: CGPoint(x: 180, y: 84))
        p.addCurve(to: CGPoint(x: 128, y: 104), control1: CGPoint(x: 168, y: 100), control2: CGPoint(x: 146, y: 104))
        p.addCurve(to: CGPoint(x: 64, y: 112), control1: CGPoint(x: 104, y: 106), control2: CGPoint(x: 82, y: 118))
        p.addCurve(to: CGPoint(x: 50, y: 92), control1: CGPoint(x: 52, y: 108), control2: CGPoint(x: 46, y: 100))
        p.addCurve(to: CGPoint(x: 28, y: 94), control1: CGPoint(x: 42, y: 90), control2: CGPoint(x: 34, y: 96))
        p.addCurve(to: CGPoint(x: 22, y: 78), control1: CGPoint(x: 23, y: 91), control2: CGPoint(x: 20, y: 84))
        // Cerebellum
        p.move(to: CGPoint(x: 130, y: 104))
        p.addCurve(to: CGPoint(x: 174, y: 96), control1: CGPoint(x: 136, y: 128), control2: CGPoint(x: 172, y: 126))
        // Brainstem
        p.move(to: CGPoint(x: 122, y: 106))
        p.addCurve(to: CGPoint(x: 118, y: 140), control1: CGPoint(x: 124, y: 118), control2: CGPoint(x: 118, y: 128))
    }

    static let details = Path { p in
        // Lateral fissure and central sulcus only – more lines would blur at icon size.
        p.move(to: CGPoint(x: 54, y: 90))
        p.addCurve(to: CGPoint(x: 120, y: 70), control1: CGPoint(x: 76, y: 84), control2: CGPoint(x: 96, y: 74))
        p.move(to: CGPoint(x: 106, y: 17))
        p.addCurve(to: CGPoint(x: 98, y: 72), control1: CGPoint(x: 112, y: 36), control2: CGPoint(x: 94, y: 50))
    }
}

/// Hero composition (introduction, Today's Focus): a rendered hero asset if present, otherwise the line art on a softly
/// lit backdrop (light from the top left, faint vignette). Static.
struct NeuroHero: View {
    let visual: NeuroVisual
    var height: CGFloat = 180

    var body: some View {
        ZStack {
            if let asset = NeuroAsset.image(visual, "-hero") {
                Image(uiImage: asset).resizable().interpolation(.high).scaledToFill()
            } else {
                NeuroHeroBackdrop()
                NeuroIllustration(visual: visual).padding(.horizontal, 28).padding(.vertical, 22)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Soft studio light for hero areas: radial light from the top left in the brand green, faint bottom vignette.
struct NeuroHeroBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [FocusColor.stageTop, FocusColor.stageBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.13), .clear], center: UnitPoint(x: 0.2, y: 0.1),
                           startRadius: 0, endRadius: 260)
            LinearGradient(colors: [.clear, Color.black.opacity(0.35)], startPoint: .center, endPoint: .bottom)
        }
    }
}

/// Plays a rendered motion clip once (muted, no controls); the caller swaps in the line-art demo if none exists.
struct NeuroMotionClip: UIViewRepresentable {
    let url: URL
    let replay: Int

    func makeUIView(context: Context) -> PlayerView { PlayerView(url: url) }
    func updateUIView(_ view: PlayerView, context: Context) { view.play(token: replay) }

    final class PlayerView: UIView {
        private let player: AVPlayer
        private var token = -1
        override static var layerClass: AnyClass { AVPlayerLayer.self }

        init(url: URL) {
            player = AVPlayer(url: url)
            player.isMuted = true
            super.init(frame: .zero)
            (layer as? AVPlayerLayer)?.player = player
            (layer as? AVPlayerLayer)?.videoGravity = .resizeAspect
            backgroundColor = .clear
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        func play(token: Int) {
            guard token != self.token else { return }
            self.token = token
            player.seek(to: .zero)
            player.play()
        }
    }
}

/// The line drawings. Pure drawing, no state, no animation of its own.
struct NeuroLineArtCanvas: View {
    let visual: NeuroVisual
    let tint: Color
    var fixatedTarget: Int = 0
    var demoStep: Int = 0
    /// Box square only: phases of 0 s (not part of the chosen pattern) are drawn faint and dashed.
    var skippedPhases: Set<BreathPhase> = []

    nonisolated static let lineWidth: CGFloat = 1

    static func designSize(_ v: NeuroVisual) -> CGSize {
        switch v {
        case .brain: CGSize(width: 200, height: 150)
        default: CGSize(width: 280, height: 140)
        }
    }

    var body: some View {
        Canvas { context, size in
            let d = Self.designSize(visual)
            let s = min(size.width / d.width, size.height / d.height)
            let origin = CGPoint(x: (size.width - d.width * s) / 2, y: (size.height - d.height * s) / 2)
            let t = CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: s, y: s)
            let pen = Pen(context: context, transform: t, scale: s, tint: tint)
            switch visual {
            case .saccades: drawSaccades(pen)
            case .convergence: drawConvergence(pen)
            case .peripheral: drawPeripheral(pen, showsTarget: true)
            case .brain: drawBrain(pen)
            case .deviceLandscape: drawDevice(pen)
            case .thumbs: drawThumbs(pen, distance: false)
            case .thumbsDistance: drawThumbs(pen, distance: true)
            case .peripheralDevice: drawPeripheralDevice(pen)
            case .fixationField: drawPeripheral(pen, showsTarget: false)
            case .peripheralTimeout: drawTimeout(pen)
            case .wallFixation: drawWallFixation(pen)
            case .handsField: drawHands(pen, stage: -1)
            case .handsToNose: drawHands(pen, stage: demoStep)
            case .stroop: drawStroopPhone(pen, center: CGPoint(x: 140, y: 70), word: .red, ink: .blue, highlight: nil, decor: true)
            case .stroopExamples:
                drawStroopPhone(pen, center: CGPoint(x: 80, y: 70), word: .red, ink: .red, highlight: .match, decor: false)
                drawStroopPhone(pen, center: CGPoint(x: 200, y: 70), word: .red, ink: .blue, highlight: .conflict, decor: false)
            case .stroopClap: drawStroopClap(pen)
            case .stroopNaming: drawStroopNaming(pen, movement: false)
            case .stroopMovement: drawStroopNaming(pen, movement: true)
            case .vor: drawVOR(pen, thumb: false)
            case .vorThumb: drawVOR(pen, thumb: true)
            case .infinity: drawInfinity(pen, thumb: false)
            case .pursuitOval: drawPursuitPath(pen, directional: false)
            case .pursuitDirectional: drawPursuitPath(pen, directional: true)
            case .pursuitRealWorld: drawPursuitRealWorld(pen)
            case .nearFar: drawNearFar(pen)
            case .infinityThumb: drawInfinity(pen, thumb: true)
            case .gazeStab: drawGazeStab(pen, thumb: false)
            case .gazeStabThumb: drawGazeStab(pen, thumb: true)
            case .gazeStabNod: drawGazeStabNod(pen)
            case .tongueCircle: drawTongue(pen, clockwise: true, fixation: false)
            case .tongueCircleReverse: drawTongue(pen, clockwise: false, fixation: false)
            case .tongueFixation: drawTongue(pen, clockwise: true, fixation: true)
            case .antiSaccade: drawAntiSaccade(pen, fingers: false)
            case .antiSaccadeFingers: drawAntiSaccade(pen, fingers: true)
            case .ballTracking: drawBall(pen, cross: false)
            case .ballCrossBody: drawBall(pen, cross: true)
            case .ballEyePatchLeft: drawBallEyePatch(pen, covered: .left, cross: false)
            case .ballEyePatchRight: drawBallEyePatch(pen, covered: .right, cross: false)
            case .ballOneLeg: drawBallOneLeg(pen)
            case .ballEyePatchCross: drawBallEyePatch(pen, covered: .left, cross: true)
            case .ballCompleteSession: drawBallSession(pen)
            case .thumbPinkyA: drawThumbPinky(pen, position: .a, label: true)
            case .thumbPinkyB: drawThumbPinky(pen, position: .b, label: true)
            case .thumbPinkySwitch: drawThumbPinkySwitch(pen)
            case .breathCurve: drawBreath(pen, highlight: nil)
            case .breathInhale: drawBreath(pen, highlight: .inhale)
            case .breathTopUp: drawBreath(pen, highlight: .topUp)
            case .breathExhale: drawBreath(pen, highlight: .exhale)
            case .boxSquare: drawBoxSquare(pen, highlight: nil)
            case .boxInhale: drawBoxSquare(pen, highlight: .inhale)
            case .boxHoldFull: drawBoxSquare(pen, highlight: .holdFull)
            case .boxExhale: drawBoxSquare(pen, highlight: .exhale)
            case .boxHoldEmpty: drawBoxSquare(pen, highlight: .holdEmpty)
            case .boxSquareCompact: drawBoxSquare(pen, highlight: nil, corners: Self.boxCornersCompact)
            }
        }
    }

    /// Draws design-space paths with a constant on-screen line width and a faint glow for key points.
    struct Pen {
        let context: GraphicsContext
        let transform: CGAffineTransform
        let scale: CGFloat
        let tint: Color

        func stroke(_ path: Path, opacity: Double = 1, dash: [CGFloat] = []) {
            context.stroke(path.applying(transform), with: .color(tint.opacity(opacity)),
                           style: StrokeStyle(lineWidth: NeuroLineArtCanvas.lineWidth, lineCap: .round, lineJoin: .round, dash: dash))
        }

        func fill(_ path: Path, opacity: Double = 1) {
            context.fill(path.applying(transform), with: .color(tint.opacity(opacity)))
        }

        /// Very soft light behind a point (subtle, static).
        func glow(at p: CGPoint, radius: CGFloat, opacity: Double = 0.18) {
            let c = p.applying(transform), r = radius * scale
            context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                         with: .radialGradient(Gradient(colors: [tint.opacity(opacity), tint.opacity(0)]),
                                               center: c, startRadius: 0, endRadius: r))
        }

        /// Very faint surface shading (light from the top left) to give the drawing depth.
        func shade(_ path: Path, opacity: Double = 0.08) {
            let p = path.applying(transform), b = p.boundingRect
            context.fill(p, with: .linearGradient(Gradient(colors: [tint.opacity(opacity), tint.opacity(0)]),
                                                  startPoint: CGPoint(x: b.minX, y: b.minY), endPoint: CGPoint(x: b.maxX, y: b.maxY)))
        }

        func dot(_ p: CGPoint, r: CGFloat) { fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))) }
        func circle(_ p: CGPoint, r: CGFloat, opacity: Double = 1, dash: [CGFloat] = []) {
            stroke(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), opacity: opacity, dash: dash)
        }
        func line(_ a: CGPoint, _ b: CGPoint, opacity: Double = 1, dash: [CGFloat] = []) {
            stroke(Path { $0.move(to: a); $0.addLine(to: b) }, opacity: opacity, dash: dash)
        }

        /// Text in design space (Stroop words in their real ink colour; button labels).
        func text(_ s: String, at p: CGPoint, size: CGFloat, color: Color, weight: Font.Weight = .bold) {
            context.draw(Text(s).font(.system(size: size * scale, weight: weight)).foregroundColor(color), at: p.applying(transform))
        }
    }

    // MARK: Präzise Sakkaden – frontal eyes, two stationary targets, gaze lines to the fixated target

    private func drawSaccades(_ pen: Pen) {
        let targets = [CGPoint(x: 22, y: 70), CGPoint(x: 258, y: 70)]
        let focus = targets[min(max(fixatedTarget, 0), 1)]
        // Measurement baseline with ticks (technical reference, faint).
        pen.line(CGPoint(x: 22, y: 122), CGPoint(x: 258, y: 122), opacity: 0.25)
        for i in 0...11 {
            let x = 22 + CGFloat(i) * (236 / 11)
            pen.line(CGPoint(x: x, y: 119), CGPoint(x: x, y: 125), opacity: i == 0 || i == 11 ? 0.5 : 0.2)
        }
        for (i, eye) in [CGPoint(x: 100, y: 70), CGPoint(x: 180, y: 70)].enumerated() {
            let shift: CGFloat = focus.x < eye.x ? -9 : 9
            let iris = CGPoint(x: eye.x + shift, y: eye.y)
            // Almond-shaped palpebral fissure and a faint upper-lid crease (natural proportions).
            let fissure = Path { p in
                p.move(to: CGPoint(x: eye.x - 30, y: eye.y + 2))
                p.addCurve(to: CGPoint(x: eye.x + 30, y: eye.y - 1), control1: CGPoint(x: eye.x - 16, y: eye.y - 21),
                           control2: CGPoint(x: eye.x + 14, y: eye.y - 22))
                p.addCurve(to: CGPoint(x: eye.x - 30, y: eye.y + 2), control1: CGPoint(x: eye.x + 14, y: eye.y + 17),
                           control2: CGPoint(x: eye.x - 16, y: eye.y + 18))
            }
            pen.shade(fissure, opacity: 0.07)
            pen.shade(Path(ellipseIn: CGRect(x: iris.x - 11, y: iris.y - 11, width: 22, height: 22)), opacity: 0.22)
            pen.stroke(Path { p in
                p.move(to: CGPoint(x: eye.x - 30, y: eye.y + 2))
                p.addCurve(to: CGPoint(x: eye.x + 30, y: eye.y - 1), control1: CGPoint(x: eye.x - 16, y: eye.y - 21),
                           control2: CGPoint(x: eye.x + 14, y: eye.y - 22))
                p.addCurve(to: CGPoint(x: eye.x - 30, y: eye.y + 2), control1: CGPoint(x: eye.x + 14, y: eye.y + 17),
                           control2: CGPoint(x: eye.x - 16, y: eye.y + 18))
            })
            pen.stroke(Path { p in
                p.move(to: CGPoint(x: eye.x - 27, y: eye.y - 8))
                p.addCurve(to: CGPoint(x: eye.x + 27, y: eye.y - 11), control1: CGPoint(x: eye.x - 12, y: eye.y - 28),
                           control2: CGPoint(x: eye.x + 12, y: eye.y - 29))
            }, opacity: 0.35)
            pen.circle(iris, r: 11)
            pen.circle(iris, r: 7.5, opacity: 0.35)
            pen.dot(iris, r: 4)
            // Visual axis from the pupil to the fixated target.
            pen.line(iris, focus, opacity: 0.45, dash: [2, 3])
            if i == 0 { pen.glow(at: focus, radius: 16) }
        }
        for (i, t) in targets.enumerated() {
            pen.dot(t, r: 3.2)
            pen.circle(t, r: 8, opacity: i == fixatedTarget ? 0.9 : 0.2)
        }
    }

    // MARK: Konvergenz & Divergenz – top view, visual axes converging on a near point

    private func drawConvergence(_ pen: Pen) {
        let nearY: [CGFloat] = [30, 52, 74]
        let left = CGPoint(x: 100, y: 110), right = CGPoint(x: 180, y: 110)
        let near = CGPoint(x: 140, y: nearY[min(max(demoStep, 0), 2)])
        for eye in [left, right] {
            pen.shade(Path(ellipseIn: CGRect(x: eye.x - 18, y: eye.y - 18, width: 36, height: 36)), opacity: 0.12)
            pen.circle(eye, r: 18)
            pen.circle(CGPoint(x: eye.x, y: eye.y - 10), r: 5, opacity: 0.45)                // lens
            pen.line(CGPoint(x: eye.x, y: eye.y + 18), CGPoint(x: eye.x + (eye.x < 140 ? -6 : 6), y: eye.y + 30), opacity: 0.4) // optic nerve
            // Cornea bulge towards the target.
            pen.stroke(Path { p in
                p.addArc(center: CGPoint(x: eye.x, y: eye.y - 8), radius: 13, startAngle: .degrees(205), endAngle: .degrees(335), clockwise: false)
            }, opacity: 0.6)
            pen.line(eye, near, opacity: 0.7)
            // Distance fixation (parallel axes) for comparison.
            pen.line(CGPoint(x: eye.x, y: eye.y - 18), CGPoint(x: eye.x, y: 6), opacity: 0.22, dash: [2, 4])
        }
        // Vergence angle at the near point.
        // Vergence angle at the near point (opens up as the point comes closer).
        let half = atan2(right.x - near.x, right.y - near.y)
        pen.stroke(Path { p in
            p.addArc(center: near, radius: 20, startAngle: .radians(.pi / 2 + half), endAngle: .radians(.pi / 2 - half), clockwise: true)
        }, opacity: 0.5)
        pen.glow(at: near, radius: 18)
        pen.dot(near, r: 3.2)
        pen.circle(near, r: 8, opacity: 0.5)
        // Inter-pupillary baseline.
        pen.line(CGPoint(x: left.x, y: 136), CGPoint(x: right.x, y: 136), opacity: 0.3)
        pen.line(CGPoint(x: left.x, y: 133), CGPoint(x: left.x, y: 139), opacity: 0.3)
        pen.line(CGPoint(x: right.x, y: 133), CGPoint(x: right.x, y: 139), opacity: 0.3)
    }

    // MARK: Peripheres Sehen – central fixation, visual-field isopters and meridians, one peripheral target

    private func drawPeripheral(_ pen: Pen, showsTarget: Bool) {
        let c = CGPoint(x: 140, y: 72)
        for (i, r) in [(38.0, 22.0), (76.0, 42.0), (118.0, 64.0)].enumerated() {
            pen.stroke(Path(ellipseIn: CGRect(x: c.x - r.0, y: c.y - r.1, width: 2 * r.0, height: 2 * r.1)),
                       opacity: [0.45, 0.3, 0.2][i], dash: i == 2 ? [2, 4] : [])
        }
        for k in 0..<6 {
            let a = Double(k) * .pi / 6
            pen.line(CGPoint(x: c.x - 118 * cos(a), y: c.y - 64 * sin(a)), CGPoint(x: c.x + 118 * cos(a), y: c.y + 64 * sin(a)),
                     opacity: 0.12)
        }
        pen.line(CGPoint(x: c.x - 7, y: c.y), CGPoint(x: c.x + 7, y: c.y))
        pen.line(CGPoint(x: c.x, y: c.y - 7), CGPoint(x: c.x, y: c.y + 7))
        let spots = [CGPoint(x: 236, y: 38), CGPoint(x: 42, y: 106), CGPoint(x: 244, y: 104), CGPoint(x: 38, y: 40)]
        let target = spots[min(max(demoStep, 0), spots.count - 1)]
        pen.shade(Path(ellipseIn: CGRect(x: c.x - 38, y: c.y - 22, width: 76, height: 44)), opacity: 0.08)
        guard showsTarget else {
            pen.line(CGPoint(x: c.x - 7, y: c.y), CGPoint(x: c.x + 7, y: c.y))
            pen.line(CGPoint(x: c.x, y: c.y - 7), CGPoint(x: c.x, y: c.y + 7))
            pen.glow(at: c, radius: 14)
            return
        }
        pen.glow(at: target, radius: 16)
        pen.dot(target, r: 3.2)
        pen.circle(target, r: 8, opacity: 0.6)
    }

    // MARK: Instruction visuals

    /// Phone in landscape, two targets near the short edges, viewing distance below.
    private func drawDevice(_ pen: Pen) {
        pen.stroke(Path(roundedRect: CGRect(x: 52, y: 22, width: 176, height: 84), cornerRadius: 12))
        pen.stroke(Path(roundedRect: CGRect(x: 58, y: 28, width: 164, height: 72), cornerRadius: 8), opacity: 0.3)
        pen.dot(CGPoint(x: 68, y: 64), r: 3)
        pen.dot(CGPoint(x: 212, y: 64), r: 3)
        pen.line(CGPoint(x: 52, y: 122), CGPoint(x: 228, y: 122), opacity: 0.35)
        for x in [52.0, 228.0] { pen.line(CGPoint(x: x, y: 118), CGPoint(x: x, y: 126), opacity: 0.35) }
    }

    /// Two upright thumbs at eye level; thumbnails as targets; optional horizontal distance line.
    private func drawThumbs(_ pen: Pen, distance: Bool) {
        for x in [78.0, 202.0] {
            // Thumb (distal + proximal phalanx) and the fist below it.
            pen.stroke(Path(roundedRect: CGRect(x: x - 11, y: 30, width: 22, height: 50), cornerRadius: 11))
            pen.stroke(Path(roundedRect: CGRect(x: x - 7, y: 34, width: 14, height: 15), cornerRadius: 5), opacity: 0.55)
            pen.stroke(Path(roundedRect: CGRect(x: x - 22, y: 74, width: 44, height: 42), cornerRadius: 12), opacity: 0.6)
            pen.line(CGPoint(x: x - 11, y: 62), CGPoint(x: x + 11, y: 62), opacity: 0.3)
        }
        if distance {
            pen.line(CGPoint(x: 78, y: 16), CGPoint(x: 202, y: 16), opacity: 0.45, dash: [2, 3])
            for x in [78.0, 202.0] { pen.line(CGPoint(x: x, y: 12), CGPoint(x: x, y: 20), opacity: 0.45) }
        }
    }

    // MARK: Peripheral instruction scenes

    private func drawPeripheralDevice(_ pen: Pen) {
        let screen = CGRect(x: 52, y: 22, width: 176, height: 84)
        pen.shade(Path(roundedRect: screen, cornerRadius: 12), opacity: 0.06)
        pen.stroke(Path(roundedRect: screen, cornerRadius: 12))
        pen.stroke(Path(roundedRect: screen.insetBy(dx: 6, dy: 6), cornerRadius: 8), opacity: 0.3)
        // Outer band (targets only there) and the central cross.
        pen.stroke(Path(roundedRect: screen.insetBy(dx: 30, dy: 18), cornerRadius: 4), opacity: 0.18, dash: [2, 3])
        pen.line(CGPoint(x: 134, y: 64), CGPoint(x: 146, y: 64))
        pen.line(CGPoint(x: 140, y: 58), CGPoint(x: 140, y: 70))
        pen.glow(at: CGPoint(x: 206, y: 38), radius: 12)
        pen.dot(CGPoint(x: 206, y: 38), r: 3)
        pen.line(CGPoint(x: 52, y: 122), CGPoint(x: 228, y: 122), opacity: 0.35)
        for x in [52.0, 228.0] { pen.line(CGPoint(x: x, y: 118), CGPoint(x: x, y: 126), opacity: 0.35) }
    }

    /// Target with a three-segment time ring: one segment per second of the time window.
    private func drawTimeout(_ pen: Pen) {
        let cross = CGPoint(x: 86, y: 70), target = CGPoint(x: 200, y: 70)
        pen.line(CGPoint(x: cross.x - 7, y: cross.y), CGPoint(x: cross.x + 7, y: cross.y))
        pen.line(CGPoint(x: cross.x, y: cross.y - 7), CGPoint(x: cross.x, y: cross.y + 7))
        pen.line(CGPoint(x: cross.x + 16, y: cross.y), CGPoint(x: target.x - 30, y: target.y), opacity: 0.15, dash: [2, 4])
        pen.glow(at: target, radius: 18)
        pen.dot(target, r: 3.2)
        for k in 0..<3 {
            let start = -90.0 + Double(k) * 120 + 6, end = start + 108
            pen.stroke(Path { p in p.addArc(center: target, radius: 20, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false) },
                       opacity: k == 0 ? 0.9 : 0.35)
        }
    }

    /// Side view: upright posture, head steady, gaze line to a small point on the wall at a comfortable distance.
    private func drawWallFixation(_ pen: Pen) {
        let eye = CGPoint(x: 60, y: 39), wallPoint = CGPoint(x: 248, y: 39)
        let profile = Path { p in          // head in profile facing the wall: skull, forehead, nose, chin
            p.move(to: CGPoint(x: 54, y: 62))
            p.addCurve(to: CGPoint(x: 40, y: 30), control1: CGPoint(x: 40, y: 60), control2: CGPoint(x: 34, y: 44))
            p.addCurve(to: CGPoint(x: 64, y: 30), control1: CGPoint(x: 46, y: 20), control2: CGPoint(x: 60, y: 20))
            p.addLine(to: CGPoint(x: 66, y: 40))
            p.addLine(to: CGPoint(x: 70, y: 46))
            p.addLine(to: CGPoint(x: 65, y: 48))
            p.addCurve(to: CGPoint(x: 60, y: 60), control1: CGPoint(x: 66, y: 54), control2: CGPoint(x: 64, y: 58))
            p.addLine(to: CGPoint(x: 54, y: 62))
        }
        pen.shade(profile, opacity: 0.12)
        pen.stroke(profile)
        pen.stroke(Path { p in            // neck, upright spine and shoulders
            p.move(to: CGPoint(x: 52, y: 62)); p.addLine(to: CGPoint(x: 52, y: 72))
            p.move(to: CGPoint(x: 36, y: 78)); p.addQuadCurve(to: CGPoint(x: 66, y: 78), control: CGPoint(x: 52, y: 70))
            p.move(to: CGPoint(x: 40, y: 78)); p.addCurve(to: CGPoint(x: 44, y: 126), control1: CGPoint(x: 38, y: 98), control2: CGPoint(x: 42, y: 112))
            p.move(to: CGPoint(x: 62, y: 78)); p.addCurve(to: CGPoint(x: 60, y: 126), control1: CGPoint(x: 66, y: 98), control2: CGPoint(x: 62, y: 112))
        }, opacity: 0.7)
        pen.dot(eye, r: 1.8)
        pen.line(eye, wallPoint, opacity: 0.5, dash: [2, 3])
        pen.line(CGPoint(x: 254, y: 10), CGPoint(x: 254, y: 130), opacity: 0.6)       // wall
        pen.glow(at: wallPoint, radius: 14)
        pen.dot(wallPoint, r: 2.8)
        pen.circle(wallPoint, r: 7, opacity: 0.5)
        pen.line(CGPoint(x: 62, y: 134), CGPoint(x: 254, y: 134), opacity: 0.3)       // viewing distance
        for x in [62.0, 254.0] { pen.line(CGPoint(x: x, y: 130), CGPoint(x: x, y: 138), opacity: 0.3) }
    }

    /// Top view: head with nose towards the wall point, central gaze axis, visual-field edges, arms to the sides with the
    /// hands in the periphery. `stage` -1: slight finger movement at both hands; 0: both out; 1: left index finger at the
    /// nose; 2: right index finger at the nose (paths dashed).
    private func drawHands(_ pen: Pen, stage: Int) {
        let head = CGPoint(x: 140, y: 112), nose = CGPoint(x: 140, y: 94), point = CGPoint(x: 140, y: 10)
        let outLeft = CGPoint(x: 44, y: 66), outRight = CGPoint(x: 236, y: 66)
        let nearLeft = CGPoint(x: 130, y: 90), nearRight = CGPoint(x: 150, y: 90)
        // Visual field: central axis to the wall point and the field edges (faint).
        pen.line(nose, point, opacity: 0.45, dash: [2, 3])
        pen.dot(point, r: 2.6)
        pen.glow(at: point, radius: 12)
        pen.line(head, CGPoint(x: 10, y: 34), opacity: 0.16)
        pen.line(head, CGPoint(x: 270, y: 34), opacity: 0.16)
        pen.stroke(Path { p in p.addArc(center: head, radius: 92, startAngle: .degrees(198), endAngle: .degrees(342), clockwise: false) },
                   opacity: 0.14, dash: [2, 4])
        // Head from above with nose and ears.
        pen.shade(Path(ellipseIn: CGRect(x: head.x - 15, y: head.y - 17, width: 30, height: 34)), opacity: 0.12)
        pen.stroke(Path(ellipseIn: CGRect(x: head.x - 15, y: head.y - 17, width: 30, height: 34)))
        pen.stroke(Path { p in p.move(to: CGPoint(x: 136, y: 96)); p.addLine(to: nose); p.addLine(to: CGPoint(x: 144, y: 96)) })
        for x in [124.0, 156.0] { pen.stroke(Path(ellipseIn: CGRect(x: x - 2, y: 108, width: 4, height: 9)), opacity: 0.6) }
        let left = stage == 1 ? nearLeft : outLeft, right = stage == 2 ? nearRight : outRight
        for (shoulder, hand) in [(CGPoint(x: 124, y: 118), left), (CGPoint(x: 156, y: 118), right)] {
            pen.stroke(Path { p in
                p.move(to: shoulder)
                p.addQuadCurve(to: hand, control: CGPoint(x: (shoulder.x + hand.x) / 2, y: max(shoulder.y, hand.y) + 8))
            }, opacity: 0.6)
            pen.circle(hand, r: 6)
            pen.line(hand, CGPoint(x: hand.x, y: hand.y - 11))                               // index finger up
        }
        if stage == -1 {
            for hand in [outLeft, outRight] {
                pen.stroke(Path { p in p.addArc(center: CGPoint(x: hand.x, y: hand.y - 11), radius: 6, startAngle: .degrees(200),
                                                  endAngle: .degrees(340), clockwise: false) }, opacity: 0.45)
            }
        }
        if stage == 1 { pen.line(outLeft, nearLeft, opacity: 0.4, dash: [2, 3]) }
        if stage == 2 { pen.line(outRight, nearRight, opacity: 0.4, dash: [2, 3]) }
    }

    // MARK: Stroop-Klatschen – the real ink colours and button colours of the task configuration

    /// Portrait phone: colour word in the centre, MATCH (left) and KONFLIKT (right) at the bottom; `highlight` fills the
    /// correct button. Words are drawn in the task palette, so the examples show the real colours.
    private func drawStroopPhone(_ pen: Pen, center c: CGPoint, word: StroopColor, ink: StroopColor, highlight: StroopResponse?,
                                 decor: Bool) {
        let config = StroopDisplayConfiguration()
        let body = CGRect(x: c.x - 34, y: c.y - 62, width: 68, height: 124)
        if decor {
            pen.glow(at: c, radius: 70, opacity: 0.08)
            // Faint colour words around the phone (static).
            for (w, i, p) in [(StroopColor.yellow, StroopColor.green, CGPoint(x: 58, y: 40)), (.blue, .yellow, CGPoint(x: 222, y: 52)),
                              (.green, .red, CGPoint(x: 66, y: 104)), (.red, .red, CGPoint(x: 216, y: 108))] {
                pen.text(w.word, at: p, size: 11, color: Color(uiColor: UIColor(hex: config.palette.hex(i))).opacity(0.38))
            }
        }
        pen.shade(Path(roundedRect: body, cornerRadius: 11), opacity: 0.06)
        pen.stroke(Path(roundedRect: body, cornerRadius: 11))
        pen.stroke(Path(roundedRect: body.insetBy(dx: 4, dy: 4), cornerRadius: 8), opacity: 0.25)
        pen.text(word.word, at: CGPoint(x: c.x, y: c.y - 10), size: 15, color: Color(uiColor: UIColor(hex: config.palette.hex(ink))))
        for (i, r) in StroopResponse.allCases.enumerated() {
            let rect = CGRect(x: c.x - 28 + CGFloat(i) * 29, y: c.y + 34, width: 27, height: 16)
            let hex = r == .match ? config.matchButtonHex : config.conflictButtonHex
            let color = Color(uiColor: UIColor(hex: hex))
            let on = highlight == nil || highlight == r
            pen.context.fill(Path(roundedRect: rect, cornerRadius: 4).applying(pen.transform), with: .color(color.opacity(on ? 0.9 : 0.18)))
            pen.text(r == .match ? "MATCH" : "KONFLIKT", at: CGPoint(x: rect.midX, y: rect.midY), size: 4.6,
                     color: on ? .black : FocusColor.textMuted)
            if highlight == r { pen.stroke(Path(roundedRect: rect.insetBy(dx: -2.5, dy: -2.5), cornerRadius: 6), opacity: 0.9) }
        }
    }

    /// Device with one conflict word (GRÜN in red ink) and a speech mark: the ink colour is named aloud or quietly.
    private func drawStroopNaming(_ pen: Pen, movement: Bool) {
        let config = StroopNamingConfiguration(selection: .classic)
        let cx: CGFloat = movement ? 104 : 140
        let screen = CGRect(x: cx - 28, y: 16, width: 56, height: 100)
        pen.shade(Path(roundedRect: screen, cornerRadius: 9), opacity: 0.06)
        pen.stroke(Path(roundedRect: screen, cornerRadius: 9))
        pen.text(StroopColor.green.word, at: CGPoint(x: cx, y: 66), size: 13, color: Color(uiColor: UIColor(hex: config.palette.hex(.red))))
        // Speech mark to the side: three short arcs.
        for k in 0..<3 {
            let r = 8 + CGFloat(k) * 6
            pen.stroke(Path { p in p.addArc(center: CGPoint(x: cx - 46, y: 66), radius: r, startAngle: .degrees(150), endAngle: .degrees(210), clockwise: false) },
                       opacity: 0.55 - Double(k) * 0.15)
        }
        guard movement else { return }
        // Seated figure (side view): head, trunk, thigh on a chair, one knee lifted, with a small up/down arrow.
        let hip = CGPoint(x: 206, y: 92)
        pen.circle(CGPoint(x: 206, y: 40), r: 9)
        pen.line(CGPoint(x: 206, y: 49), hip, opacity: 0.8)
        pen.line(hip, CGPoint(x: 236, y: 92), opacity: 0.5)                       // resting thigh
        pen.line(CGPoint(x: 236, y: 92), CGPoint(x: 236, y: 120), opacity: 0.5)
        pen.line(hip, CGPoint(x: 232, y: 78), opacity: 0.9)                       // lifted thigh
        pen.line(CGPoint(x: 232, y: 78), CGPoint(x: 234, y: 106), opacity: 0.9)
        pen.line(CGPoint(x: 196, y: 96), CGPoint(x: 244, y: 96), opacity: 0.25)    // chair seat
        pen.line(CGPoint(x: 252, y: 70), CGPoint(x: 252, y: 92), opacity: 0.55)
        pen.line(CGPoint(x: 252, y: 70), CGPoint(x: 248, y: 76), opacity: 0.55)
        pen.line(CGPoint(x: 252, y: 70), CGPoint(x: 256, y: 76), opacity: 0.55)
    }

    /// Device standing in front (conflict word on screen), two open hands meeting for one controlled clap.
    private func drawStroopClap(_ pen: Pen) {
        let config = StroopRealWorldConfiguration()
        // Table and stand.
        pen.line(CGPoint(x: 30, y: 124), CGPoint(x: 250, y: 124), opacity: 0.3)
        pen.stroke(Path { p in p.move(to: CGPoint(x: 128, y: 124)); p.addLine(to: CGPoint(x: 140, y: 106)); p.addLine(to: CGPoint(x: 152, y: 124)) },
                   opacity: 0.45)
        let screen = CGRect(x: 114, y: 18, width: 52, height: 90)
        pen.shade(Path(roundedRect: screen, cornerRadius: 9), opacity: 0.06)
        pen.stroke(Path(roundedRect: screen, cornerRadius: 9))
        pen.text(StroopColor.green.word, at: CGPoint(x: 140, y: 62), size: 13, color: Color(uiColor: UIColor(hex: config.palette.hex(.yellow))))
        // Two hands (palms facing each other) with short motion arcs towards the middle.
        for side in [-1.0, 1.0] {
            let x = 140 + side * 72
            let palm = Path { p in
                p.move(to: CGPoint(x: x, y: 112))
                p.addCurve(to: CGPoint(x: x - side * 4, y: 58), control1: CGPoint(x: x - side * 10, y: 96), control2: CGPoint(x: x - side * 10, y: 70))
                p.addCurve(to: CGPoint(x: x + side * 10, y: 60), control1: CGPoint(x: x + side * 0, y: 48), control2: CGPoint(x: x + side * 8, y: 50))
                p.addCurve(to: CGPoint(x: x + side * 14, y: 112), control1: CGPoint(x: x + side * 14, y: 76), control2: CGPoint(x: x + side * 16, y: 98))
            }
            pen.shade(palm, opacity: 0.08)
            pen.stroke(palm)
            for k in 0..<2 {
                let r = 14 + CGFloat(k) * 8
                pen.stroke(Path { p in
                    p.addArc(center: CGPoint(x: x - side * 4, y: 80), radius: r,
                             startAngle: .degrees(side < 0 ? -30 : 150), endAngle: .degrees(side < 0 ? 30 : 210), clockwise: false)
                }, opacity: 0.35 - Double(k) * 0.12)
            }
        }
    }

    // MARK: VOR-Unterdrückung – top view: head, shoulders and target turn together around the vertical axis

    private func drawVOR(_ pen: Pen, thumb: Bool) {
        let head = CGPoint(x: 140, y: 92)
        // Shoulders (trunk) and the shared rotation arc with arrow heads on both sides.
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: 96, y: 112)); p.addQuadCurve(to: CGPoint(x: 184, y: 112), control: CGPoint(x: 140, y: 100))
        }, opacity: 0.45)
        pen.stroke(Path { p in p.addArc(center: head, radius: 58, startAngle: .degrees(205), endAngle: .degrees(335), clockwise: false) },
                   opacity: 0.3, dash: [2, 4])
        for (a, s) in [(205.0, 1.0), (335.0, -1.0)] {
            let r = 58.0, t = a * .pi / 180
            let tip = CGPoint(x: head.x + r * cos(t), y: head.y + r * sin(t))
            pen.line(tip, CGPoint(x: tip.x + 7 * s, y: tip.y - 1), opacity: 0.45)
            pen.line(tip, CGPoint(x: tip.x + 2 * s, y: tip.y + 6), opacity: 0.45)
        }
        // Head with nose (looking up in the drawing = forward).
        pen.shade(Path(ellipseIn: CGRect(x: head.x - 18, y: head.y - 20, width: 36, height: 40)), opacity: 0.1)
        pen.circle(head, r: 19)
        pen.line(CGPoint(x: head.x, y: head.y - 19), CGPoint(x: head.x, y: head.y - 25), opacity: 0.6)
        let target = CGPoint(x: 140, y: 30)
        if thumb {
            // Hands together in front of the face, thumbnail as the target.
            pen.stroke(Path(roundedRect: CGRect(x: 126, y: 26, width: 28, height: 14), cornerRadius: 7), opacity: 0.8)
            pen.line(CGPoint(x: 128, y: 40), CGPoint(x: 112, y: 96), opacity: 0.35)
            pen.line(CGPoint(x: 152, y: 40), CGPoint(x: 168, y: 96), opacity: 0.35)
        } else {
            // Phone held with both hands, green dot in the centre.
            pen.stroke(Path(roundedRect: CGRect(x: 122, y: 22, width: 36, height: 16), cornerRadius: 4))
            pen.line(CGPoint(x: 122, y: 34), CGPoint(x: 110, y: 96), opacity: 0.35)
            pen.line(CGPoint(x: 158, y: 34), CGPoint(x: 170, y: 96), opacity: 0.35)
        }
        pen.glow(at: target, radius: 12)
        pen.dot(target, r: 3)
        // Gaze line stays on the target while everything turns.
        pen.line(CGPoint(x: head.x, y: head.y - 26), CGPoint(x: target.x, y: target.y + 9), opacity: 0.5, dash: [2, 3])
    }

    // MARK: Blickstabilisation – the head moves, the target stays still

    /// Top view: only the head turns (arc with arrows around the head); trunk and target do not move. The gaze line
    /// stays on the target.
    private func drawGazeStab(_ pen: Pen, thumb: Bool) {
        let head = CGPoint(x: 140, y: 96)
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: 100, y: 118)); p.addQuadCurve(to: CGPoint(x: 180, y: 118), control: CGPoint(x: 140, y: 106))
        }, opacity: 0.45)
        // Rotation of the head only: a short arc just around the head, arrow heads on both ends.
        pen.stroke(Path { p in p.addArc(center: head, radius: 30, startAngle: .degrees(215), endAngle: .degrees(325), clockwise: false) },
                   opacity: 0.45, dash: [2, 3])
        for (a, s) in [(215.0, 1.0), (325.0, -1.0)] {
            let r = 30.0, t = a * .pi / 180
            let tip = CGPoint(x: head.x + r * cos(t), y: head.y + r * sin(t))
            pen.line(tip, CGPoint(x: tip.x + 6 * s, y: tip.y - 1), opacity: 0.55)
            pen.line(tip, CGPoint(x: tip.x + 2 * s, y: tip.y + 5), opacity: 0.55)
        }
        pen.shade(Path(ellipseIn: CGRect(x: head.x - 18, y: head.y - 20, width: 36, height: 40)), opacity: 0.1)
        pen.circle(head, r: 19)
        pen.line(CGPoint(x: head.x, y: head.y - 19), CGPoint(x: head.x, y: head.y - 25), opacity: 0.6)
        let target = CGPoint(x: 140, y: 24)
        if thumb {
            // Still thumb in front of the face, one arm from the side; the nail is the target.
            pen.stroke(Path(roundedRect: CGRect(x: 132, y: 16, width: 16, height: 18), cornerRadius: 7), opacity: 0.8)
            pen.line(CGPoint(x: 146, y: 34), CGPoint(x: 172, y: 104), opacity: 0.35)
        } else {
            // Phone standing on a small stand; nothing in the hands.
            pen.stroke(Path(roundedRect: CGRect(x: 124, y: 14, width: 32, height: 20), cornerRadius: 4))
            pen.line(CGPoint(x: 130, y: 34), CGPoint(x: 126, y: 42), opacity: 0.4)
            pen.line(CGPoint(x: 150, y: 34), CGPoint(x: 154, y: 42), opacity: 0.4)
            pen.line(CGPoint(x: 120, y: 42), CGPoint(x: 160, y: 42), opacity: 0.4)
        }
        pen.glow(at: target, radius: 11)
        pen.dot(target, r: 3)
        pen.line(CGPoint(x: head.x, y: head.y - 26), CGPoint(x: target.x, y: target.y + 9), opacity: 0.5, dash: [2, 3])
    }

    /// Side view: the head nods (arc with arrows above and below the face), the target ahead stays still.
    private func drawGazeStabNod(_ pen: Pen) {
        let head = CGPoint(x: 96, y: 70)
        pen.shade(Path(ellipseIn: CGRect(x: head.x - 22, y: head.y - 24, width: 44, height: 48)), opacity: 0.1)
        pen.circle(head, r: 23)
        pen.line(CGPoint(x: head.x + 23, y: head.y - 2), CGPoint(x: head.x + 29, y: head.y + 4), opacity: 0.6)   // nose
        pen.line(CGPoint(x: head.x - 6, y: head.y + 23), CGPoint(x: head.x - 10, y: head.y + 56), opacity: 0.4)  // neck
        pen.stroke(Path { p in p.addArc(center: head, radius: 36, startAngle: .degrees(-40), endAngle: .degrees(40), clockwise: false) },
                   opacity: 0.45, dash: [2, 3])
        for (a, s) in [(-40.0, -1.0), (40.0, 1.0)] {
            let r = 36.0, t = a * .pi / 180
            let tip = CGPoint(x: head.x + r * cos(t), y: head.y + r * sin(t))
            pen.line(tip, CGPoint(x: tip.x - 1, y: tip.y - 6 * s), opacity: 0.55)
            pen.line(tip, CGPoint(x: tip.x - 6, y: tip.y - 1 * s), opacity: 0.55)
        }
        let target = CGPoint(x: 226, y: 66)
        pen.glow(at: target, radius: 11)
        pen.dot(target, r: 3)
        pen.line(CGPoint(x: head.x + 14, y: head.y - 6), CGPoint(x: target.x - 9, y: target.y), opacity: 0.5, dash: [2, 3])
    }

    // MARK: Anti-Sakkaden – the cue on one side, the gaze goes to the other

    private func drawAntiSaccade(_ pen: Pen, fingers: Bool) {
        let c = CGPoint(x: 140, y: 70), left = CGPoint(x: 34, y: 70), right = CGPoint(x: 246, y: 70)
        pen.line(CGPoint(x: 34, y: 104), CGPoint(x: 246, y: 104), opacity: 0.15)
        // Cue: the left target with rotation marks; the right target is still.
        for (p, cue) in [(left, true), (right, false)] {
            if fingers {
                pen.stroke(Path(roundedRect: CGRect(x: p.x - 6, y: p.y - 18, width: 12, height: 34), cornerRadius: 6), opacity: cue ? 0.9 : 0.55)
            } else {
                pen.circle(p, r: 11, opacity: cue ? 0.9 : 0.5)
                pen.line(CGPoint(x: p.x - 6, y: p.y), CGPoint(x: p.x + 6, y: p.y), opacity: cue ? 0.9 : 0.5)
                pen.line(CGPoint(x: p.x, y: p.y - 6), CGPoint(x: p.x, y: p.y + 6), opacity: cue ? 0.9 : 0.5)
            }
        }
        pen.stroke(Path { p in p.addArc(center: left, radius: 19, startAngle: .degrees(200), endAngle: .degrees(320), clockwise: false) },
                   opacity: 0.6, dash: [2, 3])
        let tip = CGPoint(x: left.x + 19 * cos(320 * .pi / 180), y: left.y + 19 * sin(320 * .pi / 180))
        pen.line(tip, CGPoint(x: tip.x - 5, y: tip.y - 2), opacity: 0.7)
        pen.line(tip, CGPoint(x: tip.x - 1, y: tip.y + 5), opacity: 0.7)
        // Centre point and the gaze arrow to the opposite (right) target.
        pen.glow(at: c, radius: 12)
        pen.dot(c, r: 4)
        pen.line(CGPoint(x: c.x + 10, y: c.y), CGPoint(x: right.x - 18, y: right.y), opacity: 0.6, dash: [3, 3])
        let a = CGPoint(x: right.x - 18, y: right.y)
        pen.line(a, CGPoint(x: a.x - 7, y: a.y - 4), opacity: 0.75)
        pen.line(a, CGPoint(x: a.x - 7, y: a.y + 4), opacity: 0.75)
    }

    // MARK: Neuro Ball Control – low, controlled throws (pictogram: open hands, ball, dashed flight path)

    private func ballHand(_ pen: Pen, _ c: CGPoint, scale k: CGFloat = 1) {
        // Open palm, slightly cupped, seen from the front: a shallow bowl with four short finger marks.
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: c.x - 22 * k, y: c.y - 6 * k))
            p.addQuadCurve(to: CGPoint(x: c.x + 22 * k, y: c.y - 6 * k), control: CGPoint(x: c.x, y: c.y + 16 * k))
        })
        for dx in [-15.0, -5.0, 5.0, 15.0] {
            pen.line(CGPoint(x: c.x + dx * k, y: c.y - (6 + abs(dx) * 0.2) * k),
                     CGPoint(x: c.x + dx * 1.1 * k, y: c.y - (13 + abs(dx) * 0.15) * k), opacity: 0.5)
        }
        pen.line(CGPoint(x: c.x, y: c.y + 6 * k), CGPoint(x: c.x, y: c.y + 26 * k), opacity: 0.35)                  // wrist
    }

    private func ballMark(_ pen: Pen, _ c: CGPoint, r: CGFloat = 8, opacity: Double = 1) {
        pen.glow(at: c, radius: r * 1.75, opacity: 0.12 * opacity)
        pen.circle(c, r: r, opacity: opacity)
    }

    private func drawBall(_ pen: Pen, cross: Bool) {
        pen.line(CGPoint(x: 30, y: 132), CGPoint(x: 250, y: 132), opacity: 0.12)
        guard cross else {
            ballHand(pen, CGPoint(x: 140, y: 106))
            pen.line(CGPoint(x: 140, y: 86), CGPoint(x: 140, y: 34), opacity: 0.45, dash: [2, 3])
            pen.line(CGPoint(x: 140, y: 34), CGPoint(x: 135, y: 41), opacity: 0.6)
            pen.line(CGPoint(x: 140, y: 34), CGPoint(x: 145, y: 41), opacity: 0.6)
            ballMark(pen, CGPoint(x: 140, y: 22))
            ballMark(pen, CGPoint(x: 140, y: 88), opacity: 0.35)
            return
        }
        ballCrossArc(pen, left: CGPoint(x: 70, y: 106), right: CGPoint(x: 210, y: 106))
    }

    /// Two hands, the ball on a low arc between them, both directions.
    private func ballCrossArc(_ pen: Pen, left l: CGPoint, right r: CGPoint) {
        ballHand(pen, l)
        ballHand(pen, r)
        let top = CGPoint(x: (l.x + r.x) / 2, y: l.y - 102)
        pen.stroke(Path { p in p.move(to: CGPoint(x: l.x + 8, y: l.y - 18)); p.addQuadCurve(to: CGPoint(x: r.x - 8, y: r.y - 18), control: top) },
                   opacity: 0.45, dash: [2, 3])
        pen.stroke(Path { p in p.move(to: CGPoint(x: r.x - 14, y: r.y - 12)); p.addQuadCurve(to: CGPoint(x: l.x + 14, y: l.y - 12),
                                                                                             control: CGPoint(x: top.x, y: top.y + 36)) },
                   opacity: 0.3, dash: [2, 3])
        pen.line(CGPoint(x: r.x - 8, y: r.y - 18), CGPoint(x: r.x - 17, y: r.y - 20), opacity: 0.6)
        pen.line(CGPoint(x: r.x - 8, y: r.y - 18), CGPoint(x: r.x - 12, y: r.y - 26), opacity: 0.6)
        ballMark(pen, CGPoint(x: top.x, y: l.y - 60))
    }

    /// Head in side view. A profile facing right shows the person's right side, facing left their left side – so the
    /// covered eye is always the visible one: patch with strap, marked "L" / "R".
    private func ballProfile(_ pen: Pen, covered: BallEye, origin o: CGPoint, scale k: CGFloat) {
        let facingRight = covered == .right
        func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x + (facingRight ? x : -x) * k, y: o.y + y * k) }
        // Skull, forehead, brow, nose, lips, chin, jaw and neck (local coordinates, face towards +x).
        let profile = Path { p in
            p.move(to: P(-26, 40))
            p.addCurve(to: P(-2, -36), control1: P(-40, 10), control2: P(-34, -36))
            p.addCurve(to: P(26, -18), control1: P(14, -36), control2: P(24, -28))
            p.addQuadCurve(to: P(29, -6), control: P(31, -12))                                           // brow
            p.addLine(to: P(37, 9))                                                                       // nose bridge to tip
            p.addQuadCurve(to: P(29, 13), control: P(36, 14))
            p.addQuadCurve(to: P(31, 20), control: P(33, 16))                                             // upper lip
            p.addQuadCurve(to: P(29, 26), control: P(32, 24))                                             // lower lip
            p.addQuadCurve(to: P(25, 35), control: P(31, 33))                                             // chin
            p.addQuadCurve(to: P(6, 36), control: P(16, 40))                                              // jaw
            p.addLine(to: P(4, 52))                                                                       // neck front
        }
        pen.shade(profile, opacity: 0.1)
        pen.stroke(profile)
        pen.stroke(Path { p in p.addEllipse(in: CGRect(x: min(P(-6, -4).x, P(-1, -4).x), y: P(-6, -4).y, width: 5 * k, height: 9 * k)) },
                   opacity: 0.45)                                                                         // ear
        // Eye patch over the visible eye, strap to the back of the head.
        let eye = P(19, -3)
        pen.fill(Path(ellipseIn: CGRect(x: eye.x - 7 * k, y: eye.y - 5.5 * k, width: 14 * k, height: 11 * k)), opacity: 0.85)
        pen.line(P(12, -6), P(-30, -12), opacity: 0.55)
        pen.line(P(12, 0), P(-32, 2), opacity: 0.35)
        pen.text(covered == .left ? "L" : "R", at: P(19, -20), size: 10 * k, color: pen.tint)
    }

    private func drawBallEyePatch(_ pen: Pen, covered: BallEye, cross: Bool) {
        pen.line(CGPoint(x: 30, y: 132), CGPoint(x: 250, y: 132), opacity: 0.12)
        if cross {
            // The covered (visible) eye side faces the viewer, the face looks towards the arc.
            let faceRight = covered == .right
            ballCrossArc(pen, left: CGPoint(x: faceRight ? 128 : 44, y: 108), right: CGPoint(x: faceRight ? 236 : 152, y: 108))
            ballProfile(pen, covered: covered, origin: CGPoint(x: faceRight ? 56 : 226, y: 62), scale: 0.95)
            return
        }
        // Profile on the side the face points away from; the low throw in front of the face.
        let faceRight = covered == .right
        ballProfile(pen, covered: covered, origin: CGPoint(x: faceRight ? 84 : 196, y: 62), scale: 1.15)
        let hand = CGPoint(x: faceRight ? 196 : 84, y: 112)
        ballHand(pen, hand, scale: 0.85)
        pen.line(CGPoint(x: hand.x, y: hand.y - 16), CGPoint(x: hand.x, y: 52), opacity: 0.4, dash: [2, 3])
        ballMark(pen, CGPoint(x: hand.x, y: 42), r: 7)
        // Gaze of the open eye (hidden side) towards the ball.
        pen.line(CGPoint(x: faceRight ? 128 : 152, y: 58), CGPoint(x: faceRight ? 184 : 96, y: 46), opacity: 0.3, dash: [2, 3])
    }

    /// Frontal figure in right one-leg stance: the standing (right) leg on the viewer's left, the free leg only slightly
    /// lifted, the free hand near a support, a low throw above the other hand.
    private func drawBallOneLeg(_ pen: Pen) {
        pen.line(CGPoint(x: 40, y: 132), CGPoint(x: 250, y: 132), opacity: 0.15)
        let head = CGPoint(x: 120, y: 24), hip = CGPoint(x: 120, y: 78)
        pen.shade(Path(ellipseIn: CGRect(x: head.x - 9, y: head.y - 10, width: 18, height: 20)), opacity: 0.12)
        pen.circle(head, r: 9)
        pen.line(CGPoint(x: 120, y: 34), hip)                                                             // trunk
        pen.line(CGPoint(x: 120, y: 44), CGPoint(x: 100, y: 62))                                          // right arm (viewer's left)
        pen.line(CGPoint(x: 100, y: 62), CGPoint(x: 92, y: 50))                                           // forearm up, catching hand
        pen.line(CGPoint(x: 120, y: 44), CGPoint(x: 146, y: 60))                                          // left arm towards support
        pen.line(CGPoint(x: 146, y: 60), CGPoint(x: 170, y: 66))
        pen.line(CGPoint(x: 116, y: 78), CGPoint(x: 112, y: 131))                                         // standing right leg
        pen.line(CGPoint(x: 108, y: 131), CGPoint(x: 118, y: 131))                                        // foot
        pen.line(CGPoint(x: 124, y: 78), CGPoint(x: 132, y: 104))                                         // free leg, slightly lifted
        pen.line(CGPoint(x: 132, y: 104), CGPoint(x: 130, y: 120))
        pen.line(CGPoint(x: 130, y: 120), CGPoint(x: 138, y: 120), opacity: 0.8)
        pen.text("R", at: CGPoint(x: 100, y: 124), size: 9, color: pen.tint)
        // Support in reach (chair back / table edge).
        pen.stroke(Path(roundedRect: CGRect(x: 172, y: 62, width: 34, height: 70), cornerRadius: 4), opacity: 0.4)
        pen.line(CGPoint(x: 172, y: 92), CGPoint(x: 206, y: 92), opacity: 0.25)
        // Low throw above the catching hand.
        pen.line(CGPoint(x: 92, y: 44), CGPoint(x: 92, y: 18), opacity: 0.4, dash: [2, 3])
        ballMark(pen, CGPoint(x: 92, y: 12), r: 6)
    }

    /// The seven parts of the complete session in order, tile width ∝ duration (30 s = 1, 60 s = 2), numbered 01–07.
    private func drawBallSession(_ pen: Pen) {
        let sections = BallControlProtocol(variant: .completeSession).sections
        let unit = 252.0 / sections.reduce(0) { $0 + $1.durationMs / 30_000 }
        var x = 14.0
        for s in sections {
            let w = s.durationMs / 30_000 * unit
            let r = CGRect(x: x + 2, y: 36, width: w - 4, height: 62)
            pen.shade(Path(roundedRect: r, cornerRadius: 8), opacity: s.number == 1 ? 0.14 : 0.07)
            pen.stroke(Path(roundedRect: r, cornerRadius: 8), opacity: 0.55)
            let c = CGPoint(x: r.midX, y: r.midY - 4)
            if let eye = s.coveredEye {                                                                   // eye with patch
                pen.stroke(Path { p in p.move(to: CGPoint(x: c.x - 9, y: c.y)); p.addQuadCurve(to: CGPoint(x: c.x + 9, y: c.y), control: CGPoint(x: c.x, y: c.y - 8))
                    p.addQuadCurve(to: CGPoint(x: c.x - 9, y: c.y), control: CGPoint(x: c.x, y: c.y + 8)) }, opacity: 0.7)
                pen.dot(c, r: 4.5)
                pen.text(eye == .left ? "L" : "R", at: CGPoint(x: c.x, y: c.y + 18), size: 8, color: pen.tint)
            } else if s.stance.isOneLeg {                                                                  // one-leg stick figure
                pen.circle(CGPoint(x: c.x, y: c.y - 14), r: 3.5, opacity: 0.8)
                pen.line(CGPoint(x: c.x, y: c.y - 10), CGPoint(x: c.x, y: c.y + 4))
                pen.line(CGPoint(x: c.x, y: c.y + 4), CGPoint(x: c.x, y: c.y + 14))
                pen.line(CGPoint(x: c.x, y: c.y + 4), CGPoint(x: c.x + (s.stance == .rightLeg ? 6 : -6), y: c.y + 9), opacity: 0.7)
                pen.text(s.stance == .rightLeg ? "R" : "L", at: CGPoint(x: c.x, y: c.y + 22), size: 8, color: pen.tint)
            } else if s.task == .crossHand {                                                               // arc between hands
                pen.stroke(Path { p in p.move(to: CGPoint(x: c.x - 16, y: c.y + 8)); p.addQuadCurve(to: CGPoint(x: c.x + 16, y: c.y + 8), control: CGPoint(x: c.x, y: c.y - 18)) },
                           opacity: 0.6, dash: [2, 2.5])
                pen.circle(CGPoint(x: c.x, y: c.y - 5), r: 3.5)
                for dx in [-16.0, 16.0] { pen.line(CGPoint(x: c.x + dx - 5, y: c.y + 12), CGPoint(x: c.x + dx + 5, y: c.y + 12), opacity: 0.7) }
            } else {                                                                                       // one hand, vertical throw
                pen.line(CGPoint(x: c.x, y: c.y + 6), CGPoint(x: c.x, y: c.y - 8), opacity: 0.45, dash: [2, 2])
                pen.circle(CGPoint(x: c.x, y: c.y - 12), r: 3.5)
                pen.line(CGPoint(x: c.x - 6, y: c.y + 10), CGPoint(x: c.x + 6, y: c.y + 10), opacity: 0.8)
                pen.text(s.task == .rightHand ? "R" : "L", at: CGPoint(x: c.x, y: c.y + 20), size: 8, color: pen.tint)
            }
            pen.text(String(format: "%02d", s.number), at: CGPoint(x: r.midX, y: 112), size: 8, color: pen.tint.opacity(0.7), weight: .medium)
            x += w
        }
        pen.line(CGPoint(x: 16, y: 124), CGPoint(x: 264, y: 124), opacity: 0.2)
        pen.text("240 s aktive Zeit", at: CGPoint(x: 140, y: 20), size: 9, color: pen.tint.opacity(0.75), weight: .medium)
    }

    // MARK: Thumb–Pinky Switch – two upright fists, palms towards the user (own view)

    /// One upright fist seen from the palm side. `inner` = +1 when the thumb side faces right (the user's left hand),
    /// -1 when it faces left (right hand). The four fingers sit side by side, index on the thumb side, little finger on the
    /// outer side; extended fingers point up. The extended thumb starts inside its own fist and points up, slightly away
    /// from the other hand, so it clearly belongs to this hand.
    private func thumbPinkyFist(_ pen: Pen, center c: CGPoint, inner s: CGFloat, thumbOut: Bool, pinkyOut: Bool, scale k: CGFloat) {
        let w = 50 * k, h = 54 * k, top = c.y - h / 2
        let body = Path(roundedRect: CGRect(x: c.x - w / 2, y: top, width: w, height: h), cornerRadius: 14 * k)
        pen.shade(body, opacity: 0.12)
        pen.stroke(body)
        pen.line(CGPoint(x: c.x - 15 * k, y: top + h), CGPoint(x: c.x - 13 * k, y: top + h + 16 * k), opacity: 0.4)   // wrist
        pen.line(CGPoint(x: c.x + 15 * k, y: top + h), CGPoint(x: c.x + 13 * k, y: top + h + 16 * k), opacity: 0.4)
        // Curled fingers: index (thumb side) … little finger (outer side), each a folded segment across the top.
        for i in 0..<4 {
            let x = c.x + s * (w / 2 - 9 * k - CGFloat(i) * 10.5 * k)                         // i = 0: index next to the thumb
            let isPinky = i == 3
            if isPinky && pinkyOut {
                let finger = Path(roundedRect: CGRect(x: x - 4.5 * k, y: top - 34 * k, width: 9 * k, height: 40 * k), cornerRadius: 4.5 * k)
                pen.fill(finger, opacity: 0.16)
                pen.stroke(finger)
                pen.line(CGPoint(x: x - 3 * k, y: top - 18 * k), CGPoint(x: x + 3 * k, y: top - 18 * k), opacity: 0.35)   // joint
            } else {
                pen.stroke(Path(roundedRect: CGRect(x: x - 4.5 * k, y: top + 3 * k, width: 9 * k, height: 17 * k), cornerRadius: 4.5 * k),
                           opacity: 0.7)
            }
        }
        // Thumb on the inner side: extended up and slightly inwards, otherwise folded across the curled fingers.
        let base = CGPoint(x: c.x + s * (w / 2 - 8 * k), y: top + 30 * k)
        if thumbOut {
            let thumb = Path(roundedRect: CGRect(x: -5.5 * k, y: -44 * k, width: 11 * k, height: 46 * k), cornerRadius: 5.5 * k)
                .applying(CGAffineTransform(rotationAngle: -s * 0.12).concatenating(CGAffineTransform(translationX: base.x, y: base.y)))
            pen.fill(thumb, opacity: 0.16)
            pen.stroke(thumb)
        } else {
            pen.stroke(Path { p in
                p.move(to: base)
                p.addQuadCurve(to: CGPoint(x: c.x - s * 6 * k, y: top + 24 * k), control: CGPoint(x: c.x + s * 8 * k, y: top + 34 * k))
            }, opacity: 0.8)
        }
    }

    private func drawThumbPinky(_ pen: Pen, position: ThumbPinkyPosition, label: Bool, origin o: CGPoint = CGPoint(x: 140, y: 82),
                                scale k: CGFloat = 1) {
        let left = CGPoint(x: o.x - 27 * k, y: o.y), right = CGPoint(x: o.x + 27 * k, y: o.y)   // fists touch lightly
        thumbPinkyFist(pen, center: left, inner: 1, thumbOut: position.leftExtended == .thumb,
                       pinkyOut: position.leftExtended == .littleFinger, scale: k)
        thumbPinkyFist(pen, center: right, inner: -1, thumbOut: position.rightExtended == .thumb,
                       pinkyOut: position.rightExtended == .littleFinger, scale: k)
        pen.text("L", at: CGPoint(x: left.x, y: o.y + 50 * k), size: 10 * k, color: pen.tint)
        pen.text("R", at: CGPoint(x: right.x, y: o.y + 50 * k), size: 10 * k, color: pen.tint)
        if label { pen.text(position == .a ? "A" : "B", at: CGPoint(x: o.x + 92 * k, y: o.y - 46 * k), size: 13 * k, color: pen.tint) }
    }

    /// Position A and position B side by side with the switch arrows between them.
    private func drawThumbPinkySwitch(_ pen: Pen) {
        drawThumbPinky(pen, position: .a, label: false, origin: CGPoint(x: 70, y: 84), scale: 0.78)
        drawThumbPinky(pen, position: .b, label: false, origin: CGPoint(x: 210, y: 84), scale: 0.78)
        pen.text("A", at: CGPoint(x: 70, y: 14), size: 11, color: pen.tint)
        pen.text("B", at: CGPoint(x: 210, y: 14), size: 11, color: pen.tint)
        for (y, d) in [(70.0, 1.0), (84.0, -1.0)] {
            let a = CGPoint(x: 140 - 12 * d, y: y), b = CGPoint(x: 140 + 12 * d, y: y)
            pen.line(a, b, opacity: 0.6)
            pen.line(b, CGPoint(x: b.x - 4 * d, y: b.y - 3), opacity: 0.6)
            pen.line(b, CGPoint(x: b.x - 4 * d, y: b.y + 3), opacity: 0.6)
        }
    }

    // MARK: Zungen-Kreis – schematic oral vestibule (frontal), tongue tip circling between tooth rows and lips

    /// Pictogram, not anatomy art: lips (outer contour), the tooth rows slightly apart (inner), and between them the
    /// vestibule as a dashed loop – the tongue tip stays on this loop and never passes through the teeth. Arrows show
    /// the direction seen from the user. With `fixation`, a stationary point to the side with a dashed gaze line.
    private func drawTongue(_ pen: Pen, clockwise: Bool, fixation: Bool) {
        let c = CGPoint(x: fixation ? 112 : 140, y: 70)
        // Lips: outer mouth contour, lips closed (a soft line where they meet).
        let lips = Path(ellipseIn: CGRect(x: c.x - 74, y: c.y - 46, width: 148, height: 92))
        pen.shade(lips, opacity: 0.1)
        pen.stroke(lips, opacity: 0.55)
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: c.x - 60, y: c.y)); p.addQuadCurve(to: CGPoint(x: c.x + 60, y: c.y), control: CGPoint(x: c.x, y: c.y + 5))
        }, opacity: 0.3)
        // Tooth rows (upper / lower), slightly apart.
        for (y, h) in [(c.y - 20, 16.0), (c.y + 5, 15.0)] {
            pen.stroke(Path(roundedRect: CGRect(x: c.x - 38, y: y, width: 76, height: h), cornerRadius: 7), opacity: 0.45)
            for k in 1...4 {
                let x = c.x - 38 + Double(k) * 76 / 5
                pen.line(CGPoint(x: x, y: y + 2), CGPoint(x: x, y: y + h - 2), opacity: 0.2)
            }
        }
        // Vestibule path: between the tooth rows and the lips.
        let rx = 56.0, ry = 33.0
        pen.stroke(Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: 2 * rx, height: 2 * ry)), opacity: 0.6, dash: [2, 3])
        // Direction arrows (screen y grows downward; clockwise as seen by the user facing forward = as drawn).
        for a in [-0.5, 2.64] {
            let s = clockwise ? 1.0 : -1.0
            let p0 = CGPoint(x: c.x + rx * cos(a), y: c.y + ry * sin(a))
            let p1 = CGPoint(x: c.x + rx * cos(a + 0.18 * s), y: c.y + ry * sin(a + 0.18 * s))
            let ang = atan2(p1.y - p0.y, p1.x - p0.x)
            for w in [-0.5, 0.5] {
                pen.line(p1, CGPoint(x: p1.x - 7 * cos(ang + w), y: p1.y - 7 * sin(ang + w)), opacity: 0.75)
            }
        }
        // Tongue tip on the path.
        let tip = CGPoint(x: c.x + rx * cos(0.9), y: c.y + ry * sin(0.9))
        pen.glow(at: tip, radius: 10)
        pen.dot(tip, r: 3.5)
        if fixation {
            let target = CGPoint(x: 252, y: 40)
            pen.glow(at: target, radius: 11)
            pen.dot(target, r: 3)
            pen.line(CGPoint(x: c.x + 76, y: c.y - 18), CGPoint(x: target.x - 9, y: target.y + 2), opacity: 0.45, dash: [2, 3])
        }
    }

    // MARK: Unendlicher Daumen-Kreis – lying figure eight (Lissajous 1:2), the path as faint guide in the illustration only

    private func drawInfinity(_ pen: Pen, thumb: Bool) {
        let c = CGPoint(x: 140, y: 70), a = 100.0, b = 42.0
        let path = Path { p in
            for k in 0...120 {
                let ph = Double(k) / 120 * 2 * .pi
                let pt = CGPoint(x: c.x + a * sin(ph), y: c.y + b * sin(2 * ph))
                if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
        pen.stroke(path, opacity: 0.35, dash: [2, 4])
        // Direction arrows on both loops.
        for ph in [0.6, 3.75] {
            let p0 = CGPoint(x: c.x + a * sin(ph), y: c.y + b * sin(2 * ph))
            let p1 = CGPoint(x: c.x + a * sin(ph + 0.12), y: c.y + b * sin(2 * (ph + 0.12)))
            let ang = atan2(p1.y - p0.y, p1.x - p0.x)
            for s in [-1.0, 1.0] {
                pen.line(p1, CGPoint(x: p1.x - 7 * cos(ang + s * 0.5), y: p1.y - 7 * sin(ang + s * 0.5)), opacity: 0.6)
            }
        }
        let dot = CGPoint(x: c.x + a * sin(1.1), y: c.y + b * sin(2.2))
        if thumb {
            // Thumb (upright) with the nail as the fixation point.
            pen.stroke(Path(roundedRect: CGRect(x: dot.x - 7, y: dot.y - 12, width: 14, height: 30), cornerRadius: 7))
            pen.stroke(Path(roundedRect: CGRect(x: dot.x - 4.5, y: dot.y - 9, width: 9, height: 8), cornerRadius: 3), opacity: 0.7)
            pen.glow(at: CGPoint(x: dot.x, y: dot.y - 5), radius: 12)
        } else {
            pen.glow(at: dot, radius: 16)
            pen.dot(dot, r: 5)
        }
    }

    // MARK: Smooth Pursuit 2.0 – oval with variable speed, smooth directional path, real-world arc

    private func drawPursuitPath(_ pen: Pen, directional: Bool) {
        let c = CGPoint(x: 140, y: 70), a = 104.0, b = 46.0
        func point(_ ph: Double) -> CGPoint {
            directional ? CGPoint(x: c.x + a * sin(2 * ph), y: c.y + b * sin(3 * ph + PursuitPath.directionalPhaseOffset))
                        : CGPoint(x: c.x + a * sin(ph), y: c.y - b * cos(ph))
        }
        pen.stroke(Path { p in
            for k in 0...240 {
                let pt = point(Double(k) / 240 * 2 * .pi)
                if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }, opacity: 0.18)
        if directional {
            pen.stroke(Path { p in
                for k in 0...240 {
                    let pt = point(Double(k) / 240 * 2 * .pi)
                    if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }, opacity: 0.35, dash: [2, 4])
        } else {
            // Speed marks: dots spaced by the target's progress per time step – close where it is slow, wide where fast.
            let m = PursuitPath.speedModulationDepth
            var ph = 0.0
            for k in 0..<44 {
                pen.dot(point(ph), r: 1.4)
                ph += 2 * .pi / 44 * (1 + m * sin(2 * .pi * Double(k) / 44))
                if ph > 2 * .pi { break }
            }
        }
        for ph in directional ? [0.35, 2.4] : [0.8, 3.9] {
            let p0 = point(ph), p1 = point(ph + 0.06)
            let ang = atan2(p1.y - p0.y, p1.x - p0.x)
            for s in [-1.0, 1.0] { pen.line(p1, CGPoint(x: p1.x - 7 * cos(ang + s * 0.5), y: p1.y - 7 * sin(ang + s * 0.5)), opacity: 0.6) }
        }
        let dot = point(directional ? 1.0 : 1.3)
        pen.glow(at: dot, radius: 16)
        pen.dot(dot, r: 5)
    }

    private func drawPursuitRealWorld(_ pen: Pen) {
        let arc = Path { p in p.move(to: CGPoint(x: 44, y: 92)); p.addCurve(to: CGPoint(x: 236, y: 60), control1: CGPoint(x: 100, y: 20),
                                                                         control2: CGPoint(x: 170, y: 120)) }
        pen.stroke(arc, opacity: 0.35, dash: [2, 4])
        let dot = CGPoint(x: 140, y: 72)
        pen.stroke(Path(roundedRect: CGRect(x: dot.x - 7, y: dot.y - 12, width: 14, height: 30), cornerRadius: 7))
        pen.stroke(Path(roundedRect: CGRect(x: dot.x - 4.5, y: dot.y - 9, width: 9, height: 8), cornerRadius: 3), opacity: 0.7)
        pen.glow(at: CGPoint(x: dot.x, y: dot.y - 5), radius: 12)
        for (x, y, s) in [(222.0, 58.0, 1.0), (58.0, 86.0, -1.0)] {
            pen.line(CGPoint(x: x, y: y), CGPoint(x: x - s * 7, y: y - 4), opacity: 0.6)
            pen.line(CGPoint(x: x, y: y), CGPoint(x: x - s * 5, y: y + 6), opacity: 0.6)
        }
    }

    // MARK: Near-Far Focus – eye, near pen, far object

    private func drawNearFar(_ pen: Pen) {
        let eye = CGPoint(x: 34, y: 74)
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: eye.x - 10, y: eye.y)); p.addQuadCurve(to: CGPoint(x: eye.x + 12, y: eye.y), control: CGPoint(x: eye.x + 1, y: eye.y - 12))
            p.addQuadCurve(to: CGPoint(x: eye.x - 10, y: eye.y), control: CGPoint(x: eye.x + 1, y: eye.y + 12))
        })
        pen.dot(CGPoint(x: eye.x + 4, y: eye.y), r: 3)
        // Near: a pen held upright at about arm's length.
        let near = CGPoint(x: 104, y: 74)
        pen.stroke(Path(roundedRect: CGRect(x: near.x - 3.5, y: near.y - 26, width: 7, height: 52), cornerRadius: 3.5))
        pen.glow(at: CGPoint(x: near.x, y: near.y - 8), radius: 10)
        pen.dot(CGPoint(x: near.x, y: near.y - 8), r: 2.2)
        pen.text("NAH", at: CGPoint(x: near.x, y: 118), size: 9, color: pen.tint)
        // Far: a distant object (window frame / picture).
        let far = CGPoint(x: 236, y: 70)
        pen.stroke(Path(roundedRect: CGRect(x: far.x - 16, y: far.y - 22, width: 32, height: 40), cornerRadius: 3), opacity: 0.8)
        pen.line(CGPoint(x: far.x - 16, y: far.y - 2), CGPoint(x: far.x + 16, y: far.y - 2), opacity: 0.4)
        pen.dot(CGPoint(x: far.x, y: far.y - 12), r: 2.2)
        pen.text("FERN", at: CGPoint(x: far.x, y: 118), size: 9, color: pen.tint)
        pen.line(CGPoint(x: eye.x + 12, y: eye.y - 2), CGPoint(x: near.x - 4, y: near.y - 8), opacity: 0.75)
        pen.line(CGPoint(x: eye.x + 12, y: eye.y + 1), CGPoint(x: far.x - 17, y: far.y - 12), opacity: 0.35, dash: [2, 4])
        // Switch arrows between near and far.
        pen.line(CGPoint(x: 150, y: 104), CGPoint(x: 196, y: 104), opacity: 0.5)
        pen.line(CGPoint(x: 196, y: 104), CGPoint(x: 191, y: 101), opacity: 0.5)
        pen.line(CGPoint(x: 150, y: 110), CGPoint(x: 196, y: 110), opacity: 0.5)
        pen.line(CGPoint(x: 150, y: 110), CGPoint(x: 155, y: 113), opacity: 0.5)
    }

    // MARK: Physiologischer Seufzer – modelled breath curve (static; the animation is part of the session)

    private func drawBreath(_ pen: Pen, highlight: BreathPhase?) {
        let curve = BreathCurve(pattern: .designDefault)
        let pattern = curve.pattern
        let x0 = 24.0, x1 = 256.0, base = 112.0, top = 30.0
        func point(_ ms: Double, _ level: Double) -> CGPoint {
            CGPoint(x: x0 + (x1 - x0) * ms / pattern.cycleMs, y: base - (base - top) * level)
        }
        func segment(_ phase: BreathPhase) -> Path {
            Path { p in
                for k in 0...40 {
                    let f = Double(k) / 40
                    let pt = point(pattern.startMs(phase) + f * pattern.durationMs(phase), curve.level(phase, progress: f))
                    if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
            }
        }
        // Baseline and the two phase boundaries (faint, technical reference).
        pen.line(CGPoint(x: x0, y: base), CGPoint(x: x1, y: base), opacity: 0.2)
        for phase in [BreathPhase.topUp, .exhale] {
            let x = point(pattern.startMs(phase), 0).x
            pen.line(CGPoint(x: x, y: top - 8), CGPoint(x: x, y: base), opacity: 0.18, dash: [2, 4])
        }
        for phase in PhysiologicalSigh.phases {
            let emphasised = highlight == nil || highlight == phase
            pen.stroke(segment(phase), opacity: emphasised ? 0.95 : 0.25, dash: emphasised ? [] : [2, 4])
        }
        // The guiding dot: at the top of the curve (hero) or at the end of the highlighted phase.
        let dotMs: Double, dotLevel: Double
        switch highlight {
        case nil: (dotMs, dotLevel) = (pattern.startMs(.exhale), 1)
        case .some(let phase): (dotMs, dotLevel) = (pattern.startMs(phase) + pattern.durationMs(phase), curve.level(phase, progress: 1))
        }
        let dot = point(dotMs, dotLevel)
        pen.glow(at: dot, radius: 16)
        pen.dot(dot, r: 4.5)
    }

    // MARK: Box Breathing – the breathing square (static; the session animation follows in B3)

    /// Corners in cycle order: start bottom left, inhale up, hold to the right, exhale down, hold to the left.
    static let boxCorners = [CGPoint(x: 90, y: 120), CGPoint(x: 90, y: 20), CGPoint(x: 190, y: 20), CGPoint(x: 190, y: 120)]
    /// Science Layer hero: 52 × 52 in the top right of the design space (y ≤ 64 of 140), clear of the title block.
    static let boxCornersCompact = [CGPoint(x: 200, y: 64), CGPoint(x: 200, y: 12), CGPoint(x: 252, y: 12), CGPoint(x: 252, y: 64)]

    private func drawBoxSquare(_ pen: Pen, highlight: BreathPhase?, corners: [CGPoint] = NeuroLineArtCanvas.boxCorners) {
        let c = corners
        let side = c[3].x - c[0].x
        let scale = side / 100
        let sides: [(BreathPhase, CGPoint, CGPoint)] = [(.inhale, c[0], c[1]), (.holdFull, c[1], c[2]), (.exhale, c[2], c[3]), (.holdEmpty, c[3], c[0])]
        let center = CGPoint(x: (c[0].x + c[2].x) / 2, y: (c[1].y + c[0].y) / 2)
        pen.glow(at: center, radius: 70 * scale, opacity: 0.06)
        pen.shade(Path(roundedRect: CGRect(x: c[1].x, y: c[1].y, width: side, height: side), cornerRadius: 10 * scale), opacity: 0.06)
        for (phase, a, b) in sides {
            let skipped = skippedPhases.contains(phase)
            let emphasised = !skipped && (highlight == nil || highlight == phase)
            pen.line(a, b, opacity: skipped ? 0.14 : (emphasised ? 0.95 : 0.25), dash: emphasised ? [] : [2, 4])
            guard !skipped else { continue }
            // Small direction mark in the middle of the side (calm, no arrowheads at the corners).
            let m = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
            let d = CGPoint(x: (b.x - a.x) / side, y: (b.y - a.y) / side)
            let n = CGPoint(x: -d.y, y: d.x)
            let k = max(0.6, scale)
            pen.line(CGPoint(x: m.x - 5 * k * d.x + 4 * k * n.x, y: m.y - 5 * k * d.y + 4 * k * n.y), m, opacity: emphasised ? 0.7 : 0.2)
            pen.line(CGPoint(x: m.x - 5 * k * d.x - 4 * k * n.x, y: m.y - 5 * k * d.y - 4 * k * n.y), m, opacity: emphasised ? 0.7 : 0.2)
        }
        // The guiding dot: at the start of the cycle (hero) or at the end of the highlighted side.
        let dot: CGPoint
        switch highlight {
        case .some(let phase): dot = sides.first { $0.0 == phase }?.2 ?? c[0]
        case nil: dot = c[0]
        }
        pen.glow(at: dot, radius: 16 * max(0.6, scale))
        pen.dot(dot, r: 4.5 * max(0.7, scale))
    }

    // MARK: Lateral view of the brain (anatomical outline, main sulci, cerebellum, brainstem)

    private func drawBrain(_ pen: Pen) {
        pen.glow(at: CGPoint(x: 100, y: 64), radius: 80, opacity: 0.07)
        pen.shade(NeuroTabGlyph.outline, opacity: 0.07)
        // Cerebrum outline (frontal pole left).
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: 22, y: 78))
            p.addCurve(to: CGPoint(x: 62, y: 22), control1: CGPoint(x: 18, y: 50), control2: CGPoint(x: 36, y: 28))
            p.addCurve(to: CGPoint(x: 132, y: 17), control1: CGPoint(x: 86, y: 14), control2: CGPoint(x: 110, y: 11))
            p.addCurve(to: CGPoint(x: 178, y: 60), control1: CGPoint(x: 157, y: 23), control2: CGPoint(x: 176, y: 40))
            p.addCurve(to: CGPoint(x: 176, y: 90), control1: CGPoint(x: 181, y: 72), control2: CGPoint(x: 180, y: 84))
            p.addCurve(to: CGPoint(x: 128, y: 104), control1: CGPoint(x: 168, y: 100), control2: CGPoint(x: 146, y: 104))
            p.addCurve(to: CGPoint(x: 64, y: 112), control1: CGPoint(x: 104, y: 106), control2: CGPoint(x: 82, y: 118))
            p.addCurve(to: CGPoint(x: 50, y: 92), control1: CGPoint(x: 52, y: 108), control2: CGPoint(x: 46, y: 100))
            p.addCurve(to: CGPoint(x: 28, y: 94), control1: CGPoint(x: 42, y: 90), control2: CGPoint(x: 34, y: 96))
            p.addCurve(to: CGPoint(x: 22, y: 78), control1: CGPoint(x: 23, y: 91), control2: CGPoint(x: 20, y: 84))
        })
        let sulci: [(CGPoint, CGPoint, CGPoint, CGPoint)] = [
            // Lateral (Sylvian) fissure
            (CGPoint(x: 54, y: 90), CGPoint(x: 76, y: 84), CGPoint(x: 96, y: 74), CGPoint(x: 120, y: 70)),
            // Central sulcus
            (CGPoint(x: 106, y: 17), CGPoint(x: 112, y: 36), CGPoint(x: 94, y: 50), CGPoint(x: 98, y: 72)),
            // Precentral and postcentral sulci
            (CGPoint(x: 88, y: 16), CGPoint(x: 92, y: 32), CGPoint(x: 78, y: 48), CGPoint(x: 82, y: 70)),
            (CGPoint(x: 122, y: 19), CGPoint(x: 126, y: 38), CGPoint(x: 112, y: 52), CGPoint(x: 116, y: 70)),
            // Superior and inferior frontal sulci
            (CGPoint(x: 40, y: 42), CGPoint(x: 52, y: 36), CGPoint(x: 66, y: 40), CGPoint(x: 80, y: 36)),
            (CGPoint(x: 32, y: 62), CGPoint(x: 46, y: 56), CGPoint(x: 62, y: 62), CGPoint(x: 78, y: 56)),
            // Intraparietal sulcus
            (CGPoint(x: 120, y: 48), CGPoint(x: 136, y: 42), CGPoint(x: 150, y: 52), CGPoint(x: 166, y: 50)),
            // Superior temporal sulcus
            (CGPoint(x: 66, y: 101), CGPoint(x: 90, y: 96), CGPoint(x: 112, y: 88), CGPoint(x: 140, y: 86)),
            // Parieto-occipital region
            (CGPoint(x: 160, y: 30), CGPoint(x: 156, y: 46), CGPoint(x: 166, y: 62), CGPoint(x: 162, y: 80)),
        ]
        for (a, c1, c2, b) in sulci {
            pen.stroke(Path { $0.move(to: a); $0.addCurve(to: b, control1: c1, control2: c2) }, opacity: 0.5)
        }
        // Cerebellum with folia.
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: 130, y: 104))
            p.addCurve(to: CGPoint(x: 174, y: 96), control1: CGPoint(x: 136, y: 126), control2: CGPoint(x: 172, y: 124))
        }, opacity: 0.85)
        for k in 1...3 {
            let y = 104 + CGFloat(k) * 4.5
            pen.stroke(Path { p in
                p.move(to: CGPoint(x: 136 + CGFloat(k) * 2, y: y))
                p.addQuadCurve(to: CGPoint(x: 170 - CGFloat(k) * 2, y: y - 4), control: CGPoint(x: 154, y: y + 5))
            }, opacity: 0.35)
        }
        // Brainstem.
        pen.stroke(Path { p in
            p.move(to: CGPoint(x: 116, y: 104)); p.addCurve(to: CGPoint(x: 112, y: 140), control1: CGPoint(x: 118, y: 116), control2: CGPoint(x: 112, y: 128))
            p.move(to: CGPoint(x: 130, y: 106)); p.addCurve(to: CGPoint(x: 126, y: 140), control1: CGPoint(x: 130, y: 118), control2: CGPoint(x: 126, y: 128))
        }, opacity: 0.7)
    }
}
#endif
