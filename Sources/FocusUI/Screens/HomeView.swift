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

            Section("Training") {
                if model.drillRegistry.drills.isEmpty {
                    Text("Drills folgen in Phase 2.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Daten") {
                NavigationLink(value: AppRoute.history) {
                    Label("Verlauf", systemImage: "list.bullet")
                }
                NavigationLink(value: AppRoute.about) {
                    Label("Über & Sicherheit", systemImage: "info.circle")
                }
            }

            if let error = model.loadError {
                Section("Speicher") {
                    Text("Lokale Daten konnten nicht geladen werden: \(error)")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Fokus")
    }
}
