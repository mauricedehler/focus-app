#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Profil › Daten & Verlauf › Papierkorb (Session Data Safety V1). Discarded unfinished sessions, unchanged. Each one
/// can be restored or – after an explicit confirmation – deleted permanently. No "empty trash", no automatic deletion.
/// The list changes only after the file operation succeeded.
struct TrashView: View {
    @Environment(AppModel.self) private var model
    @State private var pendingDeletion: TrashEntry?
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                intro
                if let message { notice(message, error: isError) }
                if let logError = model.eventLogError { notice(logError, error: true) }
                if model.trash.isEmpty && model.trashUnreadable.isEmpty {
                    FocusCard {
                        Text("Der Papierkorb ist leer.").focusFont(.body).foregroundStyle(FocusColor.textMuted)
                    }
                }
                ForEach(model.trash) { entry in card(entry) }
                if !model.trashUnreadable.isEmpty {
                    notice("\(model.trashUnreadable.count) Datei(en) im Papierkorb sind nicht lesbar. Sie bleiben unverändert erhalten.", error: false)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Papierkorb")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Session endgültig löschen?", isPresented: Binding(
            get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }
        ), presenting: pendingDeletion) { entry in
            Button("Endgültig löschen", role: .destructive) { report(model.deletePermanently(entry), success: "Session endgültig gelöscht.") }
            Button("Abbrechen", role: .cancel) {}
        } message: { entry in
            Text("„\(name(entry))“ vom \(entry.session.createdAt.formatted(.dateTime.day().month().year().hour().minute())) wird unwiderruflich entfernt. Eine Wiederherstellung ist danach nicht mehr möglich.")
        }
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: FocusSpacing.s) {
            Image(systemName: "trash").font(.system(size: FocusIconSize.regular, weight: .light)).foregroundStyle(FocusColor.accentText)
                .frame(width: 32, height: 32).background(FocusColor.surfaceElevated.opacity(0.6), in: Circle())
                .accessibilityHidden(true)
            Text("Verworfene Sessions bleiben hier unverändert gespeichert, bis du sie wiederherstellst oder einzeln endgültig löschst. Nichts wird automatisch gelöscht.")
                .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4).padding(.top, FocusSpacing.xs)
    }

    private func card(_ entry: TrashEntry) -> some View {
        let s = entry.session
        return VStack(alignment: .leading, spacing: FocusSpacing.m) {
            HStack(alignment: .top, spacing: FocusSpacing.s) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name(entry)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(s.createdAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                }
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Circle().fill(FocusColor.warning).frame(width: 6, height: 6).accessibilityHidden(true)
                Text(SessionStatusText.line(s)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FactsCard(facts: [("Aktive Trainingszeit", TrainingActivity.durationText(TrainingActivity.activeSeconds(s)))])
            // Stacked: both actions full width and clearly separated (restore first, deletion second).
            VStack(spacing: FocusSpacing.xs) { restoreButton(entry); deleteButton(entry) }
        }
        .padding(FocusSpacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [FocusColor.cardGlowTop, FocusColor.surfacePrimary], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous).strokeBorder(FocusColor.sageGreen.opacity(0.22), lineWidth: 1))
    }

    private func restoreButton(_ entry: TrashEntry) -> some View {
        Button("Wiederherstellen") {
            report(model.restoreFromTrash(entry), success: entry.session.phase.isTerminal
                   ? "Session wiederhergestellt – sie erscheint wieder im Verlauf."
                   : "Session wiederhergestellt – sie erscheint wieder als „Nicht abgeschlossen“ auf Home.")
        }
        .buttonStyle(SecondaryButtonStyle())
    }

    private func deleteButton(_ entry: TrashEntry) -> some View {
        Button { pendingDeletion = entry } label: {
            Text("Endgültig löschen").textCase(.uppercase).focusFont(.button).foregroundStyle(FocusColor.error)
                .frame(maxWidth: .infinity, minHeight: FocusSpacing.buttonHeight)
                .overlay(Capsule().strokeBorder(FocusColor.error.opacity(0.4), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Fragt vor dem Löschen nach einer Bestätigung")
    }

    private func notice(_ text: String, error: Bool) -> some View {
        HStack(alignment: .top, spacing: FocusSpacing.s) {
            Image(systemName: error ? "exclamationmark.triangle" : "checkmark.circle").font(.system(size: 14))
                .foregroundStyle(error ? FocusColor.warning : FocusColor.accentText).accessibilityHidden(true)
            Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(FocusSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous)
            .strokeBorder((error ? FocusColor.warning : FocusColor.sageGreen).opacity(0.35), lineWidth: 1))
    }

    private func name(_ entry: TrashEntry) -> String {
        entry.session.drill.flatMap { model.drillRegistry.drill(id: $0.drillId)?.name } ?? entry.session.kind.displayName
    }

    private func report(_ error: String?, success: String) {
        message = error ?? success
        isError = error != nil
    }
}
#endif
