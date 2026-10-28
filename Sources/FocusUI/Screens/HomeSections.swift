#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Home V6 week strip (V6_HOME_LAYOUT.md §4.2): Monday to Sunday of the current week, today highlighted, a small dot
/// under each day with real training (`TrainingWeek`). Not interactive, no appointments, no plan, no streak.
struct HomeWeekStrip: View {
    @Environment(\.colorSchemeContrast) private var contrast
    let days: [TrainingWeekDay]

    /// German weekday initials by `Calendar` weekday (1 = Sunday); the app is German-only.
    static let initials = ["S", "M", "D", "M", "D", "F", "S"]
    static let weekdayNames = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                // V7.2: tracked semibold initials; medium day numbers (past bright, future quiet); today as the luminous
                // mint tile of the start button (dark bold number); real training days as a small mint dot.
                VStack(spacing: 7) {
                    Text(Self.initials[Calendar.current.component(.weekday, from: day.date) - 1])
                        .focusFont(.statLabel).fontWeight(.semibold).tracking(0.4)
                        .foregroundStyle(day.isToday ? FocusColor.accentText : FocusColor.weekdayLabel)
                    Text("\(Calendar.current.component(.day, from: day.date))")
                        .focusFont(.cardTitle).fontWeight(day.isToday ? .bold : .medium)
                        .foregroundStyle(day.isToday ? FocusColor.ctaText : day.isFuture ? FocusColor.textMuted : FocusColor.textPrimary)
                        .frame(minWidth: 38, minHeight: 38)
                        .background {
                            if day.isToday {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(LinearGradient(colors: [FocusColor.ctaTop, FocusColor.ctaBottom], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: FocusColor.ctaBottom.opacity(contrast == .increased ? 0 : 0.25), radius: 6, y: 2)
                            }
                        }
                    Circle().fill(day.trained ? FocusColor.accentBright : .clear).frame(width: 5, height: 5)
                }
                .frame(maxWidth: .infinity)
            }
        }
        // Seven columns cannot grow without limit (like the tab bar); the full content is in the VoiceOver text.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.accessibilityText(days))
    }

    /// "Diese Woche: Training am Montag und Mittwoch. Heute Dienstag, 27. Oktober."
    static func accessibilityText(_ days: [TrainingWeekDay], calendar: Calendar = .current) -> String {
        let names = days.filter(\.trained).map { weekdayNames[calendar.component(.weekday, from: $0.date) - 1] }
        let trained = names.isEmpty ? "Diese Woche noch kein Training."
            : "Diese Woche: Training am " + (names.count == 1 ? names[0]
                : names.dropLast().joined(separator: ", ") + " und " + names[names.count - 1]) + "."
        guard let today = days.first(where: \.isToday) else { return trained }
        let date = today.date.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "de_DE")))
        return trained + " Heute \(weekdayNames[calendar.component(.weekday, from: today.date) - 1]), \(date)."
    }
}

/// V7.1 scroll protection under the status bar: the page background over the whole top safe area, then a short soft
/// fade. Its height comes from the device's safe area (no fixed value); it never takes touches and is invisible to
/// VoiceOver.
struct StatusBarScrollFade: View {
    static let fadeLength: CGFloat = 14

    var body: some View {
        GeometryReader { proxy in
            let top = proxy.safeAreaInsets.top
            LinearGradient(stops: [.init(color: FocusColor.backgroundPrimary, location: 0),
                                   .init(color: FocusColor.backgroundPrimary.opacity(0.94), location: top / max(top + Self.fadeLength, 1)),
                                   .init(color: FocusColor.backgroundPrimary.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: top + Self.fadeLength)
                .offset(y: -top)
        }
        .frame(height: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Home V6 quick list "Dein Training" (§4.4): the drills of `HomeQuickPicks` (suggested drill first, then catalog order)
/// as direct entries to the existing drill flow; "Alle Übungen" opens the full library. Not a training plan.
struct HomeQuickList: View {
    @Environment(AppRouter.self) private var router
    let drills: [DrillDefinition]

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            HStack(alignment: .center) {
                Text("Dein Training").focusFont(.sectionTitle).foregroundStyle(FocusColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: FocusSpacing.xs)
                Button { router.selectedTab = .training } label: {
                    HStack(spacing: 4) {
                        Text("Alle Übungen")
                        Image(systemName: "chevron.right").font(.system(size: FocusIconSize.caption, weight: .semibold))
                            .accessibilityHidden(true)
                    }
                    .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(drills.enumerated()), id: \.element.id) { index, drill in
                    if index > 0 {
                        Rectangle().fill(FocusColor.hairline).frame(height: 1).padding(.leading, 68)
                    }
                    row(drill)
                }
            }
            .focusCardSurface(cornerRadius: 20)
        }
    }

    private func row(_ drill: DrillDefinition) -> some View {
        Button { router.show(.neuroDrill(drill.id)) } label: {
            HStack(spacing: 14) {
                Image(systemName: drill.homeSymbol).font(.system(size: FocusIconSize.large, weight: .light))
                    .foregroundStyle(FocusColor.accentText)
                    .frame(width: 40, height: 40)
                    .background(FocusColor.surfaceSelected.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(FocusColor.accentText.opacity(0.12), lineWidth: 1))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(drill.homeTitle).focusFont(.body).fontWeight(.semibold).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(Int(drill.nominalDurationSeconds)) s · \(drill.category.shortDisplayName)")
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: FocusIconSize.small, weight: .semibold))
                    .foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(drill.name), \(Int(drill.nominalDurationSeconds)) Sekunden, \(drill.category.shortDisplayName)")
        .accessibilityHint("Öffnet die Einführung")
    }
}
#endif
