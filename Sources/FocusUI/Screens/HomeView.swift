#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// Home dashboard (V6 reference: Drafts/design-reference-v6-home.webp, docs/design/V6_HOME_LAYOUT.md). Calm: no
/// streaks, badges, scores or readiness. Compact header (date, greeting, profile), the real training week, the Today's
/// Focus hero, a quick list of three drills, then this week's real training activity with the last session (V7.4).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var selectedRecovery: SessionRecord?
    @State private var recoveryError: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    /// V7.5: the one reference time of Home (`HomeClock`). Date line, greeting, week strip, hero status and activity card
    /// all read it, so they can never show different days. Renewed at the next greeting boundary or midnight (one
    /// scheduled wake-up, no polling), on system time changes (midnight, time zone, clock) and on return to the app.
    @State private var now = Date.now

    var body: some View {
        ScrollView {
            // V6 rhythm (pt): header 8 below the safe area · week 16 · hero 16 · "Dein Training" 24 · further cards 16.
            let suggested = TodaysFocus.suggestion(drills: model.drills, sessions: model.sessions)
            VStack(alignment: .leading, spacing: FocusSpacing.m) {
                greeting
                HomeWeekStrip(days: TrainingWeek.days(model.sessions, now: now))
                if !model.recoverableSessions.isEmpty { recoveryCard }
                if let drill = suggested {
                    TodaysFocusCard(drill: drill, now: now)
                }
                HomeQuickList(drills: HomeQuickPicks.drills(model.drills, suggested: suggested))
                    .padding(.top, FocusSpacing.xs)
                // V7.4: this week's real activity with the last completed session as its footer (one card).
                HomeActivityCard(now: now)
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
        // V7.1 scroll protection: content fades out under the status bar instead of running under the clock.
        .overlay(alignment: .top) { StatusBarScrollFade() }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = .now }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, HomeClock.isStale(shown: now, now: .now) { now = .now }
        }
        .task(id: now) {
            // Sleeps until the next moment a Home text can change; a new `now` restarts it, leaving the view cancels it.
            let wait = HomeClock.nextRefresh(after: now).timeIntervalSince(.now)
            try? await Task.sleep(for: .seconds(max(1, wait)))
            if !Task.isCancelled { now = .now }
        }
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
    }

    // MARK: Header and greeting

    /// Compact header (V6): small date line above the large time-of-day greeting, the profile as one round button on
    /// the right. The session history stays reachable via Profil › Daten & Verlauf and "Zuletzt trainiert".
    private var greeting: some View {
        let text = VStack(alignment: .leading, spacing: 2) {
            Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .focusFont(.heroDescription).foregroundStyle(FocusColor.textMuted)
            Text(Self.greeting(for: now)).focusFont(.homeGreeting).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        return Group {
            // At accessibility sizes the button moves below the greeting instead of squeezing it.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: FocusSpacing.xs) { text; profileButton }
            } else {
                HStack(alignment: .center, spacing: FocusSpacing.s) {
                    text
                    Spacer(minLength: FocusSpacing.xs)
                    profileButton
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, FocusSpacing.xs)
    }

    /// V7.2: a quiet 42 pt disc with a deep turquoise fill and a fine mint ring – part of the hero's light language,
    /// clearly secondary to it (no glow). 44 pt touch target.
    private var profileButton: some View {
        Button { router.selectedTab = .profile } label: {
            Image(systemName: "person").font(.system(size: FocusIconSize.medium, weight: .medium))
                .foregroundStyle(FocusColor.accentText)
                .frame(width: 42, height: 42)
                .background(RadialGradient(colors: [FocusColor.heroDeepTop, FocusColor.heroDeepBase], center: UnitPoint(x: 0.35, y: 0.3),
                                           startRadius: 0, endRadius: 30), in: Circle())
                .overlay(Circle().strokeBorder(FocusColor.accentText.opacity(0.35), lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Profil")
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
        switch HomeClock.period(for: date, calendar: calendar) {
        case .morning: "Guten Morgen."
        case .day: "Guten Tag."
        case .evening: "Guten Abend."
        }
    }

    // MARK: Cards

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
