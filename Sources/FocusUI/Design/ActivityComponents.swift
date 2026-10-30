#if canImport(UIKit)
import SwiftUI
import FocusCore

// V8 shared activity presentation (Home "Diese Woche", Progress, breathwork progress): the V7 card surface and the calm
// capsule bars. Values always come from `PeriodActivity` / `WeekActivity`; nothing here computes activity.

/// V7 card surface: deep green list gradient, faint mint rim (a hairline under Increased Contrast).
struct ActivityCardSurface: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [FocusColor.listTop, FocusColor.listBase], startPoint: .top, endPoint: .bottom), in: shape)
            .clipShape(shape)
            .overlay(shape.strokeBorder(contrast == .increased ? FocusColor.hairline : FocusColor.accentText.opacity(0.10), lineWidth: 1))
    }
}

extension View {
    func activityCardSurface() -> some View { modifier(ActivityCardSurface()) }
}

/// Calm bars of one period: height relative to the strongest bar (no target line). The current day / month: mint
/// gradient, bold label and a short underline (shape, not colour alone); future buckets are dimmed. VoiceOver reads the
/// whole chart as one element with every bar that has time.
struct ActivityBars: View {
    struct Item: Identifiable {
        let start: Date
        let seconds: Double
        let isCurrent: Bool
        let isFuture: Bool
        /// Short label under the bar; empty for unlabelled bars (every day of a month cannot carry a number).
        let label: String
        var id: Date { start }
    }

    let items: [Item]
    let accessibilityText: String
    var height: CGFloat = 56

    var body: some View {
        let maximum = max(items.map(\.seconds).max() ?? 0, 1)
        let width: CGFloat = items.count <= 7 ? 10 : items.count <= 12 ? 8 : 5
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(items) { item in
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(FocusColor.track).frame(width: width, height: height)
                            .opacity(item.isFuture ? 0.45 : 1)
                        if item.seconds > 0 {
                            Capsule()
                                .fill(item.isCurrent
                                      ? AnyShapeStyle(LinearGradient(colors: [FocusColor.ctaTop, FocusColor.ctaBottom], startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(FocusColor.accentPrimary.opacity(0.75)))
                                .frame(width: width, height: max(width * 0.6, height * item.seconds / maximum))
                        }
                    }
                    Text(item.label.isEmpty ? " " : item.label)
                        .focusFont(.statLabel).fontWeight(item.isCurrent ? .bold : .regular)
                        .foregroundStyle(item.isCurrent ? FocusColor.accentText : FocusColor.textMuted)
                        .lineLimit(1).fixedSize()
                    Capsule().fill(item.isCurrent ? FocusColor.accentText : .clear).frame(width: 10, height: 2)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)                   // the labels stay under their bars
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// Bars of a period: weekday letters (week), every 7th day number (month), month letters (year).
    static func items(_ activity: PeriodActivity, calendar: Calendar = .current) -> [Item] {
        activity.buckets.enumerated().map { index, bucket in
            let label: String = switch activity.period.kind {
            case .week: calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: bucket.start) - 1]
            case .month: index % 7 == 0 ? "\(calendar.component(.day, from: bucket.start))" : ""
            case .year: calendar.veryShortStandaloneMonthSymbols[calendar.component(.month, from: bucket.start) - 1]
            }
            return Item(start: bucket.start, seconds: bucket.activeSeconds, isCurrent: bucket.isCurrent, isFuture: bucket.isFuture, label: label)
        }
    }

    /// "Trainingszeit: Montag, 26. Oktober 2 Minuten, …" – only bars with time; months by name in the year view.
    static func spoken(_ activity: PeriodActivity, title: String = "Trainingszeit") -> String {
        let style: Date.FormatStyle = activity.period.kind == .year ? .dateTime.month(.wide) : .dateTime.weekday(.wide).day().month(.wide)
        let trained = activity.buckets.filter(\.hasTime).map { "\($0.start.formatted(style)) \(spokenDuration($0.activeSeconds))" }
        return trained.isEmpty ? "\(title): in diesem Zeitraum keine." : "\(title): " + trained.joined(separator: ", ")
    }

    static func spokenDuration(_ seconds: Double) -> String {
        Duration.seconds(Int(seconds.rounded())).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }
}
#endif
