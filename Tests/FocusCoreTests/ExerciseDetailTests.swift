import Foundation
import Testing
@testable import FocusCore

/// Neuro Library 2.0, Step D: the premium detail page of Präzise Sakkaden – real durations, plain and honest texts,
/// the existing flows behind every action, and one generic page for later drills.
@Suite struct ExerciseDetailTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test func theSaccadeProfileUsesTheRealDurationAndApprovedTexts() throws {
        let p = try #require(ExerciseProfile.profile(for: PreciseSaccades.drillId))
        #expect(p.title == "Präzise Sakkaden" && p.subtitle == "Schnelle, präzise Blicksprünge")
        #expect(p.facts.map(\.label) == ["Ziel", "System", "Dauer"])
        #expect(p.facts[0].value == "Visuelle Präzision und Blickkontrolle" && p.facts[1].value == "Visuelles und okulomotorisches System")
        // Both modes train 30 s by default – shown as it is, not invented.
        #expect(DisplaySaccadeConfiguration().trainingDurationSeconds == 30 && RealWorldSaccadeConfiguration().trainingDurationSeconds == 30)
        #expect(p.facts[2].value == "30 Sekunden")
        #expect(ExerciseProfile.durationText(seconds: [30, 60]) == "30–60 Sekunden" && ExerciseProfile.durationText(seconds: [1]) == "1 Sekunde")
        // The measurement note is the drill's existing one, unchanged.
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("static let noMeasurement = \"\(p.measurementNote)\""))
        // Only drills with a profile get the new page.
        #expect(ExerciseProfile.all.keys.sorted() == [PreciseSaccades.drillId] && ExerciseProfile.profile(for: Convergence.drillId) == nil)
    }

    @Test func theWhyTextIsHonestAndPlain() throws {
        let why = ExerciseProfile.saccades.why
        // Approved text: what is trained directly, and transfer to concentration marked as not sufficiently clarified.
        let paragraphs = why.components(separatedBy: "\n\n")
        #expect(paragraphs.count == 3)
        #expect(paragraphs[1] == "In dieser Übung trainierst du kontrollierte Blickwechsel und die anschließende ruhige Fixation.")
        #expect(paragraphs[2] == "Ob dieses Training auch deine allgemeine Konzentration verbessert, ist wissenschaftlich noch nicht ausreichend geklärt.")
        // "Konzentration" only inside that disclaimer, never as a promise.
        let claims = paragraphs.dropLast().joined(separator: " ")
        #expect(!claims.contains("Konzentration") && !claims.contains("verbessert"))
        let all = ([ExerciseProfile.saccades.title, ExerciseProfile.saccades.subtitle, claims]
                   + ExerciseProfile.saccades.facts.flatMap { [$0.label, $0.value] }).joined(separator: " ")
        for forbidden in ["Gehirn", "Hirn", "präfrontal", "Frontallappen", "Dopamin", "aktiviert", "steigert"] {
            #expect(!all.contains(forbidden), "\(forbidden)")
        }
    }

    @Test func everyActionOpensAnExistingFlow() throws {
        let v = try text("Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift")
        #expect(v.contains("guard let mode = LastUsedMode.saccadeMode(sessions: sessions) else { return .saccadeModeSelection }"))   // start (E5): last mode → gate, else mode selection
        #expect(v.contains("InstructionGate.instructionsRoute(.saccades(LastUsedMode.saccadeMode(sessions: sessions) ?? .display))"))   // full instructions
        #expect(v.contains("router.show(.neuroDrillHistory(profile.drillId))"))                           // real history
        #expect(v.contains("Button(\"Training starten\")") && v.contains("Label(\"Anleitung\"") && v.contains("Label(\"Verlauf\""))
        // Generic page: no drill-specific view code beyond the action table; read-only (no session writes, no timers).
        #expect(!v.contains("struct SaccadeDetail") && !v.contains("save(") && !v.contains("Timer") && !v.contains("withAnimation"))
        // The history is the drill's existing one, and the completion screen still returns to the drill entry.
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .neuroDrillHistory(PreciseSaccades.drillId): PreciseSaccadesHistoryView()"))
        #expect(try text("Sources/FocusUI/Neuro/PreciseSaccadesViews.swift").contains("router.path = [.neuroDrill(PreciseSaccades.drillId)]"))
    }

    @Test func thePageIsAccessible() throws {
        let v = try text("Sources/FocusUI/NeuroLibrary/ExerciseDetailView.swift")
        #expect(v.contains(".safeAreaInset(edge: .bottom, spacing: 0) { actions }"))                       // start always reachable
        #expect(v.components(separatedBy: "dynamicTypeSize.isAccessibilitySize").count - 1 >= 3)          // stacked at AX sizes
        #expect(v.contains("dynamicTypeSize >= .xxLarge") && v.components(separatedBy: ".accessibilityHint(").count - 1 == 2)
        #expect(v.components(separatedBy: ".accessibilityAddTraits(.isHeader)").count - 1 == 2 && !v.contains("lineLimit(1)"))
    }
}
