#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Central Fixation primer screens. Calm and static: one central point, no animation, no score.
struct FixationPrimerView: View {
    @Bindable var controller: FixationPrimerController
    let onSkip: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch controller.stage {
            case .intro: intro
            case .running: running
            case .interrupted: interrupted
            case .selfReport: PrimerSelfReportView(controller: controller)
            case .finished: ProgressView()
            }
        }
        .onChange(of: scenePhase) { _, phase in controller.scenePhaseChanged(isActive: phase == .active) }
    }

    private var intro: some View {
        List {
            Section {
                Text("Kurzer visueller Primer vor dem Aufmerksamkeitstraining. Trainiert stabile visuelle Zielbindung.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Text("Fixiere den Punkt in der Mitte des Bildschirms.")
                Text("Halte deinen Blick ruhig darauf.")
                Text("Atme normal.")
                Text("Wenn du kurz abschweifst, bring deinen Blick einfach zurück.")
            }
            Section("Dauer") {
                Picker("Dauer", selection: $controller.durationSeconds) {
                    ForEach(FixationConfiguration.allowedDurationsSeconds, id: \.self) { Text("\($0) s").tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                #if DEBUG
                if controller.isDebugShortened {
                    Text("Test: verkürzte Dauer aktiv – nicht vergleichbar.").font(.footnote).foregroundStyle(.orange)
                }
                #endif
            }
            Section {
                Text("Stoppe die Übung bei deutlichem Schwindel, Übelkeit, Doppelbildern, starken Kopfschmerzen oder ungewohntem Unwohlsein.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let error = controller.saveError {
                Section { Text(error).foregroundStyle(.red) }
            }
            Section {
                Button("Primer starten") { controller.start() }
                Button("Ohne Primer weiter", action: onSkip)
                    .font(.footnote)
            }
        }
        .navigationTitle("Fixation Primer")
    }

    private var running: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            Circle()
                .fill(Color.primary)
                .frame(width: controller.targetDiameterPoints, height: controller.targetDiameterPoints)
            VStack {
                Spacer()
                Text("noch \(controller.remainingSeconds) s")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.tertiary)
                Button("Stopp", role: .cancel) { controller.stop() }
                    .font(.footnote)
                    .padding(.bottom, 12)
            }
        }
        .transaction { $0.animation = nil }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .persistentSystemOverlays(.hidden)
    }

    private var interrupted: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Unterbrochen").font(.title2.weight(.semibold))
            Text("Die Zeit im Hintergrund zählt nicht mit.")
                .foregroundStyle(.secondary)
            Button("Fortsetzen") { controller.resume() }
                .buttonStyle(.borderedProminent)
            Button("Beenden", role: .cancel) { controller.stop() }
                .font(.footnote)
            Spacer()
        }
        .navigationBarBackButtonHidden()
    }
}

/// Optional questions after the primer. Any reported discomfort stops the flow.
private struct PrimerSelfReportView: View {
    let controller: FixationPrimerController
    @State private var ease: Int?
    @State private var discomfort: Bool?
    @State private var symptoms: Set<PrimerSymptom> = []

    var body: some View {
        List {
            Section {
                Picker("Leichtigkeit", selection: $ease) {
                    ForEach(Array(PrimerSelfReport.easeScale), id: \.self) { Text("\($0)").tag(Optional($0)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                HStack {
                    Text("sehr schwer")
                    Spacer()
                    Text("sehr leicht")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } header: {
                Text("Wie leicht konntest du den Blick auf dem Punkt halten?")
                    .font(.subheadline).foregroundStyle(.primary).textCase(nil)
            } footer: {
                Text("Optional.")
            }
            Section {
                Picker("Beschwerden", selection: $discomfort) {
                    Text("Nein").tag(Optional(false))
                    Text("Ja").tag(Optional(true))
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                if discomfort == true {
                    ForEach(PrimerSymptom.allCases, id: \.self) { symptom in
                        Toggle(symptom.displayName, isOn: Binding(
                            get: { symptoms.contains(symptom) },
                            set: { if $0 { symptoms.insert(symptom) } else { symptoms.remove(symptom) } }
                        ))
                    }
                }
            } header: {
                Text("Gab es Beschwerden?")
                    .font(.subheadline).foregroundStyle(.primary).textCase(nil)
            }
            Section {
                Button("Weiter") {
                    let chosen = discomfort == true ? PrimerSymptom.allCases.filter(symptoms.contains) : []
                    controller.finish(selfReport: try? PrimerSelfReport(
                        easeOfHoldingGaze: ease, discomfortReported: discomfort, symptoms: chosen))
                }
            }
        }
        .navigationTitle("Kurze Rückmeldung")
        .navigationBarBackButtonHidden()
    }
}
#endif
