import Foundation
import Testing
@testable import FocusCore

/// Step E4: REMEMBER for Präzise Sakkaden – the approved texts exactly, per mode, the stop sentence identical to the
/// protocol, REMEMBER only between the entry and the ready screen, never a training start, other drills unchanged.
@Suite struct RememberTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }
    private let stop = "Beende die Übung bei Schwindel, Doppelbildern, Kopfschmerzen oder deutlichen Augenbeschwerden."

    @Test func displayModeTextsAreExactlyTheApprovedOnes() throws {
        let p = try #require(ExerciseProfile.saccades.reminder(mode: SaccadeMode.display.rawValue))
        #expect(p.map(\.label) == ["Haltung", "Ausführung", "Sicherheit"])
        #expect(p[0].text == "Halte das Gerät im Querformat etwa 50–60 cm vor dir. Halte deinen Kopf entspannt und möglichst ruhig.")
        #expect(p[1].text == "Wechsle erst zum anderen Punkt, wenn du das Ziel scharf und sauber siehst. Du bestimmst den Rhythmus – Präzision ist wichtiger als Geschwindigkeit.")
        #expect(p[2].text == stop)
        #expect(p.map(\.isSafety) == [false, false, true])
    }

    @Test func realWorldModeTextsAreExactlyTheApprovedOnes() throws {
        let p = try #require(ExerciseProfile.saccades.reminder(mode: SaccadeMode.realWorld.rawValue))
        #expect(p.map(\.label) == ["Vorbereitung", "Ausführung", "Sicherheit"])
        #expect(p[0].text == "Strecke beide Arme nach vorne, die Daumen nach oben. Die Daumennägel sind auf Augenhöhe, etwa 20–25 cm auseinander.")
        #expect(p[1].text == "Wechsle erst zum anderen Daumennagel, wenn du das Ziel klar und scharf siehst – in deinem eigenen Tempo. Halte den Kopf ruhig, ohne den Nacken anzuspannen.")
        #expect(p[2].text == stop && p.map(\.isSafety) == [false, false, true])
    }

    @Test func theTextsMatchTheProtocolAndTheModes() throws {
        // The stop point is the protocol's stop sentence, unchanged (ready screen and instructions use the same text).
        let views = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(views.contains("static let safety = \"\(stop)\""))
        // Mode-specific facts of the protocol: distance and landscape (display), thumbnails 20–25 cm (real world).
        #expect(views.contains("ungefähr 50–60 cm") && views.contains("Halte die Daumen ungefähr 20–25 cm auseinander."))
        let display = ExerciseProfile.saccades.reminder(mode: "display")!.map(\.text).joined(separator: " ")
        let real = ExerciseProfile.saccades.reminder(mode: "real-world")!.map(\.text).joined(separator: " ")
        #expect(display.contains("Querformat") && display.contains("50–60 cm") && !display.contains("Daumen"))
        #expect(real.contains("Daumennägel") && real.contains("20–25 cm") && !real.contains("Querformat"))
        // No speed demand, no fixed fixation time (protocol: own rhythm, switch once the target is sharp).
        for t in [display, real] { #expect(!t.contains("zügig") && !t.contains("schnell") && !t.contains(" kurz")) }
        #expect(ExerciseProfile.saccades.reminder(mode: "unknown") == nil)
        #expect(ExerciseProfile.profile(for: Convergence.drillId) == nil)
    }

    @Test func rememberOnlyLeadsToTheReadyScreenOrTheFullInstructions() throws {
        let v = try text("Sources/FocusUI/NeuroLibrary/ExerciseRememberView.swift")
        // E5: the reminder replaces itself with the ready screen (no second REMEMBER/READY when going back).
        #expect(v.contains("Button(\"Weiter zu READY\") { AdaptiveNavigation.replaceTop(with: InstructionGate.readyRoute(flow), router: router) }"))
        #expect(v.contains("router.show(InstructionGate.instructionsRoute(flow))") && v.contains("Label(\"Vollständige Anleitung ansehen\""))
        // Never a training start from REMEMBER, nothing stored.
        for forbidden in ["Session(", "sessionRoute", "saccadeSession", "save(", "markCompleted", "Timer", "withAnimation"] {
            #expect(!v.contains(forbidden), "\(forbidden)")
        }
        // The bar is a safe-area inset (content incl. the safety card scrolls above it); AX: instructions in the page.
        #expect(v.contains(".safeAreaInset(edge: .bottom, spacing: 0) { actions }") && v.contains("if dynamicTypeSize.isAccessibilitySize { instructionsButton"))
        #expect(v.contains(".accessibilityAddTraits(.isHeader)") && v.contains(".accessibilityLabel(\"\\(number). \\(point.label): \\(point.text)\")"))
        // Safety tone of the ready screen's safety card, plus a symbol (not colour alone); Warm Gold stays for milestones.
        #expect(v.contains("point.isSafety ? FocusColor.warning") && v.contains("exclamationmark.shield") && !v.contains("warmGold"))
    }

    @Test func rememberIsWiredForSaccadesOnly() throws {
        let gate = try text("Sources/FocusUI/Support/InstructionGate.swift")
        let remember = gate.components(separatedBy: "static func rememberRoute(_ flow: Flow) -> AppRoute? {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(remember.contains("case .saccades(let mode):") && remember.contains(".saccadeRemember(mode)") && remember.contains("default: nil"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .saccadeRemember(let mode): ExerciseRememberView(profile: .saccades, flow: .saccades(mode))"))
        // READY keeps its complete safety notice (unchanged ready screens of both modes).
        let views = try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift")
        #expect(views.components(separatedBy: "safety: SaccadeTexts.safetyItems(").count - 1 == 2)
    }
}
