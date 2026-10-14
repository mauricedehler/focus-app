import SwiftUI
import FocusCore

/// Metadata view of one stored session. Metrics and results screens come in a later phase.
struct SessionDetailView: View {
    @Environment(AppModel.self) private var model
    let sessionId: UUID

    var body: some View {
        if let session = model.session(id: sessionId) {
            List {
                if session.analysis != nil {
                    Section {
                        NavigationLink("Ergebnis anzeigen") {
                            DrillResultView(session: session, drill: session.drill.flatMap { model.drillRegistry.drill(id: $0.drillId) })
                        }
                    }
                }
                Section("Übersicht") {
                    LabeledContent("Art", value: session.kind.displayName)
                    LabeledContent("Status", value: session.phase.displayName)
                    LabeledContent("Erstellt") {
                        Text(session.createdAt, format: .dateTime)
                    }
                    if let drill = session.drill {
                        LabeledContent("Drill", value: "\(drill.drillId) v\(drill.drillVersion)")
                    }
                    LabeledContent("Trials", value: "\(session.trials.count)")
                    LabeledContent("Unterbrechungen", value: "\(session.lifecycle.interruptionCount)")
                }

                Section("Ablauf") {
                    ForEach(Array(session.lifecycle.events.enumerated()), id: \.offset) { _, event in
                        HStack {
                            Text(event.phase.displayName)
                            Spacer()
                            Text(event.at, format: .dateTime.hour().minute().second())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle(session.kind.displayName)
        } else {
            ContentUnavailableView("Session nicht gefunden", systemImage: "questionmark.folder")
        }
    }
}
