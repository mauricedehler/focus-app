import Foundation
import Testing
@testable import FocusCore

/// Neuro Design V2: line-art illustrations, training cards and the Präzise-Sakkaden introduction flow. The UI layer is
/// not importable here, so these checks read the sources: protocol completeness, flow order and the guard rails.
@Suite struct NeuroDesignV2Tests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// Flow: card → detail page (Neuro Library 2.0) → mode selection → instructions (chosen mode) → ready → training.
    @Test func saccadeIntroductionFlowOrder() throws {
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(rootView.contains("case .neuroDrill(PreciseSaccades.drillId): ExerciseDetailView(profile: .saccades)"))
        #expect(rootView.contains("case .saccadeModeSelection: PreciseSaccadesModeSelectionView()"))
        #expect(rootView.contains("case .saccadePreparation(let mode): SaccadeInstructionsView(mode: mode)"))
        #expect(rootView.contains("case .saccadeReady(.display): DisplaySaccadePreparationView()")
            && rootView.contains("case .saccadeReady(.realWorld): RealWorldSaccadePreparationView()"))
        #expect(rootView.contains("case .saccadeSession(let configuration): SaccadeSessionView(configuration: configuration)"))
        let intro = try text("Sources/FocusUI/Neuro/PreciseSaccadesIntroViews.swift")
        #expect(try text("Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift")
            .contains("guard let mode = LastUsedMode.saccadeMode(sessions: sessions) else { return .saccadeModeSelection }"))   // detail → mode selection without a last mode
        #expect(intro.contains("AdaptiveNavigation.replaceTop(with: .saccadeReady(mode), router: router)"))   // instructions → ready (also skip)
        let views = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(views.contains("router.show(.saccadeSession(.display(configuration)))")
            && views.contains("router.show(.saccadeSession(.realWorld(RealWorldSaccadeConfiguration())))"))
        // Other drills keep their entry screens; the training card opens the drill entry for every drill.
        #expect(rootView.contains("case .neuroDrill(Convergence.drillId): ConvergencePreparationView()")
            && rootView.contains("case .neuroDrill(PeripheralAttention.drillId): PeripheralIntroductionView()"))
        #expect(try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift").contains("router.show(.neuroDrill(drill.id))"))
    }

    /// Every protocol text of the chosen mode appears in its instructions (complete, unchanged, nothing invented).
    @Test func instructionsContainTheCompleteProtocolOfTheChosenMode() throws {
        let intro = try text("Sources/FocusUI/Neuro/PreciseSaccadesIntroViews.swift")
        let display = intro.components(separatedBy: "case .display:")[1].components(separatedBy: "case .realWorld:")[0]
        let real = intro.components(separatedBy: "case .realWorld:")[1].components(separatedBy: "struct SaccadeInstructionsView")[0]
        for i in 0...3 { #expect(display.contains("p[\(i)]"), "display step text \(i)") }
        // Step text 5 ("Vermeide extreme …") is part of the complete display safety notice.
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("(mode == .display ? [DisplaySaccadePreparationView.steps[4]] : [])"))
        #expect(display.contains("DisplaySaccadePreparationView.steps") && display.contains("SaccadeTexts.safety"))
        for i in 0...6 { #expect(real.contains("p[\(i)]"), "positioning text \(i)") }
        #expect(real.contains("RealWorldSaccadePreparationView.positioning") && real.contains("RealWorldSaccadePreparationView.training")
            && real.contains("SaccadeTexts.safety"))
        #expect(!display.contains("positioning") && !real.contains("DisplaySaccadePreparationView.steps"))   // no mode mix-up
        // The protocol texts themselves are unchanged (the single source in the ready-screen types).
        let views = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        for snippet in ["ungefähr 50–60 cm, sofern du beide Ziele klar erkennen kannst.", "Richte den Bildschirm möglichst frontal zu deinen Augen aus.",
                        "Halte deinen Kopf entspannt und möglichst ruhig.", "Sobald du ihn scharf und sauber siehst, springe mit dem Blick direkt zum rechten Punkt",
                        "Vermeide extreme oder schmerzhafte Augenbewegungen.", "Halte die Daumen ungefähr 20–25 cm auseinander.",
                        "Halte den Kopf möglichst ruhig, ohne den Nacken anzuspannen.", "Wiederhole die Blickwechsel in deinem eigenen Tempo.",
                        "Beende die Übung bei Schwindel, Doppelbildern, Kopfschmerzen oder deutlichen Augenbeschwerden."] {
            #expect(views.contains(snippet), "\(snippet)")
        }
        // The safety notice is on the last instruction step and on both ready screens.
        #expect(views.contains("safety: SaccadeTexts.safetyItems(.display)") && views.contains("safety: SaccadeTexts.safetyItems(.realWorld)"))
        #expect(intro.contains("paragraphs: SaccadeTexts.safetyItems(.display)") && intro.contains("paragraphs: SaccadeTexts.safetyItems(.realWorld)"))
        #expect(views.contains("[safety, riskGroups, NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]"))
        #expect(try text("Sources/FocusUI/Design/DrillIntroComponents.swift").contains("SafetyStepCard(paragraphs: safety)"))
    }

    /// Demonstration: two stationary targets, discrete highlight switch, a few repetitions, static with Reduce Motion.
    @Test func saccadeDemoIsDiscreteAndRestrained() throws {
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        let demo = c.components(separatedBy: "struct SaccadeDemo: View {")[1].components(separatedBy: "/// Short checklist")[0]
        #expect(demo.contains("fixated = 1 - fixated") && demo.contains("$0.animation = nil"))      // jump, no glide
        #expect(!demo.contains("withAnimation") && !demo.contains(".offset(") && !demo.contains("position("))
        #expect(demo.contains("static let switches = 4") && demo.contains("guard !reduceMotion"))
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("let targets = [CGPoint(x: 22, y: 70), CGPoint(x: 258, y: 70)]"))     // stationary targets
        // Instructions: skippable, repeatable (back, replay, again from the ready screen).
        #expect(c.contains("Button(\"Überspringen\") { (onSkip ?? onFinish)() }") && c.contains("Button(\"Zurück\")")
            && c.contains("Button(\"Erneut zeigen\")"))
        let saccadeViews = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(c.contains("Button(\"Anleitung erneut ansehen\")") && saccadeViews.components(separatedBy: "DrillReadyLayout(").count == 3)
    }

    /// Visuals and motion stay out of the measuring screens; controllers, stimuli and timing untouched.
    @Test func trainingScreensStayFreeOfNewVisualsAndMotion() throws {
        for file in ["Sources/FocusUI/Neuro/SaccadeSessionController.swift", "Sources/FocusUI/Convergence/ConvergenceSessionController.swift",
                     "Sources/FocusUI/Peripheral/PeripheralSessionController.swift", "Sources/FocusUI/Design/TrainingLayouts.swift",
                     "Sources/FocusUI/GazeStab/GazeStabSessionController.swift", "Sources/FocusUI/Tongue/TongueSessionController.swift",
                     "Sources/FocusUI/AntiSaccade/AntiSaccadeSessionController.swift",
                     "Sources/FocusUI/BallControl/BallControlSessionController.swift",
                     "Sources/FocusUI/ThumbPinky/ThumbPinkySessionController.swift",
                     "Sources/FocusUI/Stroop/StroopNamingSessionController.swift"] {
            let s = try text(file)
            for symbol in ["NeuroIllustration", "SaccadeDemo", "PressableCardStyle", "withAnimation", "neuralBlue", "deepViolet", "warmGold"] {
                #expect(!s.contains(symbol), "\(file): \(symbol)")
            }
        }
        let session = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
            .components(separatedBy: "struct SaccadeSessionView: View {")[1].components(separatedBy: "// MARK: Completion")[0]
        #expect(!session.contains("NeuroIllustration") && !session.contains("SaccadeDemo"))
        #expect(DisplaySaccadeConfiguration().targetSizePoints == 20 && DisplaySaccadeConfiguration().color.hex == "#9BF59B")
    }

    /// Line art: one constant stroke width, replaceable by assets, no "activated" brain regions, no forbidden word.
    @Test func lineArtIsUniformAndReplaceable() throws {
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("static let lineWidth: CGFloat = 1") && !art.contains("lineWidth: 2") && !art.contains("lineWidth: 0."))
        #expect(art.contains("UIImage(named: \"neuro-\\(visual.rawValue)\\(suffix)\", in: .module, with: nil)")
            && art.contains("if let asset = NeuroAsset.image(visual) {"))
        let brain = art.components(separatedBy: "private func drawBrain")[1]
        #expect(!brain.contains("dot(") && !brain.contains("fill("))                                      // no highlighted region
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        // V3: the Today's Focus hero shows the drill's own visualisation (brain only as fallback), never the SF symbol.
        let card = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(card.contains("TodaysFocusVisual(visual: drill.neuroVisual ?? .brain)") && card.contains("NeuroAsset.image(visual, \"-hero\")")
            && !home.contains("Image(systemName: \"brain\")") && !card.contains("Image(systemName: \"brain\")"))
        // Training tab: own anatomical glyph instead of the SF brain symbol; other tab icons unchanged.
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        #expect(components.contains("item(.training, \"Training\", NeuroTabGlyph.name, NeuroTabGlyph.name)")
            && !components.contains("\"brain\""))
        #expect(components.contains("item(.home, \"Home\", \"house\", \"house.fill\")")
            && components.contains("item(.progress, \"Fortschritt\", \"chart.bar\", \"chart.bar.fill\")")
            && components.contains("item(.profile, \"Profil\", \"person\", \"person.fill\")"))
        // Neuro Library 2.0: the approved artworks in the library; a drill's history is opened from its introduction.
        let cards = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(cards.contains("NeuroArtworkView(artwork:") && !cards.contains("systemName: \"brain\""))
        #expect(try text("Sources/FocusUI/Design/DrillIntroComponents.swift").contains("Button(action: onHistory)"))
    }
}
