import Foundation
import Testing
@testable import FocusCore

/// Breathwork Final Polish (08.11.2026): "Zuletzt genutzt" from the stored sessions only, the history's real periods, the
/// area without exercises without a start arrow, guarded navigation, press feedback, readability layers and the scroll
/// range above the tab bar. The protocols themselves are not touched.
@Suite struct BreathworkFinalPolishTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()
    let now: Date

    init() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        now = c.date(from: DateComponents(year: 2026, month: 11, day: 8, hour: 20))!
    }

    private func day(_ offset: Int, hour: Int = 9, minute: Int = 0) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now)!)!
    }

    /// A real breathwork session from the session logic: breathing until the end, or aborted after `abortAfterMs`.
    private func breath(_ c: BreathModeConfiguration, at date: Date, abortAfterMs: Double? = nil) throws -> SessionRecord {
        var r = BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: date)
        try r.start(at: date)
        var t = 0.0
        while !r.isEnded && t < 400_000 {
            if let a = abortAfterMs, t >= a { r.abort(atMs: t, at: date); break }
            _ = r.advance(toMs: t, at: date)
            t += 1000.0 / 60
        }
        return r.session
    }

    private func neuro(at date: Date) -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
        r.activeTrainingMs = 30_000
        s.convergence = r
        return s
    }

    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }
    private var page: String { get throws { try text("Sources/FocusUI/Breathwork/BreathworkHomeView.swift") } }

    // MARK: Zuletzt genutzt

    @Test func noSessionsNoShortcut() {
        #expect(BreathworkRecent.lastUsed([]) == nil)
        #expect(BreathworkRecent.lastUsed([neuro(at: day(0))]) == nil)
    }

    @Test func theNewestBreathingSessionWinsWhateverTheOrderOfTheList() throws {
        let older = try breath(.quickReset(.init()), at: day(-3))
        let newer = try breath(.classicBox(.classic()), at: day(-1))
        // Neuro training in between is not breathwork and never shows here.
        let list = [newer, neuro(at: day(0)), older]
        for sessions in [list, list.reversed()] {
            let entry = try #require(BreathworkRecent.lastUsed(sessions))
            #expect(entry.mode == .classicBox && entry.date == day(-1) && entry.completed)
        }
    }

    @Test func endedEarlyCountsWithBreathingTimeButNotWithout() throws {
        let completed = try breath(.quickReset(.init()), at: day(-2))
        // Ended early after real breathing: the exercise was used – shown, never as completed.
        let endedEarly = try breath(.dailyRegulation(.init()), at: day(-1), abortAfterMs: 20_000)
        #expect(TrainingActivity.activeSeconds(endedEarly) > 0 && endedEarly.phase != .completed)
        let entry = try #require(BreathworkRecent.lastUsed([completed, endedEarly]))
        #expect(entry.mode == .dailyRegulation && !entry.completed)
        // Left during the preparation: no breathing time, so not "used" – the completed one before it is shown.
        let leftAtOnce = try breath(.classicBox(.classic()), at: day(0), abortAfterMs: 0)
        #expect(TrainingActivity.activeSeconds(leftAtOnce) == 0)
        #expect(BreathworkRecent.lastUsed([completed, leftAtOnce])?.mode == .quickReset)
    }

    @Test func aModeThatCanNoLongerBeOpenedIsSkipped() throws {
        let box = try breath(.classicBox(.classic()), at: day(-1))
        let sigh = try breath(.quickReset(.init()), at: day(-4))
        // As if Classic Box had left the areas: the shortcut falls back to the newest exercise that still opens.
        var offered = BreathworkRecent.availableModes
        offered.remove(.classicBox)
        #expect(BreathworkRecent.lastUsed([box, sigh], available: offered)?.mode == .quickReset)
        #expect(BreathworkRecent.lastUsed([box], available: offered) == nil)
        // Today every mode of every area is offered (BREATH-001, -002, -004).
        #expect(BreathworkRecent.availableModes == Set(BreathMode.allCases))
    }

    @Test func titlesNameTheRealExercise() {
        #expect(BreathworkRecent.title(.quickReset) == "Physiologischer Seufzer · Quick Reset")
        #expect(BreathworkRecent.title(.dailyRegulation) == "Physiologischer Seufzer · Daily Regulation")
        #expect(BreathworkRecent.title(.classicBox) == "Box Breathing – Classic")
        #expect(BreathworkRecent.title(.customBox) == "Box Breathing – Custom")
        #expect(BreathworkRecent.title(.fourSevenEight) == FourSevenEight.name)
    }

    @Test func theShortcutOpensTheSafeEntryOnceAndNeverStarts() throws {
        let p = try page
        // The mode's existing entry (instructions or ready screen) – the same path as the area pages, never a session route.
        #expect(p.contains("navigate { router.show(BreathworkStart.route(mode)) }"))
        #expect(!p.contains("router.show(.breathSession") && !p.contains("router.show(.boxSession"))
        #expect(p.contains("return BreathworkRecent.lastUsed(model.sessions)"))
        // The sample entry exists only behind the DEBUG QC switch.
        let debug = try #require(p.range(of: "private var recent: BreathworkRecent.Entry? {\n        #if DEBUG"))
        let sample = try #require(p.range(of: "case \"sample\": return BreathworkRecent.Entry("))
        #expect(debug.lowerBound < sample.lowerBound)
        #expect(p.contains("accessibilityLabel(\"Zuletzt genutzt: \\(title), \\(day)\")")
                && p.contains("accessibilityHint(\"Öffnet den Einstieg der Übung. Die Übung startet noch nicht.\")"))
    }

    @Test func everyEntryTheShortcutCanOpenIsBeforeTheSession() throws {
        // The shortcut uses `BreathworkStart.route` only; none of its routes is a session, and session records are created
        // by the session views alone (their controller) – opening an entry writes and changes nothing.
        let p = try page
        let start = p.components(separatedBy: "enum BreathworkStart {")[1].components(separatedBy: "\n}\n")[0]
        #expect(!start.contains("Session") && !start.contains("model."))
        for route in ["InstructionGate.entryRoute(.breath(mode))", ".boxReady(c) : .boxInstructions(c)", ".boxReady(.customBox(.custom()))",
                      ".neuroDrill(FourSevenEight.drillId)"] {
            #expect(start.contains(route), "\(route)")
        }
        let gate = try text("Sources/FocusUI/Support/InstructionGate.swift")
        #expect(gate.contains("case .breath(let mode): .breathInstructions(mode)") && gate.contains("case .breath(let mode): .breathReady(mode)"))
        let sessions = try text("Sources/FocusUI/Breathwork/BreathworkSessionViews.swift")
        let ready = sessions.components(separatedBy: "struct BreathReadyView: View {")[1].components(separatedBy: "\nstruct ")[0]
        #expect(!ready.contains("BreathworkSessionController(") && !ready.contains("model.save("))
        // BREATH-004 always opens at its introduction, whatever was completed before.
        #expect(FourSevenEightFlow(completedInstructionVersion: 99).step == .introduction)
        #expect(FourSevenEightFlow(completedInstructionVersion: nil).step == .introduction)
        // Reading the sessions never changes them (value input, value result).
        let s = try breath(.quickReset(.init()), at: day(-1))
        let before = s
        _ = BreathworkRecent.lastUsed([s])
        #expect(s == before)
    }

    // MARK: Verlauf

    @Test func theBarsAreTheLastSevenCalendarDaysTodayLast() throws {
        // Late yesterday evening (Berlin) belongs to yesterday, early today to today – the device calendar and time zone.
        let lateYesterday = try breath(.quickReset(.init()), at: day(-1, hour: 23, minute: 50))
        let earlyToday = try breath(.quickReset(.init()), at: day(0, hour: 0, minute: 10))
        let eightDaysAgo = try breath(.quickReset(.init()), at: day(-7))
        let buckets = BreathworkActivity.buckets([lateYesterday, earlyToday, eightDaysAgo], range: .week, now: now, calendar: calendar)
        #expect(buckets.count == 7)
        #expect(buckets.last?.start == calendar.startOfDay(for: now))
        #expect(buckets[6].activeSeconds > 0 && buckets[5].activeSeconds > 0 && buckets[0..<5].allSatisfy { $0.activeSeconds == 0 })
        let p = try page
        #expect(p.contains("BreathworkActivity.buckets(sessions, range: .week, now: now, calendar: calendar)"))
        // Labelled plainly; spoken the same way.
        #expect(p.contains("Text(\"Letzte 7 Tage\")") && p.contains(".accessibilityLabel(\"Atemzeit der letzten 7 Tage\")"))
    }

    @Test func theCountIsCompletedSessionsAndSaysSo() throws {
        let p = try page
        // Ended-early sessions add their real time but are no completed session: the label says what is counted.
        #expect(p.contains("completedSessions: breath.filter { $0.phase == .completed }.count"))
        #expect(p.contains("label: \"Abgeschlossen\"") && p.contains("abgeschlossene Sessions"))
        #expect(p.contains("totalMinutes: Int((seconds / 60).rounded())") && p.contains("label: \"Gesamtzeit\""))
        // The card is empty only without any breathing session with time; then no statistics and no shortcut.
        #expect(p.contains("var isEmpty: Bool { recordedSessions == 0 }") && p.contains("recordedSessions: breath.count"))
        #expect(p.contains("case \"empty\": return nil"))
        for invented in ["Streak", "Score", "Serie", "Fokuswert"] { #expect(!p.contains(invented), "\(invented)") }
    }

    // MARK: Karten

    @Test func theAreaWithoutExercisesHasNoStartArrow() throws {
        #expect(!BreathworkCategory.performanceActivation.isAvailable && BreathworkCategory.performanceActivation.countText == nil)
        #expect(BreathworkCategory.allCases.filter(\.isAvailable).map(\.countText) == ["1 Übung", "3 Übungen", "1 Übung"])
        let p = try page
        #expect(p.contains("if card.category.isAvailable { openDisc } else { previewMark }"))
        let mark = p.components(separatedBy: "private var previewMark: some View {")[1].components(separatedBy: "/// Press feedback")[0]
        #expect(!mark.contains("chevron") && !mark.contains("0x3FC48F") && mark.contains("Image(systemName: \"hourglass\")")
                && mark.contains(".frame(width: 38, height: 38)"))
        // It opens the existing preview page of the area ("Neue Inhalte in Vorbereitung") and says so.
        #expect(BreathworkCategory.performanceActivation.upcoming?.title == "Neue Inhalte in Vorbereitung")
        #expect(p.contains("\"Öffnet die Vorschau des Bereichs\"") && p.contains("\"\\(card.title), in Vorbereitung, noch keine Übung\""))
    }

    @Test func oneTapOnePageAndHapticsOnlyOnOpening() throws {
        let p = try page
        // Every page opens from the Breathwork root only: a second tap during the push finds the stack in use, and a tap
        // during the back animation waits for it to settle (`RootNavigationGate`).
        #expect(p.contains("guard gate.allowsPush(stackIsEmpty: router.path.isEmpty, now: RootNavigationGate.monotonicNow()) else { return }"))
        for route in ["navigate { router.show(.breathworkCategory(card.category.rawValue)) }",
                      "navigate(haptic: false) { router.show(.breathworkLibrary) }", "navigate(haptic: false) { router.show(.history) }"] {
            #expect(p.contains(route), "\(route)")
        }
        // The soft haptic follows an opened card or shortcut – a counter, never a scroll position.
        #expect(p.contains(".sensoryFeedback(.impact(flexibility: .soft, intensity: 0.55), trigger: opened)")
                && p.contains("if haptic { opened += 1 }") && !p.contains("onScrollGeometryChange"))
    }

    @Test func pressFeedbackRespectsReduceMotion() throws {
        let p = try page
        let style = p.components(separatedBy: "struct BreathCardPressStyle: ButtonStyle {")[1].components(separatedBy: "/// A soft dark shade")[0]
        #expect(style.contains(".scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)"))
        #expect(style.contains(".animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)"))
        #expect(p.contains(".buttonStyle(BreathCardPressStyle())"))
    }

    @Test func longNamesBreakBetweenWordsAtLargeSizes() throws {
        let p = try page
        #expect(p.contains("Text(card.title).ref(19, .semibold, .headline, tracking: -0.3).foregroundStyle(Ref.text)\n                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)"))
        #expect(p.contains(".dynamicTypeSize(...DynamicTypeSize.accessibility1)") && p.contains("if !dynamicTypeSize.isAccessibilitySize {"))
    }

    // MARK: Lesbarkeit und Scrollen

    @Test func readabilityLayersScrollWithTheirText() throws {
        let p = try page
        // Bound to the heading rows and the title (inside the scroll content), not to the fixed photograph.
        // 09.11.2026 (approved): the heading rows carry only the soft full-width band and a fine shadow on the letters –
        // no blurred capsule behind "Atem-Protokolle", "Dein Verlauf" or their links; the title keeps its own shade.
        #expect(p.contains(".background { SectionShade() }") && p.components(separatedBy: ".modifier(GlyphShadow())").count == 3)
        #expect(p.components(separatedBy: "TextShade(strength:").count == 2 && p.contains(".background { TextShade(strength: 0.3) }"))
        #expect(!p.contains("SoftSectionShade") && !p.contains("FOCUS_QC_BWSHADE") && !p.contains("HeadingShade"))
        let band = p.components(separatedBy: "struct SectionShade: View {")[1].components(separatedBy: "\n}\n")[0]
        #expect(!band.contains("Capsule") && !band.contains("Ellipse") && !band.contains("RadialGradient") && !band.contains(".blur(")
                && band.contains(".padding(.vertical, -40)") && band.contains("? 0.72 : 0.6"))
        // Stronger with Reduce Transparency and Increase Contrast; never hit-testable or spoken.
        for shade in ["struct TextShade: View {", "struct SectionShade: View {"] {
            let body = p.components(separatedBy: shade)[1].components(separatedBy: "\n}\n")[0]
            #expect(body.contains("contrast == .increased || reduceTransparency") && body.contains(".allowsHitTesting(false)")
                    && body.contains(".accessibilityHidden(true)"), "\(shade)")
        }
        // The waterfall itself is unchanged: same photo, same shade values (NatureBackground.swift not edited here).
        let nature = try text("Sources/FocusUI/HomeFinal/NatureBackground.swift")
        #expect(nature.contains("spots: [Spot(x: 0.5, y: 0.265, rx: 0.48, ry: 0.075, opacity: 0.36),"))
    }

    @Test func theWholePageScrollsAboveTheTabBar() throws {
        let p = try page
        // The screen-sized photograph is the scroll view's background, not a sibling that sizes the page.
        #expect(p.contains(".background(alignment: .top) {\n                    NaturePageBackground(photo: nature, size: NaturePhoto.screen(page))"))
        #expect(!p.contains("ZStack(alignment: .top) {\n                NaturePageBackground"))
        // The QC scroll position exists only in DEBUG builds.
        let anchor = p.components(separatedBy: "static var qcScrollAnchor: UnitPoint? {")[1].components(separatedBy: "\n    }\n")[0]
        #expect(anchor.contains("#if DEBUG") && anchor.contains("#endif\n        return nil"))
    }

    @Test func theLungsStayTheApprovedCutAndStill() throws {
        let p = try page
        #expect(p.contains("header?.cgImage?.cropping(to: CGRect(x: 470, y: 238, width: 350, height: 316))"))
        let mark = p.components(separatedBy: "private struct BreathLungsMark: View {")[1].components(separatedBy: "\n}\n")[0]
        // Light only as layers on the unchanged cut; no animation (no breathing, no pulse).
        #expect(mark.contains("Image(uiImage: image)") && !mark.contains("withAnimation") && !mark.contains(".animation(")
                && !mark.contains("repeatForever") && !mark.contains("TimelineView"))
        #expect(mark.contains("if !reduceTransparency {"))
    }
}
