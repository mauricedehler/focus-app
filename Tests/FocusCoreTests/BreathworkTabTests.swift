import Foundation
import Testing
@testable import FocusCore

/// Breathwork tab and BREATH-001 Phase B (DISCOVER, mode selection, UNDERSTAND, Science Layer content): texts, one
/// source of truth for the card, integration through the shared drill-intro components, no session logic yet.
@Suite struct BreathworkTabTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Texts

    @Test func discoverExplainsWhatHowAndWhen() {
        #expect(BreathTexts.coreStatement == "Zwei Einatmungen durch die Nase. Eine lange Ausatmung durch den Mund.")
        #expect(PhysiologicalSigh.phases.map(BreathTexts.phaseName) == ["Einatmen", "Nachatmen", "Ausatmen"])
        #expect(BreathTexts.phaseInstruction(.inhale) == "Atme ruhig und tief durch die Nase ein.")
        #expect(BreathTexts.phaseInstruction(.topUp)
            == "Atme unmittelbar ein zweites Mal kurz durch die Nase ein, ohne dazwischen auszuatmen.")
        #expect(BreathTexts.phaseInstruction(.exhale) == "Atme langsam und entspannt durch den Mund aus.")
        #expect(BreathTexts.whenToUse.count == 3 && !BreathTexts.whenTitle.isEmpty)
    }

    @Test func modesStateWhatTheEvidenceCovers() {
        #expect(BreathTexts.modeDescription(.quickReset) == "1–3 Atemzyklen zur kurzfristigen Selbstregulation, etwa 9 bis 26 Sekunden.")
        #expect(BreathTexts.modeEvidence(.quickReset).contains("nicht direkt untersucht"))
        #expect(BreathTexts.modeDescription(.dailyRegulation).contains("Fünf Minuten wiederholtes Cyclic Sighing"))
        #expect(BreathTexts.modeEvidence(.dailyRegulation).contains("orientiert sich am Protokoll der Stanford-Studie"))
        #expect(BreathTexts.timing() == "2,0 s · 0,8 s · 6,0 s")
        #expect(BreathTexts.designParameterNote().contains("Designparameter und keine wissenschaftlich validierte optimale Atemfrequenz"))
        // The texts follow the configuration instead of repeating numbers.
        #expect(BreathTexts.timing(BreathPattern(inhaleMs: 2500, topUpMs: 1000, exhaleMs: 7000)) == "2,5 s · 1,0 s · 7,0 s")
    }

    @Test func safetyCoversAllRequiredPoints() {
        let safety = BreathTexts.safetyItems.joined(separator: " ")
        for word in ["sicheren Position", "ohne Anstrengung", "Erzwinge keinen Atemzug", "Schwindel", "Benommenheit", "Kribbeln",
                     "Atemnot", "Unwohlsein", "normal weiteratmen", "Autofahrens", "sicherheitskritischer"] {
            #expect(safety.contains(word))
        }
    }

    @Test func noForcedBreathingAndNoClaims() {
        let all = BreathTexts.allUserFacing.joined(separator: " ")
        let lower = all.lowercased()
        // No request for maximal or forced breathing; no breath hold.
        #expect(!lower.contains("so tief wie möglich") && !lower.contains("maximal ein") && !lower.contains("luft anhalten,"))
        #expect(BreathTexts.inhaleNote.contains("nicht bis zum Maximum") && BreathTexts.exhaleNote.contains("ohne die Luft anzuhalten"))
        for phrase in ["parasympath", "garantiert", "sofort deine konzentration", "verbessert deine konzentration", "beste atemtechnik",
                       "gehirnleistung", "nachweislich", "heilt", "therapie", "dopamin", "cortisol", "vagus", "aktiviert"] {
            #expect(!lower.contains(phrase), "forbidden: \(phrase)")
        }
    }

    // MARK: Integration

    @Test func cardReadsTheDrillDefinitionOnly() throws {
        let views = try text("Sources/FocusUI/Breathwork/BreathworkViews.swift")
        #expect(views.contains("ForEach(model.breathworkDrills)") && views.contains("router.show(.neuroDrill(drill.id))"))
        #expect(!views.contains("BreathworkExercise") && !views.contains("BreathworkCatalog"))
        #expect(!FileManager.default.fileExists(atPath: URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources/FocusCore/Product/BreathworkCatalog.swift").path))
    }

    @Test func tabAndRoutesUseTheSharedDrillNavigation() throws {
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        #expect(router.contains("case home, training, breathwork, progress, profile"))
        #expect(router.contains("case breathModeSelection") && router.contains("case breathInstructions(BreathMode)"))
        #expect(!router.contains("breathworkExercise"))
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        #expect(components.contains("item(.breathwork, \"Breathwork\", \"wind\", \"wind\")"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let entry = try #require(root.range(of: "case .neuroDrill(PhysiologicalSigh.drillId): BreathIntroductionView()"))
        let fallback = try #require(root.range(of: "case .neuroDrill(let id): UnavailableDrillView(drillId: id)"))
        #expect(entry.lowerBound < fallback.lowerBound)                       // before the catch-all
        let history = try #require(root.range(of: "case .neuroDrillHistory(PhysiologicalSigh.drillId): BreathHistoryView()"))
        let historyFallback = try #require(root.range(of: "case .neuroDrillHistory(let id): UnavailableDrillView(drillId: id)"))
        #expect(history.lowerBound < historyFallback.lowerBound)
    }

    @Test func introUsesTheSharedComponents() throws {
        let intro = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(intro.contains("DrillDiscoverView(") && intro.contains("DrillInstructionsView(") && intro.contains("step.isSafety ? .safety"))
        #expect(intro.contains("BreathInstructions.steps(mode)") && intro.contains("NeuroIllustration(visual:"))
        #expect(BreathInstructions.steps(.quickReset).last?.paragraphs == BreathTexts.safetyItems)
        // The intro screens carry no session logic (that lives in BreathSessionRun and the session controller).
        for forbidden in ["SessionRecord", "CADisplayLink", "BreathSessionEngine", "model.save", "sensoryFeedback"] {
            #expect(!intro.contains(forbidden), "intro must not contain \(forbidden)")
        }
        let discover = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(discover.contains("var details: AnyView? = nil") && discover.contains("if let details { details }"))
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("case breathCurve, breathInhale, breathTopUp, breathExhale")
            && art.contains("let curve = BreathCurve(pattern: .designDefault)"))
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        #expect(names.contains("case .breathRegulation: String(localized: \"Breathwork · Stressregulation\")")
            && names.contains("case PhysiologicalSigh.drillId: .breathCurve"))
    }

    // MARK: Science Layer content

    @Test func scienceContentMatchesTheDocumentedEvidence() throws {
        let science = try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift")
        #expect(science.contains("case PhysiologicalSigh.drillId: physiologicalSigh"))
        let block = try #require(science.components(separatedBy: "static let physiologicalSigh = ScienceContent(").last)
        for statement in [
            "Bewusste Atmung kann kurzfristig körperliche Aktivierung und das subjektive Stressempfinden beeinflussen.",
            "Natürliche Seufzer können dazu beitragen, die Belüftung der Lunge aufrechtzuerhalten.",
            "ist noch nicht abschließend geklärt",
            "Während der Ausatmung sinkt die Herzfrequenz häufig vorübergehend.",
            "autonomen Herz-Kreislauf-Regulation",
            "fünf Minuten täglich über ungefähr einen Monat",
            "Die Studie belegt keine direkte Verbesserung der Konzentrationsleistung.",
            "nicht direkt untersucht",
        ] {
            #expect(block.contains(statement), "missing: \(statement)")
        }
        for doi in ["10.1016/j.xcrm.2022.100895", "10.1038/nature16964", "10.1378/chest.125.2.683", "10.1038/s41598-022-27247-y"] {
            #expect(block.contains(doi))
        }
        // Concentration is an open question, never an established or plausible statement.
        let lower = block.lowercased()
        for phrase in ["parasympath", "garantiert", "beste atemtechnik", "gehirnleistung", "heilt"] { #expect(!lower.contains(phrase)) }
        #expect(block.contains("level: .open, statement: \"Verbesserung der Konzentrationsleistung\""))
    }
}
