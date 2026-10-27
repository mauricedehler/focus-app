#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Progress tab: breathwork as its own activity in the selected range – breathing time, sessions (completed and ended
/// early, shown apart), full cycles and the time per day / week / month. Volume only: no score, not part of any
/// attention, cognitive or neuro value. Same building blocks and Sage Green as the training activity card.
struct BreathworkActivityCard: View {
    @Environment(AppModel.self) private var model
    let range: ActivityRange

    var body: some View {
        let summary = BreathworkActivity.summary(model.sessions, range: range, now: .now)
        let buckets = BreathworkActivity.buckets(model.sessions, range: range, now: .now)
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            ProgressSectionHeader(title: BreathworkActivity.categoryName, role: .training)
            FocusCard {
                if summary.isEmpty {
                    Text("Noch keine Atemübungen in diesem Zeitraum.").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                } else {
                    DurationMetric(seconds: summary.activeSeconds)
                    Text("Atemzeit · \(range.displayName)").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: FocusSpacing.xs) { pills(summary) }
                        VStack(alignment: .leading, spacing: FocusSpacing.xs) { pills(summary) }
                    }
                    .padding(.top, FocusSpacing.s)
                    if summary.notCompletedSessions > 0 {
                        Text("Davon \(summary.notCompletedSessions) nicht regulär abgeschlossen")
                            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.xs)
                    }
                    FocusChart(buckets: buckets, range: range, height: 72, showsScale: true)
                        .padding(.top, FocusSpacing.m)
                }
                Text("Trainingsvolumen, kein Leistungswert.").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
            }
        }
        .padding(.top, FocusSpacing.s)
    }

    @ViewBuilder private func pills(_ s: BreathworkActivity.Summary) -> some View {
        MetricPill(value: "\(s.sessions)", label: s.sessions == 1 ? "Session" : "Sessions")
        MetricPill(value: "\(s.completedCycles)", label: s.completedCycles == 1 ? "Atemzyklus" : "Atemzyklen")
    }
}
#endif
