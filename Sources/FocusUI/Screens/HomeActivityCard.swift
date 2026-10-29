#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// Home V7.4 "Premium Activity" (approved variant B, docs/design/V7_4_ACTIVITY.md): this calendar week, Monday to
/// Sunday, with the real active training time, completed sessions, training days and one bar per day, plus the last
/// completed session as a quiet footer. All values come from stored sessions (`WeekActivity`); no goal, streak,
/// score or percentage. "Zuletzt" here means the last completed session of any drill – the hero's "Zuletzt" stays the
/// recommended drill only.
struct HomeActivityCard: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    /// Reference time of the card. Refreshed at midnight / time-zone changes and when the app becomes active, so a
    /// new day or week never shows an old week (sessions saved later today are included: `WeekActivity` counts the
    /// whole current day).
    @State private var now = Date.now

    static let barHeight: CGFloat = 56

    var body: some View {
        let week = model.weekActivity(now: now)
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                header(week)
                if !week.hasAnyTraining {
                    note("Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.")
                } else if week.activeSeconds == 0 {
                    // No oversized "0 s": a calm sentence; completed 0 s sessions are still named.
                    note("Diese Woche noch keine Trainingszeit.")
                    if week.completedSessions > 0 { counts(week) }
                    bars(week)
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(ActivityDuration.text(week.activeSeconds)).focusFont(.heroTitle).foregroundStyle(FocusColor.textPrimary)
                            .accessibilityLabel("Aktive Trainingszeit diese Woche: \(Self.spoken(week.activeSeconds))")
                        counts(week)
                        if week.showsSplit {
                            Text("Neurodrills \(ActivityDuration.text(week.neuroSeconds)) · Breathwork \(ActivityDuration.text(week.breathworkSeconds))")
                                .focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityLabel("Neurodrills \(Self.spoken(week.neuroSeconds)), Breathwork \(Self.spoken(week.breathworkSeconds))")
                        }
                    }
                    .accessibilityElement(children: .combine)
                    bars(week)
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            if let last = week.last { lastLine(last) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [FocusColor.listTop, FocusColor.listBase], startPoint: .top, endPoint: .bottom), in: shape)
        .clipShape(shape)
        .overlay(shape.strokeBorder(contrast == .increased ? FocusColor.hairline : FocusColor.accentText.opacity(0.10), lineWidth: 1))
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = .now }
        .onChange(of: scenePhase) { _, phase in if phase == .active { now = .now } }
        .onAppear { now = .now }
    }

    // MARK: Parts

    /// "Diese Woche" with the Monday–Sunday range beside it; at accessibility sizes the range goes below the title.
    @ViewBuilder private func header(_ week: WeekActivity) -> some View {
        let title = Text("Diese Woche").focusFont(.eyebrow).foregroundStyle(FocusColor.textSecondary)
            .accessibilityAddTraits(.isHeader)
        let range = Text(Self.rangeText(week)).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
            .accessibilityLabel(Self.rangeSpoken(week))
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) { title; range }
        } else {
            HStack(alignment: .firstTextBaseline) { title; Spacer(minLength: 8); range }
        }
    }

    private func counts(_ week: WeekActivity) -> some View {
        var parts = ["\(week.completedSessions) \(week.completedSessions == 1 ? "Session" : "Sessions")",
                     "\(week.trainingDays) \(week.trainingDays == 1 ? "Trainingstag" : "Trainingstage")"]
        if week.notCompletedSessions > 0 { parts.append("\(week.notCompletedSessions) nicht abgeschlossen") }
        return Text(parts.joined(separator: " · ")).focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Self.countsSpoken(week))
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
    }

    /// Seven bars, height relative to the strongest day of this week (no target line). Today: bold letter and a short
    /// underline (shape, not colour alone); future days are dimmed. VoiceOver reads all values as one element.
    private func bars(_ week: WeekActivity) -> some View {
        let maximum = max(week.days.map(\.activeSeconds).max() ?? 0, 1)
        let calendar = Calendar.current
        return HStack(alignment: .bottom, spacing: 0) {
            ForEach(week.days) { day in
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(FocusColor.track).frame(width: 10, height: Self.barHeight)
                            .opacity(day.isFuture ? 0.45 : 1)
                        if day.activeSeconds > 0 {
                            Capsule()
                                .fill(day.isToday
                                      ? AnyShapeStyle(LinearGradient(colors: [FocusColor.ctaTop, FocusColor.ctaBottom], startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(FocusColor.accentPrimary.opacity(0.75)))
                                .frame(width: 10, height: max(6, Self.barHeight * day.activeSeconds / maximum))
                        }
                    }
                    Text(calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1])
                        .focusFont(.statLabel).fontWeight(day.isToday ? .bold : .regular)
                        .foregroundStyle(day.isToday ? FocusColor.accentText : FocusColor.textMuted)
                    Capsule().fill(day.isToday ? FocusColor.accentText : .clear).frame(width: 10, height: 2)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)                   // the weekday letters stay under their bars
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.barsSpoken(week))
    }

    /// "Zuletzt · Kurzname · gestern · 40 s ›" – opens the stored session's detail view.
    private func lastLine(_ last: WeekActivity.LastSession) -> some View {
        let drill = last.drillId.flatMap { model.drillRegistry.drill(id: $0) }
        let name = drill?.homeTitle ?? (last.isBreathwork ? BreathworkActivity.categoryName : "Training")
        let detail = "\(Self.dayText(last.date, now: now)) · \(ActivityDuration.text(last.activeSeconds))"
        return Button { router.show(.sessionDetail(last.id)) } label: {
            HStack(spacing: 8) {
                Text("Zuletzt").focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                Text("\(name) · \(detail)").focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: FocusIconSize.caption, weight: .semibold))
                    .foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
            }
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay(alignment: .top) { Rectangle().fill(FocusColor.hairline).frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Zuletzt trainiert: \(last.isBreathwork ? "\(BreathworkActivity.categoryName), " : "")\(drill?.name ?? name), \(Self.dayText(last.date, now: now)), \(Self.spoken(last.activeSeconds))")
        .accessibilityHint("Öffnet die Session-Details")
    }

    // MARK: Text (localized by the system formatters; nothing estimated)

    /// "heute", "gestern", "vor 3 Tagen" (up to six days), otherwise the date, e.g. "19. Okt.".
    static func dayText(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        guard (0...6).contains(days) else { return date.formatted(.dateTime.day().month(.abbreviated)) }
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        return formatter.localizedString(from: DateComponents(day: -days))
    }

    static func rangeText(_ week: WeekActivity) -> String {
        guard let first = week.days.first?.date, let last = week.days.last?.date else { return "" }
        let style = Date.FormatStyle.dateTime.day().month(.abbreviated)
        return "\(first.formatted(style)) – \(last.formatted(style))"
    }

    static func rangeSpoken(_ week: WeekActivity) -> String {
        guard let first = week.days.first?.date, let last = week.days.last?.date else { return "" }
        let style = Date.FormatStyle.dateTime.day().month(.wide)
        return "\(first.formatted(style)) bis \(last.formatted(style))"
    }

    static func spoken(_ seconds: Double) -> String {
        Duration.seconds(Int(seconds.rounded())).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }

    static func countsSpoken(_ week: WeekActivity) -> String {
        var parts = ["\(week.completedSessions) \(week.completedSessions == 1 ? "abgeschlossene Session" : "abgeschlossene Sessions")",
                     "\(week.trainingDays) \(week.trainingDays == 1 ? "Trainingstag" : "Trainingstage")"]
        if week.notCompletedSessions > 0 { parts.append("\(week.notCompletedSessions) nicht abgeschlossen") }
        return parts.joined(separator: ", ")
    }

    static func barsSpoken(_ week: WeekActivity, calendar: Calendar = .current) -> String {
        let trained = week.days.filter(\.isTrainingDay).map { day in
            "\(calendar.standaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1]) \(spoken(day.activeSeconds))"
        }
        return trained.isEmpty ? "Trainingszeit pro Tag: diese Woche noch keine." : "Trainingszeit pro Tag: " + trained.joined(separator: ", ")
    }
}
#endif
