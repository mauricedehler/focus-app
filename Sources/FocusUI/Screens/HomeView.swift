import SwiftUI
import FocusCore

/// Calm start screen. Deliberately no streaks, badges or activity counters.
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sustained Attention Lab")
                        .font(.title2.weight(.semibold))
                    Text("v0.1 · Grundlage")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(model.drills) { drill in
                    if Self.startableDrills.contains(drill.id) {
                        NavigationLink(value: AppRoute.trialDrill(drill.id)) { drillLabel(drill) }
                    } else {
                        drillLabel(drill)
                    }
                }
            } header: {
                Text("Drills")
            } footer: {
                Text("Stable Response und Continuous Shapes sind startbar. Central Fixation läuft als Primer vor Stable Response.")
            }

            Section("Daten") {
                NavigationLink(value: AppRoute.drillHistory(DrillCatalog.stableResponse.id)) {
                    Label("Stable Response – Verlauf", systemImage: "chart.line.uptrend.xyaxis")
                }
                NavigationLink(value: AppRoute.drillHistory(DrillCatalog.continuousShapes.id)) {
                    Label("Continuous Shapes – Verlauf", systemImage: "chart.line.uptrend.xyaxis")
                }
                NavigationLink(value: AppRoute.history) {
                    Label("Alle Sessions", systemImage: "list.bullet")
                }
                NavigationLink(value: AppRoute.about) {
                    Label("Über & Sicherheit", systemImage: "info.circle")
                }
            }

            #if DEBUG && canImport(UIKit)
            Section {
                NavigationLink(value: AppRoute.timingDiagnostics) {
                    Label("Timing-Diagnose", systemImage: "stopwatch")
                }
            } header: {
                Text("Entwicklung")
            } footer: {
                Text("Nur in Debug-Builds sichtbar.")
            }
            #endif

            if let error = model.loadError {
                Section("Speicher") {
                    Text("Lokale Daten konnten nicht geladen werden: \(error)")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Fokus")
    }

    /// Drills with a finished session flow.
    static let startableDrills: Set<String> = [DrillCatalog.stableResponse.id, DrillCatalog.continuousShapes.id]

    private func drillLabel(_ drill: DrillDefinition) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(drill.name)
            Text("\(drill.evidence.tier.rawValue) · \(drill.evidence.neuroRoles.map(\.displayName).joined(separator: " / "))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
