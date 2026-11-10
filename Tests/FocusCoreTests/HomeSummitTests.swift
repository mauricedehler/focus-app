import Foundation
import Testing
@testable import FocusCore
#if canImport(CryptoKit)
import CryptoKit
#endif

/// New Home (Summit design, 09.11.2026): the approved mountain photograph unchanged, real data only, the skills radar
/// without invented values, the existing navigation, a scroll range above the tab bar and a shared design system.
@Suite struct HomeSummitTests {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var page: String { get throws { try text("Sources/FocusUI/Home/SummitHomePage.swift") } }
    private var home: String { get throws { try text("Sources/FocusUI/Screens/HomeView.swift") } }
    private var design: String { get throws { try text("Sources/FocusUI/Design/Summit.swift") } }

    // MARK: Skills

    @Test func noSkillIsMeasuredYetWhateverTheSessions() {
        let profile = FocusSkillProfile.current(sessions: [])
        #expect(profile == .unmeasured && profile.isEmpty && !profile.isComplete && profile.measuredSkills.isEmpty)
        #expect(FocusSkillProfile.skills == AttentionSkill.allCases && FocusSkillProfile.skills.count == 7)
    }

    @Test func onlyValidValuesCountAndAShapeNeedsAllSeven() {
        let partial = FocusSkillProfile(kind: .capacity, values: [.selectiveAttention: 0.6, .workingMemory: 1.4, .focusRecovery: .nan])
        // Out of scale and non-finite values are "not measured", never clamped into a number.
        #expect(partial.measuredSkills == [.selectiveAttention] && partial.value(.workingMemory) == nil && !partial.isComplete)
        let full = FocusSkillProfile(kind: .today, values: Dictionary(uniqueKeysWithValues: AttentionSkill.allCases.map { ($0, 0.5) }))
        #expect(full.isComplete && full.kind == .today)
        // Capacity and today's performance stay separate kinds; no readiness kind and no global score.
        #expect(FocusSkillValueKind.allCases == [.capacity, .today])
        let core = try? text("Sources/FocusCore/Product/FocusSkillProfile.swift")
        #expect(core?.contains("average") == false && core?.contains("reduce(") == false && core?.contains("globalScore") == false)
    }

    @Test func theRadarShowsAnHonestEmptyStateAndSpeaksEverySkill() throws {
        let p = try page
        #expect(p.contains("Text(\"Noch nicht gemessen\")") && p.contains("if data.skills.isEmpty {"))
        #expect(p.contains("radar: { skills }"))
        let radar = try text("Sources/FocusUI/Design/SkillRadar.swift")
        // A closed shape only with all seven values; points only for measured skills.
        #expect(radar.contains("if profile.isComplete {") && radar.contains("if let v = profile.value(skill) {"))
        #expect(radar.contains("\"Noch keine Fähigkeit gemessen\"") && radar.contains("noch nicht gemessen"))
        #expect(radar.contains(".accessibilityLabel(\"Fokus-Fähigkeiten, Netzdiagramm\")"))
        // No sample values outside DEBUG: the page only marks them, HomeView sets them behind `#if DEBUG`.
        let h = try home
        let release = h.components(separatedBy: "private var skillsAreSample: Bool {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(release.contains("#else\n        return false"))
        for invented in ["86", "82", "78", "84"] { #expect(!p.contains("\"\(invented)\""), "\(invented)") }
        // The details stay in Fortschritt.
        #expect(p.contains("openAnalysis: actions.progress") && h.contains("progress: { router.selectedTab = .progress }"))
    }

    // MARK: Greeting and saying

    @Test func theLineUnderTheGreetingIsOneFixedPlaceholder() {
        #expect(HomeSayings.placeholder == "Konzentration schafft Klarheit.\nKlarheit schafft Leistung.")
        // No rotation yet: the same line on any day.
        let days = (0..<30).map { HomeSayings.homeLine(for: Date(timeIntervalSinceReferenceDate: Double($0) * 86_400)) }
        #expect(Set(days) == [HomeSayings.placeholder])
    }

    @Test func theGreetingUsesTheExistingNameAndClock() throws {
        let h = try home, p = try page
        #expect(h.contains("greeting: HomeGreeting.lines(HomeClock.period(for: now), name: name).joined(separator: \" \")"))
        #expect(h.contains("line: HomeSayings.homeLine(for: now)") && !h.contains("\"Maurice\"") && !p.contains("Maurice"))
    }

    // MARK: Photograph

    @Test func theMountainPhotographIsTheApprovedFileUnchanged() throws {
        let set = "Sources/FocusUI/Resources/FocusBackgrounds.xcassets/FocusHomeMountain.imageset"
        #expect(try text("\(set)/Contents.json").contains("\"filename\" : \"FocusHomeMountain.png\""))
        let asset = try Data(contentsOf: root.appendingPathComponent("\(set)/FocusHomeMountain.png"))
        let original = try Data(contentsOf: root.appendingPathComponent("design/home/originals/focus-home-mountain-941x1671.png"))
        #expect(asset == original)
        #if canImport(CryptoKit)
        #expect(SHA256.hash(data: asset).map { String(format: "%02x", $0) }.joined() == "87708cd33c487bd407611860ed66c59112e276251896dba2baea547d6942e7f5")
        #endif
        // Drawn unchanged (no grading, no filter); fitted to the width, the peak below the wordmark.
        let p = try page
        let background = p.components(separatedBy: "struct SummitHomeBackground: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(background.contains("UIImage(named: \"FocusHomeMountain\", in: .module, compatibleWith: nil)"))
        #expect(!background.contains("saturation") && !background.contains("colorMultiply") && !background.contains("blur") && !background.contains("grading"))
        #expect(background.contains(".accessibilityHidden(true)"))
    }

    // MARK: Layout and navigation

    private var glass: String { get throws { try text("Sources/FocusUI/Design/FocusGlass.swift") } }

    @Test func thePageScrollsAboveTheTabBar() throws {
        let p = try page
        // The photograph is the scroll view's background, so the page keeps RootView's tab bar inset.
        #expect(p.contains(".background(alignment: .top) {\n                SummitHomeBackground("))
        #expect(!p.contains("ZStack(alignment: .top) {\n                SummitHomeBackground"))
        #expect(p.contains("ScrollView {\n                FocusHomeGlassContent("))
        #expect(try text("Sources/FocusUI/Navigation/RootView.swift").contains("case .home: HomeView()"))
        // Sections in the approved order; the skills follow below the three areas.
        let g = try glass
        let content = g.components(separatedBy: "struct FocusHomeGlassContent<")[1]
        var last = content.startIndex
        for part in ["header()", "greetingSection", "\"Heute im Fokus\"", "\"Dein heutiges Training\"", "\"Deine Fokus-Fähigkeiten\""] {
            let r = try #require(content.range(of: part, range: last..<content.endIndex), "\(part)")
            last = r.upperBound
        }
        // The QC scroll position exists only in DEBUG builds.
        let anchor = p.components(separatedBy: "static var qcScrollAnchor: UnitPoint? {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(anchor.contains("#if DEBUG") && anchor.contains("#endif\n        return nil"))
    }

    @Test func everyCardKeepsItsExistingRoute() throws {
        let h = try home
        for route in ["profile: { router.selectedTab = .profile }", "startFocus: { if let drill = suggested { router.show(.neuroDrill(drill.id)) } }",
                      "neuro: { router.selectedTab = .training }", "breathwork: { router.selectedTab = .breathwork }",
                      "routines: { router.show(.routines) }", "progress: { router.selectedTab = .progress }"] {
            #expect(h.contains(route), "\(route)")
        }
        let p = try page, g = try glass
        #expect(p.contains("openNeuro: actions.neuro") && p.contains("openBreathwork: actions.breathwork") && p.contains("openAnalysis: actions.progress"))
        // Protocols does not exist yet: a disabled preview without a button trait (as in the tab bar).
        #expect(p.contains("protocolsAvailable: false") && p.contains("openProtocols: {}"))
        let tile = g.components(separatedBy: "struct FocusTrainingTile: View {")[1].components(separatedBy: "// MARK: - Focus Skills Card")[0]
        #expect(tile.contains(".disabled(!isAvailable)") && tile.contains("\"\\(title), Vorschau, noch nicht verfügbar\"")
                && tile.contains(".accessibilityAddTraits(isAvailable ? .isButton : [])"))
        // No invented durations: the areas get no detail; the plan link is the Routinen page (no plan exists).
        #expect(p.contains("neuroDetail: nil") && p.contains("breathworkDetail: nil"))
        #expect(p.contains("plan: (\"Routinen\", \"Öffnet die Routinen-Seite\", actions.routines)") && !p.contains("(\"Plan ansehen\""))
        #expect(!p.contains("calendar") && !p.contains("Kalender"))
        // Recovery notices and load errors stay on Home.
        #expect(h.contains("if !model.recoverableSessions.isEmpty { recoveryCard.padding(.top, FocusSpacing.m) }") && p.contains("notices: { notices }"))
    }

    @Test func largeTextSizesKeepWordsWhole() throws {
        let p = try page, g = try glass
        // One tile per row from xLarge; the focus card stacks; the radar lists the skills by name.
        #expect(g.contains("private var oneColumn: Bool { dynamicTypeSize >= .xLarge }") && g.contains("let count = oneColumn ? 1 : 2") && g.contains("let large = dynamicTypeSize.isAccessibilitySize"))
        #expect(p.contains("SkillRadar(profile: data.skills, showsLabels: !large)") && p.contains("Text(skill.summitName)"))
        // Reference sizes with Dynamic Type; system text styles at accessibility sizes, so long words are hyphenated.
        #expect(g.contains("if dynamicTypeSize >= .xxLarge {\n            content.font(.system(Self.textStyle(style), weight: weight))"))
        #expect(!g.contains(".font(.system(size: 21") && !g.contains(".font(.system(size: 15, weight: .semibold))\n                    .foregroundStyle(\n"))
    }

    // MARK: Design system

    @Test func variantBIsTheOnlyGlass() throws {
        let g = try glass, p = try page
        // Approved 10.11.2026: 18–20 % neutral dim, no other step, no comparison switch, no ink study.
        let veil = g.components(separatedBy: "var veil: Double {")[1].components(separatedBy: "var shadowOpacity: Double {")[0]
        #expect(veil.contains("case .standard: return 0.18") && veil.contains("case .prominent: return 0.18") && veil.contains("case .analysis: return 0.2"))
        #expect(!veil.contains("0.24") && !veil.contains("0.26") && !veil.contains("0.12") && !veil.contains("0.14") && !veil.contains("#if DEBUG"))
        for gone in ["FocusGlassStyle", "FOCUS_QC_GLASS_STYLE", "FocusCardInk", "bInk"] {
            #expect(!g.contains(gone) && !p.contains(gone), "\(gone)")
        }
        // Radii, edges and card sizes of the provided design are unchanged.
        #expect(g.contains("case .standard: return 22") && g.contains("case .prominent: return 26") && g.contains("var minHeight: CGFloat = 148") && g.contains(".frame(minHeight: minHeight)"))
        // The 10 pt label and the disabled Protocols labels reach AA; the preview stays obvious (no chevron, outlined mark).
        #expect(g.contains("Text(\"TRAININGSFOKUS\")\n                .focusType(10, .semibold, .caption2, tracking: 1.5)\n                .foregroundStyle(.white.opacity(0.9))"))
        let tile = g.components(separatedBy: "struct FocusTrainingTile: View {")[1].components(separatedBy: "// MARK: - Focus Skills Card")[0]
        #expect(tile.contains(".white.opacity(isAvailable ? 1 : 0.94)") && tile.contains(".foregroundStyle(.white.opacity(0.96))")
                && tile.contains(".overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.75))") && tile.contains(".white.opacity(isAvailable ? 0.95 : 0.6)"))
    }

    @Test func theGlassIsNeutralTransparentAndAccessible() throws {
        let g = try glass
        let surface = g.components(separatedBy: "struct FocusGlassSurface<S: InsettableShape>: ViewModifier {")[1].components(separatedBy: "\nextension View {")[0]
        // The system Liquid Glass (thin material before iOS 26), a neutral dim and a fine white edge – no colour, no glow.
        #expect(surface.contains(".glassEffect(.regular, in: shape)") && surface.contains("shape.fill(.ultraThinMaterial)"))
        #expect(surface.contains("shape.fill(Color.black.opacity(contrast == .increased ? 0.42 : level.veil))"))
        #expect(!surface.contains("mint") && !surface.contains("tint") && !surface.contains("Ref."))
        #expect(surface.contains("if reduceTransparency {\n                    shape.fill(Self.accessibleBackground)"))
        #expect(surface.contains("lineWidth: contrast == .increased ? 1.2 : 0.8"))
        // Only one glass in the new Home: the former Summit glass, header and cards are gone.
        let d = try design, p = try page, components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        for gone in ["struct SummitGlass", "struct SummitSectionHeader", "struct SummitAreaCard", "struct SummitChevron"] {
            #expect(!d.contains(gone) && !p.contains(gone), "\(gone)")
        }
        // Text bands and glyph shadows react to Reduce Transparency / Increase Contrast; press feedback respects Reduce Motion.
        #expect(d.contains("contrast == .increased || reduceTransparency ? 0.7 : 0.55"))
        #expect(g.contains(".buttonStyle(PressableCardStyle())")
                && components.contains(".scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)"))
    }

    @Test func theSpaciousLayoutB1IsTheOnlyLayout() throws {
        let g = try glass, p = try page
        let layout = g.components(separatedBy: "struct FocusHomeLayout {")[1].components(separatedBy: "// MARK: - Home Content")[0]
        // Spacing from the screen height within bounds – no fixed screen coordinates.
        #expect(layout.contains("min(max(screenHeight * fraction, low), high)") && layout.contains("var greetingTop: CGFloat { clamp(0.30, 150, 300) }")
                && layout.contains("var sectionGap: CGFloat { clamp(0.075, 52, 72) }"))
        #expect(layout.contains("let tileTitleSize: CGFloat = 17") && layout.contains("let tileMinHeight: CGFloat = 172"))
        // No comparison switches or rejected variants left.
        for gone in ["FOCUS_QC_HOME_LAYOUT", "FOCUS_QC_HOME_TILES", "currentKind", "currentTiles", "splitTiles", "case compact", "case three"] {
            #expect(!g.contains(gone) && !p.contains(gone), "\(gone)")
        }
        #expect(p.contains("layout: FocusHomeLayout(screenHeight: screen.height),"))
        // Two active tiles side by side; Protocols as a low preview row (56 pt) at every text size.
        #expect(g.contains("let count = oneColumn ? 1 : 2") && g.contains("protocolsTile()") && g.contains("row: true,")
                && g.contains(".frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)"))
        // The quieter focus card hides only the visible subtitle; VoiceOver still reads it and the route is unchanged.
        #expect(layout.contains("let focusShowsSubtitle = false") && g.contains("if showsSubtitle {")
                && g.contains(".accessibilityLabel(\"Trainingsfokus: \\(spokenName ?? title). \\(subtitle)\")"))
    }
}
