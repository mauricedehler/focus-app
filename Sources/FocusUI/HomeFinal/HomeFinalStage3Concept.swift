#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Home Final, Stage 3 – CONCEPT (DEBUG only, `FOCUS_QC_PATH=glass:stage3`, `FOCUS_QC_GLASS_SCROLL=routine|week`).
// Visual proposals for decision, not the implementation: static, labelled sample values; no session data is read, nothing
// is stored, nothing is wired. A: the three area cards (today possible vs. with an optional weekly goal); B: the routine
// card (empty, four steps, ten steps); C: "Deine Woche" in two variants (activity ring / week wheel).

struct HomeFinalStage3Concept: View {
    var body: some View {
        ScrollViewReader { proxy in
            HomeFinalScaffold {
                ConceptLabel("A · Hauptkarten – heute möglich (ohne Ziel)").padding(.top, 8)
                ConceptAreaRow(neuro: .count("3 Sessions diese Woche"), breath: .count("2 Sessions diese Woche")).padding(.top, 8)
                ConceptLabel("A · Hauptkarten – mit optionalem Wochenziel (neue Funktion)").padding(.top, 20)
                ConceptAreaRow(neuro: .goal(done: 3, goal: 4), breath: .goal(done: 2, goal: 5)).padding(.top, 8)
                ConceptLabel("B · Deine Routine – ohne Routine (heute produktiv)").padding(.top, 20).id("routine")
                ConceptRoutineCard(state: .empty).padding(.top, 8)
                ConceptLabel("B · mit Routine (4 Schritte, Preview-Daten)").padding(.top, 16)
                ConceptRoutineCard(state: .steps(title: "Morning Routine", done: 2, total: 4)).padding(.top, 8)
                ConceptLabel("B · lange Routine (10 Schritte, Preview-Daten)").padding(.top, 16)
                ConceptRoutineCard(state: .steps(title: "Morning Routine", done: 3, total: 10)).padding(.top, 8)
                ConceptLabel("C · Deine Woche – Variante 1: Aktivitätsring").padding(.top, 20).id("week")
                ConceptWeekCard(variant: .ring).padding(.top, 8)
                ConceptLabel("C · Deine Woche – Variante 2: Wochenrad").padding(.top, 20)
                ConceptWeekCard(variant: .wheel).padding(.top, 8)
                ConceptLabel("Alle Werte sind Beispieldaten · Hintergrund-Asset fehlt").padding(.top, 20)
            }
            .onAppear {
                if let anchor = ProcessInfo.processInfo.environment["FOCUS_QC_GLASS_SCROLL"] { proxy.scrollTo(anchor, anchor: .top) }
            }
        }
    }
}

private struct ConceptLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(1)
            .foregroundStyle(FocusColor.warning.opacity(0.85))
            .padding(.leading, 4)
    }
}

/// Sample week (minutes): the same numbers feed both "Deine Woche" variants and the area cards.
private enum SampleWeek {
    static let neuroMinutes = 18.0, breathMinutes = 12.0
    static let dayMinutes: [Double] = [6, 0, 9, 5, 0, 10, 0]           // Mo … So
    static let completed = 6, started = 7, trainingDays = 4
    static var total: Double { neuroMinutes + breathMinutes }
}

// MARK: - A · Area cards

private enum AreaStatus {
    /// Real now: completed sessions of the area this week – a value, no bar.
    case count(String)
    /// Needs the optional weekly goal (new setting): completed sessions of the goal.
    case goal(done: Int, goal: Int)
    /// Not implemented: no progress at all.
    case preview
}

private struct ConceptAreaRow: View {
    let neuro: AreaStatus
    let breath: AreaStatus
    @State private var rowWidth: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let spacing: CGFloat = 8, padding: CGFloat = 11

    var body: some View {
        let titles = ["Neuro Training", "Breathwork", "Performance Protocols"]
        let inner = (rowWidth - 2 * spacing) / 3 - 2 * padding
        let fits = rowWidth > 0 && titles.allSatisfy { FocusFont.glassCardTitle.longestWordWidth($0, dynamicTypeSize: dynamicTypeSize) <= inner }
        let layout = fits ? AnyLayout(HStackLayout(alignment: .top, spacing: spacing)) : AnyLayout(VStackLayout(spacing: spacing))
        layout {
            card(.neuro, "brain", titles[0], "Fokus\u{00A0}· Konzentration\nEmotionen", neuro)
            card(.breathwork, "lungs", titles[1], "Nervensystem\nStress Control", breath)
            card(.protocols, "square.3.layers.3d", titles[2], "Schlaf\u{00A0}· Energie\nErnährung\u{00A0}· mehr", .preview)
        }
        .fixedSize(horizontal: false, vertical: fits)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { rowWidth = $0 }
    }

    private func card(_ area: FocusAreaAccent, _ symbol: String, _ title: String, _ detail: String, _ status: AreaStatus) -> some View {
        CalmGlassCard(level: .card, accent: area.color, padding: padding) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top) {
                    Image(systemName: symbol).font(.system(size: 25, weight: .ultraLight)).foregroundStyle(FocusColor.textPrimary)
                        .frame(height: 28).accessibilityHidden(true)
                    Spacer(minLength: 0)
                    if case .preview = status {
                        Text("Vorschau").focusFont(.glassCaption).foregroundStyle(area.color)
                    } else {
                        Image(systemName: "chevron.right").font(.system(size: 13)).foregroundStyle(FocusColor.textSecondary)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).focusFont(.glassCardTitle).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
                    Text(detail).focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                switch status {
                case .count(let text):
                    Text(text).focusFont(.glassCaption).foregroundStyle(area.color).fixedSize(horizontal: false, vertical: true)
                case .goal(let done, let goal):
                    VStack(alignment: .leading, spacing: 5) {
                        CalmGlassProgressTrack(fraction: Double(done) / Double(goal), accent: area.color, height: 3)
                        Text("\(done) von \(goal) diese Woche").focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary)
                    }
                case .preview:
                    EmptyView()
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - B · Routine card

private enum RoutineState {
    case empty
    case steps(title: String, done: Int, total: Int)
}

private struct ConceptRoutineCard: View {
    let state: RoutineState

    var body: some View {
        CalmGlassCard(level: .card, padding: 0) {
            switch state {
            case .empty:
                HStack(spacing: 12) {
                    Image(systemName: "sunrise").font(.system(size: 17, weight: .light)).foregroundStyle(FocusColor.accentText)
                        .frame(width: 34, height: 34)
                        .overlay(Circle().strokeBorder(FocusColor.accentText.opacity(0.35), lineWidth: 1))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Deine Routine").focusFont(.glassRowTitle).fontWeight(.medium).foregroundStyle(FocusColor.textPrimary)
                        Text("Eigene Routinen folgen in einer späteren Version.").focusFont(.glassCaption)
                            .foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
            case .steps(let title, let done, let total):
                let check = Image(systemName: "checkmark").font(.system(size: 15, weight: .medium)).foregroundStyle(FocusColor.accentBright)
                    .frame(width: 34, height: 34)
                    .overlay(Circle().strokeBorder(FocusColor.accentBright.opacity(0.85), lineWidth: 1.25))
                let titles = VStack(alignment: .leading, spacing: 2) {
                    Text("Deine Routine").focusFont(.glassRowTitle).fontWeight(.medium).foregroundStyle(FocusColor.textPrimary)
                    Text(title).focusFont(.glassMeta).foregroundStyle(FocusColor.textSecondary)
                }
                let progress = VStack(alignment: .trailing, spacing: 7) {
                    Text("\(done) von \(total) erledigt").focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary)
                        .lineLimit(1).fixedSize()
                    StepWindow(done: done, total: total)
                }
                let chevron = Image(systemName: "chevron.right").font(.system(size: 13)).foregroundStyle(FocusColor.textSecondary)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { check; titles; Spacer(minLength: 8); progress; chevron }
                    VStack(alignment: .leading, spacing: 12) { HStack(spacing: 12) { check; titles; Spacer(minLength: 0); chevron }; progress }
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// At most four nodes stay visible: the window around the next open step; the rest is a count ("+6"), so the card never
/// grows with the routine.
private struct StepWindow: View {
    let done: Int
    let total: Int
    static let visible = 4

    var body: some View {
        let start = min(max(done - 1, 0), max(total - Self.visible, 0))
        let indices = Array(start..<min(start + Self.visible, total))
        HStack(spacing: 0) {
            if start > 0 { Text("+\(start)").focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary).padding(.trailing, 6) }
            ForEach(Array(indices.enumerated()), id: \.offset) { n, i in
                if n > 0 { Rectangle().fill(i <= done ? FocusColor.accentBright.opacity(0.7) : Color.white.opacity(0.16)).frame(width: 16, height: 1.25) }
                Circle().fill(i < done ? FocusColor.accentBright : .clear)
                    .overlay(Circle().strokeBorder(i < done ? .clear : FocusColor.textSecondary.opacity(0.6), lineWidth: 1.25))
                    .overlay { if i < done { Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundStyle(FocusColor.ctaText) } }
                    .frame(width: 17, height: 17)
            }
            let rest = total - (start + indices.count)
            if rest > 0 { Text("+\(rest)").focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary).padding(.leading, 6) }
        }
    }
}

// MARK: - C · Deine Woche

private enum WeekVariant { case ring, wheel }

private struct ConceptWeekCard: View {
    let variant: WeekVariant
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "chart.bar").font(.system(size: 15)).foregroundStyle(FocusColor.accentBright)
                Text("Deine Woche").focusFont(.glassSectionTitle).foregroundStyle(FocusColor.textPrimary)
                Spacer()
                Text("Diese Woche").focusFont(.glassMeta).foregroundStyle(FocusColor.textSecondary)
            }
            .padding(.horizontal, 4)
            // At accessibility sizes the visualisation moves above the values: no label is ever truncated.
            let stacked = dynamicTypeSize.isAccessibilitySize
            CalmGlassCard(level: .hero, padding: 0) {
                (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))) {
                    Group {
                        switch variant {
                        case .ring: ActivityRing()
                        case .wheel: WeekWheel()
                        }
                    }
                    .frame(width: 150, height: 140)
                    .padding(.leading, 8)
                    if !stacked { Rectangle().fill(Color.white.opacity(0.12)).frame(width: 0.75).padding(.vertical, 16) }
                    VStack(alignment: .leading, spacing: 11) {
                        switch variant {
                        case .ring:
                            MetricRow(label: "Neuro", value: "18 min", fraction: SampleWeek.neuroMinutes / SampleWeek.total, accent: FocusAreaAccent.neuro.color)
                            MetricRow(label: "Breathwork", value: "12 min", fraction: SampleWeek.breathMinutes / SampleWeek.total, accent: FocusAreaAccent.breathwork.color)
                            MetricRow(label: "Abgeschlossen", value: "6 / 7", fraction: Double(SampleWeek.completed) / Double(SampleWeek.started), accent: FocusColor.accentBright)
                            MetricRow(label: "Trainingstage", value: "4 / 7", fraction: Double(SampleWeek.trainingDays) / 7, accent: FocusColor.accentBright)
                        case .wheel:
                            MetricRow(label: "Gesamtzeit", value: "30 min", fraction: nil, accent: FocusColor.accentBright)
                            MetricRow(label: "Sessions", value: "6", fraction: nil, accent: FocusColor.accentBright)
                            MetricRow(label: "Trainingstage", value: "4 / 7", fraction: Double(SampleWeek.trainingDays) / 7, accent: FocusColor.accentBright)
                            MetricRow(label: "Ø Trainingstag", value: "7,5 min", fraction: nil, accent: FocusColor.accentBright)
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 14)
                }
            }
        }
    }
}

/// Label, optional thin bar (only where a real "of" exists), value.
private struct MetricRow: View {
    let label: String
    let value: String
    let fraction: Double?
    let accent: Color
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 8) {
            Text(label).focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary)
                .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : 78, alignment: .leading)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
            if let fraction {
                CalmGlassProgressTrack(fraction: fraction, accent: accent, height: 5)
            } else {
                Spacer(minLength: 0)
            }
            Text(value).focusFont(.glassMeta).monospacedDigit().foregroundStyle(FocusColor.textPrimary).lineLimit(1).fixedSize()
        }
    }
}

/// Variant 1: the week's training minutes split into Neuro (sage) and Breathwork (blue) – real proportions, total inside.
private struct ActivityRing: View {
    var body: some View {
        let neuroShare = SampleWeek.neuroMinutes / SampleWeek.total
        ZStack {
            Circle().stroke(Color.white.opacity(0.08), lineWidth: 10)
            Circle().trim(from: 0, to: neuroShare - 0.01)
                .stroke(FocusAreaAccent.neuro.color, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
            Circle().trim(from: neuroShare + 0.01, to: 0.99)
                .stroke(FocusAreaAccent.breathwork.color, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("30").font(.system(size: 26, weight: .medium)).monospacedDigit().foregroundStyle(FocusColor.textPrimary)
                Text("min gesamt").focusFont(.glassCaption).foregroundStyle(FocusColor.textSecondary)
            }
        }
        .frame(width: 104, height: 104)
    }
}

/// Variant 2: the week wheel – seven radial bars, one per weekday (Mo … So), length = training minutes of that day
/// relative to the week's longest day. Days, not abilities: bars instead of a filled polygon, so it cannot be read as a
/// skill radar.
private struct WeekWheel: View {
    static let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

    static func point(_ i: Int, _ f: Double, center c: CGPoint, radius r: CGFloat) -> CGPoint {
        let a = -Double.pi / 2 + Double(i) * 2 * .pi / 7
        return CGPoint(x: c.x + CGFloat(cos(a) * f) * r, y: c.y + CGFloat(sin(a) * f) * r)
    }

    var body: some View {
        GeometryReader { proxy in
            let c = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2 + 4)
            let r = min(proxy.size.width, proxy.size.height) / 2 - 18
            ZStack {
                Canvas { context, _ in
                    // One radial bar per weekday from an inner ring outwards; length = minutes relative to the longest
                    // day. Days without training stay a faint dot – nothing is drawn that was not trained.
                    let maxDay = max(SampleWeek.dayMinutes.max() ?? 1, 1)
                    let inner = 0.22
                    context.stroke(Path(ellipseIn: CGRect(x: c.x - r * inner, y: c.y - r * inner, width: 2 * r * inner, height: 2 * r * inner)),
                                   with: .color(.white.opacity(0.10)), lineWidth: 0.75)
                    for i in 0..<7 {
                        var track = Path()
                        track.move(to: Self.point(i, inner + 0.08, center: c, radius: r)); track.addLine(to: Self.point(i, 1, center: c, radius: r))
                        context.stroke(track, with: .color(.white.opacity(0.07)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        let f = SampleWeek.dayMinutes[i] / maxDay
                        guard f > 0 else { continue }
                        var bar = Path()
                        bar.move(to: Self.point(i, inner + 0.08, center: c, radius: r))
                        bar.addLine(to: Self.point(i, inner + 0.08 + (0.92 - inner) * f, center: c, radius: r))
                        context.stroke(bar, with: .color(FocusColor.accentBright), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    }
                }
                ForEach(0..<7, id: \.self) { i in
                    Text(Self.days[i]).font(.system(size: 10.5)).foregroundStyle(FocusColor.textSecondary)
                        .position(Self.point(i, 1.27, center: c, radius: r))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
#endif
