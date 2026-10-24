import SwiftUI
import FocusCore

struct SessionHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.sessions.isEmpty && model.unreadableFiles.isEmpty {
                ContentUnavailableView(
                    "Noch keine Sessions",
                    systemImage: "tray",
                    description: Text("Abgeschlossene Sessions erscheinen hier.")
                )
            } else {
                List {
                    ForEach(model.sessions) { session in
                        NavigationLink(value: AppRoute.sessionDetail(session.id)) {
                            SessionRow(session: session)
                        }
                    }
                    .listRowBackground(FocusColor.surfacePrimary)
                    if !model.unreadableFiles.isEmpty {
                        Section("Nicht lesbar") {
                            Text("\(model.unreadableFiles.count) Datei(en) konnten nicht gelesen werden und bleiben unverändert gespeichert.")
                                .foregroundStyle(.secondary)
                        }.listRowBackground(FocusColor.surfacePrimary)
                    }
                }
            }
        }
        .navigationTitle("Verlauf")
        .focusListStyle()
    }
}

private struct SessionRow: View {
    let session: SessionRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(session.kind.displayName)
                .font(.body.weight(.medium))
            HStack {
                Text(session.createdAt, format: .dateTime.day().month().hour().minute())
                Text("·")
                Text(session.phase.displayName)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}
