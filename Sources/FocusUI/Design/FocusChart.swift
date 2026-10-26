#if canImport(UIKit)
import SwiftUI
import FocusCore

/// One value of a chart series (a bucket, a session, later a measurement).
struct FocusChartPoint: Identifiable, Hashable {
    let date: Date
    let value: Double
    var id: Date { date }
}

/// Bar chart of the design system. Generic over the series so it can later show measurement data (e.g. reaction times
/// in Neural Blue) as well as training activity (Sage Green). Baseline, optional scale with round ticks and grid lines,
/// highlighted newest bucket (a "today" dot even without a value), empty buckets as track marks, tap a bar to read its
/// value. Bars grow once on first appearance (not with Reduce Motion).
struct FocusChart: View {
    let points: [FocusChartPoint]
    var tint: Color = FocusColor.sageGreen
    var height: CGFloat = 96
    var showsScale = false
    let valueText: (Double) -> String
    let dateText: (Date) -> String
    /// Round scale maximum for the raw maximum (e.g. 7:45 min → 10 min); nil = the raw maximum.
    var niceMaximum: ((Double) -> Double)? = nil
    /// Text of a scale tick; defaults to `valueText`.
    var tickText: ((Double) -> String)? = nil
    var accessibilityTitle = "Diagramm"
    /// Compact cards (Home): the tapped value floats over the bar area instead of reserving its own line above it.
    var overlaysReadout = false

    @State private var selected: Date?
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var rawMax: Double { max(points.map(\.value).max() ?? 0, 1) }
    /// Top of the scale: rounded to a "nice" value when a rule is given, so ticks read 0 / 5 / 10 min.
    private var maxValue: Double { niceMaximum?(rawMax) ?? rawMax }
    private var hasValues: Bool { points.contains { $0.value > 0 } }
    /// The scale only makes sense with real values; large text gets a wider column.
    private var scaleVisible: Bool { showsScale && hasValues }
    private var scaleWidth: CGFloat { dynamicTypeSize.isAccessibilitySize ? 84 : 52 }

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            if !overlaysReadout { readout }
            HStack(alignment: .bottom, spacing: FocusSpacing.xs) {
                bars
                if scaleVisible { scale }
            }
            .frame(height: height)
            .overlay(alignment: .topLeading) {
                if overlaysReadout && selected != nil {
                    readout.fixedSize()
                        .padding(.horizontal, FocusSpacing.xs).padding(.vertical, 3)
                        .background(FocusColor.surfaceElevated, in: Capsule())
                        .overlay(Capsule().strokeBorder(FocusColor.hairline, lineWidth: 1))
                        .allowsHitTesting(false)
                }
            }
            axis
        }
        .onAppear {
            guard !revealed else { return }
            if reduceMotion { revealed = true } else { withAnimation(FocusMotion.reveal) { revealed = true } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityValue(points.filter { $0.value > 0 }.map { "\(dateText($0.date)): \(valueText($0.value))" }
            .joined(separator: ", ").ifEmpty("keine Werte"))
    }

    /// Value of the tapped bar (or nothing) – a fixed-height line so the layout never jumps.
    private var readout: some View {
        Group {
            if let selected, let point = points.first(where: { $0.date == selected }) {
                Text("\(dateText(point.date)) · \(valueText(point.value))")
                    .focusFont(.statLabel).foregroundStyle(tint)
            } else {
                Text(" ").focusFont(.statLabel)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bars: some View {
        GeometryReader { g in
            let n = max(points.count, 1)
            let width = min(9, max(2, (g.size.width - (n > 20 ? 3 : 6) * CGFloat(n - 1)) / CGFloat(n)))
            ZStack(alignment: .bottom) {
                if scaleVisible {                                                            // grid at ½ and max
                    VStack(spacing: 0) {
                        Rectangle().fill(FocusColor.chartGrid).frame(height: 1)
                        Spacer()
                        Rectangle().fill(FocusColor.chartGrid).frame(height: 1)
                        Spacer()
                    }
                    .padding(.top, 10)
                }
                Rectangle().fill(FocusColor.borderDefault).frame(height: 1)               // baseline
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(Array(points.enumerated()), id: \.element.id) { i, point in
                        bar(point, latest: i == points.count - 1, width: width, available: g.size.height - 10)
                    }
                }
            }
        }
    }

    private func bar(_ point: FocusChartPoint, latest: Bool, width: CGFloat, available: CGFloat) -> some View {
        let hasValue = point.value > 0
        let isSelected = selected == point.date
        let full = hasValue ? max(4, available * point.value / maxValue) : 3
        // Flat fills (data-ink): resting bars in `chartBarRest`, the newest or tapped bar in the bright accent.
        let fill: Color = hasValue ? (latest || isSelected ? FocusColor.accentBright : FocusColor.chartBarRest) : FocusColor.track
        return VStack(spacing: 4) {
            // The newest bucket (today / this period) is always marked, even before anything was trained.
            if latest {
                // Today as the fixation mark where there is room (≤ 12 buckets), otherwise the plain dot (D-010).
                if points.count <= 12 { FixationMark(size: .small, color: FocusColor.accentHighlight) }
                else { Circle().fill(FocusColor.accentHighlight).frame(width: 5, height: 5) }
            }
            RoundedRectangle(cornerRadius: min(width / 2, 3), style: .continuous)
                .fill(fill)
                .frame(width: width, height: revealed || !hasValue ? full : 3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .contentShape(Rectangle())
        .onTapGesture { selected = isSelected || !hasValue ? nil : point.date }
    }

    private var scale: some View {
        let tick = tickText ?? valueText
        return VStack(alignment: .trailing) {
            Text(tick(maxValue)).focusFont(.axis)
            Spacer()
            Text(tick(maxValue / 2)).focusFont(.axis)
            Spacer()
            Text("0").focusFont(.axis)
        }
        .padding(.top, 2)
        .foregroundStyle(FocusColor.textMuted)
        .lineLimit(1).minimumScaleFactor(0.7)
        .frame(width: scaleWidth, alignment: .trailing)
    }

    /// Four labels: first left-aligned, last right-aligned, the two middle ones centred under their bars.
    private var axis: some View {
        GeometryReader { g in
            let n = max(points.count, 1)
            let slot = g.size.width / CGFloat(n)
            ZStack(alignment: .topLeading) {
                ForEach(labelIndices, id: \.self) { i in
                    let text = Text(dateText(points[i].date)).focusFont(.axis).foregroundStyle(FocusColor.textMuted).fixedSize()
                    if i == 0 {
                        text.frame(width: g.size.width, alignment: .leading)
                    } else if i == n - 1 {
                        text.frame(width: g.size.width, alignment: .trailing)
                    } else {
                        text.frame(width: slot * 3).position(x: slot * (CGFloat(i) + 0.5), y: 7)
                    }
                }
            }
        }
        .frame(height: 16)
        .padding(.trailing, scaleVisible ? scaleWidth + 8 : 0)
    }

    private var labelIndices: [Int] {
        guard points.count > 1 else { return points.isEmpty ? [] : [0] }
        let n = points.count - 1
        if dynamicTypeSize >= .xxLarge { return [0, n] }          // large text: first and last only, nothing overlaps
        return Array(Set([0, n / 3, (2 * n) / 3, n])).sorted()
    }
}

extension FocusChart {
    /// Training activity (active time per bucket).
    init(buckets: [ActivityBucket], range: ActivityRange, height: CGFloat = 96, showsScale: Bool = false,
         overlaysReadout: Bool = false) {
        self.init(points: buckets.map { FocusChartPoint(date: $0.start, value: $0.activeSeconds) },
                  tint: FocusColor.sageGreen, height: height, showsScale: showsScale,
                  valueText: { TrainingActivity.durationText($0) },
                  dateText: { range == .year ? $0.formatted(.dateTime.month(.abbreviated)) : $0.formatted(.dateTime.day().month(.abbreviated)) },
                  niceMaximum: Self.niceDuration, tickText: Self.tickDuration,
                  accessibilityTitle: "Aktive Trainingszeit, \(range.displayName)", overlaysReadout: overlaysReadout)
    }

    /// Round duration scale: the smallest step whose half is a round value too (10 s … 2 h).
    static func niceDuration(_ seconds: Double) -> Double {
        let steps: [Double] = [20, 60, 120, 240, 600, 1200, 1800, 3600, 7200, 14_400, 36_000, 72_000]
        return steps.first { $0 >= seconds } ?? (seconds / 3600).rounded(.up) * 3600
    }

    /// Tick label of a duration scale: "30 s", "5 min", "2 h".
    static func tickDuration(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        if s < 60 { return "\(s) s" }
        if s < 7200 || s % 3600 != 0 { return "\(s / 60) min" }
        return "\(s / 3600) h"
    }
}

/// Duration as a headline metric: "18 min 15 s" / "45 s" / "2 h 05 min" – numbers in `metric`, units in `metricUnit`
/// (D-002; replaces the clock-like "18:15 min").
struct DurationMetric: View {
    let seconds: Double

    var body: some View {
        // D-020: number and unit form one unbreakable group ("18 min"); when the groups don't fit side by side
        // (accessibility sizes), they stack instead of being split mid-word.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 10) { groups }
            VStack(alignment: .leading, spacing: 0) { groups }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Duration.seconds(Int(seconds.rounded())).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide)))
    }

    private var groups: some View {
        ForEach(Array(Self.parts(seconds).enumerated()), id: \.offset) { _, part in
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(part.number).focusFont(.metric).foregroundStyle(FocusColor.textPrimary)
                Text(part.unit).focusFont(.metricUnit).foregroundStyle(FocusColor.textMuted)
            }
            .lineLimit(1)
            .fixedSize()
        }
    }

    static func parts(_ seconds: Double) -> [(number: String, unit: String)] {
        let s = Int(seconds.rounded())
        if s < 60 { return [("\(s)", "s")] }
        if s < 3600 { return s % 60 == 0 ? [("\(s / 60)", "min")] : [("\(s / 60)", "min"), ("\(s % 60)", "s")] }
        return [("\(s / 3600)", "h"), (String(format: "%02d", (s % 3600) / 60), "min")]
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String { isEmpty ? fallback : self }
}
#endif
