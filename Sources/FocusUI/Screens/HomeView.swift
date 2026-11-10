#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Home (FOCUS Home Final, approved 02.11.2026; reference DesignReferences/FOCUS_HOME_FINAL_V2.png): the approved page
/// (`HomeFinalPage`) with real data only – greeting with the optional name from Profil, Today's Focus from the existing
/// suggestion (start = the drill's existing entry, so LEARN / REMEMBER / TRAIN stay unchanged), the three areas, the
/// routine card as a quiet empty state (no routine feature yet) and "Deine Woche" from completed sessions
/// (`CompletedWeek`). Unfinished sessions and load errors stay as notices below the greeting. No streaks, scores or
/// readiness.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var selectedRecovery: SessionRecord?
    @State private var recoveryError: String?
    /// Optional first name for the greeting (Profil › Dein Name); stored on its own, never in the profile file.
    @AppStorage(HomeGreeting.nameKey) private var name = ""
    /// V7.5: the one reference time of Home (`HomeClock`). Greeting and week read it, so they can never show different
    /// days. Renewed at the next greeting boundary or midnight (one scheduled wake-up, no polling), on system time changes
    /// and on return to the app.
    @State private var now = Date.now

    var body: some View {
        let suggested = TodaysFocus.suggestion(drills: model.drills, sessions: model.sessions)
        // New Home (Summit design, 09.11.2026): the same data and navigation as before – greeting with the optional name,
        // Today's Focus from the existing suggestion (start = the drill's existing entry), the areas as tabs; the skills
        // radar shows only validated values (none exist yet: "noch nicht gemessen").
        let data = SummitHomeData(
            greeting: HomeGreeting.lines(HomeClock.period(for: now), name: name).joined(separator: " "),
            greetingLines: HomeGreeting.lines(HomeClock.period(for: now), name: name),
            line: HomeSayings.homeLine(for: now),
            focus: suggested.map { .init(title: $0.homeTitle,
                                         subtitle: $0.homeDescription ?? FocusDurationLabel.short(seconds: $0.nominalDurationSeconds),
                                         spokenName: $0.name, durationSeconds: $0.nominalDurationSeconds) },
            skills: skillProfile,
            skillsAreSample: skillsAreSample)
        let actions = SummitHomeActions(
            profile: { router.selectedTab = .profile },
            startFocus: { if let drill = suggested { router.show(.neuroDrill(drill.id)) } },
            neuro: { router.selectedTab = .training },
            breathwork: { router.selectedTab = .breathwork },
            progress: { router.selectedTab = .progress },
            routines: { router.show(.routines) })
        SummitHomePage(data: data, actions: actions) {
            if !model.recoverableSessions.isEmpty { recoveryCard.padding(.top, FocusSpacing.m) }
            if let error = model.loadError {
                Text("Lokale Daten konnten nicht geladen werden: \(error)").focusFont(.secondary).foregroundStyle(FocusColor.error)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(FocusSpacing.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .liquidGlass(.card, cornerRadius: FocusRadius.row)
                    .padding(.top, FocusSpacing.m)
            }
        }
        .referenceTimeRefresh($now)                                     // shared with Progress (ReferenceTimeRefresh)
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

    /// The skill values Home shows: the stored ones only (`FocusSkillProfile.current`). DEBUG QC (`FOCUS_QC_SKILLS=sample`)
    /// shows labelled sample values to judge the filled radar; release builds never do.
    private var skillProfile: FocusSkillProfile {
        #if DEBUG
        if skillsAreSample {
            return FocusSkillProfile(kind: .capacity, values: [.arousalControl: 0.62, .selectiveAttention: 0.74, .sustainedAttention: 0.68,
                                                               .inhibitoryControl: 0.55, .workingMemory: 0.7, .cognitiveFlexibility: 0.6,
                                                               .focusRecovery: 0.52])
        }
        #endif
        return FocusSkillProfile.current(sessions: model.sessions)
    }

    private var skillsAreSample: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["FOCUS_QC_SKILLS"] == "sample"
        #else
        return false
        #endif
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

    /// Time-of-day greeting without a name (single line of `HomeGreeting.lines`).
    static func greeting(for date: Date, calendar: Calendar = .current) -> String {
        HomeGreeting.salutation(HomeClock.period(for: date, calendar: calendar))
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
                    .liquidGlass(.card, cornerRadius: FocusRadius.row)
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
