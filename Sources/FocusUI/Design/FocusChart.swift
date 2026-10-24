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
/// in Neural Blue) as well as training activity (Sage Green). Baseline, optional scale, highlighted newest value, empty
/// buckets as track marks, tap a bar to read its value. Bars grow once on first appearance (not with Reduce Motion).
struct FocusChart: View {
    let points: [FocusChartPoint]
    var tint: Color = FocusColor.sageGreen
    var height: CGFloat = 96
    var showsScale = false
    let valueText: (Double) -> String
    let dateText: (Date) -> String
    var accessibilityTitle = "Diagramm"

    @State private var selected: Date?
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var maxValue: Double { max(points.map(\.value).max() ?? 0, 1) }
    private var hasValues: Bool { points.contains { $0.value > 0 } }
    /// The scale only makes sense with real values; large text gets a wider column.
    private var scaleVisible: Bool { showsScale && hasValues }
    private var scaleWidth: CGFloat { dynamicTypeSize.isAccessibilitySize ? 84 : 52 }

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            readout
            HStack(alignment: .bottom, spacing: FocusSpacing.xs) {
                bars
                if scaleVisible { scale }
            }
            .frame(height: height)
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
        let fill: LinearGradient = hasValue
            ? LinearGradient(colors: latest || isSelected ? [FocusColor.accentBright, tint.opacity(0.75)]
                                                          : [FocusColor.barInactive, FocusColor.barInactiveBottom],
                             startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [FocusColor.track, FocusColor.track], startPoint: .top, endPoint: .bottom)
        return VStack(spacing: 4) {
            if latest && hasValue { Circle().fill(FocusColor.accentHighlight).frame(width: 5, height: 5) }
            RoundedRectangle(cornerRadius: min(width / 2, 3), style: .continuous)
                .fill(fill)
                .frame(width: width, height: revealed || !hasValue ? full : 3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .contentShape(Rectangle())
        .onTapGesture { selected = isSelected || !hasValue ? nil : point.date }
    }

    private var scale: some View {
        VStack(alignment: .trailing) {
            Text(valueText(maxValue)).focusFont(.axis)
            Spacer()
            Text(valueText(maxValue / 2)).focusFont(.axis)
            Spacer()
            Text("0").focusFont(.axis)
        }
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
    init(buckets: [ActivityBucket], range: ActivityRange, height: CGFloat = 96, showsScale: Bool = false) {
        self.init(points: buckets.map { FocusChartPoint(date: $0.start, value: $0.activeSeconds) },
                  tint: FocusColor.sageGreen, height: height, showsScale: showsScale,
                  valueText: { TrainingActivity.durationText($0) },
                  dateText: { range == .year ? $0.formatted(.dateTime.month(.abbreviated)) : $0.formatted(.dateTime.day().month(.abbreviated)) },
                  accessibilityTitle: "Aktive Trainingszeit, \(range.displayName)")
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String { isEmpty ? fallback : self }
}
#endif
