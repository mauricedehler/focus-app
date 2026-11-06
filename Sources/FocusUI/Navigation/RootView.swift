import SwiftUI
import FocusCore

/// Entry view: bottom navigation (Home, Neuro, Breathwork, Protocols – preview, not available –, Fortschritt; Profil via the
/// Home header button), one NavigationStack per tab, destinations resolved
/// centrally. The tab bar is shown on the tab roots only; pushed flows (preparation, training, results) use the full
/// screen. Expects `AppModel` and `AppRouter` in the environment (owned by the app entry point).
public struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router

    public init() {}

    public var body: some View {
        tabs
            .task {
                model.load()
                #if DEBUG && canImport(UIKit)
                // No timing diagnostics in QC fixture runs (they would write into the real diagnostics directory).
                if TimingDiagnosticsController.autorunConfiguration != nil, router.path.isEmpty, QCFixture.requestedName() == nil {
                    router.show(.timingDiagnostics)
                }
                QCLaunch.apply(to: router)
                #endif
            }
            #if DEBUG && canImport(UIKit)
            // Glass material study only (`FOCUS_QC_MATERIAL`, GlassMaterialPreview.swift); the regular app is unchanged.
            .fullScreenCover(isPresented: .constant(GlassMaterialPreview.requested != nil)) {
                if let screen = GlassMaterialPreview.requested { GlassMaterialPreview(screen: screen) }
            }
            #endif
    }

    #if canImport(UIKit)
    private var tabs: some View {
        @Bindable var router = router
        return TabView(selection: $router.selectedTab) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                NavigationStack(path: Binding(get: { router.paths[tab] ?? [] }, set: { router.paths[tab] = $0 })) {
                    root(tab)
                        // FOCUS Home Final: the floating Liquid Glass bar; it reaches a little into the home-indicator area
                        // like the reference.
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            HomeTabBar(selection: $router.selectedTab).padding(.horizontal, 6).padding(.bottom, -18)
                        }
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(for: AppRoute.self) { destination($0).drillZoomDestination(for: $0) }
                }
                .modifier(DrillZoomScope())
                .toolbar(.hidden, for: .tabBar)
                .tag(tab)
            }
        }
        .preferredColorScheme(.dark)
        .tint(FocusColor.accentText)
        .onAppear { FocusAppearance.apply() }
    }

    @ViewBuilder
    private func root(_ tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .training: NeuroTrainingView()
        case .breathwork: BreathworkHomeView()
        case .progress: ProgressOverviewView()
        case .profile: ProfileView()
        }
    }
    #else
    private var tabs: some View {
        @Bindable var router = router
        return NavigationStack(path: $router.path) {
            Text("Nur auf iOS verfügbar.")
                .navigationDestination(for: AppRoute.self) { destination($0) }
        }
    }
    #endif

    @ViewBuilder
    private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .history: SessionHistoryView()
        case .sessionDetail(let id): SessionDetailView(sessionId: id)
        case .about: AboutView()
        #if canImport(UIKit)
        case .trash: TrashView()
        case .neuroArea(let id): NeuroAreaView(areaId: id)
        case .routines: RoutinesView()
        case .breathworkLibrary: BreathworkLibraryView()
        case .breathworkCategory(let id): BreathworkCategoryView(category: BreathworkCategory(rawValue: id) ?? .quickReset)
        // BREATH-002 Box Breathing (catalog entry → Breathwork tab).
        case .neuroDrill(BoxBreathing.drillId): BoxIntroductionView()
        case .neuroDrillHistory(BoxBreathing.drillId): BreathHistoryView(drillId: BoxBreathing.drillId)
        case .boxModeSelection: BoxModeSelectionView()
        case .boxInstructions(let configuration): BoxInstructionsView(configuration: configuration)
        case .boxReady(let configuration): BoxReadyView(configuration: configuration)
        // BREATH-004 4-7-8 Breathing (Sleep & Recovery): one self-contained flow, its history as for BREATH-001/-002.
        case .neuroDrill(FourSevenEight.drillId): FourSevenEightFlowView()
        case .neuroDrillHistory(FourSevenEight.drillId): BreathHistoryView(drillId: FourSevenEight.drillId)
        case .neuroDrill(PhysiologicalSigh.drillId): BreathIntroductionView()
        case .neuroDrillHistory(PhysiologicalSigh.drillId): BreathHistoryView()
        case .breathModeSelection: BreathModeSelectionView()
        case .breathInstructions(let mode): BreathInstructionsView(mode: mode)
        case .breathReady(let mode): BreathReadyView(mode: mode)
        case .breathSession(let configuration): BreathSessionView(configuration: configuration)
        // BREATH-003 Interoceptive Focus (B3.3; reached through QC paths only until the card and catalog entry in B3.4).
        case .neuroDrill(InteroceptiveFocus.drillId): BreathFocusIntroductionView()
        case .neuroDrillHistory(InteroceptiveFocus.drillId): BreathFocusHistoryView()
        case .breathFocusInstructions(let configuration): BreathFocusInstructionsView(configuration: configuration)
        case .breathFocusReady(let configuration): BreathFocusReadyView(configuration: configuration)
        case .breathFocusSession(let configuration): BreathFocusSessionView(configuration: configuration)
        case .neuroDrill(Convergence.drillId): ConvergencePreparationView()
        case .neuroDrill(PeripheralAttention.drillId): PeripheralIntroductionView()
        case .neuroDrill(StroopClap.drillId): StroopIntroductionView()
        case .stroopModeSelection: StroopModeSelectionView()
        case .stroopInstructions(let mode): StroopInstructionsView(mode: mode)
        case .stroopReady(.display): StroopDisplayReadyView()
        case .stroopReady(.realWorld): StroopRealWorldReadyView()
        case .stroopSession(let configuration): StroopSessionView(configuration: configuration)
        case .stroopVariantSelection: StroopVariantSelectionView()
        case .stroopMovementSelection: StroopMovementSelectionView()
        case .stroopNamingInstructions(let selection): StroopNamingInstructionsView(selection: selection)
        case .stroopNamingReady(let selection): StroopNamingReadyView(selection: selection)
        case .stroopNamingSession(let configuration): StroopNamingSessionView(configuration: configuration)
        case .neuroDrill(VORCancellation.drillId): VORIntroductionView()
        case .vorModeSelection: VORModeSelectionView()
        case .vorInstructions(let mode): VORInstructionsView(mode: mode)
        case .vorReady(.display): VORDisplayReadyView()
        case .vorReady(.realWorld): VORRealWorldReadyView()
        case .vorSession(let configuration): VORSessionView(configuration: configuration)
        case .neuroDrill(SmoothPursuit.drillId): PursuitIntroductionView()
        case .pursuitModeSelection: PursuitModeSelectionView()
        case .pursuitInstructions(let variant): PursuitInstructionsView(variant: variant)
        case .pursuitReady(let variant): PursuitReadyView(variant: variant)
        case .pursuitSession(let configuration): PursuitSessionView(configuration: configuration)
        case .neuroDrill(GazeStabilization.drillId): GazeStabIntroductionView()
        case .gazeModeSelection: GazeStabModeSelectionView()
        case .gazeInstructions(let mode): GazeStabInstructionsView(mode: mode)
        case .gazeReady(let mode): GazeStabReadyView(mode: mode)
        case .gazeSession(let configuration): GazeStabSessionView(configuration: configuration)
        case .neuroDrill(TongueCircles.drillId): TongueIntroductionView()
        case .tongueVariantSelection: TongueVariantSelectionView()
        case .tongueInstructions(let variant): TongueInstructionsView(variant: variant)
        case .tongueReady(let variant): TongueReadyView(variant: variant)
        case .tongueSession(let configuration): TongueSessionView(configuration: configuration)
        case .neuroDrill(AntiSaccades.drillId): AntiSaccadeIntroductionView()
        case .antiSaccadeModeSelection: AntiSaccadeModeSelectionView()
        case .antiSaccadeInstructions(let mode): AntiSaccadeInstructionsView(mode: mode)
        case .antiSaccadeReady(let mode): AntiSaccadeReadyView(mode: mode)
        case .antiSaccadeSession(let configuration): AntiSaccadeSessionView(configuration: configuration)
        case .neuroDrill(NeuroBallControl.drillId): BallControlIntroductionView()
        case .ballVariantSelection: BallControlVariantSelectionView()
        case .ballInstructions(let variant): BallControlInstructionsView(variant: variant)
        case .ballReady(let variant): BallControlReadyView(variant: variant)
        case .ballSession(let configuration): BallControlSessionView(configuration: configuration)
        case .neuroDrill(ThumbPinkySwitch.drillId): ThumbPinkyIntroductionView()
        case .thumbPinkyLevelSelection: ThumbPinkyLevelSelectionView()
        case .thumbPinkyInstructions(let level): ThumbPinkyInstructionsView(level: level)
        case .thumbPinkyReady(let level): ThumbPinkyReadyView(level: level)
        case .thumbPinkySession(let configuration): ThumbPinkySessionView(configuration: configuration)
        case .peripheralModeSelection: PeripheralModeSelectionView()
        case .convergenceInstructions: ConvergenceInstructionsView()
        case .convergenceReady: ConvergenceReadyView()
        case .convergenceVariantSelection: ConvergenceVariantSelectionView()
        case .nearFarInstructions: NearFarInstructionsView()
        case .nearFarReady: NearFarReadyView()
        case .nearFarSession(let configuration): NearFarSessionView(configuration: configuration)
        // Neuro Library 2.0, Step D: premium detail page (drills with an ExerciseProfile).
        case .neuroDrill(PreciseSaccades.drillId): ExerciseDetailView(profile: .saccades)
        // V7.5: an unknown drill id never opens another drill – a calm notice with the normal back navigation instead.
        case .neuroDrill(let id): UnavailableDrillView(drillId: id)
        case .saccadeModeSelection: PreciseSaccadesModeSelectionView()
        case .neuroDrillHistory(Convergence.drillId): ConvergenceHistoryView()
        case .neuroDrillHistory(PeripheralAttention.drillId): PeripheralHistoryView()
        case .neuroDrillHistory(StroopClap.drillId): StroopHistoryView()
        case .neuroDrillHistory(VORCancellation.drillId): VORHistoryView()
        case .neuroDrillHistory(SmoothPursuit.drillId): PursuitHistoryView()
        case .neuroDrillHistory(GazeStabilization.drillId): GazeStabHistoryView()
        case .neuroDrillHistory(TongueCircles.drillId): TongueHistoryView()
        case .neuroDrillHistory(AntiSaccades.drillId): AntiSaccadeHistoryView()
        case .neuroDrillHistory(NeuroBallControl.drillId): BallControlHistoryView()
        case .neuroDrillHistory(ThumbPinkySwitch.drillId): ThumbPinkyHistoryView()
        case .neuroDrillHistory(PreciseSaccades.drillId): PreciseSaccadesHistoryView()
        case .neuroDrillHistory(let id): UnavailableDrillView(drillId: id)
        case .saccadePreparation(let mode): SaccadeInstructionsView(mode: mode)
        case .saccadeReady(.display): DisplaySaccadePreparationView()
        case .saccadeReady(.realWorld): RealWorldSaccadePreparationView()
        case .saccadeRemember(let mode): ExerciseRememberView(profile: .saccades, flow: .saccades(mode))
        case .saccadeSession(let configuration): SaccadeSessionView(configuration: configuration)
        case .convergenceSession(let configuration): ConvergenceSessionView(configuration: configuration)
        case .peripheralPreparation(let mode): PeripheralInstructionsView(mode: mode)
        case .peripheralReady(.display): PeripheralDisplayPreparationView()
        case .peripheralReady(.realWorld): PeripheralRealWorldPreparationView()
        case .peripheralSession(let configuration): PeripheralSessionView(configuration: configuration)
        #else
        case .routines, .breathworkLibrary, .breathworkCategory, .neuroArea, .neuroDrill, .neuroDrillHistory, .saccadeModeSelection, .saccadePreparation, .saccadeReady, .saccadeRemember, .saccadeSession, .convergenceSession,
             .peripheralPreparation, .peripheralSession, .convergenceInstructions, .convergenceReady,
             .convergenceVariantSelection, .nearFarInstructions, .nearFarReady, .nearFarSession, .peripheralModeSelection,
             .peripheralReady, .trash, .stroopModeSelection, .stroopInstructions, .stroopReady, .stroopSession,
             .stroopVariantSelection, .stroopMovementSelection, .stroopNamingInstructions, .stroopNamingReady, .stroopNamingSession,
             .vorModeSelection, .vorInstructions, .vorReady, .vorSession,
             .pursuitModeSelection, .pursuitInstructions, .pursuitReady, .pursuitSession,
             .gazeModeSelection, .gazeInstructions, .gazeReady, .gazeSession,
             .tongueVariantSelection, .tongueInstructions, .tongueReady, .tongueSession,
             .antiSaccadeModeSelection, .antiSaccadeInstructions, .antiSaccadeReady, .antiSaccadeSession,
             .ballVariantSelection, .ballInstructions, .ballReady, .ballSession,
             .thumbPinkyLevelSelection, .thumbPinkyInstructions, .thumbPinkyReady, .thumbPinkySession, .breathModeSelection,
             .breathInstructions, .breathReady, .breathSession, .boxModeSelection, .boxInstructions, .boxReady,
             .breathFocusInstructions, .breathFocusReady, .breathFocusSession:
            Text("Nur auf iOS verfügbar.")
        #endif
        #if DEBUG && canImport(UIKit)
        case .timingDiagnostics:
            if QCFixture.requestedName() == nil { TimingDiagnosticsView() }
            else { Text("Timing-Diagnose ist im QC-Fixture-Modus deaktiviert.").padding() }
        case .scienceLayerPreview(let id): ScienceLayerPreview(drillId: id)
        case .neuroLibraryAssetPreview: NeuroLibraryAssetPreview()
        case .calmGlassPreview(let page): CalmGlassPreview(page: page)
        #endif
        }
    }
}

#if canImport(UIKit)
/// V7.5 router fallback: a drill id without its own destination (e.g. a removed or future drill) shows this notice
/// instead of another drill's introduction or history. Nothing is started or saved; the back button stays as usual.
struct UnavailableDrillView: View {
    let drillId: String

    var body: some View {
        ContentUnavailableView("Übung nicht verfügbar", systemImage: "questionmark.circle",
                               description: Text("Diese Übung ist in dieser Version nicht verfügbar."))
            .background(FocusColor.backgroundPrimary.ignoresSafeArea())
            .accessibilityIdentifier("unavailable-drill-\(drillId)")
    }
}
#endif

#if DEBUG && canImport(UIKit)
/// Debug-only visual QC entry: `FOCUS_QC_TAB` (home/training/breathwork/progress/profile) and `FOCUS_QC_PATH` (comma-separated:
/// drill:<id>, modes, steps:<display|real-world>, ready:<display|real-world>, history:<id>, smodes, ssteps:<mode>,
/// sready:<mode>, sstart:<mode>, vmodes, vsteps:<mode>, vready:<mode>, imodes, isteps:<mode>,
/// iready:<mode>, gmodes, gsteps:<mode>, gready:<mode>, gstart:<mode>[+guided], tmodes, tsteps:<variant>, tready:<variant>, tstart:<variant>[+tones], amodes, asteps:<mode>, aready:<mode>, astart:<mode>[+practice], balls, bsteps2:<variant>, bready2:<variant>, bstart2:<variant>, tplevels, tpsteps:<level>, tpready:<level>, tpstart:<level>, bmodes, bsteps:<mode>, bready:<mode>, bstart:<quick-reset|daily-regulation>) open a screen directly, so
/// screenshots are reproducible on every device size. Not part of release builds; no data is touched.
enum QCLaunch {
    /// A Stroop Classic / Movement selection from the QC argument: "classic", "movement" or "movement:<movement>".
    private static func stroopNaming(_ arg: String) -> StroopNamingSelection {
        let parts = arg.components(separatedBy: "+")[0].components(separatedBy: ":")
        let variant = StroopNamingVariant(rawValue: parts[0]) ?? .classic
        return StroopNamingSelection(variant: variant, movement: parts.count > 1 ? StroopMovement(rawValue: parts[1]) : nil)
    }

    /// A BREATH-001 mode from the QC argument (falls back to Quick Reset).
    private static func sighMode(_ arg: String) -> BreathMode {
        BreathMode(rawValue: arg).flatMap { $0.drillId == PhysiologicalSigh.drillId ? $0 : nil } ?? .quickReset
    }

    /// A BREATH-002 configuration from the QC argument: Classic, Custom "custom-box" (4-0-6-2, 2 min: one hold skipped), or
    /// "custom-<in>-<hold>-<out>-<hold>-<min>" for device QA (e.g. custom-3-2-5-0-1); values are clamped like the steppers.
    private static func boxConfiguration(_ arg: String) -> BreathModeConfiguration {
        // `FOCUS_QC_BOX_HAPTICS=1`: the optional phase-change haptics switched on, as on the ready screen (device QA).
        let haptics = ProcessInfo.processInfo.environment["FOCUS_QC_BOX_HAPTICS"] == "1"
        let v = arg.split(separator: "-").dropFirst().compactMap { Int($0) }
        if arg.hasPrefix("custom-"), v.count == 5 {
            return .customBox(.custom(inhaleSeconds: v[0], holdFullSeconds: v[1], exhaleSeconds: v[2], holdEmptySeconds: v[3], durationMinutes: v[4],
                                      hapticCues: haptics))
        }
        return arg == BreathMode.customBox.rawValue
            ? .customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2, durationMinutes: 2, hapticCues: haptics))
            : .classicBox(.classic(hapticCues: haptics))
    }

    @MainActor static func apply(to router: AppRouter) {
        let env = ProcessInfo.processInfo.environment
        if let tab = env["FOCUS_QC_TAB"], let t = [("home", AppTab.home), ("training", .training), ("breathwork", .breathwork), ("progress", .progress),
                                                   ("profile", .profile)].first(where: { $0.0 == tab })?.1 {
            router.selectedTab = t
        }
        // `FOCUS_QC_ORIENTATION=landscape`: the app's own orientation lock (`OrientationLock`, portrait by default) is set to
        // landscape for QC screenshots of adaptive layouts on the own simulator; no simulator or system setting changes.
        if env["FOCUS_QC_ORIENTATION"] == "landscape" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { OrientationLock.set(.landscapeRight) }
        }
        guard let path = env["FOCUS_QC_PATH"], router.path.isEmpty else { return }
        for item in path.split(separator: ",").map(String.init) {
            let parts = item.split(separator: ":", maxSplits: 1).map(String.init)
            let arg = parts.count > 1 ? parts[1] : ""
            let mode = SaccadeMode(rawValue: arg) ?? .display
            switch parts[0] {
            case "area": router.show(.neuroArea(arg))                                     // Neuro Library 2.0 area
            case "drill": router.show(.neuroDrill(arg))
            case "history": router.show(.neuroDrillHistory(arg))
            case "modes": router.show(.saccadeModeSelection)
            case "steps": router.show(.saccadePreparation(mode))
            case "ready": router.show(.saccadeReady(mode))
            case "remember": router.show(.saccadeRemember(mode))                          // Neuro Library 2.0 E4
            case "csteps": router.show(.convergenceInstructions)
            case "cready": router.show(.convergenceReady)
            case "cvariants": router.show(.convergenceVariantSelection)
            case "nfsteps": router.show(.nearFarInstructions)
            case "nfready": router.show(.nearFarReady)
            case "nfstart": router.show(.nearFarSession(NearFarConfiguration()))
            case "cstart": router.show(.convergenceSession(ConvergenceConfiguration()))   // QC only: result screen without taps
            case "pmodes": router.show(.peripheralModeSelection)
            case "psteps": router.show(.peripheralPreparation(PeripheralMode(rawValue: arg) ?? .display))
            case "pready": router.show(.peripheralReady(PeripheralMode(rawValue: arg) ?? .display))
            case "smodes": router.show(.stroopModeSelection)
            case "svariants": router.show(.stroopVariantSelection)
            case "smove": router.show(.stroopMovementSelection)
            case "nsteps": router.show(.stroopNamingInstructions(stroopNaming(arg)))
            case "nready": router.show(.stroopNamingReady(stroopNaming(arg)))
            case "nstart": router.show(.stroopNamingSession(StroopNamingConfiguration(selection: stroopNaming(arg), practice: arg.hasSuffix("+practice"))))
            case "ssteps": router.show(.stroopInstructions(StroopMode(rawValue: arg) ?? .display))
            case "sready": router.show(.stroopReady(StroopMode(rawValue: arg) ?? .display))
            case "sstart": router.show(.stroopSession(StroopMode(rawValue: arg) == .realWorld
                ? .realWorld(StroopRealWorldConfiguration()) : .display(StroopDisplayConfiguration())))
            case "vmodes": router.show(.vorModeSelection)
            case "vsteps": router.show(.vorInstructions(VORMode(rawValue: arg) ?? .display))
            case "vready": router.show(.vorReady(VORMode(rawValue: arg) ?? .display))
            case "imodes": router.show(.pursuitModeSelection)
            case "isteps": router.show(.pursuitInstructions(PursuitVariant.of(modeKey: arg) ?? PursuitVariant(rawValue: arg) ?? .infinity))
            case "iready": router.show(.pursuitReady(PursuitVariant.of(modeKey: arg) ?? PursuitVariant(rawValue: arg) ?? .infinity))
            case "gmodes": router.show(.gazeModeSelection)
            case "tmodes": router.show(.tongueVariantSelection)
            case "amodes": router.show(.antiSaccadeModeSelection)
            case "balls": router.show(.ballVariantSelection)
            case "tplevels": router.show(.thumbPinkyLevelSelection)
            case "tpsteps": router.show(.thumbPinkyInstructions(ThumbPinkyLevel(rawValue: arg) ?? .control))
            case "tpready": router.show(.thumbPinkyReady(ThumbPinkyLevel(rawValue: arg) ?? .control))
            case "tpstart": router.show(.thumbPinkySession(ThumbPinkyConfiguration(level: ThumbPinkyLevel(rawValue: arg) ?? .control)))
            case "bsteps2": router.show(.ballInstructions(BallControlVariant.offered.first { $0.rawValue == arg } ?? .ballControl))
            case "bready2": router.show(.ballReady(BallControlVariant.offered.first { $0.rawValue == arg } ?? .ballControl))
            case "bstart2": router.show(.ballSession(BallControlConfiguration(variant: BallControlVariant.offered.first { $0.rawValue == arg } ?? .ballControl)))
            case "asteps": router.show(.antiSaccadeInstructions(AntiSaccadeMode(rawValue: arg) ?? .display))
            case "aready": router.show(.antiSaccadeReady(AntiSaccadeMode(rawValue: arg) ?? .display))
            case "astart": router.show(.antiSaccadeSession(AntiSaccadeConfiguration(mode: AntiSaccadeMode(rawValue: arg.components(separatedBy: "+")[0]) ?? .display,
                                                                                   practice: arg.hasSuffix("+practice"))))
            case "tsteps": router.show(.tongueInstructions(TongueVariant(rawValue: arg) ?? .quickReset))
            case "tready": router.show(.tongueReady(TongueVariant(rawValue: arg) ?? .quickReset))
            case "tstart": router.show(.tongueSession(TongueConfiguration(variant: TongueVariant(rawValue: arg.components(separatedBy: "+")[0]) ?? .quickReset,
                                                                         audio: arg.hasSuffix("+tones") ? .phaseTones : .silent)))
            case "gsteps": router.show(.gazeInstructions(GazeStabMode(rawValue: arg) ?? .display))
            case "gready": router.show(.gazeReady(GazeStabMode(rawValue: arg) ?? .display))
            case "gstart": router.show(.gazeSession(GazeStabConfiguration(mode: GazeStabMode(rawValue: arg.components(separatedBy: "+")[0]) ?? .display,
                                                                         audio: arg.hasSuffix("+guided") ? .guided : .selfPaced)))
            case "nl2assets": router.show(.neuroLibraryAssetPreview)                     // Neuro Library 2.0 assets
            case "glass": router.show(.calmGlassPreview(arg))                            // Calm Glass: home | materials | parts
            case "science": router.show(.scienceLayerPreview(arg))                       // Science Layer prototype
            case "trash": router.show(.trash)
            case "bwlib": router.show(.breathworkLibrary)                                 // Breathwork Library
            case "bwcat": router.show(.breathworkCategory(arg))
            case "x478": router.show(.neuroDrill(FourSevenEight.drillId))               // BREATH-004 4-7-8 Breathing
            case "routines": router.show(.routines)                                      // FOCUS Routinen
            case "bmodes": router.show(.breathModeSelection)
            // BREATH-001 modes only: BREATH-002 has no screens before C1.
            case "bsteps": router.show(.breathInstructions(sighMode(arg)))
            case "bready": router.show(.breathReady(sighMode(arg)))
            // BREATH-002 (B2): xmodes, xsteps:<classic-box|custom-box>, xready:<classic-box|custom-box>.
            case "xmodes": router.show(.boxModeSelection)
            case "xsteps": router.show(.boxInstructions(boxConfiguration(arg)))
            case "xready": router.show(.boxReady(boxConfiguration(arg)))
            case "xstart": router.show(.breathSession(boxConfiguration(arg)))
            case "bstart": router.show(.breathSession(BreathMode(rawValue: arg) == .dailyRegulation
                ? .dailyRegulation(BreathDailyConfiguration()) : .quickReset(BreathQuickResetConfiguration())))
            // BREATH-003 (B3.3): bfintro, bfsteps, bfready:<minutes>, bfocus:<minutes> (5 / 10 / 13 / 17 / 20).
            case "bfintro": router.show(.neuroDrill(InteroceptiveFocus.drillId))
            case "bfsteps": router.show(.breathFocusInstructions(.standard))
            case "bfready": router.show(.breathFocusReady(BreathFocusConfiguration(durationMinutes: Int(arg) ?? 17) ?? .standard))
            case "bfocus": router.show(.breathFocusSession(BreathFocusConfiguration(durationMinutes: Int(arg) ?? 17) ?? .standard))
            default: break
            }
        }
    }
}
#endif
