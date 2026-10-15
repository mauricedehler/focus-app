import SwiftUI
import FocusCore

/// Calm start screen. Deliberately no streaks, badges or activity counters.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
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
                    Text("Sustained Attention Lab")
                        .font(.title2.weight(.semibold))
                    Text("v0.1 · Grundlage")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section {
                ForEach(model.drills.filter { !DrillCatalog.assessmentDrillIds.contains($0.id) }) { drill in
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

            Section {
                NavigationLink(value: AppRoute.trialDrill(DrillCatalog.fCPT.id)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("F-CPT")
                        Text("Aufmerksamkeits-Check · etwa 5 Minuten")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Assessment")
            } footer: {
                Text("Beschreibt deine Leistung bei einer längeren Aufmerksamkeitsaufgabe. Keine Diagnose, keine Normwerte.")
            }

            Section("Daten") {
                NavigationLink(value: AppRoute.drillHistory(DrillCatalog.stableResponse.id)) {
                    Label("Stable Response – Verlauf", systemImage: "chart.line.uptrend.xyaxis")
                }
                NavigationLink(value: AppRoute.drillHistory(DrillCatalog.continuousShapes.id)) {
                    Label("Continuous Shapes – Verlauf", systemImage: "chart.line.uptrend.xyaxis")
                }
                NavigationLink(value: AppRoute.drillHistory(DrillCatalog.fCPT.id)) {
                    Label("F-CPT – Verlauf", systemImage: "chart.line.uptrend.xyaxis")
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
                NavigationLink {
                    FunctionalProfileModelView()
                } label: {
                    Label("Profilmodell", systemImage: "square.grid.3x3")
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
            Button("Neu starten") {
                let drillId = restartDrillId(for: session)
                resolve(model.endRecoveredSession(id: session.id))
                if recoveryError == nil, let drillId { router.show(.trialDrill(drillId)) }
            }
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
            Text("Eine vorherige Session wurde nicht abgeschlossen. Tippe sie an, um sie zu beenden, neu zu starten oder zu verwerfen.")
        }
    }

    private func recoveryTitle(_ session: SessionRecord) -> String {
        let name = session.drill.flatMap { model.drillRegistry.drill(id: $0.drillId)?.name } ?? session.kind.displayName
        return session.kind == .primer ? "Primer: \(name)" : name
    }

    /// Primer sessions belong to the Stable Response flow; restarting starts that flow again.
    private func restartDrillId(for session: SessionRecord) -> String? {
        session.kind == .primer ? DrillCatalog.stableResponse.id : session.drill?.drillId
    }

    private func resolve(_ error: String?) {
        recoveryError = error
    }

    /// Drills with a finished session flow.
    static let startableDrills: Set<String> = [DrillCatalog.stableResponse.id, DrillCatalog.continuousShapes.id,
                                               DrillCatalog.fCPT.id]

    private func drillLabel(_ drill: DrillDefinition) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(drill.name)
            Text("\(drill.evidence.tier.rawValue) · \(drill.evidence.neuroRoles.map(\.displayName).joined(separator: " / "))")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
