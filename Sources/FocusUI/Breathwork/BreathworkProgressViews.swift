#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Progress tab: breathwork as its own activity in the selected calendar period (V8: week Mon–Sun, month, year –
/// the same periods and the same aggregation as the training activity, `BreathworkActivity.summary(_:in:)`).
/// Breathing time, completed sessions, full cycles and the time per day / month. Ended-early sessions add their real
/// breathing time and full cycles but are not counted as sessions (and no longer named separately). Volume only: no
/// score, not part of any attention, cognitive or neuro value.
struct BreathworkActivityCard: View {
    @Environment(AppModel.self) private var model
    let period: CalendarPeriod
    /// Home/Progress shared reference time.
    let now: Date
    /// Name of the period as shown by Progress, e.g. "Diese Woche".
    let periodName: String

    var body: some View {
        let summary = BreathworkActivity.summary(model.sessions, in: period, now: now)
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            ProgressSectionHeader(title: BreathworkActivity.categoryName, role: .training)
            VStack(alignment: .leading, spacing: 12) {
                if summary.activeSeconds == 0 {
                    Text("Keine Atemübungen in diesem Zeitraum.").focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(ActivityDuration.text(summary.activeSeconds)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        Text("Atemzeit · \(periodName)").focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                        Text(counts(summary)).focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    ActivityBars(items: ActivityBars.items(summary), accessibilityText: ActivityBars.spoken(summary, title: "Atemzeit"), height: 44)
                }
                Text("Trainingsvolumen, kein Leistungswert.").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            .activityCardSurface()
        }
        .padding(.top, FocusSpacing.s)
    }

    private func counts(_ s: PeriodActivity) -> String {
        "\(s.completedSessions) \(s.completedSessions == 1 ? "Session" : "Sessions") · "
            + "\(s.completedCycles) \(s.completedCycles == 1 ? "Atemzyklus" : "Atemzyklen")"
    }
}
#endif
