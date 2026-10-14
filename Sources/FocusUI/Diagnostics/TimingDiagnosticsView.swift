#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

/// DEBUG-only screen: runs dummy trials through the production timing path and reports
/// how far the estimated presentation time deviates from the plan.
struct TimingDiagnosticsView: View {
    @State private var controller = TimingDiagnosticsController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if controller.phase == .running {
                runningView
            } else {
                setupAndResults
            }
        }
        .navigationTitle("Timing-Diagnose")
        .navigationBarBackButtonHidden(controller.phase == .running)
        .onAppear { controller.startAutorunIfRequested() }
        .onChange(of: scenePhase) { _, newPhase in
            controller.scenePhaseChanged(isActive: newPhase == .active)
        }
    }

    // MARK: Running

    private var runningView: some View {
        VStack(spacing: 0) {
            // Updated only on trial completion / every 60 frames — not per frame.
            HStack {
                Text("Trial \(controller.completedTrials)/\(controller.totalTrials)")
                Spacer()
                Text(controller.liveRefreshHz.map { "\(fmt($0, 1)) Hz" } ?? "– Hz")
                Spacer()
                Text("Δ \(controller.lastOnsetErrorMs.map { fmt($0) } ?? "–") ms")
            }
            .font(.footnote.monospacedDigit())
            .foregroundStyle(.secondary)
            .padding(.horizontal)
            .padding(.vertical, 8)

            StimulusCanvas(view: controller.canvas)
                .onAppear { controller.beginRun() }

            Button("Abbrechen", role: .cancel) { controller.cancel() }
                .padding()
        }
    }

    // MARK: Setup + results

    private var setupAndResults: some View {
        Form {
            Section {
                Text("Prüft die Abweichung zwischen geplantem und geschätztem Darstellungszeitpunkt. Keine Labor-Genauigkeit. Simulator-Werte sagen nichts über echte Geräte aus.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Konfiguration") {
                Stepper("Trials: \(controller.configuration.trialCount)",
                        value: $controller.configuration.trialCount, in: 10...1_000, step: 10)
                Stepper("Foreperiod min: \(Int(controller.configuration.minForeperiodMs)) ms",
                        value: $controller.configuration.minForeperiodMs, in: 100...controller.configuration.maxForeperiodMs, step: 50)
                Stepper("Foreperiod max: \(Int(controller.configuration.maxForeperiodMs)) ms",
                        value: $controller.configuration.maxForeperiodMs, in: controller.configuration.minForeperiodMs...5_000, step: 50)
                Stepper("Reizdauer: \(Int(controller.configuration.stimulusDurationMs)) ms",
                        value: $controller.configuration.stimulusDurationMs, in: 50...controller.configuration.responseWindowMs, step: 50)
                Stepper("Fenster: \(Int(controller.configuration.responseWindowMs)) ms",
                        value: $controller.configuration.responseWindowMs, in: max(150, controller.configuration.stimulusDurationMs)...2_000, step: 50)
                Toggle("Fester Seed (reproduzierbar)", isOn: $controller.useFixedSeed)
                LabeledContent("Seed", value: "\(controller.configuration.seed)")
            }

            Section {
                Button("Diagnose starten") { controller.requestStart() }
            } footer: {
                Text("Antippen während des Laufs ist optional; Touches werden mit Zeitstempel erfasst.")
            }

            if case .failed(let message) = controller.phase {
                Section("Fehler") { Text(message).foregroundStyle(.red) }
            }

            if let summary = controller.summary, let run = controller.lastRun {
                resultSections(summary, run: run)
            }
        }
    }

    @ViewBuilder
    private func resultSections(_ s: TimingDiagnosticSummary, run: TimingDiagnosticRun) -> some View {
        Section("Lauf") {
            LabeledContent("Umgebung", value: run.isSimulator ? "Simulator" : "Gerät")
            LabeledContent("Gerät", value: run.device.model)
            LabeledContent("iOS", value: run.device.osVersion)
            if let env = run.environment {
                LabeledContent("Build", value: "\(env.buildConfiguration) \(env.appVersion) (\(env.appBuild)) · Timing v\(env.timingArchitectureVersion)")
                LabeledContent("Energiesparmodus", value: "\(env.lowPowerModeAtStart ? "an" : "aus") → \(env.lowPowerModeAtEnd.map { $0 ? "an" : "aus" } ?? "–")")
                LabeledContent("Thermik", value: "\(env.thermalStateAtStart.rawValue) → \(env.thermalStateAtEnd?.rawValue ?? "–")")
            }
            LabeledContent("max. FPS (Display)", value: run.maximumFramesPerSecond.map(String.init) ?? "–")
            LabeledContent("Trials dargestellt", value: "\(s.presentedTrials) / \(run.configuration.trialCount)")
            LabeledContent("Ungültig", value: "\(s.invalidTrials)")
            LabeledContent("Unterbrechungen", value: "\(s.interruptions)")
            LabeledContent("Touches", value: "\(s.responses)")
            LabeledContent("Dauer", value: s.runDurationMs.map { "\(fmt($0 / 1000, 1)) s" } ?? "–")
        }

        if let e = s.onsetError {
            Section {
                distribution(e)
                if let frame = s.referenceFrameMs {
                    LabeledContent("Referenz-Frame", value: "\(fmt(frame)) ms")
                    LabeledContent("innerhalb ±1 Frame", value: "\(s.onsetsWithinOneFrame ?? 0)")
                    LabeledContent("> 1 Frame verspätet", value: "\(s.onsetsLaterThanOneFrame ?? 0)")
                    LabeledContent("> 2 Frames verspätet", value: "\(s.onsetsLaterThanTwoFrames ?? 0)")
                }
            } header: {
                Text("Onset-Fehler: geschätzt − geplant (ms)")
            } footer: {
                Text("Geschätzt = targetTimestamp des Frames mit der Layer-Änderung; lief der Callback danach, der nächste Frame-Takt. Eine Schätzung – kein gemessener Pixel-Onset.")
            }
        }

        Section {
            LabeledContent("Callback nach targetTimestamp", value: "\(s.lateCallbackPresentations) / \(s.presentedTrials)")
            if let lead = s.presentationCallbackLead {
                LabeledContent("Vorlauf Median / Min", value: "\(fmt(lead.median)) / \(fmt(lead.min)) ms")
            }
            if let predicted = s.predictedOnsetError {
                LabeledContent("Vorhergesagt − geplant Median", value: "\(fmt(predicted.median)) ms")
                LabeledContent("Vorhergesagt − geplant Min / Max", value: "\(fmt(predicted.min)) / \(fmt(predicted.max)) ms")
            }
            ForEach(s.estimateMethods.sorted(by: { $0.key < $1.key }), id: \.key) { method, count in
                LabeledContent("Methode \(method)", value: "\(count)")
            }
        } header: {
            Text("Darstellungs-Callbacks (gemessen)")
        } footer: {
            Text("Vorlauf = targetTimestamp − Callback-Zeitpunkt vor der Layer-Änderung. Negativ = Callback lief erst nach der vorhergesagten Anzeigezeit.")
        }

        Section("Frames") {
            LabeledContent("Beobachtete Rate", value: s.observedRefreshHz.map { "\(fmt($0, 1)) Hz" } ?? "–")
            if let f = s.frameInterval {
                LabeledContent("Intervall Median", value: "\(fmt(f.median)) ms")
                LabeledContent("Intervall SD", value: f.sd.map { "\(fmt($0)) ms" } ?? "–")
                LabeledContent("Intervall p99 / max", value: "\(fmt(f.p99)) / \(fmt(f.max)) ms")
            }
            LabeledContent("Verpasste Frames", value: "\(s.droppedFrames) (in \(s.callbacksWithGap) Lücken)")
            if let l = s.callbackLatency {
                LabeledContent("Callback-Latenz Median / p99", value: "\(fmt(l.median)) / \(fmt(l.p99)) ms")
            }
        }

        Section("Uhren") {
            LabeledContent("Drift Wanduhr − Session", value: s.clockDriftMs.map { "\(fmt($0)) ms" } ?? "–")
            LabeledContent("systemUptime − CACurrentMediaTime", value: run.hostClockOffsetMs.map { "\(fmt($0, 4)) ms" } ?? "–")
        }

        if let url = controller.savedFileURL {
            Section {
                ShareLink(item: url) { Label("Rohdaten exportieren (JSON)", systemImage: "square.and.arrow.up") }
            } footer: {
                Text(url.lastPathComponent)
            }
        }
    }

    @ViewBuilder
    private func distribution(_ d: DistributionSummary) -> some View {
        LabeledContent("n", value: "\(d.count)")
        LabeledContent("Median", value: fmt(d.median))
        LabeledContent("Mittelwert", value: fmt(d.mean))
        LabeledContent("SD", value: d.sd.map { fmt($0) } ?? "–")
        LabeledContent("IQR", value: fmt(d.iqr))
        LabeledContent("Min / Max", value: "\(fmt(d.min)) / \(fmt(d.max))")
        LabeledContent("p90 / p95 / p99", value: "\(fmt(d.p90)) / \(fmt(d.p95)) / \(fmt(d.p99))")
    }

    private func fmt(_ value: Double, _ digits: Int = 2) -> String {
        value.formatted(.number.precision(.fractionLength(digits)))
    }
}
#endif
