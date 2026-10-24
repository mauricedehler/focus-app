import SwiftUI
import FocusCore

struct AboutView: View {
    var body: some View {
        List {
            Section("Was diese App ist") {
                Text("FOCUS ist eine App für neuroathletische Blickübungen und aufmerksamkeitsbezogene Trainingsaufgaben.")
                Text("Keine medizinische Diagnose oder Behandlung, kein ADHS-Test und kein Ersatz für Reha nach Gehirnerschütterung.")
                    .foregroundStyle(.secondary)
            }.listRowBackground(FocusColor.surfacePrimary)

            Section("Sofort abbrechen bei") {
                ForEach(SafetyStopCriterion.allCases, id: \.self) { criterion in
                    Text(criterion.displayName)
                }
            }.listRowBackground(FocusColor.surfacePrimary)

            Section("Niemals während") {
                ForEach(UnsafeContext.allCases, id: \.self) { context in
                    Text(context.displayName)
                }
            }.listRowBackground(FocusColor.surfacePrimary)

            Section("Daten") {
                Text("Alle Daten bleiben lokal auf diesem Gerät. Kein Konto, keine Inhalte aus Nachrichten oder Dokumenten.")
                LabeledContent("Datenformat", value: "v\(focusSchemaVersion)")
            }.listRowBackground(FocusColor.surfacePrimary)
        }
        .navigationTitle("Über & Sicherheit")
        .focusListStyle()
    }
}
