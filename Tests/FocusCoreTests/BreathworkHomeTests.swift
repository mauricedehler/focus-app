import Foundation
import Testing
@testable import FocusCore

/// FOCUS Breathwork Premium: the four cards are the four real modes of BREATH-001/-002 with their real durations, every
/// card starts through the existing mode flow, "Dein Verlauf" uses stored sessions only, and nothing is invented.
@Suite struct BreathworkHomeTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var page: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift") } }

    @Test func theTabShowsThePageAndKeepsTheExerciseList() throws {
        let rootView = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(rootView.contains("case .breathwork: BreathworkHomeView()") && rootView.contains("case .breathworkLibrary: BreathworkLibraryView()"))
        // Both exercises stay reachable with their introduction (the existing list) through "Alle anzeigen".
        #expect(try page.contains("router.show(.breathworkLibrary)") && page.contains("router.show(.history)"))
    }

    @Test func theFourCardsAreTheFourAreas() throws {
        let p = try page
        // The cards are the library's four areas in order; each opens its area page (the folder with its exercises,
        // 04.11.2026) – never a session directly, also while an area holds only one exercise.
        for area in ["quickReset", "dailyRegulation", "sleepRecovery", "performanceActivation"] {
            #expect(p.contains(".init(category: .\(area),"), "\(area)")
        }
        #expect(p.contains("Button { navigate { router.show(.breathworkCategory(card.category.rawValue)) } }"))
        // A mode is opened only by the "Zuletzt genutzt" shortcut (08.11.2026), through its safe entry – never by a card.
        #expect(p.components(separatedBy: "router.show(BreathworkStart.route(").count == 2 && p.contains(".accessibilityAddTraits(.isButton)"))
        // Real counts only: "1 Übung" / "3 Übungen", "In Vorbereitung" while an area is empty.
        #expect(p.contains("var detail: String { category.countText ?? \"In Vorbereitung\" }"))
        for invented in ["Focus Protocol", "Sleep Protocol", "Performance Protocol", "Sofortige Regulation", "Tiefe Entspannung",
                         "Konzentration & Klarheit", "Aktivierung & Energie", "Dein Atem-Cockpit"] {
            #expect(!p.contains(invented), "\(invented)")
        }
    }

    @Test func modesStartThroughTheExistingFlowOnTheAreaPage() throws {
        let p = try page
        // The start paths of the modes (used by the area pages) are unchanged.
        #expect(p.contains("return InstructionGate.entryRoute(.breath(mode))"))
        #expect(p.contains("return BoxIntro.isCompleted(c) ? .boxReady(c) : .boxInstructions(c)"))
        #expect(p.contains("return .boxReady(.customBox(.custom()))"))
        #expect(try text("Sources/FocusUI/Breathwork/BreathworkLibraryView.swift").contains("router.show(BreathworkStart.route(mode))"))
        // The card's tap area is its visible shape – the oversized photo must not cover "Alle anzeigen" (found in the
        // simulator: a tap on the link opened Quick Reset).
        #expect(p.contains(".clipShape(shape)\n        // The photo is drawn larger") && p.contains(".contentShape(shape)"))
    }

    @Test func photoCardsKeepTheirPhotosUnderTheRefinedGlassLook() throws {
        let p = try page
        let style = p.components(separatedBy: "struct BreathCardStyle {")[1].components(separatedBy: "private struct BreathProtocolCardView")[0]
        // 07.11.2026, "Refined Nature Glass": 6 % even veil, gradient clear of the sunlit right side; 08.11.2026 "Framed
        // Nature" 3 pt (approved with B3): petrol frame inside the card, fine top rim 22 / 5 / 3 % at 0.5 pt, one soft shadow.
        #expect(style.contains("static let standard = BreathCardStyle(lead: (0.48, 0.32, 0.05), calm: 0.06,")
                && style.contains("rimWidth: 0.5, shadow: 0.34, shadowRadius: 14, textShadow: 0.4, frame: 3, frameOpacity: 0.78)"))
        #expect(style.contains(".init(color: .white.opacity(0.22), location: 0), .init(color: .white.opacity(0.05), location: 0.35),")
                && style.contains(".init(color: .white.opacity(0.03), location: 1)"))
        #expect(!p.contains("FOCUS_QC_BWSEP") && !p.contains("qcCardSeparation") && !p.contains("FOCUS_QC_BWFRAME") && !p.contains("FOCUS_QC_BWLOWER"))
        // 08.11.2026: the lungs logo is back – cut unchanged from the approved header photo, a soft elliptical edge; the
        // light of the final polish is a layer of the same cut (BreathworkFinalPolishTests), no new art.
        #expect(p.contains("header?.cgImage?.cropping(to: CGRect(x: 470, y: 238, width: 350, height: 316))")
                && p.contains("let size = CGSize(width: 136, height: 136 * 316 / 350)"))
        // Photos untouched: no colour change, the gradient and veil are layers; stronger fallbacks stay.
        #expect(!style.contains("saturation") && !p.contains(".saturation("))
        #expect(p.contains("if style.calm > 0 && !strong { Color.black.opacity(style.calm) }")
                && p.contains(".init(color: .black.opacity(strong ? 0.85 : style.lead.0), location: 0)"))
        #expect(p.contains("AnyShapeStyle(Color.white.opacity(0.4))") && p.contains("lineWidth: contrast == .increased ? 1 : style.rimWidth"))
    }

    @Test func thePageSitsLowerAndAreaPagesStaySteady() throws {
        let p = try page
        // 06.11.2026: the page title is the word on the full-screen photograph; the drop keeps the content in place.
        #expect(p.contains("static let headerDrop: CGFloat = 24") && p.contains("Text(\"BREATHWORK\")")
                && p.contains(".frame(width: width, height: height + Metrics.headerDrop + Metrics.contentLower, alignment: .top)"))
        // B3 (08.11.2026) plus 8 pt for the whole block (09.11.2026): header 32 pt, content 40 pt lower – the same 8 pt
        // for both, so the spacing between them stays; in the layout flow, no offset, no study switch left.
        #expect(p.contains("static let headerLower: CGFloat = 32") && p.contains("static let contentLower: CGFloat = 40")
                && p.contains(".padding(.top, Metrics.headerDrop + Metrics.headerLower + height * 0.5"))
        let header = p.components(separatedBy: "@ViewBuilder private func header(width: CGFloat, height: CGFloat) -> some View {")[1]
            .components(separatedBy: "private func sectionTitle(")[0]
        #expect(!p.contains("FOCUS_QC_BWDROP") && !p.contains("studyDrop") && !header.contains(".offset("))
        // Area pages: no sideways drag of the whole page (iOS 26 content pop off), edge swipe and back button stay.
        let lib = try text("Sources/FocusUI/Breathwork/BreathworkLibraryView.swift")
        let lock = try text("Sources/FocusUI/Support/ContentPopGestureLock.swift")
        #expect(lib.contains(".steadySideways()") && lock.contains("interactiveContentPopGestureRecognizer?.isEnabled = enabled")
                && lock.contains("override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); setContentPop(enabled: true) }"))
    }

    @Test func historyUsesStoredSessionsOnly() throws {
        let p = try page
        #expect(p.contains("BreathworkActivity.isBreathwork($0)") && p.contains("TrainingActivity.activeSeconds")
                && p.contains("BreathworkActivity.buckets(sessions, range: .week, now: now, calendar: calendar)"))
        #expect(p.contains("Noch keine Atem-Sessions"))
        // The sample values exist only behind the DEBUG QC switch.
        let debug = try #require(p.range(of: "#if DEBUG"))
        let sample = try #require(p.range(of: "completedSessions: 8, totalMinutes: 37"))
        #expect(debug.lowerBound < sample.lowerBound)
    }

    @Test func theApprovedImagesAreBundled() throws {
        let res = root.appendingPathComponent("Sources/FocusUI/Resources")
        for name in ["bwk-header", "bwk-quick-reset", "bwk-daily-regulation", "bwk-sleep-recovery", "bwk-performance-activation"] {
            #expect(FileManager.default.fileExists(atPath: res.appendingPathComponent("\(name).jpg").path), "\(name)")
        }
    }
}
