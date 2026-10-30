import Foundation
import Testing
@testable import FocusCore

/// V4 steps 1–3: drill-specific session details, app description, one progress indicator and the safety card.
@Suite struct NeuroDesignV4Tests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    /// The neurodrill detail shows only the drill's own record; trials and readiness stay in the legacy layout.
    @Test func neuroSessionDetailShowsOnlyDrillData() throws {
        let s = try text("Sources/FocusUI/Screens/SessionDetailView.swift")
        let neuro = s.components(separatedBy: "struct NeuroSessionDetail {").last ?? ""
        for legacy in ["\"Trials\"", "Zustand erfasst", "session.trials", "session.readiness"] {
            #expect(!neuro.contains(legacy), "\(legacy) in the neurodrill detail")
        }
        for record in ["s.preciseSaccades", "s.convergence", "s.peripheralAttention"] { #expect(neuro.contains(record)) }
        #expect(neuro.contains("$0.hitCount") && neuro.contains("$0.timeoutCount"))
        // Read-only: the view never writes to the model.
        #expect(!s.contains("model.save") && !s.contains("model.update") && !s.contains("repository"))
        // Earlier drills keep their generic list.
        #expect(s.contains("LabeledContent(\"Trials\", value: \"\\(session.trials.count)\")"))
    }

    @Test func aboutTextDescribesTheAppWithoutMeasurementClaims() throws {
        let about = try text("Sources/FocusUI/Screens/AboutView.swift")
        #expect(about.contains("FOCUS ist eine App für neuroathletische Blickübungen und aufmerksamkeitsbezogene Trainingsaufgaben."))
        #expect(!about.contains("Messwerkzeug"))
    }

    /// One progress indicator in the instructions (no phase bar, no second step counter in the content).
    @Test func instructionsHaveOneProgressIndicator() throws {
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        let view = c.components(separatedBy: "struct DrillInstructionsView").last!.components(separatedBy: "struct SaccadeDemo").first!
        #expect(!view.contains("DrillPhaseBar"))
        #expect(view.components(separatedBy: "StepProgressHeader(").count == 2)
        #expect(!view.contains("Text(\"Schritt \\(step.id"))
    }

    /// The safety step is a card with the complete protocol texts, no large empty symbol area.
    @Test func safetyStepIsACompactCardWithAllTexts() throws {
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(!c.contains("case symbol("))
        #expect(c.contains("SafetyStepCard(paragraphs: step.paragraphs)"))
        let intros = try ["Neuro/PreciseSaccadesIntroViews.swift", "Convergence/ConvergenceIntroViews.swift", "Peripheral/PeripheralIntroViews.swift"]
            .map { try text("Sources/FocusUI/" + $0) }.joined()
        #expect(intros.components(separatedBy: "visual: .safety").count - 1 == 5)
        #expect(intros.contains("paragraphs: PeripheralInstructions.displaySafety") && intros.contains("paragraphs: PeripheralInstructions.realWorldSafety"))
        #expect(intros.contains("paragraphs: ConvergenceInstructions.safetyItems"))
        // Every stop criterion still reads "Beende …", so the card can set it apart without changing a word.
        let stops = (PeripheralInstructions.displaySafety + PeripheralInstructions.realWorldSafety
            + ConvergenceInstructions.safety.components(separatedBy: "\n\n")).filter { $0.hasPrefix("Beende") }
        #expect(stops.count == 3)
    }

    /// Neuro 03 result: the task-only sentence appears exactly once; the footnote reuses the protocol texts unchanged.
    @Test func peripheralResultShowsTheTaskNoteOnce() throws {
        let v = try text("Sources/FocusUI/Peripheral/PeripheralViews.swift")
        let completion = v.components(separatedBy: "struct PeripheralCompletionView").last ?? v
        #expect(completion.components(separatedBy: "TaskOnlyNote()").count - 1 == 1)
        #expect(!completion.contains("+ PeripheralInstructions.noMeasurement"))
        #expect(completion.contains("PeripheralTexts.resultFootnote("))
        // The shortened footnote is the unchanged first sentence of the protocol text.
        #expect(PeripheralInstructions.noMeasurement.hasPrefix("Ohne Eye-Tracking kann die App nicht prüfen, ob du zentral fixierst."))
        #expect(v.contains("static let noGazeCheck = \"Ohne Eye-Tracking kann die App nicht prüfen, ob du zentral fixierst.\""))
        let detail = try text("Sources/FocusUI/Screens/SessionDetailView.swift")
        #expect(detail.components(separatedBy: "TaskOnlyNote(").count - 1 == 1)
    }

    /// Home V4 final card: variant B base, status only from stored data, height target, Dynamic Type safe.
    @Test func todaysFocusCardUsesStoredDataOnly() throws {
        let c = try text("Sources/FocusUI/Screens/TodaysFocusCard.swift")
        #expect(c.contains("$0.phase == .completed && $0.drill?.drillId == drillId"))
        #expect(c.contains("self = last.map { .lastCompleted($0) } ?? .new"))
        #expect(c.contains("static let minHeight: CGFloat = 268"))                         // V6 hero: consistent height
        #expect(!c.contains(".frame(height: 305") && !c.contains("lineLimit(1).minimumScaleFactor"))   // grows, never squeezes
        #expect(c.contains("ViewThatFits(in: .horizontal)"))
        // Asset slot only; no rendered hero asset is bundled yet (nothing unreviewed is integrated).
        let resources = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Sources/FocusUI/Resources").path)
        #expect(resources.filter { $0.hasPrefix("neuro-") } == ["neuro-home-hero.png"])   // A1.4: only the approved hero
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        #expect(home.contains("TodaysFocusCard(drill: drill, now: now)") && !home.contains("struct TodaysFocusCard"))
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Sources/FocusUI/Screens/HomeHeroVariants.swift").path))
    }

    /// The Science Layer stays a DEBUG preview until every statement is verified.
    @Test func scienceLayerIsDebugOnly() throws {
        let s = try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift")
        #expect(s.hasPrefix("#if DEBUG && canImport(UIKit)"))
        let discover = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        if discover.contains("scienceLayerPreview") {
            let before = discover.components(separatedBy: "scienceLayerPreview").first ?? ""
            #expect(before.components(separatedBy: "#if DEBUG").count > before.components(separatedBy: "#endif").count, "entry must be DEBUG-only")
        }
    }

    /// S4/K2/P3 (approved V4): complete safety notices – earlier texts unchanged, approved wording, emergency last,
    /// no sentence twice, a specialist named for recurring double vision where it is not already covered.
    @Test func safetyNoticesAreCompleteWithoutDuplicates() throws {
        let conv = ConvergenceInstructions.safetyItems
        let display = PeripheralInstructions.displaySafetyItems
        let real = PeripheralInstructions.realWorldSafetyItems
        for list in [conv, display, real] {
            #expect(Set(list).count == list.count, "duplicate sentence")
            #expect(list.last == NeuroSafety.urgent)
        }
        #expect(ConvergenceInstructions.persistentDoubleVision
            == "Bleiben Doppelbilder bestehen, nachdem du wieder in die Ferne schaust, beende die Übung und lass die Beschwerden fachlich abklären.")
        #expect(PeripheralInstructions.realWorldSymptomStop == "Wenn der fixierte Wandpunkt doppelt erscheint oder während der Übung Schwindel "
            + "beziehungsweise deutliche Sehbeschwerden auftreten, beende die Übung. Halten die Beschwerden an oder treten sie wiederholt auf, "
            + "lass sie fachlich abklären.")
        #expect(!PeripheralInstructions.realWorldSymptomStop.contains("normal") && !PeripheralInstructions.realWorldSymptomStop.contains("harmlos"))
        // Neuro 02 ready point (approved wording).
        #expect(try text("Sources/FocusUI/Convergence/ConvergenceIntroViews.swift")
            .contains("\"Bei Unschärfe oder Doppelbildern der Fingerkuppe stoppen und den Finger wieder etwas entfernen.\""))
        #expect(Array(display.prefix(PeripheralInstructions.displaySafety.count)) == PeripheralInstructions.displaySafety)
        #expect(Array(real.prefix(PeripheralInstructions.realWorldSafety.count)) == PeripheralInstructions.realWorldSafety)
        #expect(conv.contains(ConvergenceInstructions.riskGroups) && ConvergenceInstructions.riskGroups.contains("orthoptisch"))
        #expect(display.contains(NeuroSafety.recurringDoubleVision) && NeuroSafety.recurringDoubleVision.contains("orthoptisch"))
        #expect(NeuroSafety.urgent.contains("sofort") && NeuroSafety.urgent.contains("112"))
        // Saccades (texts in the UI layer): complete list per mode.
        let v = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(v.contains("[safety, riskGroups, NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]"))
        // K2 and P3 instruction texts sit in the right steps.
        #expect(ConvergenceInstructions.fixationTargetHint.contains("nur auf die Fingerkuppe")
            && ConvergenceInstructions.fixationTargetHint.contains("nicht das Stoppsignal"))
        #expect(!PeripheralInstructions.realWorldNoseGaze.contains("normal"))
    }

    /// Safety card groups by action; urgent and stop sentences are recognised.
    @Test func safetyCardGroupsByAction() throws {
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(c.contains("case rule, stop, clarify, urgent"))
        #expect(c.contains("if t.hasPrefix(\"suche sofort\") { return .urgent }") && c.contains("if t.contains(\"beende\") { return .stop }"))
        #expect(NeuroSafety.urgent.lowercased().hasPrefix("suche sofort"))
    }
}

