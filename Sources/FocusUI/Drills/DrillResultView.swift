import SwiftUI
import FocusCore

/// Neutral, behavioral results. No norms, no composite score, no neuro claims.
struct DrillResultView: View {
    let session: SessionRecord
    let drill: DrillDefinition?
    /// DEBUG: frame statistics of the run just finished (frames are not persisted).
    var liveFrames: FrameStatistics?
    var saveError: String?
    /// Shown right after a session (link to the drill's history).
    var showsHistoryLink = false

    var body: some View {
        List {
            if let saveError {
                Section("Speichern") { Text(saveError).foregroundStyle(.red) }
            }
            if let analysis = session.analysis, let assessment = analysis.assessment {
                quality(analysis.quality)
                SustainedAttentionProfileSections(session: session)
                FCPTResultSections(analysis: assessment, session: session)
                timing(analysis.metrics.timing)
            } else if let analysis = session.analysis {
                quality(analysis.quality)
                if analysis.metrics.counts.nonTargets > 0 {
                    goNoGoOutcomes(analysis.metrics)
                    if let sdt = analysis.metrics.signalDetection { discrimination(sdt) }
                }
                if let rt = analysis.metrics.reactionTime {
                    reactionTime(rt)
                    stability(rt)
                }
                errors(analysis.metrics.counts)
                if let lapses = analysis.metrics.lapses { slowResponses(lapses) }
                timeOnTask(analysis.timeOnTask)
                timing(analysis.metrics.timing)
            } else {
                Section { Text("Für diese Session liegt keine Auswertung vor.").foregroundStyle(.secondary) }
            }
            if let primer = session.primer {
                primerSection(primer)
            }
            if let readiness = session.readiness {
                readinessSection(readiness)
            }
            if session.analysis != nil {
                Section {
                    Text("Reaktionszeiten sind vorläufig: gemessene Touch-Zeit minus geschätzter Darstellungszeitpunkt. Das Timing wurde bisher auf einem 120-Hz-iPhone geprüft; weitere Geräteklassen folgen. Vergleiche vor allem mit deinen eigenen früheren Sessions auf demselben Gerät.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            if showsHistoryLink, let drillId = session.drill?.drillId {
                Section {
                    NavigationLink("Verlauf anzeigen", value: AppRoute.drillHistory(drillId))
                }
            }
            #if DEBUG
            Section("Entwicklung") {
                NavigationLink("Entwickler-Details") {
                    DrillDebugView(session: session, frames: liveFrames)
                }
            }
            #endif
        }
        .navigationTitle(drill?.name ?? "Ergebnis")
    }

    private func quality(_ q: DataQualityAssessment) -> some View {
        Section {
            LabeledContent("Datenqualität", value: q.status.displayName)
            ForEach(q.reasons, id: \.self) { reason in
                Text(reason.displayName).font(.footnote).foregroundStyle(.secondary)
            }
            LabeledContent("Gültige Durchgänge", value: "\(q.validScoredTrials) / \(q.scoredTrials)")
        }
    }

    private var isGoNoGo: Bool { (session.analysis?.metrics.counts.nonTargets ?? 0) > 0 }

    private func goNoGoOutcomes(_ m: TrialMetrics) -> some View {
        let c = m.counts
        return Section {
            LabeledContent("Treffer", value: "\(c.hits) von \(c.targets)\(m.hitRate.map { " · \(pct($0))" } ?? "")")
            LabeledContent("Auslassungen", value: "\(c.omissions)")
            LabeledContent("Fehlreaktionen", value: "\(c.commissions) von \(c.nonTargets)\(m.falseAlarmRate.map { " · \(pct($0))" } ?? "")")
            LabeledContent("Korrekt zurückgehalten", value: "\(c.correctRejections)")
            LabeledContent("Genauigkeit", value: m.accuracy.map { pct($0) } ?? "–")
        } header: {
            Text("Treffer & Fehlreaktionen")
        } footer: {
            Text("Treffer: auf Kreise getippt. Fehlreaktionen: auf Dreiecke getippt.")
        }
    }

    private func discrimination(_ s: SignalDetectionSummary) -> some View {
        Section {
            LabeledContent("d′", value: s.dPrime.formatted(.number.precision(.fractionLength(2))))
            LabeledContent("Antworttendenz", value: criterionText(s.criterion))
        } header: {
            Text("Unterscheidung")
        } footer: {
            Text("d′ beschreibt, wie gut Kreise und Dreiecke auseinandergehalten wurden (höher = deutlicher). Die Antworttendenz zeigt, ob eher getippt oder eher zurückgehalten wurde. Berechnet mit loglinearer Korrektur; keine Normwerte.")
        }
    }

    private func criterionText(_ c: Double) -> String {
        let value = c.formatted(.number.precision(.fractionLength(2)))
        if c < 0 { return "\(value) · eher tippen" }
        if c > 0 { return "\(value) · eher zurückhalten" }
        return "\(value) · ausgeglichen"
    }

    private func reactionTime(_ rt: ReactionTimeSummary) -> some View {
        Section(isGoNoGo ? "Reaktionszeit (Treffer)" : "Reaktionszeit") {
            LabeledContent("Median", value: ms(rt.medianMs))
            LabeledContent("Mittelwert", value: ms(rt.meanMs))
            LabeledContent("Schnellste / langsamste", value: "\(ms(rt.minMs)) / \(ms(rt.maxMs))")
        }
    }

    private func stability(_ rt: ReactionTimeSummary) -> some View {
        Section {
            LabeledContent("Standardabweichung", value: rt.sdMs.map(ms) ?? "–")
            LabeledContent("Variationskoeffizient", value: rt.coefficientOfVariation.map { pct($0) } ?? "–")
            LabeledContent("Interquartilsabstand", value: ms(rt.iqrMs))
        } header: {
            Text("Reaktionsstabilität")
        } footer: {
            Text("Kleinere Werte bedeuten gleichmäßigere Reaktionen.")
        }
    }

    private func errors(_ c: OutcomeCounts) -> some View {
        Section(isGoNoGo ? "Vorzeitige & ungültige" : "Auslassungen & vorzeitige Reaktionen") {
            if !isGoNoGo { LabeledContent("Auslassungen", value: "\(c.omissions)") }
            LabeledContent("Vorzeitige Reaktionen", value: "\(c.prematureResponses)")
            LabeledContent("Ungültige Durchgänge", value: "\(c.invalid)")
        }
    }

    private func slowResponses(_ l: LapseSummary) -> some View {
        Section {
            LabeledContent("Anzahl", value: "\(l.count)")
            LabeledContent("Anteil", value: l.rate.map { pct($0) } ?? "–")
            LabeledContent("Schwelle", value: ms(l.thresholdMs))
        } header: {
            Text("Deutlich verzögerte oder ausgelassene Reaktionen")
        } footer: {
            Text("Vorläufige, nicht-klinische Schwelle: max(500 ms, Median + 2,5 × MAD) dieser Session. Auslassungen zählen mit.")
        }
    }

    private func timeOnTask(_ t: TimeOnTaskAnalysis) -> some View {
        Section {
            ForEach(t.segments, id: \.position) { s in
                LabeledContent(s.position.displayName) {
                    Text(segmentSummary(s)).monospacedDigit()
                }
            }
            if let change = t.medianRTChangeLateVsEarlyMs {
                LabeledContent("Median Ende − Anfang", value: signedMs(change))
            }
        } header: {
            Text("Fokus über Zeit")
        } footer: {
            Text(isGoNoGo
                 ? "Hauptteil in drei gleich große Abschnitte geteilt: Median-Reaktionszeit · Variationskoeffizient · Auslassungen · Fehlreaktionen. Beschreibend, keine Ermüdungsbewertung."
                 : "Hauptteil in drei gleich große Abschnitte geteilt: Median-Reaktionszeit · Variationskoeffizient · Auslassungen. Beschreibend, keine Ermüdungsbewertung.")
        }
    }

    private func timing(_ t: TimingQuality) -> some View {
        Section {
            LabeledContent("Bildrate", value: refreshRateText)
            LabeledContent("Dargestellte Reize", value: "\(t.presentedOnsets)")
            LabeledContent("Mehr als 1 Frame vom Plan", value: t.onsetsLaterThanOneFrame.map(String.init) ?? "–")
            LabeledContent("Verspätete Darstellungs-Callbacks", value: "\(t.lateCallbackPresentations)")
        } header: {
            Text("Timing")
        } footer: {
            Text("Geschätzte Anzeigezeit der Reize im Vergleich zum Plan. Der tatsächliche Zeitpunkt, zu dem die Pixel leuchten, wird nicht gemessen.")
        }
    }

    private var refreshRateText: String {
        if let observed = session.device.observedRefreshRateHz {
            return "\(Int(observed.rounded())) Hz (beobachtet)"
        }
        if let max = session.device.displayRefreshRateHz {
            return "max. \(max) Hz (nicht beobachtet)"
        }
        return "–"
    }

    private func primerSection(_ link: PrimerLink) -> some View {
        Section {
            Text(PrimerTexts.summary(link).replacingOccurrences(of: "Primer: ", with: ""))
            if let ease = link.selfReport?.easeOfHoldingGaze {
                LabeledContent("Fixation subjektiv", value: "\(ease) / 5")
            }
        } header: {
            Text("Vorbereitung")
        } footer: {
            Text("Nur zur Information. Ob ein Primer einen Unterschied macht, lässt sich erst über mehrere Sessions mit und ohne Primer beurteilen.")
        }
    }

    private func readinessSection(_ r: ReadinessResponse) -> some View {
        Section {
            ForEach(r.answers, id: \.item) { answer in
                let texts = ReadinessTexts.forItem(answer.item)
                LabeledContent(texts.label, value: "\(answer.value) von 5")
            }
        } header: {
            Text("Zustand vor der Session")
        } footer: {
            Text("Deine eigene Einschätzung, unverändert gespeichert. Kein Score.")
        }
    }

    private func segmentSummary(_ s: TimeOnTaskSegment) -> String {
        let median = s.reactionTime.map { ms($0.medianMs) } ?? "–"
        let cv = s.reactionTime?.coefficientOfVariation.map { pct($0) } ?? "–"
        if isGoNoGo { return "\(median) · \(cv) · \(s.omissions) · \(s.commissions.map(String.init) ?? "–")" }
        return "\(median) · \(cv) · \(s.omissions)"
    }

    private func ms(_ v: Double) -> String { "\(Int(v.rounded())) ms" }
    private func signedMs(_ v: Double) -> String { (v >= 0 ? "+" : "−") + "\(Int(abs(v).rounded())) ms" }
    private func pct(_ v: Double) -> String { v.formatted(.percent.precision(.fractionLength(1))) }
}

#if DEBUG
/// Raw timestamps, classification, estimates and metric inputs — developers only.
struct DrillDebugView: View {
    let session: SessionRecord
    let frames: FrameStatistics?

    var body: some View {
        List {
            Section("Session") {
                LabeledContent("ID", value: String(session.id.uuidString.prefix(8)))
                LabeledContent("Status", value: session.phase.rawValue)
                LabeledContent("Schema", value: "v\(session.schemaVersion)")
                LabeledContent("Gerät", value: "\(session.device.model)\(session.device.isSimulator ? " (Simulator)" : "")")
                LabeledContent("Eingabe", value: session.device.inputMethod.rawValue)
                LabeledContent("Bildrate max / beobachtet", value: "\(session.device.displayRefreshRateHz.map(String.init) ?? "–") / \(session.device.observedRefreshRateHz.map { f($0) } ?? "–") Hz")
                if let env = session.environment {
                    LabeledContent("Build / Timing", value: "\(env.buildConfiguration) · v\(env.timingArchitectureVersion)")
                    LabeledContent("Energiesparen / Thermik", value: "\(env.lowPowerModeAtStart ? "an" : "aus") · \(env.thermalStateAtStart.rawValue) → \(env.thermalStateAtEnd?.rawValue ?? "–")")
                }
                LabeledContent("Seed", value: session.drill?.stimulusSeed.map(String.init) ?? "–")
                LabeledContent("Lifecycle", value: session.lifecycle.events.map(\.phase.rawValue).joined(separator: " → "))
            }
            if let a = session.analysis {
                Section("Lapse-Schwelle (vorläufig)") {
                    if let l = a.metrics.lapses {
                        LabeledContent("Strategie", value: "\(l.strategy)")
                        LabeledContent("Median / MAD", value: "\(f(l.basisMedianMs)) / \(f(l.basisMadMs)) ms")
                        LabeledContent("Schwelle", value: "\(f(l.thresholdMs)) ms (n=\(l.basisCount))")
                    }
                }
                Section("Metriken (Definitionen v\(a.metricDefinitionsVersion))") {
                    if let rt = a.metrics.reactionTime {
                        LabeledContent("n RT", value: "\(rt.count)")
                        LabeledContent("Median / Mittel / SD", value: "\(f(rt.medianMs)) / \(f(rt.meanMs)) / \(f(rt.sdMs))")
                        LabeledContent("CV / IQR / MAD", value: "\(f(rt.coefficientOfVariation, 4)) / \(f(rt.iqrMs)) / \(f(rt.madMs))")
                    }
                    LabeledContent("Steigung ms/min", value: f(a.timeOnTask.rtSlopeMsPerMinute))
                    LabeledContent("Counts", value: "valid \(a.metrics.counts.valid) · inv \(a.metrics.counts.invalid) · prac \(a.metrics.counts.practice)")
                }
                Section("Timing-Qualität") {
                    LabeledContent("Status", value: a.quality.status.rawValue)
                    LabeledContent("Gründe", value: a.quality.reasons.map(\.rawValue).joined(separator: ", "))
                    LabeledContent("Späte Callbacks", value: "\(a.quality.lateCallbackPresentations) / \(a.quality.presentedTrials)")
                    LabeledContent("> 1 Frame", value: "\(a.quality.onsetsBeyondOneFrame)")
                    LabeledContent("Onset-Fehler Mittel / p95", value: "\(f(a.metrics.timing.meanOnsetErrorMs)) / \(f(a.metrics.timing.p95OnsetErrorMs)) ms")
                }
            }
            if let frames {
                Section("Frames (nur Live-Lauf, nicht gespeichert)") {
                    LabeledContent("Beobachtete Rate", value: "\(f(frames.observedRefreshHz, 1)) Hz")
                    LabeledContent("Intervall Median / SD", value: "\(f(frames.interval?.median)) / \(f(frames.interval?.sd)) ms")
                    LabeledContent("Verpasste Frames", value: "\(frames.droppedFrames)")
                    LabeledContent("Callback-Latenz p99", value: "\(f(frames.callbackLatency?.p99)) ms")
                }
            }
            Section("Trials (Rohdaten)") {
                ForEach(session.trials, id: \.trialIndex) { t in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("#\(t.trialIndex) · B\(t.block)\(t.isPractice ? " · Übung" : "") · \(t.outcome.rawValue)\(t.invalidReason.map { " (\($0.rawValue))" } ?? "")")
                            .font(.footnote.weight(.semibold))
                        Text("geplant \(f(t.plannedStimulusOnsetMs)) · geschätzt \(f(t.estimatedStimulusOnsetMs)) · Δ \(f(t.estimatedOnsetErrorMs))")
                        Text("Methode \(t.onsetPresentation?.estimateMethod.rawValue ?? "–") · Callback nach Target: \(t.onsetCallbackAfterTarget.map { $0 ? "ja" : "nein" } ?? "–")")
                        Text("ISI \(f(t.plannedForeperiodMs)) · Antwort \(f(t.responseTimestampMs)) · RT \(f(t.reactionTimeMs))")
                        Text("roh \(t.rawResponseTimestampsMs.map { f($0) }.joined(separator: ", ")) · vorzeitig \(t.prematureResponseCount) · extra \(t.extraResponseCount) · vor Start \(t.responsesBeforeTrialStartCount)")
                    }
                    .font(.caption2.monospacedDigit())
                }
            }
        }
        .navigationTitle("Entwickler-Details")
    }

    private func f(_ v: Double?, _ digits: Int = 1) -> String {
        v.map { $0.formatted(.number.precision(.fractionLength(digits))) } ?? "–"
    }
}
#endif
