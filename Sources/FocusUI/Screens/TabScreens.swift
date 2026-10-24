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
                        Image(systemName: "waveform.path.ecg").font(.system(size: 15, weight: .light)).foregroundStyle(FocusColor.neuralBlue)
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
                            if let number = drill.neuroNumber {
                                Text("Neuro \(number)").textCase(.uppercase).focusFont(.cardLabel).foregroundStyle(FocusColor.sageGreen)
                            }
                            Text(drill.name).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            DrillMetaRow(drill: drill)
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
                    Image(systemName: "list.bullet").font(.system(size: 13)).accessibilityHidden(true)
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
    }
}

/// Progress tab (reference: right screen). Real training activity only; the skill model is shown as an empty web and
/// "strongest development" as an empty state until validated measures exist.
struct ProgressOverviewView: View {
    @Environment(AppModel.self) private var model
    @State private var range: ActivityRange = .week
    @State private var showsDevelopmentInfo = false

    var body: some View {
        let buckets = TrainingActivity.buckets(model.sessions, range: range, now: .now)
        let total = TrainingActivity.total(buckets)
        let summary = TrainingActivity.summary(model.sessions, range: range, now: .now)
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Progress")
                // 1 – Training activity (Sage Green): real active time only.
                ProgressSectionHeader(title: "Trainingsaktivität", role: .training)
                TimeRangeSelector(selection: $range)
                FocusCard {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(Self.totalNumber(total)).focusFont(.metric).foregroundStyle(FocusColor.textPrimary)
                        Text(Self.totalUnit(total)).focusFont(.metricUnit).foregroundStyle(FocusColor.textMuted)
                    }
                    .accessibilityElement(children: .combine)
                    Text("aktive Trainingszeit · \(range.displayName)").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    HStack(spacing: FocusSpacing.xs) {
                        MetricPill(value: "\(summary.sessions)", label: summary.sessions == 1 ? "Session" : "Sessions")
                        MetricPill(value: "\(summary.activeDays)", label: summary.activeDays == 1 ? "Trainingstag" : "Trainingstage")
                    }
                    .padding(.top, FocusSpacing.s)
                    FocusChart(buckets: buckets, range: range, height: 96, showsScale: true)
                        .padding(.top, FocusSpacing.m)
                    if total == 0 {
                        Text("Noch keine Trainingszeit in diesem Zeitraum.")
                            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.xs)
                    }
                }
                // 2 – Assessment results (Neural Blue): none exist yet.
                ProgressSectionHeader(title: "Assessment-Ergebnisse", role: .measurement).padding(.top, FocusSpacing.s)
                FocusCard {
                    HStack(alignment: .top, spacing: FocusSpacing.m) {
                        Image(systemName: "waveform.path.ecg").font(.system(size: 18, weight: .light))
                            .foregroundStyle(FocusAccentRole.measurement.color).frame(width: 32).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Noch keine Assessments").focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                            Text("Messergebnisse erscheinen hier getrennt vom Training, sobald ein wissenschaftlich fundiertes Assessment verfügbar ist.")
                                .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                // 3 – Cognitive development (Deep Violet): model only, no values until validated measures exist.
                ProgressSectionHeader(title: "Kognitive Entwicklung", role: .cognitiveModel).padding(.top, FocusSpacing.s)
                FocusCard {
                    SectionLabel(text: "Deine kognitiven Fähigkeiten", color: FocusColor.deepViolet)
                    SkillRadarWeb(labels: AttentionSkill.allCases.map(\.radarLabel))
                        .frame(height: 250)
                        .padding(.top, FocusSpacing.xs)
                    Text("Die Leistungsdarstellung wird verfügbar, sobald wissenschaftlich fundierte Werte vorliegen.")
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .multilineTextAlignment(.center)
                }
                InsightCard(icon: "chart.line.uptrend.xyaxis", role: .cognitiveModel, title: "Deine stärkste Entwicklung",
                            text: "Noch nicht verfügbar – erst mit fundierten Fähigkeitswerten.") { showsDevelopmentInfo = true }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .alert("Deine stärkste Entwicklung", isPresented: $showsDevelopmentInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Hier erscheint später, welche Fähigkeit sich am deutlichsten entwickelt hat – sobald wissenschaftlich fundierte Werte vorliegen. Trainingszeit allein ist kein Leistungswert.")
        }
    }

    /// "4:30" + "min" or "45" + "s".
    static func totalNumber(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s < 60 ? "\(s)" : String(format: "%d:%02d", s / 60, s % 60)
    }

    static func totalUnit(_ seconds: Double) -> String { Int(seconds.rounded()) < 60 ? "s" : "min" }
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
            Text(value).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
            Text(label).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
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
                    divider
                    row("Timing-Diagnose", "stopwatch") { router.show(.timingDiagnostics) }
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
