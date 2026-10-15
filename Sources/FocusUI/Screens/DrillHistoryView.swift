import SwiftUI
import Charts
import FocusCore

/// History of one drill for comparing your own sessions over time. Descriptive only:
/// no norms, no score, no "improved" statements.
struct DrillHistoryView: View {
    @Environment(AppModel.self) private var model
    let drillId: String

    var body: some View {
        let history = DrillHistory.build(sessions: model.sessions, drillId: drillId, userId: model.userId)
        Group {
            if history.entries.isEmpty {
                ContentUnavailableView("Noch keine Sessions", systemImage: "tray",
                                       description: Text("Abgeschlossene Sessions erscheinen hier."))
            } else {
                List {
                    overview(history)
                    Section("Sessions") {
                        ForEach(history.entries) { entry in
                            NavigationLink(value: AppRoute.sessionDetail(entry.id)) {
                                HistoryRow(entry: entry, drillId: drillId)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Verlauf")
    }

    private func overview(_ history: DrillHistory) -> some View {
        let series = history.comparableSeries
        return Section {
            if let drill = model.drillRegistry.drill(id: drillId) {
                LabeledContent("Drill", value: drill.name)
            }
            if let device = history.referenceDeviceModel, let rate = history.referenceRefreshClass {
                LabeledContent("Vergleichsbasis", value: "\(device) · \(rate.displayName)"
                               + (history.referenceDrillVersion.map { " · v\($0)" } ?? ""))
            }
            LabeledContent("Vergleichbare Sessions", value: "\(series.count)")
            if history.hasEnoughForTrend {
                Chart(series) { entry in
                    if let median = entry.medianRTMs {
                        LineMark(x: .value("Datum", entry.date), y: .value("Median (ms)", median))
                        PointMark(x: .value("Datum", entry.date), y: .value("Median (ms)", median))
                    }
                }
                .chartYAxisLabel("Median-Reaktionszeit (ms)")
                .frame(height: 160)
            }
        } header: {
            Text("Übersicht")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Verglichen werden nur abgeschlossene Sessions ohne Unterbrechung, mit derselben Drill-Konfiguration, auf demselben Gerät und mit derselben Bildrate.")
                if history.hasEnoughForTrend {
                    Text("Die Darstellung ist beschreibend und bewertet keine Veränderung.")
                } else {
                    Text("Für eine Aussage über Veränderungen sind noch zu wenige vergleichbare Sessions vorhanden (\(series.count) von mindestens \(DrillHistory.minimumSessionsForTrend)).")
                }
            }
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    let drillId: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(entry.date, format: .dateTime.day().month().year().hour().minute())
                .font(.body.weight(.medium))
            Text(metrics)
                .font(.footnote.monospacedDigit())
            Text(context)
                .font(.footnote)
                .foregroundStyle(.secondary)
            if let assessment = assessmentLine {
                Text(assessment)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if drillId == DrillCatalog.stableResponse.id {
                Text(PrimerTexts.summary(entry.primer))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(flags, id: \.self) { flag in
                Text(flag)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
    }

    private var metrics: String {
        if entry.dPrime != nil {
            let acc = entry.accuracy.map { "Genauigkeit \(pct($0))" } ?? "Genauigkeit –"
            let hit = entry.hitRate.map { "Treffer \(pct($0))" } ?? "Treffer –"
            let fa = entry.falseAlarmRate.map { "Fehlreaktionen \(pct($0))" } ?? "Fehlreaktionen –"
            let d = entry.dPrime.map { "d′ \($0.formatted(.number.precision(.fractionLength(2))))" } ?? "d′ –"
            return [acc, hit, fa, d].joined(separator: " · ") + "\n" + rtMetrics
        }
        return rtMetrics
    }

    private var rtMetrics: String {
        let median = entry.medianRTMs.map { "Median \(Int($0.rounded())) ms" } ?? "Median –"
        let cv = entry.coefficientOfVariation.map { "CV \(pct($0))" } ?? "CV –"
        let iqr = entry.iqrMs.map { "IQR \(Int($0.rounded())) ms" } ?? "IQR –"
        let lapses = entry.lapseRate.map { "Lapses \(pct($0))" } ?? "Lapses –"
        return [median, cv, iqr, lapses].joined(separator: " · ")
    }

    /// F-CPT: errors, distractor cost (distractor − clean) and probe summary. Descriptive.
    private var assessmentLine: String? {
        guard drillId == DrillCatalog.fCPT.id else { return nil }
        var parts: [String] = []
        if let o = entry.omissions, let c = entry.commissions { parts.append("Auslassungen \(o) · Fehlreaktionen \(c)") }
        if let cost = entry.distractorCost {
            let acc = cost.accuracy.map { (($0 >= 0) ? "+" : "−") + (abs($0) * 100).formatted(.number.precision(.fractionLength(1))) + " %-Pkt." } ?? "–"
            let med = cost.medianRTMs.map { (($0 >= 0) ? "+" : "−") + "\(Int(abs($0).rounded())) ms" } ?? "–"
            parts.append("Mit Ringen: Genauigkeit \(acc), Median \(med)")
        }
        if let answered = entry.probesAnswered, answered > 0 {
            parts.append("Nicht voll bei der Aufgabe: \(entry.probesNotFullyOnTask ?? 0) von \(answered)")
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }

    private var context: String {
        let quality = entry.qualityStatus?.displayName ?? "Keine Auswertung"
        let rate: String
        if let hz = entry.refreshRateHz {
            rate = entry.refreshRateIsObserved ? "\(Int(hz.rounded())) Hz" : "max. \(Int(hz.rounded())) Hz"
        } else {
            rate = "Bildrate unbekannt"
        }
        return "\(quality) · \(rate) · \(entry.deviceModel)"
    }

    private var flags: [String] {
        var result = entry.exclusionReasons.map { "Nicht im Vergleich: \($0.displayName)" }
        if entry.differsFromReferenceDevice { result.append("Anderes Gerät (\(entry.deviceModel))") }
        if entry.differsFromReferenceRefreshClass { result.append("Andere Bildrate (\(entry.refreshClass.displayName))") }
        if entry.differsFromReferenceConfiguration {
            result.append("Andere Konfiguration" + (entry.drillVersion.map { " (v\($0))" } ?? ""))
        }
        return result
    }

    private func pct(_ v: Double) -> String { v.formatted(.percent.precision(.fractionLength(1))) }
}

extension RefreshRateClass {
    var displayName: String {
        switch self {
        case .hz60: String(localized: "60 Hz")
        case .hz120: String(localized: "120 Hz")
        case .other: String(localized: "andere Bildrate")
        case .unknown: String(localized: "Bildrate unbekannt")
        }
    }
}

extension HistoryExclusionReason {
    var displayName: String {
        switch self {
        case .notCompleted: String(localized: "nicht abgeschlossen")
        case .interrupted: String(localized: "unterbrochen")
        case .syntheticResponses: String(localized: "Testmodus")
        case .simulator: String(localized: "Simulator")
        case .dataInvalid: String(localized: "nicht auswertbar")
        case .noAnalysis: String(localized: "keine Auswertung")
        case .debugPrimer: String(localized: "verkürzter Test-Primer")
        }
    }
}
