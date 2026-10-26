#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Home dashboard (V5 reference: first screen). Calm: no streaks, badges or scores. Compact header (date, greeting, two
/// round actions), the Today's Focus hero, the real training activity, the last session and an empty Focus Readiness
/// note (no validated measure exists yet).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var selectedRecovery: SessionRecord?
    @State private var recoveryError: String?
    @State private var range: ActivityRange = .week
    @State private var showsReadinessInfo = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.s) {
                greeting
                if !model.recoverableSessions.isEmpty { recoveryCard }
                if let drill = TodaysFocus.suggestion(drills: model.drills, sessions: model.sessions) {
                    TodaysFocusCard(drill: drill)
                }
                activityCard
                LastTrainedCard()
                readinessCard
                if let error = model.loadError {
                    FocusCard {
                        Text("Lokale Daten konnten nicht geladen werden: \(error)").focusFont(.secondary).foregroundStyle(FocusColor.error)
                    }
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .confirmationDialog("Nicht abgeschlossene Session", isPresented: Binding(
            get: { selectedRecovery != nil }, set: { if !$0 { selectedRecovery = nil } }
        ), titleVisibility: .visible, presenting: selectedRecovery) { session in
            // "Beenden und speichern" first: it keeps the session (marked as not regularly completed).
            Button("Beenden und speichern") { resolve(model.endRecoveredSession(id: session.id)) }
            // Reversible (Session Data Safety V1): the file is moved unchanged into the trash, nothing is deleted.
            Button("In den Papierkorb") { resolve(model.discardRecoveredSession(id: session.id)) }
            Button("Abbrechen", role: .cancel) {}
        } message: { session in
            Text(Self.recoveryMessage(session))
        }
        .alert("Focus Readiness", isPresented: $showsReadinessInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Die App berechnet noch keine Readiness. Ein Wert erscheint erst, wenn ein wissenschaftlich fundiertes Assessment dafür existiert.")
        }
    }

    // MARK: Header and greeting

    /// Compact header: date line and time-of-day greeting on the left, history and profile as round buttons on the right.
    private var greeting: some View {
        HStack(alignment: .top, spacing: FocusSpacing.s) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .focusFont(.secondary).foregroundStyle(FocusColor.textMuted)
                Text(Self.greeting(for: .now)).focusFont(.greeting).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: FocusSpacing.xs)
            HStack(spacing: FocusSpacing.xs) {
                headerButton("calendar", label: "Alle Sessions") { router.show(.history) }
                headerButton("person", label: "Profil") { router.selectedTab = .profile }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, FocusSpacing.s)
        .padding(.bottom, FocusSpacing.xxs)
    }

    private func headerButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: FocusIconSize.regular, weight: .regular))
                .foregroundStyle(FocusColor.textSecondary)
                .frame(width: 38, height: 38)
                .background(FocusColor.surfaceElevated.opacity(0.7), in: Circle())
                .overlay(Circle().strokeBorder(FocusColor.hairline, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// Dialog text for an unfinished session. Sessions without training time are named as such: saving keeps them,
    /// but they never count as a completed training.
    static func recoveryMessage(_ session: SessionRecord) -> String {
        let base = "Die bisherigen Daten sind gespeichert. Die Session kann nicht fortgesetzt werden."
        let save = TrainingActivity.activeSeconds(session) == 0
            ? " Sie enthält keine Trainingszeit. „Beenden und speichern“ speichert sie als nicht regulär abgeschlossen – sie zählt nicht als Training."
            : " „Beenden und speichern“ speichert sie als nicht regulär abgeschlossen."
        return base + save + " Im Papierkorb bleibt sie unverändert erhalten und lässt sich unter Profil › Daten & Verlauf wiederherstellen."
    }

    /// Time-of-day greeting without a stored name.
    static func greeting(for date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<11: "Guten Morgen."
        case 11..<18: "Guten Tag."
        default: "Guten Abend."
        }
    }

    // MARK: Cards

    /// Insight card: compact, one line of explanation; no empty bar, no value (no validated readiness measure yet).
    private var readinessCard: some View {
        InsightCard(icon: "waveform.path.ecg", role: .measurement, title: "Focus Readiness",
                    text: "Noch keine Messung – verfügbar, sobald ein fundiertes Assessment existiert.") {
            showsReadinessInfo = true
        }
    }

    /// Data card: total active training time of the range, sessions and training days, then the chart.
    private var activityCard: some View {
        let buckets = TrainingActivity.buckets(model.sessions, range: range, now: .now)
        let total = TrainingActivity.total(buckets)
        let summary = TrainingActivity.summary(model.sessions, range: range, now: .now)
        return FocusCard {
            // D-020: at accessibility sizes the long label ("TRAININGSAKTIVITÄT") gets its own line instead of being
            // truncated next to the range menu.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel(text: "Deine Trainingsaktivität")
                    rangeMenu
                }
            } else {
                HStack {
                    SectionLabel(text: "Deine Trainingsaktivität")
                    Spacer(minLength: FocusSpacing.xs)
                    rangeMenu
                }
            }
            // D-020: side by side when it fits, otherwise the summary goes below the number (never squeezed or split).
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    DurationMetric(seconds: total)
                    Spacer(minLength: FocusSpacing.xs)
                    activitySummary(summary).fixedSize()
                }
                VStack(alignment: .leading, spacing: FocusSpacing.xxs) {
                    DurationMetric(seconds: total)
                    activitySummary(summary)
                }
            }
            .accessibilityElement(children: .combine)
            FocusChart(buckets: buckets, range: range, height: 60, overlaysReadout: true)
                .padding(.top, FocusSpacing.xxs)
            if total == 0 {
                Text("Noch keine Trainingszeit in diesem Zeitraum.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.xs)
            }
        }
    }

    private var rangeMenu: some View {
        Menu {
            Picker("Zeitraum", selection: $range) {
                Text(ActivityRange.week.displayName).tag(ActivityRange.week)
                Text(ActivityRange.month.displayName).tag(ActivityRange.month)
            }
        } label: {
            HStack(spacing: 6) {
                Text(range.displayName).focusFont(.secondary)
                Image(systemName: "chevron.down").font(.system(size: FocusIconSize.caption, weight: .semibold))
            }
            .foregroundStyle(FocusColor.textSecondary)
            .frame(minHeight: 44)
        }
        .accessibilityLabel("Zeitraum: \(range.displayName)")
    }

    private func activitySummary(_ summary: (sessions: Int, activeDays: Int)) -> some View {
        Text("\(summary.sessions) \(summary.sessions == 1 ? "Session" : "Sessions") · \(summary.activeDays) \(summary.activeDays == 1 ? "Tag" : "Tage")")
            .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
    }

    /// Compact notice for unfinished sessions (still accessible: tap to end or discard).
    private var recoveryCard: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            ForEach(model.recoverableSessions) { session in
                Button { selectedRecovery = session } label: {
                    HStack(spacing: FocusSpacing.s) {
                        Image(systemName: "exclamationmark.circle").font(.system(size: 16, weight: .light))
                            .foregroundStyle(FocusColor.warning)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Nicht abgeschlossen: \(recoveryTitle(session))").focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                            Text(session.createdAt.formatted(.dateTime.day().month().hour().minute())
                                 + (TrainingActivity.activeSeconds(session) == 0 ? " · keine Trainingszeit" : "")
                                 + " · Tippen zum Beenden oder für den Papierkorb")
                                .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted)
                    }
                    .padding(.horizontal, FocusSpacing.m)
                    .frame(minHeight: 56)
                    .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous).strokeBorder(FocusColor.warning.opacity(0.35), lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if let recoveryError {
                Text(recoveryError).focusFont(.statLabel).foregroundStyle(FocusColor.error)
            }
        }
    }

    private func recoveryTitle(_ session: SessionRecord) -> String {
        session.drill.flatMap { model.drillRegistry.drill(id: $0.drillId)?.name } ?? session.kind.displayName
    }

    private func resolve(_ error: String?) {
        recoveryError = error
    }
}

/// Activity card: the last regularly completed session (compact), or an empty state.
struct LastTrainedCard: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router

    var body: some View {
        let last = TrainingActivity.lastCompleted(model.sessions)
        let drill = last.flatMap { s in s.drill.flatMap { model.drillRegistry.drill(id: $0.drillId) } }
        Button {
            if let drill { router.show(.neuroDrillHistory(drill.id)) }
        } label: {
            HStack(spacing: FocusSpacing.m) {
                Image(systemName: "clock.arrow.circlepath").font(.system(size: FocusIconSize.regular, weight: .light))
                    .foregroundStyle(FocusColor.sageGreen)
                    .frame(width: 36, height: 36)
                    .background(FocusColor.surfaceElevated, in: Circle())
                    .overlay(Circle().strokeBorder(FocusColor.hairline, lineWidth: 1))
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel(text: "Zuletzt trainiert")
                    if let last, let drill {
                        Text(drill.name).focusFont(.body).foregroundStyle(FocusColor.textPrimary).lineLimit(2)
                        Text(last.createdAt.formatted(.relative(presentation: .named)) + " · "
                             + TrainingActivity.durationText(TrainingActivity.activeSeconds(last)))
                            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    } else {
                        Text("Noch kein abgeschlossenes Training").focusFont(.body).foregroundStyle(FocusColor.textMuted)
                    }
                }
                Spacer(minLength: 0)
                if drill != nil { Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted) }
            }
            .padding(.horizontal, FocusSpacing.m).padding(.vertical, FocusSpacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .focusCardSurface(cornerRadius: FocusRadius.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .disabled(drill == nil)
        .accessibilityElement(children: .combine)
    }
}

/// Insight card: compact explanation with an icon in its semantic accent and an info button.
struct InsightCard: View {
    let icon: String
    let role: FocusAccentRole
    let title: String
    let text: String
    let onInfo: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: FocusSpacing.m) {
            Image(systemName: icon).font(.system(size: 16, weight: .light)).foregroundStyle(role.color)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                SectionLabel(text: title)
                Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action: onInfo) {
                Image(systemName: "info.circle").font(.system(size: FocusIconSize.regular)).foregroundStyle(FocusColor.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Was ist \(title)?")
        }
        .padding(.leading, FocusSpacing.m)
        .padding(.vertical, FocusSpacing.xs)
        .focusCardSurface(cornerRadius: FocusRadius.row)
    }
}

/// Uniform drill metadata: category, duration, modes, equipment (line icons).
struct DrillMetaRow: View {
    let drill: DrillDefinition
    /// False where the category is already shown as the eyebrow (training library).
    var showsCategory = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if showsCategory {
                Text(drill.category.shortDisplayName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
            }
            HStack(spacing: FocusSpacing.s) {
                meta("clock", "\(Int(drill.nominalDurationSeconds)) s")
                if let modes = drill.modeCount { meta("square.split.2x1", modes == 1 ? "1 Modus" : "\(modes) Modi") }
                if let equipment = drill.equipment { meta("hand.raised", equipment) }
            }
            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
        }
        .accessibilityElement(children: .combine)
    }

    private func meta(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: FocusIconSize.caption, weight: .light)).accessibilityHidden(true)
            Text(text).lineLimit(1).minimumScaleFactor(0.85)
        }
    }
}

/// Round icon of a training card (green target symbol on a dark disc).
struct DrillIcon: View {
    var size: CGFloat = 56
    var body: some View {
        Image(systemName: "scope")
            .font(.system(size: size * 0.42, weight: .light))
            .foregroundStyle(FocusColor.accentPrimary)
            .frame(width: size, height: size)
            .background(FocusColor.iconDisc, in: Circle())
            .overlay(Circle().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
            .accessibilityHidden(true)
    }
}
#endif
