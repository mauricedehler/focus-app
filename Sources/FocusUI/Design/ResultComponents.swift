#if canImport(UIKit)
import SwiftUI
import FocusCore

// Result and history building blocks (Neuro Design V3). Presentation only: the drills keep their own answer types,
// selection rules and saving; these views only replace the generic list rows.

/// Header of a result screen. A completed session draws its check mark once (static with Reduce Motion).
/// Right after a drill (`arrival`) a regularly completed session gets the "Ankommen" moment (D-007): a ring closes, the
/// check mark draws, one `.success` haptic, then one number – the active training time. No praise, no score.
struct ResultHeader: View {
    /// True on the result screen right after a drill (not in the history): arrival layout and the one haptic (D-003).
    var arrival = false
    /// Active training time shown as the single number of the arrival moment.
    var activeSeconds: Double? = nil
    let completed: Bool
    let title: String
    let subtitle: String
    @State private var drawn = false
    @State private var ringClosed = false
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if arrival && completed, let activeSeconds { arrivalLayout(activeSeconds) } else { compactLayout }
        }
        .onAppear(perform: start)
        // Haptics as a quiet language (D-003): success exactly once, only for a regularly completed drill.
        .sensoryFeedback(.success, trigger: drawn) { _, isDrawn in arrival && completed && isDrawn }
    }

    private func start() {
        if reduceMotion {
            ringClosed = true; drawn = true
            withAnimation(FocusMotion.reducedFade) { revealed = true }
        } else {
            withAnimation(FocusMotion.arrivalRing.delay(0.15)) { ringClosed = true }
            withAnimation(FocusMotion.arrivalCheck.delay(0.63)) { drawn = true }
            withAnimation(FocusMotion.step.delay(0.85)) { revealed = true }
        }
    }

    private var compactLayout: some View {
        // At accessibility text sizes the mark sits above the title, so a long word gets the full
        // width and is never broken in the middle. Normal sizes unchanged.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.s))
            : AnyLayout(HStackLayout(alignment: .center, spacing: FocusSpacing.m))
        return layout {
            ZStack {
                Circle().strokeBorder(completed ? FocusColor.sageGreen.opacity(0.5) : FocusColor.borderDefault, lineWidth: 1)
                    .background(FocusColor.surfaceElevated.opacity(0.5), in: Circle())
                if completed {
                    CheckShape().trim(from: 0, to: drawn ? 1 : 0)
                        .stroke(FocusColor.accentBright, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 14)
                } else {
                    Image(systemName: "stop.circle").font(.system(size: 18, weight: .light)).foregroundStyle(FocusColor.textSecondary)
                }
            }
            .frame(width: 48, height: 48)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
            }
        }
    }

    private func arrivalLayout(_ seconds: Double) -> some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().strokeBorder(FocusColor.borderDefault, lineWidth: 1.5)
                    .background(FocusColor.surfaceElevated.opacity(0.35), in: Circle())
                Circle().trim(from: 0, to: ringClosed ? 1 : 0)
                    .stroke(FocusColor.sageGreen, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(0.75)
                CheckShape().trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(FocusColor.accentBright, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: 20, height: 15)
            }
            .frame(width: 72, height: 72)
            .accessibilityHidden(true)
            Text(title.uppercased()).focusFont(.screenLabel).foregroundStyle(FocusColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, FocusSpacing.m + 2)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 6) {
                Text(Self.clock(seconds)).focusFont(.arrivalMetric).foregroundStyle(FocusColor.textPrimary)
                Text("aktive Trainingszeit").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                Text(subtitle).focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 11).padding(.vertical, 5)
                    .background(Color.white.opacity(0.045), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
                    .padding(.top, FocusSpacing.xs)
            }
            .padding(.top, FocusSpacing.s)
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed || reduceMotion ? 0 : 6)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, FocusSpacing.l)
        .padding(.bottom, FocusSpacing.s)
    }

    /// "0:30", "12:05", "1:02:03".
    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
}

private struct CheckShape: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.midY))
            p.addLine(to: CGPoint(x: r.minX + r.width * 0.38, y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        }
    }
}

/// The facts below the arrival moment (D-007): the active time is already the headline number, so the duration row
/// is left out for a regularly completed session (kept for sessions that ended early).
enum ArrivalFacts {
    static let durationLabels: Set<String> = ["Trainingsdauer", "Aktive Trainingszeit", "Absolvierte Trainingszeit"]
    static func trimmed(_ facts: [(String, String)], completed: Bool) -> [(String, String)] {
        completed ? facts.filter { !durationLabels.contains($0.0) } : facts
    }
}

/// Label/value rows in one card (duration, mode, rhythm, task metrics).
struct FactsCard: View {
    let facts: [(String, String)]
    var valueColor: Color = FocusColor.textSecondary

    var body: some View {
        FocusCard {
            ForEach(Array(facts.enumerated()), id: \.offset) { i, fact in
                if i > 0 { Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.vertical, FocusSpacing.s) }
                // Side by side if both fit on one line, otherwise stacked – words are never split.
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(fact.0).focusFont(.body).foregroundStyle(FocusColor.textPrimary).fixedSize()
                        Spacer(minLength: FocusSpacing.s)
                        Text(fact.1).focusFont(.body).foregroundStyle(valueColor).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(fact.0).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                        Text(fact.1).focusFont(.body).foregroundStyle(valueColor)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// A question with its answers as chips. Selection logic stays with the caller.
struct ChoiceSection<Content: View>: View {
    let question: String
    @ViewBuilder var chips: Content

    var body: some View {
        FocusCard {
            Text(question).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            ChipFlow(spacing: FocusSpacing.xs) { chips }.padding(.top, FocusSpacing.s)
        }
    }
}

struct ChoiceChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark").font(.system(size: FocusIconSize.caption, weight: .semibold)) }
                Text(title).focusFont(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(selected ? FocusColor.textPrimary : FocusColor.textSecondary)
            .padding(.horizontal, FocusSpacing.m)
            .frame(minHeight: 44)
            .background(selected ? FocusColor.surfaceSelected : FocusColor.backgroundPrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? FocusColor.sageGreen.opacity(0.6) : FocusColor.borderDefault, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Wrapping row layout for chips.
struct ChipFlow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0 && x + s.width > width { x = 0; y += row + spacing; row = 0 }
            x += s.width + spacing; row = max(row, s.height); maxX = max(maxX, x - spacing)
        }
        return CGSize(width: min(maxX, width), height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if x > bounds.minX && x + s.width > bounds.maxX { x = bounds.minX; y += row + spacing; row = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: min(s.width, bounds.width), height: s.height))
            x += s.width + spacing; row = max(row, s.height)
        }
    }
}

/// Neutral safety notice (shown when symptoms were reported).
struct SafetyNoticeCard: View {
    var title = "Sicherheitshinweis"
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: FocusSpacing.s) {
            Image(systemName: "exclamationmark.shield").font(.system(size: FocusIconSize.medium, weight: .light)).foregroundStyle(FocusColor.warning)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                SectionLabel(text: title)
                Text(text).focusFont(.body).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(FocusSpacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous).strokeBorder(FocusColor.warning.opacity(0.35), lineWidth: 1))
    }
}

/// One session in a history timeline.
struct TimelineItem: Identifiable {
    let id: UUID
    let date: Date
    let title: String
    let detail: String?
    let completed: Bool
    let note: String?
    let flagged: Bool
}

/// Sessions grouped by day on a vertical line (newest first). Descriptive only.
struct SessionTimeline: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppModel.self) private var model
    let title: String
    let items: [TimelineItem]
    var tint: Color = FocusColor.sageGreen
    /// Optional measurement strip above the sessions (D-008).
    var chart: AnyView? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: title).padding(.horizontal, 4)
            if let chart { chart }
            if items.isEmpty {
                FocusCard { Text("Noch keine Sessions.").focusFont(.body).foregroundStyle(FocusColor.textMuted) }
            }
            ForEach(groups, id: \.0) { day, entries in
                Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4).padding(.top, FocusSpacing.xs)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { i, item in
                        row(item, last: i == entries.count - 1)
                    }
                }
                .padding(FocusSpacing.m)
                .focusCardSurface()
            }
        }
    }

    private var groups: [(Date, [TimelineItem])] {
        let cal = Calendar.current
        let byDay = Dictionary(grouping: items) { cal.startOfDay(for: $0.date) }
        return byDay.keys.sorted(by: >).map { day in (day, byDay[day]!.sorted { $0.date > $1.date }) }
    }

    /// Node shape carries the status (D-010): newest session = fixation ring, completed = dot, not completed = hollow.
    @ViewBuilder private func timelineNode(_ item: TimelineItem) -> some View {
        if item.id == newestId && item.completed {
            FixationMark(size: .small, color: tint).padding(.top, -1.5).frame(width: 7, height: 7)
        } else if item.completed {
            Circle().fill(tint).frame(width: 7, height: 7)
        } else {
            Circle().strokeBorder(FocusColor.textMuted, lineWidth: 1.2).frame(width: 7, height: 7)
        }
    }

    private var newestId: UUID? { items.max { $0.date < $1.date }?.id }

    private func row(_ item: TimelineItem, last: Bool) -> some View {
        Button { router.show(.sessionDetail(item.id)) } label: { rowContent(item, last: last) }
            .buttonStyle(.plain)
            .accessibilityHint("Öffnet die Session-Details")
    }

    private func rowContent(_ item: TimelineItem, last: Bool) -> some View {
        HStack(alignment: .top, spacing: FocusSpacing.m) {
            VStack(spacing: 0) {
                timelineNode(item).padding(.top, 6)
                if !last { Rectangle().fill(FocusColor.borderDefault).frame(width: 1).frame(maxHeight: .infinity) }
            }
            .frame(width: 8)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    Spacer()
                    Text(item.date.formatted(.dateTime.hour().minute())).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                }
                if let detail = item.detail { Text(detail).focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary) }
                if !item.completed {
                    // Precise status (Session Data Safety V1) instead of a generic "Beendet vor Ablauf".
                    Text(model.session(id: item.id).map(SessionStatusText.line) ?? String(localized: "Nicht abgeschlossen"))
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                }
                if let note = item.note { Text(note).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted) }
                if item.flagged { Text("Beschwerden angegeben").focusFont(.statLabel).foregroundStyle(FocusColor.warning) }
            }
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(FocusColor.textMuted)
                .padding(.top, 4).accessibilityHidden(true)
        }
        .padding(.bottom, last ? 0 : FocusSpacing.m)
        .frame(minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
#endif
