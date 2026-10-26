import Foundation
import Testing
@testable import FocusCore

/// Breathwork v1: the library holds the Physiological Sigh as data; the tab and its screens exist, no session logic.
@Suite struct BreathworkCatalogTests {
    @Test func physiologicalSighIsTheFirstExercise() {
        let sigh = BreathworkCatalog.all.first
        #expect(sigh?.id == BreathworkCatalog.physiologicalSighId)
        #expect(sigh?.name == "Physiologischer Seufzer" && sigh?.originalName == "Physiological Sigh")
        #expect(sigh?.category.displayName == "Stressregulation")
        #expect(sigh?.durationText == "Quick Reset · 5 Min")
        #expect(BreathworkCatalog.exercise(id: BreathworkCatalog.physiologicalSighId) == sigh)
        #expect(BreathworkCatalog.exercise(id: "unknown") == nil)
    }

    @Test func idsAreUnique() {
        #expect(Set(BreathworkCatalog.all.map(\.id)).count == BreathworkCatalog.all.count)
    }

    @Test func textsMakeNoNeuroClaims() {
        let forbidden = ["Nervensystem", "Vagus", "Dopamin", "Cortisol", "Gehirn", "aktiviert", "heilt"]
        for exercise in BreathworkCatalog.all {
            #expect(!forbidden.contains { exercise.summary.contains($0) })
        }
    }

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test func tabIsWiredWithoutSessionLogic() throws {
        let router = try text("Sources/FocusUI/Navigation/AppRouter.swift")
        #expect(router.contains("case home, training, breathwork, progress, profile"))
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        #expect(components.contains("item(.breathwork, \"Breathwork\", \"wind\", \"wind\")"))
        let screens = try text("Sources/FocusUI/Breathwork/BreathworkViews.swift")
        #expect(!screens.contains("SessionRecord") && !screens.contains("DisplayLink") && !screens.contains("model.save"))
    }
}
