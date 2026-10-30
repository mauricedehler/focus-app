#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Home V7.4 "Premium Activity" (approved variant B, docs/design/V7_4_ACTIVITY.md): this calendar week, Monday to
/// Sunday, with the real active training time, completed sessions, training days and one bar per day, plus the last
/// completed session as a quiet footer. All values come from stored sessions (`WeekActivity`); no goal, streak,
/// score or percentage. "Zuletzt trainiert" here means the last completed session of any drill – the hero's "Diese Übung
/// zuletzt" stays the recommended drill only.
struct HomeActivityCard: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Home's shared reference time (V7.5, `HomeClock`): the same `now` as the date line, greeting, week strip and hero.
    /// Sessions saved later today are included (`WeekActivity` counts the whole current day).
    let now: Date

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
        // V7.5: completed sessions and training days only. Ended-early sessions still add their real time (WeekActivity),
        // they are just not named separately on Home.
        let parts = ["\(week.completedSessions) \(week.completedSessions == 1 ? "Session" : "Sessions")",
                     "\(week.trainingDays) \(week.trainingDays == 1 ? "Trainingstag" : "Trainingstage")"]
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

    /// "Zuletzt trainiert  Kurzname · gestern · 40 s ›" – opens the stored session's detail view. At accessibility sizes,
    /// or whenever the line does not fit, the label stands above the session details instead of beside them.
    private func lastLine(_ last: WeekActivity.LastSession) -> some View {
        let drill = last.drillId.flatMap { model.drillRegistry.drill(id: $0) }
        let name = drill?.homeTitle ?? (last.isBreathwork ? BreathworkActivity.categoryName : "Training")
        let day = HomeClock.dayText(last.date, now: now)
        let label = Text("Zuletzt trainiert").focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
        let info = Text("\(name) · \(day) · \(ActivityDuration.text(last.activeSeconds))").focusFont(.rowDetail)
            .foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
        return Button { router.show(.sessionDetail(last.id)) } label: {
            HStack(spacing: 8) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) { label; info }
                } else {
                    // Compact on one line when it fits; otherwise the label above (never a dangling "· 40 s").
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) { label; info }
                        VStack(alignment: .leading, spacing: 2) { label; info }
                    }
                }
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
        .accessibilityLabel("Zuletzt trainiert: \(last.isBreathwork ? "\(BreathworkActivity.categoryName), " : "")\(drill?.name ?? name), \(day), \(Self.spoken(last.activeSeconds))")
        .accessibilityHint("Öffnet die Session-Details")
    }

    // MARK: Text (localized by the system formatters; nothing estimated)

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
        "\(week.completedSessions) \(week.completedSessions == 1 ? "abgeschlossene Session" : "abgeschlossene Sessions"), "
            + "\(week.trainingDays) \(week.trainingDays == 1 ? "Trainingstag" : "Trainingstage")"
    }

    static func barsSpoken(_ week: WeekActivity, calendar: Calendar = .current) -> String {
        let trained = week.days.filter(\.isTrainingDay).map { day in
            "\(calendar.standaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1]) \(spoken(day.activeSeconds))"
        }
        return trained.isEmpty ? "Trainingszeit pro Tag: diese Woche noch keine." : "Trainingszeit pro Tag: " + trained.joined(separator: ", ")
    }
}
#endif
