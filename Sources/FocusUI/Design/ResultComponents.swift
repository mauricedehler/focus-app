#if canImport(UIKit)
import SwiftUI
import FocusCore

// Result and history building blocks (Neuro Design V3). Presentation only: the drills keep their own answer types,
// selection rules and saving; these views only replace the generic list rows.

/// Header of a result screen. A completed session draws its check mark once (static with Reduce Motion).
struct ResultHeader: View {
    let completed: Bool
    let title: String
    let subtitle: String
    @State private var drawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: FocusSpacing.m) {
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
        .onAppear {
            if reduceMotion { drawn = true } else { withAnimation(FocusMotion.confirm.delay(0.1)) { drawn = true } }
        }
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
                if selected { Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)) }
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
            Image(systemName: "exclamationmark.shield").font(.system(size: 17, weight: .light)).foregroundStyle(FocusColor.warning)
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

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: title).padding(.horizontal, 4)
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
                .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous).strokeBorder(FocusColor.borderDefault, lineWidth: 1))
            }
        }
    }

    private var groups: [(Date, [TimelineItem])] {
        let cal = Calendar.current
        let byDay = Dictionary(grouping: items) { cal.startOfDay(for: $0.date) }
        return byDay.keys.sorted(by: >).map { day in (day, byDay[day]!.sorted { $0.date > $1.date }) }
    }

    private func row(_ item: TimelineItem, last: Bool) -> some View {
        Button { router.show(.sessionDetail(item.id)) } label: { rowContent(item, last: last) }
            .buttonStyle(.plain)
            .accessibilityHint("Öffnet die Session-Details")
    }

    private func rowContent(_ item: TimelineItem, last: Bool) -> some View {
        HStack(alignment: .top, spacing: FocusSpacing.m) {
            VStack(spacing: 0) {
                Circle().fill(item.completed ? tint : FocusColor.textMuted).frame(width: 7, height: 7).padding(.top, 6)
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
