import Foundation
import Testing

/// Unified card glass, step 1 (05.11.2026): the glass of the Home area cards (`.tile`) on the four Neuro training areas and
/// on Breathwork's "Dein Verlauf", the glass slices aligned with the page background – and nothing else changed: no
/// navigation, no content, no other card, Progress still on its own glass.
@Suite struct GlassUnificationTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private func slice(_ source: String, from start: String, to end: String) -> String {
        source.components(separatedBy: start).dropFirst().first?.components(separatedBy: end).first ?? ""
    }

    @Test func neuroAreasUseTheHomeCardGlassWithoutGreenTintOrWarmEdge() throws {
        let neuro = try text("Sources/FocusUI/HomeFinal/NeuroTrainingView.swift")
        let area = slice(neuro, from: "private struct NeuroAreaGlassCard", to: "@ViewBuilder private var art")
        #expect(area.contains(".liquidGlass(.tile, cornerRadius: 16, accent: Ref.mint)"))
        #expect(!area.contains(".liquidGlass(.panel") && !area.contains("NeuroWarmEdge("))
        // Images, texts and sizes of the areas unchanged.
        #expect(area.contains("art.frame(width: NeuroTrainingMetrics.areaArt)") && area.contains("minHeight: NeuroTrainingMetrics.areaHeight"))
        // "Weitertrainieren" keeps its own glass and warm edge (exception).
        let resume = slice(neuro, from: "private struct NeuroContinueCard", to: "private struct NeuroPageBackground")
        #expect(resume.contains(".liquidGlass(.hero, cornerRadius: 18)") && resume.contains("NeuroWarmEdge(cornerRadius: 18)"))
    }

    @Test func neuroGlassShowsTheRenderedPageBackgroundInScreenCoordinates() throws {
        let neuro = try text("Sources/FocusUI/HomeFinal/NeuroTrainingView.swift")
        let body = slice(neuro, from: "    var body: some View {", to: "    // MARK: Header")
        // One background for page and glass; the scroll view (screen top) carries the coordinate space.
        #expect(body.contains("LiquidGlassBackdrop.rendered(") && body.components(separatedBy: "NeuroPageBackground(photo: photo").count - 1 == 2)
        // The page origin is the safe area: the full-screen background is placed at the measured screen top.
        #expect(body.contains(".coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)"))
        #expect(body.contains(".environment(\\.liquidGlassBackdrop, glass?.placed(at: CGPoint(x: -page.frame(in: .global).minX, y: -page.frame(in: .global).minY)))"))
        // Navigation unchanged.
        #expect(body.contains("Button { router.show(.neuroArea(row.area.rawValue)) } label: { NeuroAreaGlassCard(row: row, count: row.area.drills(in: drills).count) }"))
        #expect(neuro.contains("router.show(NeuroQuickStart.route(for: last, sessions: model.sessions))"))
    }

    @Test func breathworkChangesOnlyTheHistoryCard() throws {
        let breath = try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift")
        let history = slice(breath, from: "private struct BreathHistoryCard", to: "private struct BreathDayBars")
        #expect(history.contains(".liquidGlass(.tile, cornerRadius: BreathworkHomeView.Metrics.cardRadius, accent: Ref.blue)"))
        #expect(!history.contains(".liquidGlass(.hero"))
        // The photo cards stay photo cards (no glass), the page keeps its navigation.
        let photo = slice(breath, from: "private struct BreathProtocolCardView", to: "struct BreathworkHistorySummary")
        #expect(!photo.contains("liquidGlass") && photo.contains("LinearGradient(stops: style.rim, startPoint: .top, endPoint: .bottom)"))
        // Release builds: "Framed Nature" 3 pt (08.11.2026, approved with B3); the earlier look exists only as a DEBUG comparison.
        #expect(breath.contains("static let standard = BreathCardStyle(lead: (0.48, 0.32, 0.05), calm: 0.06,"))
        #expect(breath.contains("#endif\n        return .standard\n    }"))
        for route in ["router.show(.breathworkCategory(card.category.rawValue))", "router.show(.breathworkLibrary)", "router.show(.history)"] {
            #expect(breath.contains(route), "\(route)")
        }
        // The glass shows the page's fixed background photograph, in screen coordinates (NaturePhoto.glass, 06.11.2026).
        #expect(breath.contains(".coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)")
                && breath.contains(".environment(\\.liquidGlassBackdrop, nature.glass(page))"))
    }

    @Test func backdropSlicesHonourTheBackdropOrigin() throws {
        // A rendered full-screen background starts above the page origin; the slice offset includes that origin (Home: 0).
        let glass = try text("Sources/FocusUI/HomeFinal/LiquidGlass.swift")
        #expect(glass.contains("var origin: CGPoint = .zero") && glass.contains("func placed(at origin: CGPoint) -> LiquidGlassBackdrop"))
        #expect(glass.contains(".offset(x: backdrop.origin.x - frame.minX, y: backdrop.origin.y - frame.minY)"))
    }

    @Test func progressCardsUseTheHomeGlassWithVariantDPlus() throws {
        let progress = try text("Sources/FocusUI/Progress/ProgressDashboardView.swift")
        // The six cards of the main page: Home card glass, their own radii (tiles 20, cards 24), no shadow of their own.
        #expect(progress.components(separatedBy: ".liquidGlass(.tile, cornerRadius: 20)").count - 1 == 1)
        #expect(progress.components(separatedBy: ".liquidGlass(.tile, cornerRadius: 24)").count - 1 == 5)
        // The two lines below the tiles sit on the same glass (16 pt) – directly on the beach they fell below AA.
        #expect(progress.components(separatedBy: ".liquidGlass(.tile, cornerRadius: 16)").count - 1 == 1)
        // Variante D+: only the glass copy of the beach is graded (45 pt blur, sky shade 0.9 fading out at 60 % of the height).
        #expect(progress.contains("static let glassGrading = LiquidGlassBackdrop.Grading(skyShade: 0.9, skyEnd: 0.6, textShade: 0, saturation: 1, fadeStrength: 0)"))
        #expect(progress.contains("static let glassBlurPoints = 45.0"))
        #expect(progress.contains("LiquidGlassBackdrop.rendered(\"progress\\(ProgressBackdrop.qcKey)\", size: screen, base: ProgressBackdrop.page,"))
        #expect(progress.contains("glass?.placed(at: CGPoint(x: -page.frame(in: .global).minX, y: -page.frame(in: .global).minY))"))
        // Unchanged: the period switch keeps its capsule glass, the subpages keep their glass.
        #expect(progress.components(separatedBy: ".progressCapsuleGlass()").count - 1 == 2)
        #expect(progress.components(separatedBy: ".progressGlass(radius: 20)").count - 1 == 3)
        // WCAG AA over the sunset: no text on the main page's cards fainter than 65 % white.
        let cards = slice(progress, from: "private struct ProgressActivityTiles", to: "struct ProgressFocusDetailView")
        for faint in ["Ref.text.opacity(0.55)", "Ref.text.opacity(0.6))", "Ref.text.opacity(0.62)"] {
            #expect(!cards.contains(faint), "\(faint)")
        }
    }
}
