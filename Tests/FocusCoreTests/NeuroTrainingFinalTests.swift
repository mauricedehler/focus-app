import Foundation
import Testing
@testable import FocusCore

/// FOCUS Neuro Training Final (DEBUG preview `glass:neuro`): real counts and the real "Weitertrainieren" logic, no
/// placeholder percentages, navigation to the existing areas and drills, the delivered images only, and accessibility.
@Suite struct NeuroTrainingFinalTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var page: String { get throws { try text("Sources/FocusUI/HomeFinal/NeuroTrainingView.swift") } }

    @Test func countsComeFromTheRealData() throws {
        let p = try page
        #expect(p.contains("\"\\(NeuroTrainingArea.allCases.count) Bereiche\"") && p.contains("\"\\(drillCount) Übungen\""))
        #expect(!p.contains("\"4 Bereiche\"") && !p.contains("\"9 Übungen\""))
        #expect(NeuroTrainingArea.allCases.count == 4)
    }

    @Test func noPlaceholderPercentagesOrInventedValues() throws {
        let p = try page
        for value in ["78", "64", "71", "69"] { #expect(!p.contains("\"\(value) %\"") && !p.contains("\(value)%")) }
        #expect(!p.contains("Gehirn") && !p.contains("präfrontal") && !p.contains("Dopamin"))
    }

    @Test func continueUsesTheExistingLogicAndRoutes() throws {
        let p = try page
        #expect(p.contains("NeuroLibraryActivity.lastCompleted(") && p.contains("NeuroQuickStart.route(for: last, sessions: model.sessions)"))
        #expect(p.contains("router.show(.neuroArea(row.area.rawValue))") && p.contains("router.show(.neuroDrill(first.id))"))
        // No direct sessions, no writes: the page only navigates.
        #expect(!p.contains("Session(") && !p.contains("model.record") && !p.contains("model.save"))
    }

    @Test func areaRowsMatchTheReferenceInOrder() throws {
        let p = try page
        let subtitles = ["Blick, Fokus und visuelle Präzision", "Stabiler Blick bei Kopfbewegung",
                         "Aufmerksamkeit und Reaktionsfähigkeit", "Wahrnehmung und Bewegung"]
        var cursor = p.startIndex
        for (i, s) in subtitles.enumerated() {
            let r = try #require(p.range(of: "number: \"0\(i + 1)\", subtitle: \"\(s)\"", range: cursor..<p.endIndex), "\(s)")
            cursor = r.upperBound
        }
    }

    @Test func onlyDeliveredImagesAreBundled() throws {
        let res = root.appendingPathComponent("Sources/FocusUI/Resources")
        for name in ["ntr-header.jpg", "ntr-brain.png", "ntr-visual.jpg", "ntr-vestibular.jpg", "ntr-cognitive.jpg", "ntr-sensorimotor.png"] {
            #expect(FileManager.default.fileExists(atPath: res.appendingPathComponent(name).path), "\(name)")
        }
        // The brain is drawn as delivered: no blend mode or added glow.
        #expect(try !page.contains(".blendMode(") && page.contains("forResource: \"ntr-brain\", ofType: \"png\""))
        // Area 04: the approved dot-wave motif, right-aligned in its column (the other cards keep the default 0); no text.
        let p = try page
        #expect(p.contains("image: \"ntr-sensorimotor\", artWidth: 200, focusY: 0.5,\n              focusX: 1)") && !p.contains("Bild fehlt"))
        #expect(p.contains("var focusX: CGFloat = 0"))
    }

    @Test func accessibilityIsCovered() throws {
        let p = try page
        #expect(p.contains(".accessibilityLabel(\"\\(row.number). \\(row.area.title): \\(row.subtitle), \\(countText)\")") && p.contains("count: row.area.drills(in: drills).count"))
        #expect(p.contains(".accessibilityHint(\"Öffnet den Bereich mit \\(row.area.drills(in: drills).count) Übungen\")"))
        #expect(p.contains(".accessibilityLabel(\"Weitertrainieren: \\(title), \\(detail)\")"))
        // Stacking at accessibility sizes, wrapping from XXL upward instead of truncating.
        #expect(p.contains("dynamicTypeSize.isAccessibilitySize") && p.contains("let wraps = wrapsDetail || dynamicTypeSize > .xLarge"))
    }

    @Test func theNeuroTabShowsThePageWithTheExistingBehaviour() throws {
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.contains("case .training: NeuroTrainingView()") && !root.contains("NeuroTrainingView(showsTabBar"))
        let preview = try text("Sources/FocusUI/Screens/CalmGlassPreview.swift")
        #expect(preview.contains("case .neuro: NeuroTrainingView(showsTabBar: true)"))
        let p = try page
        // As in the library: empty areas are not listed, first use reads "Dein Einstieg", the app's bar is RootView's inset.
        #expect(p.contains(".filter { !$0.area.drills(in: drills).isEmpty }") && p.contains("\"Dein Einstieg\"")
                && p.contains(".padding(.bottom, showsTabBar ? 110 : 24)"))
    }
}
