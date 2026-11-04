import Foundation
import Testing
@testable import FocusCore

/// V8 Premium Progress (docs/design/V8_PROGRESS.md): calendar periods with navigation, the Home aggregation and
/// definitions, V7 cards, signature icons, calm empty states, accessibility paths – and the debug study removed.
@Suite struct ProgressV8Tests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private var progress: String {
        get throws {
            try text("Sources/FocusUI/Screens/TabScreens.swift")
                .components(separatedBy: "struct ProgressPeriodDetailView")[1].components(separatedBy: "struct PendingAreaRow")[0]
        }
    }

    @Test func progressUsesTheSharedCalendarAggregation() throws {
        let p = try progress
        #expect(p.contains("model.periodActivity(period, now: now)") && p.contains("CalendarPeriod.containing($0, kind: kind)"))
        #expect(p.contains(".current(kind, now: now)") && p.contains(".referenceTimeRefresh($now)"))
        // No rolling ranges any more on Progress (the range functions stay in FocusCore for their tests).
        for old in ["TrainingActivity.buckets", "TrainingActivity.summary", "ActivityRange", "TimeRangeSelector", "FocusChart(", "MetricPill"] {
            #expect(!p.contains(old), "\(old)")
        }
        #expect(p.contains("BreathworkActivityCard(period: period, now: now, periodName: Self.periodName(period, now: now))"))
    }

    @Test func navigationIsBoundedAndKeepsChosenPeriods() throws {
        let p = try progress
        #expect(p.contains("period.canGoBack(firstActivity: model.firstActivity)") && p.contains("period.next(now: now) != nil"))
        #expect(p.contains("anchor = target.isCurrent(now: now) ? nil : target.start"))           // current follows "now"
        #expect(p.contains("let next = period.switching(to: newKind, now: now)"))                  // kind keeps the day
        // A chosen earlier period stays until the user changes it; only one that became current follows "now" again.
        #expect(p.contains("if let anchor, CalendarPeriod.containing(anchor, kind: kind).end > newNow { self.anchor = nil }"))
        #expect(p.contains("return p.start > now ? .current(kind, now: now) : p"))                 // never a future period
    }

    @Test func cardsFollowTheV7DesignAndDefinitions() throws {
        let p = try progress
        #expect(p.contains(".activityCardSurface()") && p.contains("ActivityBars(items: ActivityBars.items(a)"))
        #expect(p.contains("DrillTile(symbol: row.isBreathwork ? \"wind\" : drill?.homeSymbol ?? \"circle\", custom: FocusSymbol.forDrill(row.drillId))"))
        #expect(p.contains("ActivityDuration.text(a.activeSeconds)") && p.contains("a.completedSessions") && p.contains("a.trainingDays"))
        #expect(!p.contains("durationText") && !p.contains("homeTitle"))                         // Home formats; full names
        // Calm empty states, no oversized zero.
        #expect(p.contains("\"Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.\""))
        #expect(p.contains("\"In diesem Zeitraum keine Trainingszeit.\"") && p.contains("} else if a.activeSeconds == 0 {"))
        for invented in ["Score", "Streak", "Serie", "Ziel", "Prozent", "%", "Rekord", "Verbesserung"] {
            #expect(!p.contains(invented), "\(invented)")
        }
        #expect(!p.contains("withAnimation") && !p.contains(".animation(") && !p.contains("Timer."))
    }

    @Test func navigationAndChartsAreAccessible() throws {
        let p = try progress
        #expect(p.contains("ViewThatFits(in: .horizontal)") && p.contains("Menu {"))              // segments or menu
        #expect(p.contains(".accessibilityAdjustableAction") && p.contains("\"Vorheriger Zeitraum\"") && p.contains("\"Nächster Zeitraum\""))
        #expect(p.contains(".frame(width: 44, height: 44)") && p.contains(".disabled(!enabled)"))
        #expect(p.contains("accessibilityText: ActivityBars.spoken(a)"))
        let bars = try text("Sources/FocusUI/Design/ActivityComponents.swift")
        #expect(bars.contains("fontWeight(item.isCurrent ? .bold : .regular)") && bars.contains(".dynamicTypeSize(...DynamicTypeSize.xxxLarge)"))
    }

    @Test func theDebugStudyIsGone() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Sources/FocusUI/Screens/ProgressPreview.swift").path))
        let router = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(router.contains("case .progress: ProgressOverviewView()") && !router.contains("ProgressPreview"))
        for file in ["Sources/FocusUI/Screens/TabScreens.swift", "Sources/FocusUI/Navigation/RootView.swift"] {
            let source = try text(file)
            for flag in ["FOCUS_QC_PROGRESS", "FOCUS_QC_PERIOD", "FOCUS_QC_OFFSET", "FOCUS_QC_SCROLL"] { #expect(!source.contains(flag), "\(file) \(flag)") }
        }
    }

    @Test func theProgressFixtureContainsBreathworkAndEarlierPeriods() throws {
        let sessions = try QCFixture.v8Progress.sessions(referenceDay: Fixtures.t0)
        #expect(sessions.contains { BreathworkActivity.isBreathwork($0) && $0.phase == .aborted })
        #expect(sessions.contains { BreathworkActivity.isBreathwork($0) && $0.phase == .completed })
        #expect(Set(sessions.compactMap(\.drill?.drillId)).count == 8)                             // six neuro + two breathwork
        #expect(sessions.allSatisfy { $0.createdAt <= Fixtures.t0.addingTimeInterval(86_400) })
    }
}
