import Foundation
import Testing
@testable import FocusCore

/// UX optimisation: instructions are skipped automatically only after they were worked through completely, per drill,
/// mode and protocol version; local UI preference only.
@Suite struct InstructionCompletionTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    private func store() -> InstructionCompletionStore {
        let name = "focus-tests-\(UUID().uuidString)"
        return InstructionCompletionStore(defaults: UserDefaults(suiteName: name)!)
    }

    @Test func completionIsSeparatePerDrillModeAndProtocolVersion() {
        let s = store()
        let display = InstructionProtocol(drillId: PreciseSaccades.drillId, mode: "display", drillVersion: 1, texts: ["A", "B"])
        let real = InstructionProtocol(drillId: PreciseSaccades.drillId, mode: "real-world", drillVersion: 1, texts: ["A", "B"])
        let otherDrill = InstructionProtocol(drillId: PeripheralAttention.drillId, mode: "display", drillVersion: 1, texts: ["A", "B"])
        #expect(!s.isCompleted(display))                                   // first time: full instructions
        s.markCompleted(display)
        #expect(s.isCompleted(display) && !s.isCompleted(real) && !s.isCompleted(otherDrill))
        // A changed protocol text or drill version requires the instructions again.
        let changedText = InstructionProtocol(drillId: PreciseSaccades.drillId, mode: "display", drillVersion: 1, texts: ["A", "B2"])
        let newVersion = InstructionProtocol(drillId: PreciseSaccades.drillId, mode: "display", drillVersion: 2, texts: ["A", "B"])
        #expect(!s.isCompleted(changedText) && !s.isCompleted(newVersion))
        #expect(changedText.key != display.key && display.key.hasPrefix("focus.instructions.completed.neuro-precise-saccades.display.v1-"))
        // Same texts → same identity (stable across launches).
        #expect(InstructionProtocol(drillId: PreciseSaccades.drillId, mode: "display", drillVersion: 1, texts: ["A", "B"]).key == display.key)
    }

    @Test func skipNeverMarksCompletionAndSessionsStayUntouched() throws {
        for (file, flow) in [("Sources/FocusUI/Neuro/PreciseSaccadesIntroViews.swift", ".saccades(mode)"),
                             ("Sources/FocusUI/Convergence/ConvergenceIntroViews.swift", ".convergence"),
                             ("Sources/FocusUI/Peripheral/PeripheralIntroViews.swift", ".peripheral(mode)")] {
            let v = try text(file)
            #expect(v.contains("onFinish: { InstructionGate.markCompleted(\(flow));"), "\(file)")
            let skip = v.components(separatedBy: "onSkip: {")[1].components(separatedBy: "}")[0]
            #expect(!skip.contains("markCompleted"), "\(file)")
        }
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        #expect(c.contains("Button(\"Überspringen\") { (onSkip ?? onFinish)() }"))
        #expect(c.contains("index == steps.count - 1 ? onFinish() : go(index + 1)"))     // completion only on the last step
        // All three entries go through the gate; the store is UserDefaults only, never part of a session.
        // Neurodrill 02 opens its variant choice first; both variants then enter through the gate.
        #expect(try text("Sources/FocusUI/Convergence/ConvergenceViews.swift").contains("router.show(.convergenceVariantSelection)"))
        #expect(try text("Sources/FocusUI/NearFar/NearFarViews.swift").contains("router.show(InstructionGate.entryRoute(v == .nearFar ? .nearFar : .convergence))"))
        #expect(try text("Sources/FocusUI/Peripheral/PeripheralViews.swift").contains("router.show(InstructionGate.entryRoute(flow))"))
        // Präzise Sakkaden (adaptive entry, Step E3): the same gate, with the sessions for the stage.
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("router.show(InstructionGate.entryRoute(flow, sessions: model.sessions))"))
        let record = try text("Sources/FocusCore/Records/SessionRecord.swift")
        #expect(!record.contains("instruction") && !record.contains("Instruction"))
    }

    @Test func startAndResultActionsStayVisibleAndTimelineOpensDetails() throws {
        let c = try text("Sources/FocusUI/Design/DrillIntroComponents.swift")
        let ready = c.components(separatedBy: "struct DrillReadyLayout")[1]
        #expect(ready.contains(".safeAreaInset(edge: .bottom, spacing: 0)") && ready.contains("Button(\"Training starten\", action: onStart)"))
        // Safety notice before everything else on the ready screen.
        let safety = ready.range(of: "SafetyStepCard(paragraphs: safety)")!.lowerBound
        #expect(safety < ready.range(of: "ReadyChecklist(items: points)")!.lowerBound)
        #expect(ready.contains("router.show(instructionsRoute)"))
        for f in ["Sources/FocusUI/Neuro/PreciseSaccadesViews.swift", "Sources/FocusUI/Convergence/ConvergenceViews.swift",
                  "Sources/FocusUI/Peripheral/PeripheralViews.swift"] {
            let completion = try text(f).components(separatedBy: "CompletionView: View {")[1].components(separatedBy: "// MARK: History")[0]
            #expect(completion.contains(".safeAreaInset(edge: .bottom, spacing: 0)") && completion.contains("StickyActionBar {"), "\(f)")
        }
        let r = try text("Sources/FocusUI/Design/ResultComponents.swift")
        #expect(r.contains("Button { router.show(.sessionDetail(item.id)) }"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .sessionDetail(let id): SessionDetailView(sessionId: id)"))
    }
}
