import Foundation
import Observation
import FocusCore

/// Every destination of the app. New flows (readiness, drills, focus session, results)
/// are added here in later phases.
public enum AppRoute: Hashable, Sendable {
    case history
    case sessionDetail(UUID)
    case about
    /// Profil › Daten & Verlauf › Papierkorb (Session Data Safety V1).
    case trash
    /// Neuro Library 2.0: one training area of the Training tab with its drills (`NeuroTrainingArea` raw value).
    case neuroArea(String)
    /// Entry of a neuro drill (by DrillDefinition id), e.g. the mode selection of Präzise Sakkaden.
    case neuroDrill(String)
    /// Session history of one neuro drill, separated by mode.
    case neuroDrillHistory(String)
    /// Präzise Sakkaden: mode selection (after the introduction), instructions for a mode, ready screen.
    case saccadeModeSelection
    case saccadePreparation(SaccadeMode)
    case saccadeReady(SaccadeMode)
    /// Neuro Library 2.0 (E4): REMEMBER – the short reminder before the ready screen (instructions done, < 2 sessions).
    case saccadeRemember(SaccadeMode)
    case saccadeSession(SaccadeModeConfiguration)
    /// Konvergenz & Divergenz: training (preparation → training → optional relaxation → result).
    case convergenceSession(ConvergenceConfiguration)
    /// Konvergenz & Divergenz: instructions (UNDERSTAND) and ready screen.
    case convergenceInstructions
    case convergenceReady
    /// Neurodrill 02 variants: overview (after DISCOVER), Near-Far Focus instructions, ready screen and session.
    case convergenceVariantSelection
    case nearFarInstructions
    case nearFarReady
    case nearFarSession(NearFarConfiguration)
    /// Peripheres Sehen & Peripheres Tippen: preparation of one mode, then the training.
    /// Peripheres Sehen & Tippen: mode selection (after the introduction), instructions of a mode, ready screen.
    case peripheralModeSelection
    case peripheralPreparation(PeripheralMode)
    case peripheralReady(PeripheralMode)
    case peripheralSession(PeripheralModeConfiguration)
    /// Stroop-Klatschen: mode selection (after the introduction), instructions of a mode, ready screen, then the flow
    /// colour check → practice → training → cool-down → result.
    case stroopModeSelection
    case stroopInstructions(StroopMode)
    case stroopReady(StroopMode)
    case stroopSession(StroopModeConfiguration)
    /// Stroop module: variant overview (Classic / Reaction / Movement), movement choice, and instructions, ready screen and
    /// session of Classic / Movement. Reaction goes on to the existing `stroopModeSelection`.
    case stroopVariantSelection
    case stroopMovementSelection
    case stroopNamingInstructions(StroopNamingSelection)
    case stroopNamingReady(StroopNamingSelection)
    case stroopNamingSession(StroopNamingConfiguration)
    /// VOR-Unterdrückung: mode selection, instructions of a mode, ready screen, then the session.
    case vorModeSelection
    case vorInstructions(VORMode)
    case vorReady(VORMode)
    case vorSession(VORModeConfiguration)
    /// Unendlicher Daumen-Kreis: mode selection, instructions of a mode, ready screen, then the session.
    case pursuitModeSelection
    case pursuitInstructions(PursuitVariant)
    case pursuitReady(PursuitVariant)
    case pursuitSession(PursuitModeConfiguration)
    /// Blickstabilisation (VOR × 1): mode selection, instructions of a mode, ready screen (audio choice), then the session.
    case gazeModeSelection
    case gazeInstructions(GazeStabMode)
    case gazeReady(GazeStabMode)
    case gazeSession(GazeStabConfiguration)
    /// Zungen-Kreis (real world only): variant selection, instructions of a variant, ready screen, then the session.
    case tongueVariantSelection
    case tongueInstructions(TongueVariant)
    case tongueReady(TongueVariant)
    case tongueSession(TongueConfiguration)
    /// Anti-Sakkaden: mode selection, instructions of a mode, ready screen, then the session (display: practice first).
    case antiSaccadeModeSelection
    case antiSaccadeInstructions(AntiSaccadeMode)
    case antiSaccadeReady(AntiSaccadeMode)
    case antiSaccadeSession(AntiSaccadeConfiguration)
    /// Neuro Ball Control: variant selection (after DISCOVER), instructions of a variant, ready screen, session.
    case ballVariantSelection
    case ballInstructions(BallControlVariant)
    case ballReady(BallControlVariant)
    case ballSession(BallControlConfiguration)
    /// Thumb–Pinky Switch: level selection (after DISCOVER), instructions of a level, ready screen, session.
    case thumbPinkyLevelSelection
    case thumbPinkyInstructions(ThumbPinkyLevel)
    case thumbPinkyReady(ThumbPinkyLevel)
    case thumbPinkySession(ThumbPinkyConfiguration)
    /// BREATH-001 Physiologischer Seufzer: mode selection (after DISCOVER) and the instructions of a mode. The entry is
    /// `.neuroDrill(PhysiologicalSigh.drillId)`, the history `.neuroDrillHistory(PhysiologicalSigh.drillId)`.
    case breathModeSelection
    case breathInstructions(BreathMode)
    /// Ready screen of a mode (cycles 1–3 for Quick Reset, optional haptics and end sound), then the guided session.
    case breathReady(BreathMode)
    case breathSession(BreathModeConfiguration)
    /// BREATH-002 Box Breathing: mode selection, the instructions of a configuration (they follow the chosen holds) and
    /// the ready screen. DISCOVER and history use `.neuroDrill(BoxBreathing.drillId)` / `.neuroDrillHistory(BoxBreathing.drillId)`;
    /// the session is the shared `.breathSession`.
    case boxModeSelection
    case boxInstructions(BreathModeConfiguration)
    case boxReady(BreathModeConfiguration)
    /// FOCUS Routinen (design approved 02.11.2026): the Routinen page from the routine card on Home – labelled sample
    /// data until the routine phase.
    case routines
    /// Breathwork Premium: the list of both breathing exercises (with their introduction), from "Alle anzeigen".
    case breathworkLibrary
    /// Breathwork Library: the exercise selection of one area (`BreathworkCategory` raw value).
    case breathworkCategory(String)
    /// BREATH-003 Breath & Focus / Interoceptive Focus (B3.3): mandatory instructions (repeatable), ready screen with the
    /// duration choice, session. Introduction and history use `.neuroDrill` / `.neuroDrillHistory(InteroceptiveFocus.drillId)`.
    /// Not linked from the Breathwork page yet (card and catalog: B3.4).
    case breathFocusInstructions(BreathFocusConfiguration)
    case breathFocusReady(BreathFocusConfiguration)
    case breathFocusSession(BreathFocusConfiguration)
    #if DEBUG && canImport(UIKit)
    /// Developer-only timing check. Not compiled into release builds.
    case timingDiagnostics
    /// Science Layer prototype (Home V4 / Science Layer review only).
    case scienceLayerPreview(String)
    /// Neuro Library 2.0 step B: the approved artworks in their planned card formats (asset review only).
    case neuroLibraryAssetPreview
    /// Home & Routinen redesign, Phase 1: the Calm Glass review pages ("home", "materials", "parts"; design review only).
    case calmGlassPreview(String)
    #endif
}

/// Areas of the bottom navigation.
public enum AppTab: Hashable, Sendable, CaseIterable {
    case home, training, breathwork, progress, profile
}

/// One navigation stack per tab, so flows can be pushed/reset programmatically. `path` always refers to the selected
/// tab, so existing flows (drill → preparation → session → back to the drill) work unchanged in every tab.
@MainActor
@Observable
public final class AppRouter {
    public var selectedTab: AppTab = .home
    public var paths: [AppTab: [AppRoute]] = [:]

    public init() {}

    public var path: [AppRoute] {
        get { paths[selectedTab] ?? [] }
        set { paths[selectedTab] = newValue }
    }

    public func show(_ route: AppRoute) { path.append(route) }
    public func popToRoot() { path.removeAll() }
}
