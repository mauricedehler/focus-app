import Foundation
import Testing
@testable import FocusCore

/// Neuro Design V3 guard rails: semantic accent colours, motion language, asset slots, EXECUTE stays untouched.
@Suite struct NeuroDesignV3Tests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    private func uiFiles() -> [URL] {
        FileManager.default.enumerator(at: root.appendingPathComponent("Sources/FocusUI"), includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }

    /// The EXECUTE screens: session controllers and the training layouts (unchanged task presentation).
    static let executeFiles = ["Neuro/SaccadeSessionController.swift", "Convergence/ConvergenceSessionController.swift",
                               "Peripheral/PeripheralSessionController.swift", "Design/TrainingLayouts.swift"]

    // Package A: accents only through their semantic role, never in EXECUTE; Warm Gold unused until milestones exist.
    @Test func accentColoursFollowTheirSemanticRoles() throws {
        for file in uiFiles() {
            let s = try String(contentsOf: file, encoding: .utf8)
            let name = file.lastPathComponent
            if name == "FocusTheme.swift" { continue }
            // Single exception (BREATH-001 C2, approved 2026-10-27): the breath curve of the breathwork session is drawn in
            // the `warmGold` token. Only these two files, only the curve and its phase word; no milestone use.
            let breathCurveFiles = ["Breathwork/BreathCurveView.swift", "Breathwork/BreathworkSessionViews.swift"]
            if breathCurveFiles.contains(where: { file.path.hasSuffix($0) }) {
                #expect(!s.contains(".milestone"), "\(name): no milestones exist yet")
                continue
            }
            #expect(!s.contains("FocusColor.warmGold") && !s.contains(".milestone"), "\(name): no milestones exist yet")
            if Self.executeFiles.contains(where: { file.path.hasSuffix($0) }) {
                for token in ["neuralBlue", "deepViolet", "warmGold", "FocusAccentRole", "FocusMotion"] {
                    #expect(!s.contains(token), "\(name): \(token) in EXECUTE")
                }
            }
        }
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        #expect(theme.contains("case .training: FocusColor.sageGreen") && theme.contains("case .measurement: FocusColor.neuralBlue")
            && theme.contains("case .cognitiveModel: FocusColor.deepViolet") && theme.contains("case .milestone: FocusColor.warmGold"))
    }

    @Test func motionLanguageIsShortAndReducible() throws {
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        for token in ["press = Animation.easeOut(duration: 0.12)", "step = Animation.easeOut(duration: 0.25)",
                      "reveal = Animation.easeOut(duration: 0.35)", "confirm = Animation.easeOut(duration: 0.4)",
                      "reducedFade = Animation.easeInOut(duration: 0.15)", "reduceMotion ? reducedFade : animation"] {
            #expect(theme.contains(token), "\(token)")
        }
        // No repeating animations anywhere in the UI.
        for file in uiFiles() {
            let s = try String(contentsOf: file, encoding: .utf8)
            #expect(!s.contains("repeatForever"), "\(file.lastPathComponent)")
        }
    }

    /// Later renderings drop in without code changes: illustration, hero and motion slots, documented.
    @Test func renderedAssetsCanReplaceTheLineArt() throws {
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("UIImage(named: \"neuro-\\(visual.rawValue)\\(suffix)\", in: .module, with: nil)"))
        #expect(art.contains("NeuroAsset.image(visual, \"-hero\")") && art.contains("\"neuro-\\(visual.rawValue)-motion\""))
        #expect(art.contains("struct NeuroHero: View") && art.contains("struct NeuroMotionClip"))
        let doc = try text("docs/neuro-hero-assets.md")
        for file in ["neuro-brain-hero.png", "neuro-saccades-hero.png", "neuro-convergence-hero.png", "neuro-peripheral-hero.png",
                     "1080 × 600 px", "HEVC mit Alpha", "Herkunft und Lizenz"] {
            #expect(doc.contains(file), "\(file)")
        }
        // Only the approved, documented A1 Home hero (A1.4) is bundled; no other neuro asset.
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(resources.filter { $0.hasPrefix("neuro-") } == ["neuro-home-hero.png"])
    }

    /// Demo states are discrete (stages / positions), the stimuli of the real training are untouched.
    @Test func demoStatesAreDiscrete() throws {
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("let nearY: [CGFloat] = [30, 52, 74]"))
        #expect(art.contains("let spots = [CGPoint(x: 236, y: 38), CGPoint(x: 42, y: 106), CGPoint(x: 244, y: 104), CGPoint(x: 38, y: 40)]"))
        #expect(PeripheralDisplayConfiguration().targetColorHex == "#77DD77" && ConvergenceConfiguration().trainingDurationSeconds == 30)
    }

    // Package B: Neuro 02 – complete protocol, approved titles and ready points, flow order.
    @Test func convergenceInstructionsAreCompleteAndApproved() throws {
        let v = try text("Sources/FocusUI/Convergence/ConvergenceIntroViews.swift")
        for title in ["\"Ausgangsposition\"", "\"Finger langsam annähern\"", "\"Zurück und wiederholen\"", "\"Sicher trainieren\""] {
            #expect(v.contains(title), "\(title)")
        }
        #expect(!v.contains("Annähern bis zur Grenze"))
        #expect(v.contains("\"Bei Unschärfe oder Doppelbildern der Fingerkuppe stoppen und den Finger wieder etwas entfernen.\""))
        // All five execution paragraphs, the whole positioning text, hint and every safety text.
        #expect(ConvergenceInstructions.execution.components(separatedBy: "\n\n").count == 5)
        for ref in ["paragraphs: positioning", "paragraphs: [e[0], e[1], ConvergenceInstructions.fixationTargetHint]",
                    "paragraphs: [e[2], e[3], e[4], ConvergenceInstructions.trainingHint]", "paragraphs: ConvergenceInstructions.safetyItems"] {
            #expect(v.contains(ref), "\(ref)")
        }
        // The complete safety notice keeps every earlier text unchanged.
        let items = ConvergenceInstructions.safetyItems
        for old in ConvergenceInstructions.safety.components(separatedBy: "\n\n") + [ConvergenceInstructions.penSafety, ConvergenceInstructions.recurringComplaints] {
            #expect(items.contains(old), "\(old)")
        }
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .convergenceInstructions: ConvergenceInstructionsView()") && root.contains("case .convergenceReady: ConvergenceReadyView()"))
        #expect(v.contains("router.show(.convergenceReady)") && v.contains("router.show(.convergenceSession(configuration))"))
    }

    // Package B: Neuro 03 – both modes complete, approved titles, timeout point derived from the configuration.
    @Test func peripheralInstructionsAreCompleteAndApproved() throws {
        let v = try text("Sources/FocusUI/Peripheral/PeripheralIntroViews.swift")
        for title in ["\"Gerät ausrichten\"", "\"Fadenkreuz fixieren\"", "\"Periphere Ziele erkennen und antippen\"",
                      "\"Neuer Punkt oder Timeout\"", "\"Position und Wandpunkt\"", "\"Arme und Hände ausrichten\"",
                      "\"Finger im Augenwinkel\"", "\"Zeigefinger zur Nase\""] {
            #expect(v.contains(title), "\(title)")
        }
        #expect(!v.contains("\"Ziele am Rand antippen\""))
        // Display: steps 1–7 + gaze + all safety lines; real world: positioning 1–6, all six training paragraphs, safety.
        for ref in ["[d[0], d[1]]", "[d[2], PeripheralInstructions.displayGaze]", "[d[3], d[4]]", "[d[5], d[6]]",
                    "PeripheralInstructions.displaySafety", "Array(p[0...3])", "[p[4], p[5]]", "[t[0], t[1]]", "[t[2], PeripheralInstructions.realWorldNoseGaze] + Array(t[3...5])",
                    "PeripheralInstructions.realWorldSafety"] {
            #expect(v.contains(ref), "\(ref)")
        }
        #expect(PeripheralInstructions.displaySteps.count == 7 && PeripheralInstructions.realWorldPositioning.count == 6)
        #expect(PeripheralInstructions.realWorldTraining.components(separatedBy: "\n\n").count == 6)
        // The timeout point reads the protocol value (3 s) instead of repeating it.
        #expect(v.contains("Int(PeripheralDisplayConfiguration().targetTimeoutSeconds)") && PeripheralDisplayConfiguration().targetTimeoutSeconds == 3)
        #expect(PeripheralInstructions.displaySteps[6].contains("nach drei Sekunden"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .peripheralModeSelection: PeripheralModeSelectionView()")
            && root.contains("case .peripheralPreparation(let mode): PeripheralInstructionsView(mode: mode)")
            && root.contains("case .peripheralReady(.display): PeripheralDisplayPreparationView()"))
        let views = try text("Sources/FocusUI/Peripheral/PeripheralViews.swift")
        #expect(views.contains("router.show(.peripheralSession(.display(configuration)))")
            && views.contains("router.show(.peripheralSession(.realWorld(configuration)))"))
    }

    // Package C: Home order, hero, last trained (real data), compact insight; library metadata.
    @Test func homeFollowsTheApprovedCardSystem() throws {
        let home = try text("Sources/FocusUI/HomeFinal/HomeFinalPage.swift")
        let body = home.components(separatedBy: "struct HomeFinalPage<Notices: View>: View {")[1]
            .components(separatedBy: "VStack(alignment: .leading, spacing: 0) {")[1]
        // Home Final (reference FOCUS_HOME_FINAL_V2): header, notices, Today's Focus, areas, routine, "Deine Woche".
        let order = ["header", "notices", "RefHeroCard(focus:", "RefAreaRow(neuro:", "RefRoutineCard(routine:", "RefWeekSection(week:"]
        let positions = order.map { body.range(of: $0)?.lowerBound }
        #expect(positions.allSatisfy { $0 != nil })
        #expect(zip(positions, positions.dropFirst()).allSatisfy { $0! < $1! }, "Home order")
        #expect(!home.contains(".weekday(.wide).day().month(.wide)"))                      // reference: no date line
        let activity = try text("Sources/FocusCore/Product/WeekActivity.swift")
        #expect(activity.contains("TrainingActivity.lastCompleted(sessions)"))                // V7.4 footer, real data
        let view = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(view.contains("Nicht abgeschlossen:") && view.contains("selectedRecovery = session"))   // unfinished stay reachable
        // V6 D2: no readiness element on Home at all (no card, no placeholder, no value).
        #expect(!home.contains("InsightCard") && !home.contains("readinessCard") && !home.contains("Readiness"))
        // Neuro Library 2.0: one shared glass card system; the start control is 44 pt.
        let library = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(library.contains("NeuroGlassCard(minHeight: 84)") && library.contains(".frame(width: 44, height: 44)"))
    }

    @Test func lastCompletedAndSummaryUseRealSessionsOnly() throws {
        func session(_ id: String, _ offset: TimeInterval, complete: Bool, activeMs: Double = 30_000) throws -> SessionRecord {
            var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                                  drill: DrillReference(drillId: id, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                                  createdAt: Fixtures.t0.addingTimeInterval(offset), appVersion: "0.1.0", device: Fixtures.device,
                                  timingClock: .machAbsoluteTime)
            var r = ConvergenceRecord(configuration: ConvergenceConfiguration()); r.activeTrainingMs = activeMs
            s.convergence = r
            try s.lifecycle.run(at: s.createdAt, sessionTimeMs: 0)
            if complete { try s.lifecycle.complete(at: s.createdAt.addingTimeInterval(33), sessionTimeMs: 33_000) }
            return s
        }
        let a = try session(Convergence.drillId, 0, complete: true)
        let b = try session(Convergence.drillId, 3600, complete: false)                     // newer, but not completed
        #expect(TrainingActivity.lastCompleted([a, b])?.id == a.id && TrainingActivity.lastCompleted([b]) == nil)
        let sum = TrainingActivity.summary([a, b], range: .week, now: Fixtures.t0.addingTimeInterval(7200))
        #expect(sum.sessions == 2 && sum.activeDays == 1)
    }

    // Package D: three separate Progress areas, no invented values; results as cards/chips with unchanged answers.
    @Test func progressSeparatesTheThreeAreasWithoutInventedValues() throws {
        let tabs = try text("Sources/FocusUI/Screens/TabScreens.swift")
        let progress = tabs.components(separatedBy: "struct ProgressPeriodDetailView")[1].components(separatedBy: "struct ProgressSectionHeader")[0]
        let order = ["\"Trainingsaktivität\", role: .training", "\"Assessment-Ergebnisse\", role: .measurement",
                     "\"Kognitive Entwicklung\", role: .cognitiveModel"]   // D-009: rows of one card, order unchanged
        let pos = order.map { progress.range(of: $0)?.lowerBound }
        #expect(pos.allSatisfy { $0 != nil } && zip(pos, pos.dropFirst()).allSatisfy { $0! < $1! })
        for invented in ["/ 100", "Score", "Prozent", "Verbesserung"] { #expect(!progress.contains(invented), "\(invented)") }
        // D-009: the not-yet-measured areas share one card; the empty radar moved to "Über & Sicherheit".
        #expect(progress.contains("\"Noch keine Assessments\"") && !progress.contains("SkillRadarWeb(labels:"))
        #expect(try text("Sources/FocusUI/Screens/AboutView.swift").contains("SkillRadarWeb(labels:"))
        let radar = try text("Sources/FocusUI/Design/FocusComponents.swift").components(separatedBy: "struct SkillRadarWeb")[1]
            .components(separatedBy: "// MARK:")[0]
        #expect(!radar.contains(".fill(") && !radar.contains("values"))
    }

    @Test func resultScreensKeepAnswersAndLogic() throws {
        for (file, question) in [("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift", "Konntest du dein Blickziel nach jedem Wechsel klar und ruhig fixieren?"),
                                 ("Sources/FocusUI/Convergence/ConvergenceViews.swift", "Wie gut konntest du die Fingerkuppe während der Bewegung fixieren?"),
                                 ("Sources/FocusUI/Peripheral/PeripheralViews.swift", "Wie gut konntest du den zentralen Fixationspunkt im Blick behalten?")] {
            let v = try text(file)
            #expect(v.contains(question) && v.contains("ChoiceSection(question: \"Sind Beschwerden aufgetreten?\")"), "\(file)")
            #expect(v.contains("noSymptoms = true; symptoms = []") && v.contains("symptomsAnswered: noSymptoms || !symptoms.isEmpty"), "\(file)")
            #expect(v.contains("SessionTimeline(") && !v.contains("List {"), "\(file)")
        }
        // Task metrics in the measurement accent; the explanation stays.
        let p = try text("Sources/FocusUI/Peripheral/PeripheralViews.swift")
        #expect(p.contains("valueColor: FocusAccentRole.measurement.color") && p.contains("keine Aussage über deine Aufmerksamkeitsfähigkeit"))
        // Answer sets unchanged.
        #expect(FixationClarityAnswer.allCases.count == 4 && ConvergenceFixationAnswer.allCases.count == 4 && PeripheralFixationAnswer.allCases.count == 4)
        #expect(SaccadeSymptom.allCases.count == 4 && ConvergenceSymptom.allCases.count == 4)
    }
}
