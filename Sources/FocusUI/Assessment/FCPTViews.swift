import SwiftUI
import FocusCore

/// German labels for thought-probe answers. Neutral wording, no judgement.
extension ThoughtProbeAnswer {
    var displayName: String {
        switch self {
        case .onTask: String(localized: "Voll bei der Aufgabe")
        case .taskRelatedThoughts: String(localized: "Gedanken zur Aufgabe (z. B. wie es läuft)")
        case .mindWandering: String(localized: "Mit den Gedanken woanders")
        case .externalDistraction: String(localized: "Von etwas um mich herum abgelenkt")
        case .mindBlank: String(localized: "Gedanklich leer")
        }
    }
}

#if canImport(UIKit)
/// Thought probe between trials. Interrupts the task on purpose; the answer is stored, the probe is not a trial.
struct ThoughtProbeView: View {
    let controller: TrialDrillController

    var body: some View {
        List {
            Section {
                ForEach(ThoughtProbeAnswer.allCases, id: \.self) { answer in
                    Button(answer.displayName) { controller.answerThoughtProbe(answer) }
                }
            } header: {
                Text("Wo war deine Aufmerksamkeit gerade eben?")
                    .font(.headline).foregroundStyle(.primary).textCase(nil)
            } footer: {
                Text("Kurze Unterbrechung. Nach deiner Antwort geht die Aufgabe direkt weiter – Ziffern antippen, bei 3 nicht.")
            }
        }
        .navigationTitle("Kurze Frage")
        .navigationBarBackButtonHidden()
    }
}

/// Short self-report after the last trial (all optional).
struct AssessmentReportView: View {
    let controller: TrialDrillController
    @State private var effort: Int?
    @State private var mindWandering: Int?
    @State private var interference: Int?

    var body: some View {
        List {
            question("Wie anstrengend war die Aufgabe?", low: "sehr leicht", high: "sehr anstrengend", value: $effort)
            question("Wie oft warst du gedanklich woanders?", low: "nie", high: "sehr oft", value: $mindWandering)
            question("Wie störend waren die Ringe am Rand?", low: "gar nicht", high: "sehr störend", value: $interference)
            Section {
                Button("Ergebnis anzeigen") {
                    controller.submitAssessmentReport(try? AssessmentSelfReport(
                        effort: effort, mindWanderingFrequency: mindWandering, distractorInterference: interference))
                }
            } footer: {
                Text("Alle Fragen sind optional.")
            }
        }
        .navigationTitle("Kurze Rückmeldung")
        .navigationBarBackButtonHidden()
    }

    private func question(_ text: String, low: String, high: String, value: Binding<Int?>) -> some View {
        Section {
            Picker(text, selection: value) {
                ForEach(Array(AssessmentSelfReport.scale), id: \.self) { Text("\($0)").tag(Optional($0)) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            HStack {
                Text(low)
                Spacer()
                Text(high)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        } header: {
            Text(text).font(.subheadline).foregroundStyle(.primary).textCase(nil)
        }
    }
}
#endif

/// F-CPT result sections. Descriptive only: no score, no norms, no diagnosis, no "good/bad".
struct FCPTResultSections: View {
    let analysis: FCPTAnalysis
    let session: SessionRecord

    var body: some View {
        overall
        stability
        errors
        conditions
        probes
        timeOnTask
    }

    private var overall: some View {
        let m = analysis.overall
        return Section {
            LabeledContent("Genauigkeit", value: m.accuracy.map(pct) ?? "–")
            LabeledContent("Median-Reaktionszeit", value: m.reactionTime.map { ms($0.medianMs) } ?? "–")
            LabeledContent("d′", value: m.signalDetection.map { num($0.dPrime) } ?? "–")
            LabeledContent("Gültige Durchgänge", value: "\(m.counts.valid)")
        } header: {
            Text("Gesamtleistung (beide Teile)")
        } footer: {
            Text("Beide Teile zusammen, ohne Übung. d′ beschreibt, wie gut Ziffern zum Tippen und die 3 auseinandergehalten wurden.")
        }
    }

    private var stability: some View {
        let rt = analysis.overall.reactionTime
        return Section {
            LabeledContent("Variationskoeffizient", value: rt?.coefficientOfVariation.map(pct) ?? "–")
            LabeledContent("Standardabweichung", value: rt?.sdMs.map(ms) ?? "–")
            LabeledContent("Interquartilsabstand", value: rt.map { ms($0.iqrMs) } ?? "–")
            LabeledContent("Langsamste 10 % (p90 / p95)", value: "\(rt?.p90Ms.map(ms) ?? "–") / \(rt?.p95Ms.map(ms) ?? "–")")
            if let l = analysis.overall.lapses {
                LabeledContent("Deutlich verzögert oder ausgelassen", value: "\(l.count)\(l.rate.map { " · \(pct($0))" } ?? "")")
            }
        } header: {
            Text("Streuung (beide Teile)")
        } footer: {
            Text("Nur Treffer zählen zur Reaktionszeit. Verzögert: vorläufige, nicht-klinische Schwelle max(500 ms, Median + 2,5 × MAD).")
        }
    }

    private var errors: some View {
        let c = analysis.overall.counts
        return Section {
            LabeledContent("Auslassungen", value: "\(c.omissions) von \(c.targets)")
            LabeledContent("Fehlreaktionen (auf 3 getippt)", value: "\(c.commissions) von \(c.nonTargets)")
            LabeledContent("Vorzeitige Reaktionen", value: "\(c.prematureResponses)")
            if let sdt = analysis.overall.signalDetection {
                LabeledContent("Antworttendenz", value: criterionText(sdt.criterion))
            }
        } header: {
            Text("Fehler")
        }
    }

    private var conditions: some View {
        let c = analysis.clean, d = analysis.distractor, cost = analysis.distractorCost
        return Section {
            row("Genauigkeit", pctOrDash(c.accuracy), pctOrDash(d.accuracy), cost.accuracy.map { signedPct($0) })
            row("Median-RT", c.reactionTime.map { ms($0.medianMs) } ?? "–", d.reactionTime.map { ms($0.medianMs) } ?? "–",
                cost.medianRTMs.map(signedMs))
            row("Variationskoeffizient", pctOrDash(c.reactionTime?.coefficientOfVariation),
                pctOrDash(d.reactionTime?.coefficientOfVariation), cost.coefficientOfVariation.map { signedPct($0) })
            row("Auslassungen", "\(c.counts.omissions)", "\(d.counts.omissions)", cost.omissionRate.map { signedPct($0) })
            row("Fehlreaktionen", "\(c.counts.commissions)", "\(d.counts.commissions)", cost.commissionRate.map { signedPct($0) })
            row("d′", c.signalDetection.map { num($0.dPrime) } ?? "–", d.signalDetection.map { num($0.dPrime) } ?? "–",
                cost.dPrime.map { ($0 >= 0 ? "+" : "−") + num(abs($0)) })
        } header: {
            Text("Ohne vs. mit Ringen am Rand")
        } footer: {
            Text("Werte: ohne · mit · Unterschied (mit − ohne; bei Auslassungen und Fehlreaktionen als Anteil). Der Teil mit Ringen kam immer als zweiter, Unterschiede können auch Ermüdung oder Übung enthalten. Keine Bewertung.")
        }
    }

    private var probes: some View {
        let p = analysis.probes
        return Section {
            if p.answered > 0 {
                LabeledContent("Nicht voll bei der Aufgabe", value: "\(p.notFullyOnTask) von \(p.answered)")
                ForEach(ThoughtProbeAnswer.allCases, id: \.self) { answer in
                    if let n = p.counts[answer], n > 0 {
                        LabeledContent(answer.displayName, value: "\(n)")
                    }
                }
            } else {
                Text("Keine Fragen beantwortet.").foregroundStyle(.secondary)
            }
            if let report = session.assessment?.selfReport {
                if let v = report.effort { LabeledContent("Anstrengung", value: "\(v) / 5") }
                if let v = report.mindWanderingFrequency { LabeledContent("Gedanklich woanders", value: "\(v) / 5") }
                if let v = report.distractorInterference { LabeledContent("Ringe am Rand störend", value: "\(v) / 5") }
            }
        } header: {
            Text("Aufmerksamkeit (Selbstauskunft)")
        } footer: {
            Text("Deine Antworten auf die kurzen Zwischenfragen und am Ende, unverändert gespeichert.")
        }
    }

    private var timeOnTask: some View {
        Section {
            ForEach(Array(analysis.cleanTimeOnTask.segments.enumerated()), id: \.offset) { i, s in
                LabeledContent(s.position.displayName) {
                    let median = s.reactionTime.map { ms($0.medianMs) } ?? "–"
                    let cv = s.reactionTime?.coefficientOfVariation.map(pct) ?? "–"
                    let d = analysis.cleanSegmentDPrime[safe: i].flatMap { $0 }.map(num) ?? "–"
                    Text("\(median) · \(cv) · \(s.omissions) · \(s.commissions ?? 0) · \(d)").monospacedDigit()
                }
            }
        } header: {
            Text("Verlauf über Zeit (Teil ohne Ringe)")
        } footer: {
            Text("Drei gleich große Abschnitte: Median · Variationskoeffizient · Auslassungen · Fehlreaktionen · d′ (nur bei mind. \(FCPTAnalysis.minimumNoGoTrialsForSegmentDPrime) Dreien im Abschnitt). Beschreibend, keine Ermüdungsbewertung.")
        }
    }

    private func row(_ title: String, _ clean: String, _ distractor: String, _ delta: String?) -> some View {
        LabeledContent(title) {
            Text("\(clean) · \(distractor) · \(delta ?? "–")").monospacedDigit()
        }
    }

    private func criterionText(_ c: Double) -> String {
        c < 0 ? "\(num(c)) · eher tippen" : c > 0 ? "\(num(c)) · eher zurückhalten" : "\(num(c)) · ausgeglichen"
    }

    private func pct(_ v: Double) -> String { v.formatted(.percent.precision(.fractionLength(1))) }
    private func pctOrDash(_ v: Double?) -> String { v.map(pct) ?? "–" }
    private func signedPct(_ v: Double) -> String { (v >= 0 ? "+" : "−") + (abs(v) * 100).formatted(.number.precision(.fractionLength(1))) + " %-Pkt." }
    private func ms(_ v: Double) -> String { "\(Int(v.rounded())) ms" }
    private func signedMs(_ v: Double) -> String { (v >= 0 ? "+" : "−") + "\(Int(abs(v).rounded())) ms" }
    private func num(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(2))) }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
