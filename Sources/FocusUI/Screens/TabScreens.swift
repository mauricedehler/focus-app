#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Training tab: the neuro-athletic library (all active drills) and the (still empty) assessments area.
struct TrainingOverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Training")
                SectionLabel(text: "Neuroathletisches Training").padding(.horizontal, 4)
                ForEach(model.drills.filter { !DrillCatalog.assessmentDrillIds.contains($0.id) }) { drill in
                    TrainingCard(drill: drill)
                }
                Text("Hier entstehen deine zukünftigen neuroathletischen Trainingsbereiche.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4)
                SectionLabel(text: "Neuroathletische Assessments").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                FocusCard {
                    HStack(spacing: FocusSpacing.s) {
                        Image(systemName: "waveform.path.ecg").font(.system(size: FocusIconSize.regular, weight: .light)).foregroundStyle(FocusColor.neuralBlue)
                        Text("Noch keine Assessments verfügbar.").focusFont(.body).foregroundStyle(FocusColor.textMuted)
                    }
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
    }
}

/// One drill in the library: its own scientific illustration, "NEURO 0X", name, category and duration. The whole card
/// opens the drill (introduction / mode selection / preparation); the history stays reachable below.
struct TrainingCard: View {
    @Environment(AppRouter.self) private var router
    let drill: DrillDefinition

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { router.show(.neuroDrill(drill.id)) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    if let visual = drill.neuroVisual {
                        NeuroHero(visual: visual, height: 132)
                    }
                    HStack(alignment: .center, spacing: FocusSpacing.m) {
                        VStack(alignment: .leading, spacing: 4) {
                            // Category as eyebrow (D-004): the drills are a library, not a numbered sequence.
                            SectionLabel(text: drill.category.shortDisplayName, color: FocusColor.sageGreen)
                            Text(drill.name).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            DrillMetaRow(drill: drill, showsCategory: false)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                    }
                    .padding(FocusSpacing.card)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Öffnet die Einführung")
            Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.horizontal, FocusSpacing.card)
            Button { router.show(.neuroDrillHistory(drill.id)) } label: {
                HStack(spacing: FocusSpacing.xs) {
                    Image(systemName: "list.bullet").font(.system(size: FocusIconSize.small)).accessibilityHidden(true)
                    Text("Verlauf").focusFont(.secondary)
                    Spacer()
                }
                .foregroundStyle(FocusColor.accentText)
                .padding(.horizontal, FocusSpacing.card)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Verlauf \(drill.name)")
        }
        .background(FocusColor.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous).strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        .drillZoomSource(drill.id)
    }
}

/// Progress tab V8 "Wochenbericht" (docs/design/V8_PROGRESS.md): calendar week (Mon–Sun), month and year – the same
/// periods and the same aggregation as Home (`PeriodActivity`; this week equals the Home card) – with stepping back to
/// earlier periods (never before the first stored activity, never into the future). Real training volume only: no
/// score, streak or goal. What is not measured yet stays one honest card.
struct ProgressOverviewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var kind: CalendarPeriod.Kind = .week
    /// First day of a chosen earlier period; nil = the current period (follows day, week, month and year changes).
    /// A chosen earlier period is kept until the user changes it; it is recomputed in the current time zone.
    @State private var anchor: Date?
    /// Shared reference time (`ReferenceTimeRefresh`, as Home).
    @State private var now = Date.now

    private var period: CalendarPeriod {
        let p = anchor.map { CalendarPeriod.containing($0, kind: kind) } ?? .current(kind, now: now)
        return p.start > now ? .current(kind, now: now) : p
    }

    var body: some View {
        let period = period
        let activity = model.periodActivity(period, now: now)
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.m) {
                ScreenHeader(title: "Fortschritt")
                kindSelector
                navigation(period)
                // 1 – Training activity (Sage Green): real active time only.
                ProgressSectionHeader(title: "Trainingsaktivität", role: .training).padding(.top, FocusSpacing.xs)
                summaryCard(activity)
                distributionCard(activity)
                // Breathwork as its own activity (volume only, never a score), same period and aggregation.
                BreathworkActivityCard(period: period, now: now, periodName: Self.periodName(period, now: now))
                pendingCard
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .referenceTimeRefresh($now)
        .onChange(of: now) { _, newNow in
            // A chosen period that has become the current one (or lies ahead after a clock change) follows "now" again.
            if let anchor, CalendarPeriod.containing(anchor, kind: kind).end > newNow { self.anchor = nil }
        }
    }

    // MARK: Period selection

    /// Woche · Monat · Jahr. Switching keeps the reference day (`CalendarPeriod.switching`). At sizes where three
    /// segments no longer fit, a menu (no truncated words).
    private var kindSelector: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                ForEach(CalendarPeriod.Kind.allCases, id: \.self) { k in
                    Button { select(k) } label: {
                        Text(Self.kindName(k)).focusFont(.secondary)
                            .foregroundStyle(kind == k ? FocusColor.textPrimary : FocusColor.textSecondary)
                            .fixedSize()
                            .padding(.horizontal, 14)                     // breathing room; too wide → the menu below
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(kind == k ? FocusColor.surfaceSelected : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(kind == k ? .isSelected : [])
                }
            }
            .padding(3)
            .background(FocusColor.surfacePrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
            Menu {
                Picker("Zeitraum", selection: Binding(get: { kind }, set: { select($0) })) {
                    ForEach(CalendarPeriod.Kind.allCases, id: \.self) { Text(Self.kindName($0)).tag($0) }
                }
            } label: {
                HStack(spacing: FocusSpacing.xs) {
                    Text(Self.kindName(kind)).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                    Spacer(minLength: FocusSpacing.xs)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: FocusIconSize.small, weight: .semibold))
                        .foregroundStyle(FocusColor.textSecondary).accessibilityHidden(true)
                }
                .padding(.horizontal, FocusSpacing.m)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(FocusColor.surfacePrimary, in: Capsule())
                .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
            }
            .accessibilityLabel("Zeitraum: \(Self.kindName(kind))")
        }
        .sensoryFeedback(.selection, trigger: kind)
    }

    private func select(_ newKind: CalendarPeriod.Kind) {
        guard newKind != kind else { return }
        let next = period.switching(to: newKind, now: now)
        kind = newKind
        anchor = next.isCurrent(now: now) ? nil : next.start
    }

    /// "‹ 26. Okt. – 1. Nov. ›": back only while earlier periods can hold activity, forward never into the future.
    /// VoiceOver: the title is adjustable (swipe up/down steps) besides the two buttons.
    private func navigation(_ period: CalendarPeriod) -> some View {
        let back = period.canGoBack(firstActivity: model.firstActivity)
        let forward = period.next(now: now) != nil
        let title = Text(Self.periodTitle(period, now: now)).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel("\(Self.periodName(period, now: now)), \(Self.periodSpoken(period))")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: if forward { step(forward: true) }
                case .decrement: if back { step(forward: false) }
                @unknown default: break
                }
            }
        return HStack(spacing: FocusSpacing.xs) {
            stepButton("chevron.left", label: "Vorheriger Zeitraum", enabled: back) { step(forward: false) }
            title
            stepButton("chevron.right", label: "Nächster Zeitraum", enabled: forward) { step(forward: true) }
        }
    }

    private func step(forward: Bool) {
        let target = forward ? period.next(now: now) : period.previous()
        guard let target else { return }
        anchor = target.isCurrent(now: now) ? nil : target.start
    }

    private func stepButton(_ icon: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: FocusIconSize.small, weight: .semibold))
                .foregroundStyle(enabled ? FocusColor.accentText : FocusColor.textMuted.opacity(0.4))
                .frame(width: 44, height: 44)
                .background(FocusColor.surfacePrimary, in: Circle())
                .overlay(Circle().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    // MARK: Cards

    private func summaryCard(_ a: PeriodActivity) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(Self.periodName(a.period, now: now)).focusFont(.eyebrow).foregroundStyle(FocusColor.textSecondary)
                .accessibilityAddTraits(.isHeader)
            if model.firstActivity == nil {
                note("Hier erscheint deine Trainingszeit, sobald du eine Übung abgeschlossen hast.")
            } else if a.activeSeconds == 0 {
                // No oversized "0 s": a calm sentence; completed 0 s sessions are still named.
                note("In diesem Zeitraum keine Trainingszeit.")
                if a.completedSessions > 0 { counts(a) }
                bars(a)
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    Text(ActivityDuration.text(a.activeSeconds)).focusFont(.heroTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityLabel("Aktive Trainingszeit: \(ActivityBars.spokenDuration(a.activeSeconds))")
                    counts(a)
                    if a.showsSplit {
                        Text("Neurodrills \(ActivityDuration.text(a.neuroSeconds)) · Breathwork \(ActivityDuration.text(a.breathworkSeconds))")
                            .focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                bars(a)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .activityCardSurface()
    }

    private func bars(_ a: PeriodActivity) -> some View {
        ActivityBars(items: ActivityBars.items(a), accessibilityText: ActivityBars.spoken(a), height: 64)
    }

    /// Same definitions as Home: completed sessions; training days = days with positive time.
    private func counts(_ a: PeriodActivity) -> some View {
        Text("\(a.completedSessions) \(a.completedSessions == 1 ? "Session" : "Sessions") · \(a.trainingDays) \(a.trainingDays == 1 ? "Trainingstag" : "Trainingstage")")
            .focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("\(a.completedSessions) abgeschlossene \(a.completedSessions == 1 ? "Session" : "Sessions"), \(a.trainingDays) \(a.trainingDays == 1 ? "Trainingstag" : "Trainingstage")")
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text).focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
    }

    /// Active time per drill in the period (descriptive, no score): signature icon, drill name, time, mint share bar
    /// on one common scale.
    private func distributionCard(_ a: PeriodActivity) -> some View {
        let maximum = a.drills.first?.activeSeconds ?? 1
        return VStack(alignment: .leading, spacing: 12) {
            Text("Verteilung nach Übung").focusFont(.eyebrow).foregroundStyle(FocusColor.textSecondary)
                .accessibilityAddTraits(.isHeader)
            if a.drills.isEmpty { note("In diesem Zeitraum keine Trainingszeit.") }
            ForEach(a.drills) { row in
                let drill = model.drillRegistry.drill(id: row.drillId)
                HStack(spacing: 14) {
                    // Breathwork rows carry the Breathwork tab symbol; neuro drills their signature icon.
                    DrillTile(symbol: row.isBreathwork ? "wind" : drill?.homeSymbol ?? "circle", custom: FocusSymbol.forDrill(row.drillId))
                    VStack(alignment: .leading, spacing: 6) {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline) { rowTitle(drill, row); Spacer(minLength: 8); rowTime(row) }
                            VStack(alignment: .leading, spacing: 2) { rowTitle(drill, row); rowTime(row) }
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(FocusColor.track)
                                Capsule().fill(FocusColor.accentPrimary.opacity(0.75)).frame(width: max(4, g.size.width * row.activeSeconds / maximum))
                            }
                        }
                        .frame(height: 4)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(drill.map { row.isBreathwork ? BreathworkActivity.distributionName($0) : $0.name } ?? row.drillId), \(ActivityBars.spokenDuration(row.activeSeconds))")
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .activityCardSurface()
    }

    /// Full drill name (compact titles stay Home-only, V6); breathwork keeps its category, e.g. "Breathwork · Box Breathing".
    private func rowTitle(_ drill: DrillDefinition?, _ row: PeriodActivity.DrillTime) -> some View {
        Text(drill.map { row.isBreathwork ? BreathworkActivity.distributionName($0) : $0.name } ?? row.drillId).focusFont(.rowTitle).foregroundStyle(FocusColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func rowTime(_ row: PeriodActivity.DrillTime) -> some View {
        Text(ActivityDuration.text(row.activeSeconds)).focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary).fixedSize()
    }

    /// What is not measured yet, in one honest card (D-009). Accents: Neural Blue = measurement, Deep Violet = skill model.
    private var pendingCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Was hier entsteht").focusFont(.eyebrow).foregroundStyle(FocusColor.textSecondary)
            PendingAreaRow(title: "Assessment-Ergebnisse", role: .measurement, status: "Noch keine Assessments",
                           text: "Messergebnisse erscheinen getrennt vom Training, sobald ein wissenschaftlich fundiertes Assessment verfügbar ist.")
            Rectangle().fill(FocusColor.hairline).frame(height: 1).padding(.leading, 18)
            PendingAreaRow(title: "Kognitive Entwicklung", role: .cognitiveModel, status: "Noch nicht verfügbar",
                           text: "Fähigkeitsprofil und stärkste Entwicklung erst mit fundierten Fähigkeitswerten. Trainingszeit allein ist kein Leistungswert.")
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .activityCardSurface()
        .padding(.top, FocusSpacing.s)
    }

    // MARK: Names (system formatters; German labels as in the rest of the app)

    static func kindName(_ kind: CalendarPeriod.Kind) -> String {
        switch kind {
        case .week: "Woche"
        case .month: "Monat"
        case .year: "Jahr"
        }
    }

    /// "Diese Woche", "Letzte Woche", "Dieser Monat", … otherwise the plain kind.
    static func periodName(_ period: CalendarPeriod, now: Date) -> String {
        let current = CalendarPeriod.current(period.kind, now: now)
        let isLast = period == current.previous()
        switch period.kind {
        case .week: return period == current ? "Diese Woche" : isLast ? "Letzte Woche" : "Woche"
        case .month: return period == current ? "Dieser Monat" : isLast ? "Letzter Monat" : "Monat"
        case .year: return period == current ? "Dieses Jahr" : isLast ? "Letztes Jahr" : "Jahr"
        }
    }

    /// Week "26. Okt. – 1. Nov." (with the year when it is not the current year or the week crosses New Year),
    /// month "Oktober 2026", year "2026".
    static func periodTitle(_ period: CalendarPeriod, now: Date, calendar: Calendar = .current) -> String {
        switch period.kind {
        case .week:
            let last = calendar.date(byAdding: .day, value: -1, to: period.end) ?? period.end
            let thisYear = calendar.component(.year, from: now)
            let withYear = calendar.component(.year, from: period.start) != thisYear || calendar.component(.year, from: last) != thisYear
            let style = withYear ? Date.FormatStyle.dateTime.day().month(.abbreviated).year() : .dateTime.day().month(.abbreviated)
            return "\(period.start.formatted(style)) – \(last.formatted(style))"
        case .month: return period.start.formatted(.dateTime.month(.wide).year())
        case .year: return period.start.formatted(.dateTime.year())
        }
    }

    static func periodSpoken(_ period: CalendarPeriod, calendar: Calendar = .current) -> String {
        switch period.kind {
        case .week:
            let last = calendar.date(byAdding: .day, value: -1, to: period.end) ?? period.end
            let style = Date.FormatStyle.dateTime.day().month(.wide).year()
            return "\(period.start.formatted(style)) bis \(last.formatted(style))"
        case .month: return period.start.formatted(.dateTime.month(.wide).year())
        case .year: return period.start.formatted(.dateTime.year())
        }
    }
}

/// One area that has no validated values yet: accent dot, title, status, one line why.
struct PendingAreaRow: View {
    let title: String
    let role: FocusAccentRole
    let status: String
    let text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.s) {
            Circle().fill(role.color).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 1 }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                Text(status).focusFont(.statLabel).foregroundStyle(role.color)
                Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, FocusSpacing.s)
        .accessibilityElement(children: .combine)
    }
}

/// Section header of the Progress tab: a small dot in the section's semantic accent and an uppercase label.
struct ProgressSectionHeader: View {
    let title: String
    let role: FocusAccentRole
    var body: some View {
        HStack(spacing: FocusSpacing.xs) {
            Circle().fill(role.color).frame(width: 6, height: 6).accessibilityHidden(true)
            SectionLabel(text: title)
        }
        .padding(.horizontal, 4)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Profile tab: data, safety information and (debug only) developer tools.
struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Profil")
                SectionLabel(text: "Daten & Verlauf").padding(.horizontal, 4)
                FocusCard(padding: 0) {
                    row("Alle Sessions", "list.bullet") { router.show(.history) }
                    divider
                    row("Papierkorb", "trash", detail: model.trash.isEmpty ? nil : "\(model.trash.count)") { router.show(.trash) }
                }
                if let logError = model.eventLogError {
                    Text(logError).focusFont(.statLabel).foregroundStyle(FocusColor.warning)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                FocusCard(padding: 0) {
                    row("Über & Sicherheit", "info.circle") { router.show(.about) }
                    #if DEBUG
                    if QCFixture.requestedName() == nil {               // disabled in QC fixture runs (isolation)
                        divider
                        row("Timing-Diagnose", "stopwatch") { router.show(.timingDiagnostics) }
                    }
                    #endif
                }
                #if DEBUG
                Text("Timing-Diagnose nur in Debug-Builds sichtbar.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4)
                #endif
                FocusCard {
                    SectionLabel(text: "Daten")
                    Text("Alle Daten bleiben lokal auf diesem Gerät.")
                        .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).padding(.top, FocusSpacing.s)
                    Text("Version \(model.appVersion)").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .padding(.top, FocusSpacing.xs)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
    }

    private var divider: some View { Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.leading, 54) }

    private func row(_ title: String, _ icon: String, detail: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: FocusSpacing.m) {
                Image(systemName: icon).font(.system(size: 16)).foregroundStyle(FocusColor.accentText).frame(width: 22)
                Text(title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                Spacer()
                if let detail { Text(detail).focusFont(.secondary).foregroundStyle(FocusColor.textMuted) }
                Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted)
            }
            .padding(.horizontal, FocusSpacing.card)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
#endif
