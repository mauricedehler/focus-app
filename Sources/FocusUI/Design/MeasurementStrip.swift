#if canImport(UIKit)
import SwiftUI
import Charts

// D-008 – the history as a measuring instrument: one point per session on a real time axis (gaps stay visible), points
// of the same configuration connected, a configuration change drawn once as a dashed hairline, older configurations
// dimmed, the newest session carrying the fixation ring (D-010). Descriptive only: values exactly as the history shows
// them today (no new metric, no threshold, no trend arrow, no norm). Display and real-world mode are never mixed.

/// One session value of a strip.
struct MeasurementPoint: Identifiable, Hashable {
    let id: UUID
    let date: Date
    let value: Double
    /// Comparability key of the session's configuration.
    let configuration: String
}

struct MeasurementStrip: View {
    /// Headline: value of the newest session, e.g. "91 %".
    let headline: String
    /// Text next to the headline, e.g. "richtig · letzte Session · 58 Antworten".
    let headlineDetail: String
    /// One line under the headline: what is plotted.
    let caption: String
    let points: [MeasurementPoint]
    let domain: ClosedRange<Double>
    let ticks: [Double]
    let tickText: (Double) -> String
    let valueText: (Double) -> String
    /// Marks values whose definition is still provisional (e.g. reaction times before the device measurements).
    var provisional = false
    var tint: Color = FocusAccentRole.measurement.color

    private var sorted: [MeasurementPoint] { points.sorted { $0.date < $1.date } }
    private var latest: MeasurementPoint? { sorted.last }
    private func isCurrent(_ p: MeasurementPoint) -> Bool { p.configuration == latest?.configuration }

    /// Midpoint between the last session of an older configuration and the first of the current one (if contiguous).
    private var boundary: Date? {
        guard let firstCurrent = sorted.firstIndex(where: isCurrent), firstCurrent > 0 else { return nil }
        let before = sorted[firstCurrent - 1].date, after = sorted[firstCurrent].date
        return before.addingTimeInterval(after.timeIntervalSince(before) / 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(headline).focusFont(.statValue).foregroundStyle(FocusColor.textPrimary)
                Text(headlineDetail).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if provisional {
                    Text("vorläufig").focusFont(.statLabel).foregroundStyle(FocusColor.warning)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .overlay(Capsule().strokeBorder(FocusColor.warning.opacity(0.35), lineWidth: 1))
                }
            }
            Text(caption).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
            chart.frame(height: 128).padding(.top, FocusSpacing.s)
            if boundary != nil {
                HStack(spacing: 6) {
                    Rectangle().fill(FocusColor.textSecondary.opacity(0.6)).frame(width: 1, height: 10)
                    Text("Konfiguration geändert – Werte davor nicht direkt vergleichbar")
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, FocusSpacing.xs)
            }
        }
        .padding(FocusSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous).strokeBorder(FocusColor.borderDefault, lineWidth: 1))
    }

    private var chart: some View {
        Chart {
            if let boundary {
                RuleMark(x: .value("Konfigurationswechsel", boundary))
                    .foregroundStyle(FocusColor.textSecondary.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .annotation(position: .top, alignment: .leading, spacing: 2) {
                        Text("neu").focusFont(.axis).foregroundStyle(FocusColor.textSecondary)
                    }
            }
            ForEach(sorted) { p in
                // Lines only within one configuration – never across a change.
                LineMark(x: .value("Datum", p.date), y: .value("Wert", p.value), series: .value("Konfiguration", p.configuration))
                    .foregroundStyle(tint.opacity(isCurrent(p) ? 0.35 : 0.18))
                    .lineStyle(StrokeStyle(lineWidth: 0.75))
                PointMark(x: .value("Datum", p.date), y: .value("Wert", p.value))
                    .foregroundStyle(tint.opacity(isCurrent(p) ? 1 : 0.45))
                    .symbolSize(30)
                    .accessibilityLabel(p.date.formatted(.dateTime.day().month(.wide).hour().minute()))
                    .accessibilityValue(valueText(p.value) + (isCurrent(p) ? "" : ", frühere Konfiguration"))
            }
            if let latest {
                PointMark(x: .value("Datum", latest.date), y: .value("Wert", latest.value))
                    .symbol { FixationMark(size: .regular, color: tint).frame(width: 16, height: 16) }
                    .accessibilityHidden(true)
            }
        }
        .chartYScale(domain: domain)
        // Room at both ends so the first and the newest point (with its ring) never touch the axis labels.
        .chartXScale(range: .plotDimension(startPadding: 10, endPadding: 18))
        .chartYAxis {
            AxisMarks(position: .trailing, values: ticks) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(FocusColor.chartGrid)
                AxisValueLabel {
                    if let v = value.as(Double.self) { Text(tickText(v)).focusFont(.axis).foregroundStyle(FocusColor.textMuted) }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: xLabelDates) { value in
                // First label left-aligned, last right-aligned, so neither is dropped at the plot edge.
                AxisValueLabel(anchor: value.as(Date.self) == xLabelDates.last && xLabelDates.count > 1 ? .topTrailing : .topLeading,
                               collisionResolution: .disabled) {
                    if let d = value.as(Date.self) {
                        Text(d.formatted(.dateTime.day().month(.abbreviated))).focusFont(.axis).foregroundStyle(FocusColor.textMuted)
                    }
                }
            }
        }
        .accessibilityLabel(caption)
    }

    /// First and last session only – the axis stays quiet.
    private var xLabelDates: [Date] {
        guard let first = sorted.first?.date, let last = sorted.last?.date else { return [] }
        return first == last ? [first] : [first, last]
    }
}
#endif
