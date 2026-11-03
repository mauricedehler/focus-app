#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// FOCUS signature neurodrill icons (V7.3.1, docs/design/V7_PREMIUM_UI_REFINEMENT.md §11). Real SF custom symbols from
/// `Resources/FocusSymbols.xcassets` (editable source: `design/icons/source/focus-icons.swift`), so they behave like SF
/// Symbols: size and weight from `.font`, colour from `.foregroundStyle`, Large Content Viewer support. Active in all
/// builds; if an asset cannot be loaded, the drill's previous SF Symbol is shown instead.
enum FocusSymbol: String, CaseIterable {
    /// Sakkaden: two fixation targets, a quick targeted jump.
    case saccadesJump = "focus.saccades.jump"
    /// Konvergenz & Divergenz: two eyes, visual axes converging on a near target.
    case convergenceNear = "focus.convergence.near"
    /// Peripheres Sehen & Tippen: central fixation cross, a stimulus at the edge of the visual field.
    case peripheralField = "focus.peripheral.field"
    /// Stroop B: word card above the two answers ✓ / ✕ (stimulus–response conflict).
    case stroopConflict = "focus.stroop.conflict"
    /// VOR B: head and target joined as one unit, a rotation arrow above (they turn together).
    case vorMovingTarget = "focus.vor.movingtarget"
    /// Unendlicher Daumen-Kreis: a lying figure eight with a moving target.
    case pursuitEight = "focus.pursuit.eight"
    /// Blickstabilisation (VOR × 1): a stationary target above the head, the head turns between two side arrows.
    case vorStabilization = "focus.vor.stabilization"
    /// Zungen-Kreis: closed lips with a circular arrow (the tongue tip circles in the oral vestibule).
    case tongueCircle = "focus.tongue.circle"
    /// Anti-Sakkaden: centre point, a rotating target on one side and the gaze arrow to the opposite target.
    case antiSaccade = "focus.antisaccade.opposite"
    /// Neuro Ball Control: an open hand with the ball above it on a dashed arc.
    case ballControl = "focus.ball.control"
    /// Thumb–Pinky Switch: two upright fists, one with the thumb, one with the little finger out.
    case thumbPinky = "focus.thumb.pinky"

    /// SF Symbol shown when the custom symbol cannot be loaded (the drill's previous Home symbol).
    var fallback: String {
        switch self {
        case .saccadesJump: "eye"
        case .convergenceNear: "arrow.down.right.and.arrow.up.left"
        case .peripheralField: "scope"
        case .stroopConflict: "hands.clap"
        case .vorMovingTarget: "gyroscope"
        case .pursuitEight: "infinity"
        case .vorStabilization: "dot.scope"
        case .tongueCircle: "mouth"
        case .antiSaccade: "arrow.left.arrow.right"
        case .ballControl: "tennisball"
        case .thumbPinky: "hand.raised.fingers.spread"
        }
    }

    /// True when the compiled asset catalog contains the symbol.
    var isBundled: Bool { UIImage(named: rawValue, in: .module, with: nil) != nil }

    /// The custom symbol when bundled, otherwise the SF fallback – one call site for Home, library, introductions.
    var image: Image { isBundled ? Image(rawValue, bundle: .module) : Image(systemName: fallback) }

    /// Symbol of each of the eleven neuro drills.
    static func forDrill(_ drillId: String) -> FocusSymbol? {
        switch drillId {
        case PreciseSaccades.drillId: .saccadesJump
        case Convergence.drillId: .convergenceNear
        case PeripheralAttention.drillId: .peripheralField
        case StroopClap.drillId: .stroopConflict
        case VORCancellation.drillId: .vorMovingTarget
        case SmoothPursuit.drillId: .pursuitEight
        case GazeStabilization.drillId: .vorStabilization
        case TongueCircles.drillId: .tongueCircle
        case AntiSaccades.drillId: .antiSaccade
        case NeuroBallControl.drillId: .ballControl
        case ThumbPinkySwitch.drillId: .thumbPinky
        default: nil
        }
    }

}
#endif
