import Foundation
import Testing
@testable import FocusCore

/// Dark-green redesign: data behind Home and Progress (Today's Focus rule, training activity) and the guard rails of
/// the design system (no invented values, no cyan/violet, stimuli untouched).
@Suite struct TrainingOverviewTests {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = 2
        return c
    }()

    private func text(_ path: String) throws -> String { try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8) }

    private func session(_ drillId: String, at date: Date, activeMs: Double = 30_000, complete: Bool = true) throws -> SessionRecord {
        var s = SessionRecord(userId: Fixtures.userId, kind: .training,
                              drill: DrillReference(drillId: drillId, drillVersion: 1, difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: date, appVersion: "0.1.0", device: Fixtures.device, timingClock: .machAbsoluteTime)
        switch drillId {
        case PreciseSaccades.drillId:
            var r = PreciseSaccadesRecord(configuration: .realWorld(RealWorldSaccadeConfiguration()))
            r.activeTrainingMs = activeMs
            s.preciseSaccades = r
        case Convergence.drillId:
            var r = ConvergenceRecord(configuration: ConvergenceConfiguration())
            r.activeTrainingMs = activeMs
            s.convergence = r
        default:
            var r = PeripheralAttentionRecord(configuration: .realWorld(.init()))
            r.activeTrainingMs = activeMs
            s.peripheralAttention = r
        }
        try s.lifecycle.run(at: date, sessionTimeMs: 0)
        if complete { try s.lifecycle.complete(at: date.addingTimeInterval(40), sessionTimeMs: 40_000) }
        else { try s.lifecycle.abort(at: date.addingTimeInterval(10), sessionTimeMs: 10_000, reason: .userCancelled) }
        return s
    }

    private func day(_ d: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: d, hour: hour))!
    }

    // Today's Focus: never completed first (catalog order), then the oldest last completion, ties by catalog order.
    @Test func todaysFocusSuggestsTheLongestUntrainedDrill() throws {
        // Rule checked on Neurodrills 01–03; Neurodrill 04 (never trained here) is suggested once all three were trained.
        let drills = Array(DrillCatalog.all.prefix(3))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [])?.id == PreciseSaccades.drillId)
        let s1 = try session(PreciseSaccades.drillId, at: day(20))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s1])?.id == Convergence.drillId)
        let s2 = try session(Convergence.drillId, at: day(21))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s1, s2])?.id == PeripheralAttention.drillId)
        // An aborted session does not count as trained.
        let aborted = try session(PeripheralAttention.drillId, at: day(22), complete: false)
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s1, s2, aborted])?.id == PeripheralAttention.drillId)
        // All trained: the one trained longest ago; a newer session of the same drill moves it back.
        let s3 = try session(PeripheralAttention.drillId, at: day(22))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s1, s2, s3])?.id == PreciseSaccades.drillId)
        #expect(TodaysFocus.suggestion(drills: DrillCatalog.all, sessions: [s1, s2, s3])?.id == StroopClap.drillId)
        let s4 = try session(PreciseSaccades.drillId, at: day(23))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s1, s2, s3, s4])?.id == Convergence.drillId)
        // Same date: stable catalog order.
        let t1 = try session(Convergence.drillId, at: day(23)), t2 = try session(PeripheralAttention.drillId, at: day(23))
        #expect(TodaysFocus.suggestion(drills: drills, sessions: [s4, t1, t2])?.id == PreciseSaccades.drillId)
        #expect(TodaysFocus.suggestion(drills: [], sessions: [s1]) == nil)
    }

    // Activity: real active training time per bucket; aborted sessions count; nothing invented.
    @Test func trainingActivityBucketsSumTheRealActiveTime() throws {
        let sessions = [try session(PreciseSaccades.drillId, at: day(20), activeMs: 30_000),
                        try session(Convergence.drillId, at: day(20, hour: 18), activeMs: 12_500, complete: false),
                        try session(PeripheralAttention.drillId, at: day(22), activeMs: 40_000),
                        try session(PeripheralAttention.drillId, at: day(1), activeMs: 40_000)]
        let week = TrainingActivity.buckets(sessions, range: .week, now: day(23, hour: 20), calendar: calendar)
        #expect(week.count == 7 && week.last?.start == calendar.startOfDay(for: day(23)))
        #expect(week.map(\.activeSeconds) == [0, 0, 0, 42.5, 0, 40, 0])
        #expect(TrainingActivity.total(week) == 82.5)
        let month = TrainingActivity.buckets(sessions, range: .month, now: day(23), calendar: calendar)
        #expect(month.count == 30 && TrainingActivity.total(month) == 122.5)       // 24 Sep – 23 Oct includes 1 Oct
        #expect(month.first?.start == calendar.startOfDay(for: calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))!))
        let quarter = TrainingActivity.buckets(sessions, range: .threeMonths, now: day(23), calendar: calendar)
        #expect(quarter.count == 13 && TrainingActivity.total(quarter) == 122.5)
        let year = TrainingActivity.buckets(sessions, range: .year, now: day(23), calendar: calendar)
        #expect(year.count == 12 && year.last?.activeSeconds == 122.5)
        #expect(TrainingActivity.buckets([], range: .week, now: day(23), calendar: calendar).allSatisfy { $0.activeSeconds == 0 })
        #expect(TrainingActivity.durationText(45) == "45 s" && TrainingActivity.durationText(370) == "6:10 min")
        #expect(ActivityRange.allCases == [.week, .month, .threeMonths, .year])
    }

    // No readiness, score or skill values are shown; the radar is an empty web of the seven model skills.
    @Test func homeAndProgressShowNoInventedValues() throws {
        let home = try text("Sources/FocusUI/Screens/HomeView.swift")
        let tabs = try text("Sources/FocusUI/Screens/TabScreens.swift")
        let components = try text("Sources/FocusUI/Design/FocusComponents.swift")
        let radar = components.components(separatedBy: "struct SkillRadarWeb: View {")[1].components(separatedBy: "// MARK:")[0]
        #expect(radar.contains("let labels: [String]") && !radar.contains("values") && !radar.contains(".fill("))
        // D-009: the empty radar of the seven model skills lives in "Über & Sicherheit".
        let about = try text("Sources/FocusUI/Screens/AboutView.swift")
        #expect(about.contains("SkillRadarWeb(labels: AttentionSkill.allCases.map(\\.radarLabel))") && AttentionSkill.allCases.count == 7)
        #expect(about.contains("Die Leistungsdarstellung wird verfügbar, sobald wissenschaftlich fundierte Werte vorliegen."))
        // V6 D2: Progress keeps its empty state; Home shows no readiness element at all.
        #expect(tabs.contains("Noch nicht verfügbar") && !home.contains("Readiness") && !home.contains("Noch keine Messung"))
        // New Home (09.11.2026): no week card on Home; the training activity stays in Fortschritt.
        #expect(!home.contains("CompletedWeek(") && tabs.contains("Trainingsaktivität"))
        for source in [home, tabs] {
            for claim in ["/ 100", "Focus Score", "verbessert", "Verbesserung", "Leistungssteigerung", "+%"] {
                #expect(!source.contains(claim), "\(claim)")
            }
        }
        // Greeting: time of day, with the optional name only when the user entered one (HomeGreeting).
        let greeting = try text("Sources/FocusCore/Product/HomeGreeting.swift")
        #expect(greeting.contains("\"Guten Morgen\"") && greeting.contains("\"Guten Tag\"") && greeting.contains("\"Guten Abend\""))
    }

    // Palette: near-black, dark greenish surfaces, muted greens, grey text plus exactly the four approved accents
    // (Neuro Design V2) — no other blue/violet, no cyan, no neon.
    @Test func paletteHasOnlyApprovedAccentsAndNoNeon() throws {
        let theme = try text("Sources/FocusUI/Design/FocusTheme.swift")
        let hexes = theme.components(separatedBy: "Color(hex: 0x").dropFirst().map { String($0.prefix(6)) }
        let approvedAccents: Set<String> = ["78A9D1", "9988C2", "C9A66B"]          // Neural Blue, Deep Violet, Warm Gold
        #expect(hexes.count >= 23)
        #expect(approvedAccents.isSubset(of: Set(hexes)) && hexes.contains("6AB98D")) // + Sage Green
        for h in hexes where !approvedAccents.contains(h) {
            let v = UInt32(h, radix: 16)!
            let r = Int(v >> 16 & 0xFF), g = Int(v >> 8 & 0xFF), b = Int(v & 0xFF)
            #expect(!(b > g + 12 && b > r), "\(h) is bluish/violet")
            #expect(!(g > 200 && r < 120 && b < 120), "\(h) is neon green")
            #expect(!(g > 180 && b > 200 && r < 120), "\(h) is cyan")
        }
    }

    // Every text/background pair actually used meets WCAG AA (4.5:1 for normal text).
    @Test func usedTextColorsMeetContrast() {
        func lum(_ hex: UInt32) -> Double {
            let channels = [hex >> 16 & 0xFF, hex >> 8 & 0xFF, hex & 0xFF].map { c -> Double in
                let x = Double(c) / 255
                return x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
        }
        func ratio(_ a: UInt32, _ b: UInt32) -> Double {
            let x = lum(a), y = lum(b)
            return (max(x, y) + 0.05) / (min(x, y) + 0.05)
        }
        let background: UInt32 = 0x070C0A, card: UInt32 = 0x0D1412, selected: UInt32 = 0x23392F, tab: UInt32 = 0x060C0A
        let cardTop: UInt32 = 0x111A17, elevated: UInt32 = 0x14201B              // V5 card light, elevated surface
        let pairs: [(String, UInt32, UInt32)] = [
            ("text primary / card", 0xF1F3EF, card), ("text secondary / card", 0xA6B1AA, card),
            ("text secondary / background", 0xA6B1AA, background), ("text muted / card", 0x86928B, card),
            ("text muted / background", 0x86928B, background), ("text muted / tab bar", 0x86928B, tab),
            ("text muted / card top", 0x86928B, cardTop), ("text muted / elevated", 0x86928B, elevated),
            ("text secondary / elevated", 0xA6B1AA, elevated),
            ("accent text / card", 0xB3EED8, card), ("accent text / tab bar", 0xB3EED8, tab),
            ("text primary / selected segment", 0xF1F3EF, selected),
            // Frozen training chrome (EXECUTE) on black.
            ("training text / black", 0xFFFFFF, 0x000000), ("training secondary / black", 0xC9D1D5, 0x000000),
            ("sage label / card", 0x6AB98D, card), ("sage label / background", 0x6AB98D, background),
            ("deep violet label / card", 0x9988C2, card), ("neural blue icon / card", 0x78A9D1, card),
            ("warm gold / card", 0xC9A66B, card),
            ("button text / gradient top", 0x0E2318, 0x6AB98D), ("button text / gradient bottom", 0x0E2318, 0x49956B),
        ]
        for (name, fg, bg) in pairs { #expect(ratio(fg, bg) >= 4.5, "\(name): \(ratio(fg, bg))") }
    }

    // Stimuli and measuring layouts keep their own values (the redesign never touches them).
    @Test func drillStimuliAreUnchanged() throws {
        #expect(DisplaySaccadeConfiguration().color.hex == "#9BF59B" && DisplaySaccadeConfiguration().leftXFraction == 0.05)
        let p = PeripheralDisplayConfiguration()
        #expect(p.targetColorHex == "#77DD77" && p.fixationColorHex == "#FFB347" && p.targetDiameterPoints == 20 && p.hitboxPoints == 48)
        #expect(PeripheralLayout.timerArea == (width: 110.0, height: 30.0) && PeripheralLayout.controlArea == (width: 240.0, height: 44.0))
        for file in ["Sources/FocusUI/Neuro/SaccadeSessionController.swift", "Sources/FocusUI/Peripheral/PeripheralSessionController.swift",
                     "Sources/FocusUI/Convergence/ConvergenceSessionController.swift"] {
            #expect(!(try text(file)).contains("FocusColor"), "\(file) must not use design tokens")
        }
        let layouts = try text("Sources/FocusUI/Design/TrainingLayouts.swift")
        #expect(layouts.contains(".background(Color.black.ignoresSafeArea())") && !layouts.contains("withAnimation"))
    }
}
