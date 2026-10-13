import SwiftUI
import FocusCore

struct AboutView: View {
    var body: some View {
        List {
            Section("Was diese App ist") {
                Text("Ein Trainings- und Messwerkzeug für bewusste Aufmerksamkeitssteuerung.")
                Text("Keine medizinische Diagnose oder Behandlung, kein ADHS-Test und kein Ersatz für Reha nach Gehirnerschütterung.")
                    .foregroundStyle(.secondary)
            }

            Section("Sofort abbrechen bei") {
                ForEach(SafetyStopCriterion.allCases, id: \.self) { criterion in
                    Text(criterion.displayName)
                }
            }

            Section("Niemals während") {
                ForEach(UnsafeContext.allCases, id: \.self) { context in
                    Text(context.displayName)
                }
            }

            Section("Daten") {
                Text("Alle Daten bleiben lokal auf diesem Gerät. Kein Konto, keine Inhalte aus Nachrichten oder Dokumenten.")
                LabeledContent("Datenformat", value: "v\(focusSchemaVersion)")
            }
        }
        .navigationTitle("Über & Sicherheit")
    }
}
