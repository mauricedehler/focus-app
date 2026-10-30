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

/// Progress tab (reference: right screen). Real training activity only; the skill model is shown as an empty web and
/// "strongest development" as an empty state until validated measures exist.
struct ProgressOverviewView: View {
    @Environment(AppModel.self) private var model
    @State private var range: ActivityRange = .week

    var body: some View {
        let buckets = TrainingActivity.buckets(model.sessions, range: range, now: .now)
        let total = TrainingActivity.total(buckets)
        let summary = TrainingActivity.summary(model.sessions, range: range, now: .now)
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Fortschritt")
                // 1 – Training activity (Sage Green): real active time only.
                ProgressSectionHeader(title: "Trainingsaktivität", role: .training)
                TimeRangeSelector(selection: $range)
                FocusCard {
                    DurationMetric(seconds: total)
                    Text("aktive Trainingszeit · \(range.displayName)").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    // Side by side when both fit, otherwise one pill per line – words are never split (D-001).
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: FocusSpacing.xs) { metricPills(summary) }
                        VStack(alignment: .leading, spacing: FocusSpacing.xs) { metricPills(summary) }
                    }
                    .padding(.top, FocusSpacing.s)
                    FocusChart(buckets: buckets, range: range, height: 96, showsScale: true)
                        .padding(.top, FocusSpacing.m)
                    if total == 0 {
                        Text("Noch keine Trainingszeit in diesem Zeitraum.")
                            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.xs)
                    }
                }
                // Real data only (D-009): active time per drill in the selected range – descriptive, no score.
                DrillDistributionCard(range: range)
                // Breathwork as its own activity: volume only (sessions, full cycles, breathing time), never a score.
                // V8 transition (replaced by the calendar Progress in the next step): the breathwork card already shows
                // the calendar period of the selected kind.
                let kind: CalendarPeriod.Kind = range == .week ? .week : range == .year ? .year : .month
                BreathworkActivityCard(period: .current(kind, now: .now), now: .now,
                                       periodName: kind == .week ? "Diese Woche" : kind == .month ? "Dieser Monat" : "Dieses Jahr")
                // 2 + 3 – what is not measured yet, in one honest card instead of three empty states (D-009). The areas
                // keep their accents (Neural Blue = measurement, Deep Violet = skill model); the empty radar lives in
                // "Über & Sicherheit" now.
                FocusCard {
                    SectionLabel(text: "Was hier entsteht")
                    VStack(alignment: .leading, spacing: 0) {
                        PendingAreaRow(title: "Assessment-Ergebnisse", role: .measurement, status: "Noch keine Assessments",
                                       text: "Messergebnisse erscheinen getrennt vom Training, sobald ein wissenschaftlich fundiertes Assessment verfügbar ist.")
                        Rectangle().fill(FocusColor.borderDefault).frame(height: 1).padding(.leading, 18)
                        PendingAreaRow(title: "Kognitive Entwicklung", role: .cognitiveModel, status: "Noch nicht verfügbar",
                                       text: "Fähigkeitsprofil und stärkste Entwicklung erst mit fundierten Fähigkeitswerten. Trainingszeit allein ist kein Leistungswert.")
                    }
                    .padding(.top, FocusSpacing.xs)
                }
                .padding(.top, FocusSpacing.s)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
    }

    @ViewBuilder private func metricPills(_ summary: (sessions: Int, activeDays: Int)) -> some View {
        MetricPill(value: "\(summary.sessions)", label: summary.sessions == 1 ? "Session" : "Sessions")
        MetricPill(value: "\(summary.activeDays)", label: summary.activeDays == 1 ? "Trainingstag" : "Trainingstage")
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

/// Active training time per drill in the range (from the stored sessions; D-009). Horizontal bars on one common scale,
/// sorted by time, Sage Green only – a description of what was trained, not a performance value.
struct DrillDistributionCard: View {
    @Environment(AppModel.self) private var model
    let range: ActivityRange

    private var rows: [(name: String, seconds: Double)] {
        guard let start = TrainingActivity.buckets([], range: range, now: .now).first?.start else { return [] }
        var byDrill: [String: Double] = [:]
        for s in model.sessions where s.createdAt >= start && s.createdAt <= .now {
            guard let id = s.drill?.drillId else { continue }
            byDrill[id, default: 0] += TrainingActivity.activeSeconds(s)
        }
        return byDrill.filter { $0.value > 0 }
            .map { (model.drillRegistry.drill(id: $0.key).map(BreathworkActivity.distributionName) ?? $0.key, $0.value) }
            .sorted { $0.seconds > $1.seconds }
    }

    var body: some View {
        let rows = rows
        let maxSeconds = rows.map(\.seconds).max() ?? 1
        FocusCard {
            SectionLabel(text: "Verteilung nach Übung")
            if rows.isEmpty {
                Text("Noch keine Trainingszeit in diesem Zeitraum.").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .padding(.top, FocusSpacing.s)
            }
            ForEach(rows, id: \.name) { row in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(row.name).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                        Spacer(minLength: FocusSpacing.xs)
                        Text(TrainingActivity.durationText(row.seconds)).focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(FocusColor.track)
                            Capsule().fill(FocusColor.chartBarRest).frame(width: max(4, g.size.width * row.seconds / maxSeconds))
                        }
                    }
                    .frame(height: 4)
                    .accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.s)
                .accessibilityElement(children: .combine)
            }
        }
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

/// Small value + label pill (counts of real sessions/days).
struct MetricPill: View {
    let value: String
    let label: String
    var body: some View {
        HStack(spacing: 4) {
            Text(value).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary).fixedSize()
            Text(label).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize()
        }
        .padding(.horizontal, FocusSpacing.s)
        .frame(minHeight: 28)
        .background(FocusColor.backgroundPrimary, in: Capsule())
        .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
        .accessibilityElement(children: .combine)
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
