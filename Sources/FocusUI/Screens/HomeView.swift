import SwiftUI
import FocusCore

/// Calm start screen. Deliberately no streaks, badges or activity counters.
/// Lists the drills of the neuro-athletic library; assessments follow later.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var selectedRecovery: SessionRecord?
    @State private var pendingDiscard: SessionRecord?
    @State private var recoveryError: String?

    var body: some View {
        List {
            if !model.recoverableSessions.isEmpty {
                recoverySection
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Focus & Attention Training")
                        .font(.title2.weight(.semibold))
                    Text("Neuroathletisch · im Aufbau")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(model.drills.filter { !DrillCatalog.assessmentDrillIds.contains($0.id) }) { drill in
                    NavigationLink(value: AppRoute.neuroDrill(drill.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(drill.name)
                            Text(drill.category.displayName).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Neuroathletisches Training")
            } footer: {
                Text("Hier entstehen deine zukünftigen neuroathletischen Trainingsbereiche.")
            }

            Section {
                Text("Noch keine Assessments verfügbar.")
                    .foregroundStyle(.secondary)
            } header: {
                Text("Neuroathletische Assessments")
            }

            Section("Daten") {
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
        .confirmationDialog("Nicht abgeschlossene Session", isPresented: Binding(
            get: { selectedRecovery != nil }, set: { if !$0 { selectedRecovery = nil } }
        ), titleVisibility: .visible, presenting: selectedRecovery) { session in
            Button("Beenden und speichern") { resolve(model.endRecoveredSession(id: session.id)) }
            Button("Verwerfen", role: .destructive) { pendingDiscard = session }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Die bisherigen Daten sind gespeichert. Die Session kann nicht fortgesetzt werden.")
        }
        .alert("Session endgültig löschen?", isPresented: Binding(
            get: { pendingDiscard != nil }, set: { if !$0 { pendingDiscard = nil } }
        ), presenting: pendingDiscard) { session in
            Button("Löschen", role: .destructive) { resolve(model.discardRecoveredSession(id: session.id)) }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Alle Rohdaten dieser Session werden gelöscht.")
        }
    }

    private var recoverySection: some View {
        Section {
            ForEach(model.recoverableSessions) { session in
                Button { selectedRecovery = session } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recoveryTitle(session)).foregroundStyle(.primary)
                        Text("\(session.createdAt.formatted(.dateTime.day().month().hour().minute())) · \(session.trials.count) Durchgänge gespeichert")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let recoveryError {
                Text(recoveryError).font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Nicht abgeschlossen")
        } footer: {
            Text("Eine vorherige Session wurde nicht abgeschlossen. Tippe sie an, um sie zu beenden oder zu verwerfen.")
        }
    }

    private func recoveryTitle(_ session: SessionRecord) -> String {
        session.drill.flatMap { model.drillRegistry.drill(id: $0.drillId)?.name } ?? session.kind.displayName
    }

    private func resolve(_ error: String?) {
        recoveryError = error
    }
}
