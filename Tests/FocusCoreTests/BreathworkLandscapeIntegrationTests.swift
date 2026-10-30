import Foundation
import Testing
@testable import FocusCore

/// V9 Stellisee session integration: premium figures in the session, the landscape chosen once at session start and
/// never stored, the "Landschaft" preference on both ready screens, a static readable background, and the protocols,
/// timers and stored data untouched.
@Suite struct BreathworkLandscapeIntegrationTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test func theSessionUsesThePremiumFiguresFromTheSameController() throws {
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        let figure = session.components(separatedBy: "static func figure(")[1].components(separatedBy: "\n    }\n")[0]
        #expect(figure.contains("PremiumBoxSquareView(pattern: b.pattern)") && figure.contains("PremiumBreathWaveView(pattern: c.pattern ?? .designDefault)"))
        #expect(session.contains("BreathworkSessionController(configuration: configuration, model: model, figure: Self.figure(configuration))"))
        #expect(session.contains("BreathFigureRepresentable(view: c.figure)") && !session.contains("BreathCurveRepresentable"))
        // The box layout shows whatever figure the controller drives (the premium square).
        #expect(try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift").contains("BoxSquareRepresentable(view: controller.figure)"))
    }

    @Test func theLandscapeIsChosenOnceAndNeverStored() throws {
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        let appear = session.components(separatedBy: ".onAppear {")[1].prefix(200)
        #expect(appear.contains("guard controller == nil else { return }") && appear.contains("landscape = BreathworkLandscapePreference.landscapeForNewSession()"))
        #expect(session.components(separatedBy: "landscape = BreathworkLandscapePreference").count == 2)   // only at session start
        #expect(session.contains("BreathworkLandscapeBackground(landscape: landscape)"))
        // Not part of the configuration, the record or the controller (no extra stored session data).
        for path in ["Sources/FocusCore/Records/SessionRecord.swift", "Sources/FocusCore/Breath/PhysiologicalSigh.swift",
                     "Sources/FocusCore/Breath/BoxBreathing.swift", "Sources/FocusCore/Breath/BreathSessionRun.swift",
                     "Sources/FocusUI/Breathwork/BreathworkSessionController.swift"] {
            #expect(!(try text(path)).contains("Landscape"), "\(path)")
        }
    }

    @Test func bothReadyScreensOfferWithoutLandscape() throws {
        let landscape = try text("Sources/FocusUI/Breathwork/BreathworkLandscapeViews.swift")
        #expect(landscape.contains("static let key = \"breathworkLandscapeEnabled\"") && landscape.contains("?? true"))
        #expect(landscape.contains("isEnabled ? BreathworkLandscapeSchedule.landscape(at: date) : nil"))
        for path in ["Sources/FocusUI/Breathwork/BreathworkSessionViews.swift", "Sources/FocusUI/Breathwork/BoxBreathingViews.swift"] {
            let v = try text(path)
            #expect(v.contains("@AppStorage(BreathworkLandscapePreference.key) private var landscape = true"), "\(path)")
            #expect(v.contains("option(BreathworkLandscapePreference.title, note: BreathworkLandscapePreference.note, isOn: $landscape)"), "\(path)")
        }
        // Haptics and end sound still come from the configuration (B5 fix f1d22b8 untouched).
        let box = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(box.contains("_haptics = State(initialValue: options?.hapticCues ?? false)") && box.contains("_sound = State(initialValue: options?.completionSound ?? false)"))
    }

    @Test func theBackgroundIsStaticReadableAndCreditedOnTheCreditsPage() throws {
        let v = try text("Sources/FocusUI/Breathwork/BreathworkLandscapeViews.swift")
        let code = v.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") && !$0.contains("///") }.joined(separator: "\n")
        for forbidden in ["blur", "Material", "withAnimation", ".animation(", "Timer", "TimelineView", "CADisplayLink", "CoreLocation"] {
            #expect(!code.contains(forbidden), "\(forbidden)")
        }
        #expect(v.contains("contrast == .increased ? 0.15 : 0") && v.contains(".accessibilityHidden(true)"))
        #expect(v.contains("preparingForDisplay()") && v.contains("cache[landscape] = image"))         // decoded once
        // No credit line on the session screen (decision 2026-10-30); the option names where the credits are, and the
        // credits page stays linked from Über & Sicherheit (ImageCreditsTests).
        let session = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        #expect(!session.contains("CreditLine") && !v.contains("CreditLine") && !session.contains("shortLine"))
        #expect(!(try text("Sources/FocusUI/Screens/ImageCreditsView.swift")).contains("shortLine"))
        #expect(v.contains("Bildnachweise unter Profil › Über & Sicherheit."))
        // Pause overlay unchanged: dark cover with resume / end.
        #expect(session.contains("Color.black.opacity(0.88).ignoresSafeArea()") && session.contains("TrainingPausedOverlay(backgrounded:"))
    }
}
