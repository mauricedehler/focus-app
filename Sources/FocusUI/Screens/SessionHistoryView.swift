import SwiftUI
import FocusCore

/// "Alle Sessions" (Profile › Daten & Verlauf, and the calendar button on Home).
/// D-016: a calm journal – sessions grouped by day, each row named after its exercise with mode, status and active time;
/// a day band shows *when* sessions happened. Purely descriptive: no streaks, no empty days, no evaluation.
struct SessionHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.sessions.isEmpty && model.unreadableFiles.isEmpty {
                ContentUnavailableView(
                    "Noch keine Sessions",
                    systemImage: "tray",
                    description: Text("Abgeschlossene Sessions erscheinen hier.")
                )
            } else {
                #if canImport(UIKit)
                SessionJournalList()
                #else
                List {
                    ForEach(model.sessions) { session in
                        NavigationLink(value: AppRoute.sessionDetail(session.id)) {
                            Text(session.kind.displayName)
                        }
                    }
                }
                #endif
            }
        }
        .navigationTitle("Alle Sessions")
        .focusListStyle()
    }
}

#if canImport(UIKit)
private struct SessionJournalList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let days = SessionJournal.days(model.sessions)
        List {
            ForEach(days) { day in
                Section {
                    ForEach(day.sessions) { session in
                        NavigationLink(value: AppRoute.sessionDetail(session.id)) {
                            // Central resolution over the registry: breathwork is not in `model.drills` by design.
                            JournalRow(session: session, drill: model.drillRegistry.drill(for: session))
                        }
                    }
                    .listRowBackground(FocusColor.surfacePrimary)
                } header: {
                    // The first header also carries the overall count, so the list needs no extra row.
                    JournalDayHeader(day: day, overview: day.id == days.first?.id ? Self.overview(model.sessions) : nil)
                }
            }
            if !model.unreadableFiles.isEmpty {
                Section("Nicht lesbar") {
                    Text("\(model.unreadableFiles.count) Datei(en) konnten nicht gelesen werden und bleiben unverändert gespeichert.")
                        .foregroundStyle(.secondary)
                }.listRowBackground(FocusColor.surfacePrimary)
            }
        }
        .listSectionSpacing(FocusSpacing.m)
    }

    /// "30 Sessions · 18 min 15 s aktive Zeit".
    static func overview(_ sessions: [SessionRecord]) -> String {
        let active = sessions.reduce(0) { $0 + TrainingActivity.activeSeconds($1) }
        let count = "\(sessions.count) \(sessions.count == 1 ? "Session" : "Sessions")"
        return active > 0 ? "\(count) · \(SessionJournal.totalText(active)) aktive Zeit" : count
    }
}

/// Day header: relative day name on the left, count and active time on the right, the day band below.
private struct JournalDayHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let day: JournalDay
    var overview: String?

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            if let overview {
                Text(overview).focusFont(.secondary).foregroundStyle(FocusColor.textMuted)
                    .padding(.bottom, FocusSpacing.s)
            }
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                Text(Self.title(day.start)).focusFont(.secondary).fontWeight(.semibold).foregroundStyle(FocusColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: FocusSpacing.xs) }
                Text(Self.summary(day)).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
            }
            DayBand(sessions: day.sessions)
        }
        .textCase(nil)
        .padding(.horizontal, -FocusSpacing.xs)
        .padding(.bottom, 2)
    }

    /// "Heute" / "Gestern" / "Sonntag, 25. Oktober".
    static func title(_ start: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(start) { return String(localized: "Heute") }
        if calendar.isDateInYesterday(start) { return String(localized: "Gestern") }
        return start.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    static func summary(_ day: JournalDay) -> String {
        let count = "\(day.sessions.count) \(day.sessions.count == 1 ? "Session" : "Sessions")"
        return day.activeSeconds > 0 ? "\(count) · \(SessionJournal.totalText(day.activeSeconds))" : count
    }
}

/// 0–24 h hairline with one short tick per session (ring = not regularly completed). Shows when, not how well.
private struct DayBand: View {
    let sessions: [SessionRecord]

    var body: some View {
        VStack(spacing: 2) {
            Canvas { context, size in
                let mid = size.height / 2
                context.fill(Path(CGRect(x: 0, y: mid - 0.5, width: size.width, height: 1)), with: .color(FocusColor.borderDefault))
                for s in sessions {
                    let x = (SessionJournal.dayFraction(s.createdAt) * (size.width - 2)).rounded() + 1
                    if SessionOutcome(s).isRegularlyCompleted {
                        context.fill(Path(roundedRect: CGRect(x: x - 0.75, y: mid - 5.5, width: 1.5, height: 11), cornerRadius: 0.75),
                                     with: .color(FocusColor.sageGreen))
                    } else {
                        context.stroke(Path(ellipseIn: CGRect(x: x - 3, y: mid - 3, width: 6, height: 6)),
                                       with: .color(FocusColor.textMuted), lineWidth: 1)
                    }
                }
            }
            .frame(height: 12)
            HStack {
                Text("0"); Spacer(); Text("12"); Spacer(); Text("24")
            }
            .font(.system(size: 9).monospacedDigit())
            .foregroundStyle(FocusColor.textMuted)
            .dynamicTypeSize(...DynamicTypeSize.large)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.accessibilityText(sessions))
    }

    /// "2 Sessions zwischen 9 und 19 Uhr" / "1 Session um 18 Uhr".
    static func accessibilityText(_ sessions: [SessionRecord], calendar: Calendar = .current) -> String {
        let hours = sessions.map { calendar.component(.hour, from: $0.createdAt) }
        guard let first = hours.min(), let last = hours.max() else { return "" }
        let count = "\(sessions.count) \(sessions.count == 1 ? "Session" : "Sessions")"
        return first == last ? "\(count) um \(first) Uhr" : "\(count) zwischen \(first) und \(last) Uhr"
    }
}

/// One session: exercise glyph, exercise name, mode · status, active time and start time.
private struct JournalRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let session: SessionRecord
    let drill: DrillDefinition?

    var body: some View {
        let detail = NeuroSessionDetail(session)
        let completed = SessionOutcome(session).isRegularlyCompleted
        HStack(alignment: .center, spacing: FocusSpacing.s) {
            glyph(completed: completed).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.title(session, detail: detail, drill: drill))
                    .focusFont(.body).foregroundStyle(completed ? FocusColor.textPrimary : FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                subtitle(detail: detail, completed: completed)
                if dynamicTypeSize.isAccessibilitySize { values(alignment: .leading) }
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: FocusSpacing.xs)
                values(alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    /// The exercise's catalog name; the mode goes into the subtitle. Peripheral keeps its variant name ("Peripheres
    /// Sehen" / "Peripheres Tippen"), as in its history, because the catalog name joins both variants.
    static func title(_ s: SessionRecord, detail: NeuroSessionDetail?, drill: DrillDefinition?) -> String {
        if s.peripheralAttention != nil, let name = detail?.drillName { return name }
        return drill?.name ?? detail?.drillName ?? s.kind.displayName
    }

    @ViewBuilder private func glyph(completed: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: FocusRadius.inset, style: .continuous)
        ZStack {
            shape.fill(FocusColor.iconDisc)
            if let drill, DrillCatalog.breathworkDrillIds.contains(drill.id) {
                // Breathwork: the symbol of the Breathwork tab.
                Image(systemName: drill.breathworkSymbol).font(.system(size: FocusIconSize.regular, weight: .light))
                    .foregroundStyle(completed ? FocusColor.accentPrimary : FocusColor.textMuted)
            } else if let visual = drill?.neuroVisual {
                NeuroIllustration(visual: visual, tint: completed ? FocusColor.accentPrimary : FocusColor.textMuted)
                    .padding(3)
            } else {
                Image(systemName: "circle.dotted").font(.system(size: FocusIconSize.regular, weight: .light))
                    .foregroundStyle(FocusColor.textMuted)
            }
        }
        .frame(width: 48, height: 32)
        .overlay {
            // Not regularly completed: dashed edge – shown by shape, not by colour alone.
            shape.strokeBorder(completed ? FocusColor.borderDefault : FocusColor.textMuted,
                               style: StrokeStyle(lineWidth: 1, dash: completed ? [] : [3, 2]))
        }
    }

    @ViewBuilder private func subtitle(detail: NeuroSessionDetail?, completed: Bool) -> some View {
        let status = SessionStatusText.line(session)
        // Breathwork keeps its activity category in front of the mode ("Breathwork · Quick Reset").
        let mode = BreathworkActivity.isBreathwork(session)
            ? [BreathworkActivity.categoryName, detail?.mode].compactMap { $0 }.joined(separator: " · ") : detail?.mode
        Group {
            if completed {
                Text([mode, status].compactMap { $0 }.joined(separator: " · ")).foregroundStyle(FocusColor.textMuted)
            } else {
                Text(mode.map { "\($0) · " } ?? "").foregroundStyle(FocusColor.textMuted)
                    + Text(status).foregroundStyle(FocusColor.warning)
            }
        }
        .focusFont(.statLabel)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func values(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(SessionJournal.clockText(TrainingActivity.activeSeconds(session)))
                .focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                .accessibilityLabel("aktive Zeit \(SessionJournal.totalText(TrainingActivity.activeSeconds(session)))")
            Text(session.createdAt.formatted(date: .omitted, time: .shortened))
                .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
        }
        .fixedSize()
    }
}
#endif
