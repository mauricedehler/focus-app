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
    private var content: String { get throws { try text("Sources/FocusUI/Home/MountainHomeContent.swift") } }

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
        let p = try content
        #expect(p.contains("Text(\"Noch nicht gemessen\")") && p.contains("if profile.isEmpty {"))
        #expect(p.contains("MountainSkillsCard(profile: data.skills, isSample: data.skillsAreSample)")
                && p.contains("SkillRadar(profile: profile, showsLabels: false)"))
        // Each skill with its value, "–" while not measured – never invented.
        #expect(p.contains("Text(profile.value(skill).map { \"\\(Int(($0 * 100).rounded()))\" } ?? \"–\")"))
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
        #expect(p.contains("Button(action: actions.progress) {") && h.contains("progress: { router.selectedTab = .progress }"))
    }

    // MARK: Greeting and saying

    @Test func theLineUnderTheGreetingIsOneFixedPlaceholder() {
        #expect(HomeSayings.placeholder == "Konzentration schafft Klarheit.\nKlarheit schafft Leistung.")
        // No rotation yet: the same line on any day.
        let days = (0..<30).map { HomeSayings.homeLine(for: Date(timeIntervalSinceReferenceDate: Double($0) * 86_400)) }
        #expect(Set(days) == [HomeSayings.placeholder])
    }

    @Test func theGreetingUsesTheExistingNameAndClock() throws {
        let h = try home, p = try page + (try content)
        #expect(h.contains("greeting: HomeGreeting.lines(HomeClock.period(for: now), name: name).joined(separator: \" \")"))
        #expect(h.contains("greetingLines: HomeGreeting.lines(HomeClock.period(for: now), name: name),"))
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
        let p = try page, c = try content
        // The photograph is the scroll view's background, so the page keeps RootView's tab bar inset.
        #expect(p.contains(".background(alignment: .top) {\n                SummitHomeBackground("))
        #expect(p.contains("MountainHomeContent(data: data, actions: actions) { notices }"))
        #expect(try text("Sources/FocusUI/Navigation/RootView.swift").contains("case .home: HomeView()"))
        // The order of the original Home Final reference.
        let body = c.components(separatedBy: "var body: some View {")[1]
        var last = body.startIndex
        for part in ["header", "greeting.padding", "notices", "MountainFocusCard(", "areas.padding", "MountainRoutineCard()", "skillsSection.padding"] {
            let r = try #require(body.range(of: part, range: last..<body.endIndex), "\(part)")
            last = r.upperBound
        }
        let anchor = p.components(separatedBy: "static var qcScrollAnchor: UnitPoint? {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(anchor.contains("#if DEBUG") && anchor.contains("#endif\n        return nil"))
    }

    @Test func everyCardKeepsItsExistingRoute() throws {
        let h = try home, c = try content
        for route in ["profile: { router.selectedTab = .profile }", "startFocus: { if let drill = suggested { router.show(.neuroDrill(drill.id)) } }",
                      "neuro: { router.selectedTab = .training }", "breathwork: { router.selectedTab = .breathwork }",
                      "routines: { router.show(.routines) }", "progress: { router.selectedTab = .progress }"] {
            #expect(h.contains(route), "\(route)")
        }
        #expect(c.contains("RefPlayButton(diameter: 42, label: \"\\(focus.spokenName) starten\", action: start)"))
        #expect(c.contains("area.symbol == \"lungs\" ? actions.breathwork() : actions.neuro()") && c.contains("Button(action: actions.routines) { MountainRoutineCard() }"))
        // Performance Protocols is a disabled preview; no progress bars, no invented routine steps or durations.
        #expect(c.contains(".disabled(!area.available)") && c.contains("\"\\(area.title), Vorschau, noch nicht verfügbar\""))
        #expect(!c.contains("AccentTrack") && !c.contains("erledigt\"") && !c.contains("Morning Routine"))
        #expect(c.contains("Text(FocusDurationLabel.short(seconds: focus.durationSeconds))") && h.contains("durationSeconds: $0.nominalDurationSeconds"))
        #expect(c.contains("Text(\"Eigene Routinen folgen in einer späteren Version.\")"))
        // Recovery notices and load errors stay on Home.
        #expect(h.contains("if !model.recoverableSessions.isEmpty { recoveryCard.padding(.top, FocusSpacing.m) }"))
    }

    @Test func largeTextSizesKeepWordsWhole() throws {
        let c = try content, g = try glass
        // Tiles: one per row from xLarge; titles and descriptions line by line, scaled slightly rather than split.
        #expect(c.contains("let oneColumn = dynamicTypeSize >= .xLarge") && c.contains(".lineLimit(1).minimumScaleFactor(0.78)"))
        #expect(c.contains("titleLines: [\"Performance\", \"Protocols\"]"))
        // Focus card and skills card stack at large sizes; system text styles (hyphenation) from xxLarge.
        #expect(c.contains("let stacked = dynamicTypeSize.isAccessibilitySize") && c.contains("let stacked = dynamicTypeSize >= .xLarge"))
        #expect(g.contains("if dynamicTypeSize >= .xxLarge {\n            content.font(.system(Self.textStyle(style), weight: weight))"))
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
        // Increase Contrast keeps the glass see-through: only 8 points more dim, never the former 42 % dark slab.
        #expect(surface.contains("private var veil: Double { level.veil + (contrast == .increased ? 0.08 : 0) }")
                && surface.contains("shape.fill(Color.black.opacity(veil))") && !surface.contains("0.42"))
        // Reduce Transparency: an opaque calm dark grey (iOS asks for no transparency), not near-black.
        #expect(surface.contains("Color(red: 0.17, green: 0.2, blue: 0.23)"))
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

    @Test func theOriginalArrangementOnTheMountainUsesGlassB() throws {
        let c = try content, p = try page
        // Header left with profile right, large left-aligned greeting with the saying, the wide focus card with the brain.
        #expect(c.contains("Text(\"FOCUS\")") && c.contains("Button(action: actions.profile)"))
        #expect(c.contains("ForEach(Array(data.greetingLines.enumerated()), id: \\.offset)") && c.contains("Text(data.line)"))
        #expect(c.contains("MountainBrain()") && c.contains("Text(\"DEIN TAGESFOKUS\")"))
        // Only the neutral glass B; no colour fills, gold or blue accents.
        #expect(c.components(separatedBy: ".focusLiquidGlass(").count >= 5 && !c.contains(".liquidGlass(")
                && !c.contains("Ref.gold") && !c.contains("Ref.blue"))
        // The unchanged photograph, only placed lower so the peak stands below the greeting.
        #expect(p.contains("SummitHomeBackground(screen: screen, safeTop: page.safeAreaInsets.top, peakOffset: dynamicTypeSize.isAccessibilitySize ? 530 : 208)")
                && p.contains(".offset(y: top)"))
        // Above the picture the sky continues in the picture's own top colour up to the screen edge – no dark band.
        #expect(p.contains("static let skyEdge = Color(hex: 0x154363)") && p.contains("if top > 0 {")
                && p.contains("LinearGradient(colors: [Self.skyTop, Self.skyEdge], startPoint: .top, endPoint: .bottom)"))
        // No dark band or shadow behind the header, the greeting or the skills title (12.11.2026); the skills title sits
        // on the glass card instead of the photograph.
        let body = c.components(separatedBy: "private var header: some View {")[1].components(separatedBy: "// MARK: Areas")[0]
        #expect(!body.contains("SummitTextBand") && !body.contains("SummitGlyphShadow"))
        let skills = c.components(separatedBy: "private var skillsSection: some View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(skills.contains("MountainSkillsCard(profile: data.skills, isSample: data.skillsAreSample) {") && !skills.contains("SummitTextBand"))
    }

    @Test func theAreaTilesHaveDrawnBadgesAndALandscapeSketch() throws {
        let c = try content
        let mark = c.components(separatedBy: "struct MountainAreaMark: View {")[1].components(separatedBy: "struct MountainTileSketch")[0]
        // A drawn badge (no bitmap logos): the symbol in a white-to-mint gradient in a glass disc; the preview stays quieter.
        #expect(mark.contains("Image(systemName: area.symbol)") && !mark.contains("UIImage") && !mark.contains("ntr-brain") && !mark.contains("lungs.png"))
        #expect(mark.contains("[.white, Ref.mint]") && mark.contains(".accessibilityHidden(true)"))
        // The quiet landscape sketch behind each tile – decorative, never hit-testable or spoken.
        let sketch = c.components(separatedBy: "struct MountainTileSketch: View {")[1].components(separatedBy: "// MARK: - Routine")[0]
        #expect(sketch.contains("Canvas {") && sketch.contains(".allowsHitTesting(false)") && sketch.contains(".accessibilityHidden(true)"))
        // Painted ranges in depth (far, middle with snow, near) that fade out towards the type.
        #expect(sketch.contains("let far = range(") && sketch.contains("var snow = Path()") && sketch.contains("let near = range(")
                && sketch.contains(".mask {"))
        #expect(c.contains("MountainTileSketch(symbol: area.symbol)") && c.contains("MountainAreaMark(area: area)"))
        #expect(!c.contains("BreathworkHomeView.lungs"))
    }
}
