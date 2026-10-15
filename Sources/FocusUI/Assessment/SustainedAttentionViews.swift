import SwiftUI
import FocusCore

/// "Aufmerksamkeitsprofil": seven separate, descriptive sections. No score, no bars, no traffic lights,
/// no stars, no norms. Values are compared only with the person's own earlier comparable sessions.
struct SustainedAttentionProfileSections: View {
    @Environment(AppModel.self) private var model
    let session: SessionRecord

    var body: some View {
        if let profile = session.sustainedAttentionAnalysis {
            let comparison = SustainedAttentionComparison.build(for: session, sessions: model.sessions)
            Section {
                Text("Sieben Bereiche, jeweils getrennt beschrieben. Es gibt keinen Gesamtwert und keine Normwerte.")
                Text(SustainedAttentionTexts.baseline(comparison))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Aufmerksamkeitsprofil")
            }
            ForEach(profile.subdimensions, id: \.subdimension) { sub in
                SubdimensionSection(sub: sub, profile: profile, comparison: comparison)
            }
        }
    }
}

private struct SubdimensionSection: View {
    let sub: SubdimensionAnalysis
    let profile: SustainedAttentionAnalysis
    let comparison: SustainedAttentionComparison

    var body: some View {
        Section {
            ForEach(Array(SustainedAttentionTexts.rows(sub, profile).enumerated()), id: \.offset) { _, row in
                LabeledContent(row.title) { Text(row.value).monospacedDigit() }
            }
            Text(SustainedAttentionTexts.statement(sub, profile))
                .font(.subheadline)
            if let note = SustainedAttentionTexts.sufficiency(sub) {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let line = SustainedAttentionTexts.comparisonLine(sub, comparison) {
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(sub.subdimension.displayName)
        } footer: {
            Text(sub.limitations.map(\.displayText).joined(separator: " "))
        }
    }
}

extension SustainedAttentionSubdimension {
    var displayName: String {
        switch self {
        case .attentionStability: String(localized: "Stabilität")
        case .attentionEndurance: String(localized: "Ausdauer")
        case .lapseControl: String(localized: "Lapse-Kontrolle")
        case .internalFocusControl: String(localized: "Innerer Fokus")
        case .distractionResistance: String(localized: "Ablenkungsresistenz")
        case .responseControl: String(localized: "Reaktionskontrolle")
        case .focusRecovery: String(localized: "Fokus-Wiederaufnahme")
        }
    }
}

extension SubdimensionLimitation {
    var displayText: String {
        switch self {
        case .cleanPartOnly: String(localized: "Grundlage: nur der Teil ohne Ringe.")
        case .reactionTimesProvisional: String(localized: "Reaktionszeiten sind vorläufig (Touch-Zeit minus geschätzter Darstellungszeitpunkt).")
        case .shortObservationPeriod: String(localized: "Beobachtet werden nur etwa 2½ Minuten; daraus folgt keine Aussage über Ermüdung.")
        case .fewNoGoPerSegment: String(localized: "d′ je Abschnitt beruht auf sehr wenigen Dreien.")
        case .provisionalLapseThreshold: String(localized: "Schwelle vorläufig: max(500 ms, Median + 2,5 × MAD), bezogen auf diese Session.")
        case .selfReport: String(localized: "Selbstauskunft, nicht überprüfbar.")
        case .probesInterruptTask: String(localized: "Jede Frage unterbricht die Aufgabe selbst.")
        case .sequentialConditions: String(localized: "Der Teil mit Ringen kommt immer als zweiter; Unterschiede enthalten auch Reihenfolge, Übung und Zeit.")
        case .ringMayActAsWarningCue: String(localized: "Der Ring erscheint kurz vor der Ziffer und kann auch als Ankündigung wirken.")
        case .rawIndicatorsOnly: String(localized: "Nur Rohwerte, kein abgeleiteter Wert.")
        }
    }
}

extension SufficiencyReason {
    var displayText: String {
        switch self {
        case .sessionNotCompleted: String(localized: "Session nicht abgeschlossen")
        case .dataInvalid: String(localized: "Daten nicht auswertbar")
        case .interrupted: String(localized: "Session unterbrochen")
        case .simulatorOrSynthetic: String(localized: "Simulator oder automatische Eingabe")
        case .timingCaution: String(localized: "Timing-Unregelmäßigkeiten")
        case .fewValidReactionTimes: String(localized: "wenige gültige Reaktionszeiten")
        case .fewGoTrials: String(localized: "wenige Durchgänge zum Tippen")
        case .fewNoGoTrials: String(localized: "wenige Dreien")
        case .shortObservationPeriod: String(localized: "kurzer Beobachtungszeitraum")
        case .fewThoughtProbes: String(localized: "wenige Zwischenfragen")
        case .singleCondition: String(localized: "nur ein Teil vorhanden")
        case .fewRecoveryEvents: String(localized: "zu wenige Unterbrechungen zum Auswerten")
        }
    }
}

/// All German wording of the profile. Calm and descriptive: "höher / niedriger", "in dieser Session".
enum SustainedAttentionTexts {
    struct Row {
        let title: String
        let value: String
    }

    static func rows(_ s: SubdimensionAnalysis, _ profile: SustainedAttentionAnalysis) -> [Row] {
        switch s.subdimension {
        case .attentionStability:
            return [
                Row(title: String(localized: "Variationskoeffizient"), value: pct(s.value(.cleanRTCoefficientOfVariation))),
                Row(title: String(localized: "Langsamste 5 % ab (p95)"), value: ms(s.value(.cleanRTP95Ms))),
            ]
        case .attentionEndurance:
            let medians = [s.value(.cleanSegmentMedianRTEarlyMs), s.value(.cleanSegmentMedianRTMiddleMs), s.value(.cleanSegmentMedianRTLateMs)]
            return [
                Row(title: String(localized: "Median früh · Mitte · spät"), value: medians.map { $0.map { "\(Int($0.rounded()))" } ?? "–" }.joined(separator: " · ") + " ms"),
                Row(title: String(localized: "Median spät − früh"), value: signedMs(s.value(.medianRTChangeLateVsEarlyMs))),
                Row(title: String(localized: "Auslassungen spät − früh"), value: signedInt(s.value(.omissionChangeLateVsEarlyCount))),
            ]
        case .lapseControl:
            let lapses = s.metric(.cleanLapseCount)
            return [
                Row(title: String(localized: "Deutlich verzögert oder ausgelassen"), value: count(lapses) + (s.value(.cleanLapseRate).map { " · \(pct($0))" } ?? "")),
                Row(title: String(localized: "Schwelle (vorläufig)"), value: s.value(.cleanLapseThresholdMs).map { "ab \(ms($0))" } ?? "–"),
                Row(title: String(localized: "Direkt aufeinanderfolgend"), value: int(s.value(.consecutiveLapsePairsCount))),
            ]
        case .internalFocusControl:
            guard s.value(.probesAnsweredCount) != nil else { return [] }
            return [
                Row(title: String(localized: "Nicht voll bei der Aufgabe"), value: count(s.metric(.probesNotFullyOnTaskCount))),
                Row(title: String(localized: "davon mit den Gedanken (woanders, leer, zur Aufgabe)"), value: int(s.value(.probesInternalOffTaskCount))),
            ]
        case .distractionResistance:
            return [
                Row(title: String(localized: "Median-Reaktionszeit (mit − ohne)"), value: signedMs(s.value(.costMedianRTMs))),
                Row(title: String(localized: "Anteil Fehlreaktionen (mit − ohne)"), value: signedPoints(s.value(.costFalseAlarmRate))),
                Row(title: String(localized: "d′ (mit − ohne)"), value: signedNum(s.value(.costDPrime))),
            ]
        case .responseControl:
            let fa = s.metric(.cleanCommissionCount)
            return [
                Row(title: String(localized: "Fehlreaktionen (auf 3 getippt)"), value: count(fa) + (s.value(.cleanFalseAlarmRate).map { " · \(pct($0))" } ?? "")),
                Row(title: String(localized: "Antworttendenz c"), value: s.value(.cleanCriterion).map { "\(num($0)) · \(tendency($0))" } ?? "–"),
            ]
        case .focusRecovery:
            let firsts = profile.probeWindows.map { $0.firstValidHitRTMs.map { "\(Int($0.rounded()))" } ?? "–" }
            return [
                Row(title: String(localized: "Erste Reaktion nach den Fragen"), value: firsts.isEmpty ? "–" : firsts.joined(separator: " · ") + " ms"),
                Row(title: String(localized: "Ausgewertete Unterbrechungen"), value: int(s.value(.recoveryEventsCount))),
            ]
        }
    }

    /// One descriptive sentence per subdimension. Never evaluative, never normative.
    static func statement(_ s: SubdimensionAnalysis, _ profile: SustainedAttentionAnalysis) -> String {
        if s.interpretation == .notAvailable {
            return String(localized: "Für diesen Bereich liegen in dieser Session keine Werte vor.")
        }
        let rawOnly = s.interpretation == .rawValuesOnly
        switch s.subdimension {
        case .attentionStability:
            if rawOnly { return String(localized: "Zu wenige gültige Reaktionszeiten für eine Beschreibung; nur Rohwerte.") }
            return String(localized: "Der Variationskoeffizient beschreibt, wie sehr deine Reaktionszeiten im Teil ohne Ringe schwankten; ab dem p95-Wert lagen die langsamsten 5 %. Diese Werte werden zunächst nur mit deinen eigenen späteren Sessions verglichen.")
        case .attentionEndurance:
            if rawOnly { return String(localized: "Zu wenige Reaktionen je Abschnitt für eine Beschreibung; nur Rohwerte.") }
            guard let change = s.value(.medianRTChangeLateVsEarlyMs) else {
                return String(localized: "Eine Veränderung zwischen frühem und spätem Abschnitt ist nicht berechenbar.")
            }
            let amount = Int(abs(change).rounded())
            if amount == 0 { return String(localized: "Im späten Abschnitt lag dein Median etwa gleich wie im frühen Abschnitt.") }
            return change > 0
                ? String(localized: "Im späten Abschnitt lag dein Median um \(amount) ms höher als im frühen Abschnitt.")
                : String(localized: "Im späten Abschnitt lag dein Median um \(amount) ms niedriger als im frühen Abschnitt.")
        case .lapseControl:
            let n = Int(s.value(.cleanLapseCount) ?? 0)
            let of = s.metric(.cleanLapseCount)?.outOf ?? 0
            if rawOnly { return String(localized: "Zu wenige Durchgänge für eine Beschreibung; nur Rohwerte.") }
            return String(localized: "In dieser Session waren \(n) von \(of) Reaktionen im Teil ohne Ringe deutlich verzögert oder ausgelassen.")
        case .internalFocusControl:
            let answered = Int(s.value(.probesAnsweredCount) ?? 0)
            let notOnTask = Int(s.value(.probesNotFullyOnTaskCount) ?? 0)
            let internalOff = Int(s.value(.probesInternalOffTaskCount) ?? 0)
            let external = Int(s.value(.probesExternalDistractionCount) ?? 0)
            return String(localized: "Bei \(notOnTask) von \(answered) Fragen war deine Aufmerksamkeit laut Selbstauskunft nicht vollständig bei der Aufgabe (\(internalOff)× bei eigenen Gedanken, \(external)× bei etwas um dich herum).")
        case .distractionResistance:
            if rawOnly { return String(localized: "Für einen Vergleich der beiden Teile reichen die Daten nicht; nur Rohwerte.") }
            let rt = s.value(.costMedianRTMs).map { direction($0, unit: "ms", rounded: Int(abs($0).rounded())) } ?? "–"
            let fa = s.value(.costFalseAlarmRate).map { direction($0, unit: String(localized: "Prozentpunkte"), rounded: nil) } ?? "–"
            return String(localized: "Teil mit Ringen verglichen mit dem Teil ohne Ringe: Median \(rt), Anteil der Fehlreaktionen \(fa). Das beschreibt nur diese Reihenfolge, keine feste Eigenschaft.")
        case .responseControl:
            let n = Int(s.value(.cleanCommissionCount) ?? 0)
            let of = s.metric(.cleanCommissionCount)?.outOf ?? 0
            return String(localized: "Im Teil ohne Ringe wurde bei \(n) von \(of) Dreien getippt. Die Antworttendenz zeigt die Richtung: negativere Werte = eher tippen, positivere = eher zurückhalten. Die Richtung selbst ist keine Bewertung.")
        case .focusRecovery:
            if rawOnly {
                let events = Int(s.value(.recoveryEventsCount) ?? 0)
                return String(localized: "Für eine Aussage, wie schnell sich die Leistung nach einer Unterbrechung stabilisiert, reichen \(events) Ereignisse nicht aus. Die Werte werden nur gespeichert.")
            }
            return String(localized: "Erste Reaktionen nach den Zwischenfragen, unverändert gespeichert. Daraus wird kein eigener Wert abgeleitet.")
        }
    }

    static func sufficiency(_ s: SubdimensionAnalysis) -> String? {
        let reasons = s.sufficiencyReasons.map(\.displayText).joined(separator: ", ")
        switch s.dataSufficiency {
        case .sufficient: return nil
        case .limited: return String(localized: "Datengrundlage begrenzt") + (reasons.isEmpty ? "" : ": \(reasons)")
        case .insufficient: return String(localized: "Datengrundlage nicht ausreichend") + (reasons.isEmpty ? "" : ": \(reasons)")
        }
    }

    static func baseline(_ c: SustainedAttentionComparison) -> String {
        switch c.mode {
        case .notComparable:
            String(localized: "Diese Session wird nicht mit deinem Verlauf verglichen (z. B. andere Konfiguration, unterbrochen oder nicht abgeschlossen).")
        case .singleSession:
            String(localized: "Erste vergleichbare Session: Es wird nur diese Session beschrieben. Vergleiche entstehen mit deinen eigenen späteren Sessions.")
        case .change:
            String(localized: "\(c.series.count) vergleichbare Sessions: Zum Vergleich wird nur die vorherige gezeigt. Für einen Verlauf sind mindestens \(DrillHistory.minimumSessionsForTrend) nötig.")
        case .trendAvailable:
            String(localized: "\(c.series.count) vergleichbare Sessions: Gezeigt wird die Spannweite deiner eigenen Werte. Keine Bewertung der Veränderung.")
        }
    }

    /// Only for subdimensions with a compared metric and enough data; intra-individual only.
    static func comparisonLine(_ s: SubdimensionAnalysis, _ c: SustainedAttentionComparison) -> String? {
        guard s.dataSufficiency != .insufficient, let key = SustainedAttentionComparison.comparedMetric(s.subdimension),
              let current = s.value(key) else { return nil }
        let values = c.series.compactMap { $0.subdimension(s.subdimension)?.value(key) }
        switch c.mode {
        case .notComparable, .singleSession:
            return nil
        case .change:
            guard let previous = c.previous?.subdimension(s.subdimension)?.value(key) else { return nil }
            let relation = abs(current - previous) < 1e-9 ? String(localized: "gleich")
                : (current > previous ? String(localized: "jetzt höher") : String(localized: "jetzt niedriger"))
            return String(localized: "Vorherige vergleichbare Session: \(format(key, previous)) (\(relation))")
        case .trendAvailable:
            guard let lo = values.min(), let hi = values.max() else { return nil }
            return String(localized: "Deine \(values.count) vergleichbaren Sessions: \(format(key, lo)) bis \(format(key, hi))")
        }
    }

    // MARK: Formatting

    static func format(_ key: SubdimensionMetricKey, _ v: Double) -> String {
        switch key {
        case .cleanRTCoefficientOfVariation, .cleanLapseRate, .cleanFalseAlarmRate: pct(v)
        case .medianRTChangeLateVsEarlyMs: signedMs(v)
        default: num(v)
        }
    }

    private static func tendency(_ c: Double) -> String {
        c < 0 ? String(localized: "eher tippen") : c > 0 ? String(localized: "eher zurückhalten") : String(localized: "ausgeglichen")
    }

    private static func direction(_ v: Double, unit: String, rounded: Int?) -> String {
        let amount = rounded.map(String.init) ?? (abs(v) * 100).formatted(.number.precision(.fractionLength(1)))
        if abs(v) < 1e-9 { return String(localized: "unverändert") }
        return v > 0 ? String(localized: "\(amount) \(unit) höher") : String(localized: "\(amount) \(unit) niedriger")
    }

    static func pct(_ v: Double?) -> String { v.map { $0.formatted(.percent.precision(.fractionLength(1))) } ?? "–" }
    static func ms(_ v: Double?) -> String { v.map { "\(Int($0.rounded())) ms" } ?? "–" }
    static func num(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(2))) }
    static func int(_ v: Double?) -> String { v.map { "\(Int($0.rounded()))" } ?? "–" }
    static func count(_ m: SubdimensionMetric?) -> String {
        guard let m, let v = m.value else { return "–" }
        return m.outOf.map { "\(Int(v.rounded())) von \($0)" } ?? "\(Int(v.rounded()))"
    }
    static func signedMs(_ v: Double?) -> String { v.map { ($0 >= 0 ? "+" : "−") + "\(Int(abs($0).rounded())) ms" } ?? "–" }
    static func signedInt(_ v: Double?) -> String { v.map { ($0 >= 0 ? "+" : "−") + "\(Int(abs($0).rounded()))" } ?? "–" }
    static func signedNum(_ v: Double?) -> String { v.map { ($0 >= 0 ? "+" : "−") + num(abs($0)) } ?? "–" }
    static func signedPoints(_ v: Double?) -> String {
        v.map { ($0 >= 0 ? "+" : "−") + (abs($0) * 100).formatted(.number.precision(.fractionLength(1))) + " %-Pkt." } ?? "–"
    }
}
