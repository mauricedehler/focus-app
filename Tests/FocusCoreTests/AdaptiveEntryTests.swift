import Foundation
import Testing
@testable import FocusCore

/// Step E3: one central entry decision for every Präzise-Sakkaden entry point, the previous gate unchanged for the seven
/// other drills and breathwork, required instructions not skippable, the ready screen (with its safety notice) always
/// before a training, and the full instructions reachable at any time.
@Suite struct AdaptiveEntryTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test func everyEntryGoesThroughTheGateAndTheAdaptiveDecision() throws {
        let gate = try text("Sources/FocusUI/Support/InstructionGate.swift")
        #expect(gate.contains("static func entryRoute(_ flow: Flow, sessions: [SessionRecord] = []) -> AppRoute {\n        AdaptiveEntry.route(flow, sessions: sessions)"))
        // Saccade entry points pass the stored sessions: mode cards, Weitertrainieren.
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("InstructionGate.entryRoute(flow, sessions: model.sessions)"))
        let lib = try text("Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift")
        #expect(lib.contains("InstructionGate.entryRoute(.saccades(m), sessions: sessions)")
                && lib.contains("NeuroQuickStart.route(for: last, sessions: model.sessions)"))
        // Detail page (E5): start through the gate of the last used mode, else the mode selection (whose cards use the
        // gate); instructions voluntarily at any time.
        let detail = try text("Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift")
        #expect(detail.contains("guard let mode = LastUsedMode.saccadeMode(sessions: sessions) else { return .saccadeModeSelection }")
                && detail.contains("return InstructionGate.entryRoute(.saccades(mode), sessions: sessions)")
                && detail.contains("InstructionGate.instructionsRoute(.saccades("))
        // No saccade entry jumps to the ready screen or a session around the gate.
        for f in ["Sources/FocusUI/NeuroLibrary/NeuroLibraryViews.swift", "Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift",
                  "Sources/FocusUI/Screens/HomeSections.swift", "Sources/FocusUI/Screens/TodaysFocusCard.swift"] {
            let v = try text(f)
            #expect(!v.contains(".saccadeReady(") && !v.contains(".saccadeSession("), "\(f)")
        }
    }

    @Test func stagesMapToExistingScreensWithTheReadyScreenBeforeEveryTraining() throws {
        let entry = try text("Sources/FocusUI/Support/AdaptiveEntry.swift")
        let learn = entry.components(separatedBy: "case .learn:")[1].components(separatedBy: "case .remember:")[0]
        let remember = entry.components(separatedBy: "case .remember:")[1].components(separatedBy: "case .train:")[0]
        let train = entry.components(separatedBy: "case .train:")[1].components(separatedBy: "case nil:")[0]
        let legacy = entry.components(separatedBy: "case nil:")[1]
        #expect(learn.contains("return InstructionGate.instructionsRoute(flow)"))
        // REMEMBER: the reminder where approved texts exist, otherwise the ready screen; TRAIN: the ready screen.
        #expect(remember.contains("return InstructionGate.rememberRoute(flow) ?? InstructionGate.readyRoute(flow)")
                && train.contains("return InstructionGate.readyRoute(flow)"))
        // Never straight into a running training; the ready screen keeps the complete safety notice first.
        #expect(!entry.contains("Session(") && !entry.contains("sessionRoute"))
        let ready = try text("Sources/FocusUI/Design/DrillIntroComponents.swift").components(separatedBy: "struct DrillReadyLayout")[1]
        #expect(ready.range(of: "SafetyStepCard(paragraphs: safety)")!.lowerBound < ready.range(of: "Button(\"Training starten\", action: onStart)")!.lowerBound)
        #expect(ready.contains("Button(\"Anleitung erneut ansehen\")"))                         // full instructions any time
        // Previous gate, unchanged for every other flow.
        #expect(legacy.contains("InstructionGate.store.isCompleted(InstructionGate.instructionProtocol(flow))")
                && legacy.contains("? InstructionGate.readyRoute(flow) : InstructionGate.instructionsRoute(flow)"))
    }

    @Test func onlyPreciseSaccadesIsAdaptiveAndBreathworkIsUntouched() throws {
        let gate = try text("Sources/FocusUI/Support/InstructionGate.swift")
        let requirement = gate.components(separatedBy: "static func requirement(_ flow: Flow) -> InstructionRequirement? {")[1]
            .components(separatedBy: "\n    }\n")[0]
        #expect(requirement.contains("case .saccades(let mode):") && requirement.contains("default: nil"))
        #expect(requirement.components(separatedBy: "case .").count - 1 == 1)
        // isCompleted / markCompleted: v2 for adaptive flows only; the legacy flag is still written (rollback).
        #expect(gate.contains("if let requirement = requirement(flow) { statusStore.markCompleted(requirement) }\n        store.markCompleted(instructionProtocol(flow))"))
        #expect(gate.contains("return store.isCompleted(instructionProtocol(flow))"))
        // One preferences domain for both stores (QC fixtures cleared once, not per store).
        #expect(gate.contains("return (InstructionCompletionStore(defaults: defaults), InstructionStatusStore(defaults: defaults))")
                && gate.contains("private static let stores:")
                && gate.components(separatedBy: "QCFixture.isolatedDefaults(for:").count - 1 == 1)
        // Breathwork keeps its own gate and flows.
        #expect(try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift").contains("allowsSkip: InstructionGate.isCompleted(.breath(mode)))"))
    }

    @Test func requiredSaccadeInstructionsCannotBeSkipped() throws {
        let v = try text("Sources/FocusUI/Neuro/PreciseSaccadesIntroViews.swift")
        #expect(v.contains("allowsSkip: InstructionGate.isCompleted(.saccades(mode)))"))
        #expect(v.contains("onFinish: { InstructionGate.markCompleted(.saccades(mode)); AdaptiveNavigation.replaceTop(with: .saccadeReady(mode), router: router) }"))
        let skip = v.components(separatedBy: "onSkip: {")[1].components(separatedBy: "}")[0]
        #expect(!skip.contains("markCompleted"))
        // The seven other drills keep "Überspringen" exactly as before (no allowsSkip argument).
        for f in ["Convergence/ConvergenceIntroViews.swift", "Peripheral/PeripheralIntroViews.swift", "Stroop/StroopIntroViews.swift",
                  "VOR/VORIntroViews.swift", "Pursuit/PursuitIntroViews.swift", "GazeStab/GazeStabIntroViews.swift", "Tongue/TongueIntroViews.swift"] {
            #expect(!(try text("Sources/FocusUI/" + f)).contains("allowsSkip:"), "\(f)")
        }
    }
}
