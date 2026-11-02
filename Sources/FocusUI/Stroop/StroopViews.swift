#if canImport(UIKit)
import SwiftUI
import FocusCore

extension StroopColor {
    /// Name used on the colour-check buttons (the plain colour name, no ink).
    var colorName: String {
        switch self {
        case .red: "Rot"
        case .blue: "Blau"
        case .green: "Grün"
        case .yellow: "Gelb"
        }
    }
}

struct StroopStimulusRepresentable: UIViewRepresentable {
    let view: StroopStimulusView
    func makeUIView(context: Context) -> StroopStimulusView { view }
    func updateUIView(_ uiView: StroopStimulusView, context: Context) {}
}

// MARK: Flow (colour check → practice → training → cool-down → result)

struct StroopSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: StroopSessionController?
    let configuration: StroopModeConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            if controller == nil { controller = StroopSessionController(configuration: configuration, model: model) }
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(StroopClap.drillId)] }

    @ViewBuilder
    private func content(_ c: StroopSessionController) -> some View {
        switch c.stage {
        case .colorCheck:
            StroopColorCheckView(controller: c, onBack: { c.cancelPractice(); back() })
        case .practice, .running, .paused:
            training(c)
        case .practiceDone:
            StroopPracticeDoneView(controller: c, onBack: { c.cancelPractice(); back() })
        case .relaxing:
            StroopCoolDownView(controller: c)
        case .finished, .aborted:
            if let session = c.result { StroopCompletionView(controller: c, session: session, onDone: back) }
        case .failed(let message):
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Start nicht möglich").font(.headline).foregroundStyle(.white)
                    Text(message).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                    Button("Zurück", action: back).foregroundStyle(.white.opacity(0.7))
                }
                .padding(32)
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func training(_ c: StroopSessionController) -> some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            StroopStimulusRepresentable(view: c.stimulusView).ignoresSafeArea()
            topBar(c)
            if let n = c.countdown {
                Text("\(n)").font(.system(size: 64, weight: .light).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textPrimary.opacity(0.85))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(false)
            }
            if c.isPaused {
                // Fully opaque, neutral pause screen: no colour word or button shows through.
                ZStack {
                    Color.black.ignoresSafeArea()
                    TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
                }
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        // The answer buttons sit above the home indicator; defer the system edge gestures so taps are not swallowed.
        .defersSystemGestures(on: .bottom)
    }

    /// Discreet countdown at the top (training) or the practice label; pause / leave at the top right, far from the buttons.
    private func topBar(_ c: StroopSessionController) -> some View {
        HStack {
            Text(c.stage == .practice ? "Übung" : timerText(c))
                .focusFont(.statLabel).monospacedDigit()
                .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
            Spacer()
            if c.stage == .practice {
                Button("Abbrechen") { c.cancelPractice(); back() }.buttonStyle(TrainingControlLabelStyle())
            } else if !c.isPaused {
                Button("Pause") { c.pause() }.buttonStyle(TrainingControlLabelStyle())
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 44)
    }

    private func timerText(_ c: StroopSessionController) -> String {
        if c.countdown != nil { return "Vorbereitung" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Colour check (no colour-vision test, no diagnosis)

/// What the shared colour check needs from a session: Stroop Reaction (`StroopSessionController`) and Stroop Classic /
/// Movement (`StroopNamingSessionController`) use the same model (`StroopColorCheck`) and the same view.
@MainActor
protocol StroopColorCheckDriving: AnyObject, Observable {
    var colorCheck: StroopColorCheck { get }
    var colorContext: StroopColorContext { get }
    var colorCheckPalette: StroopPalette { get }
    /// Title of the button after a passed check (Reaction: "Weiter zur Übung").
    var colorCheckContinueTitle: String { get }
    func answerColor(_ c: StroopColor)
    func repeatColorCheck()
    func skipColorCheck()
    func finishColorCheck()
}

extension StroopSessionController: StroopColorCheckDriving {
    var colorCheckPalette: StroopPalette { configuration.palette }
    var colorCheckContinueTitle: String { "Weiter zur Übung" }
}

struct StroopColorCheckView<Controller: StroopColorCheckDriving>: View {
    let controller: Controller
    let onBack: () -> Void

    var body: some View {
        let check = controller.colorCheck
        let palette = controller.colorCheckPalette
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionLabel(text: "Vor der Übung", color: FocusColor.sageGreen)
                    Text(StroopTexts.colorCheckTitle).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                Text(StroopTexts.colorCheckText).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                if controller.colorContext.altersInkColors {
                    SafetyNoticeCard(title: "Farbeinstellung aktiv", text: StroopTexts.colorSettingsWarning)
                }
                if let current = check.current {
                    VStack(spacing: FocusSpacing.m) {
                        Text("Farbfeld \(check.answers.count + 1) von \(check.order.count)").focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(uiColor: UIColor(hex: palette.hex(current))))
                            .frame(width: 150, height: 110)
                            .accessibilityLabel("Farbfeld")
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: FocusSpacing.s) {
                            ForEach(StroopColor.allCases, id: \.self) { c in
                                Button(c.colorName) { controller.answerColor(c) }.buttonStyle(SecondaryButtonStyle())
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, FocusSpacing.s)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
                } else if check.allDistinguished {
                    FocusCard {
                        Label(StroopTexts.colorCheckPassed, systemImage: "checkmark.circle")
                            .focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    }
                } else {
                    SafetyNoticeCard(title: "Hinweis", text: StroopTexts.colorCheckHint)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                if check.allDistinguished {
                    Button(controller.colorCheckContinueTitle) { controller.finishColorCheck() }.buttonStyle(PrimaryButtonStyle())
                } else if check.isComplete {
                    Button("Erneut prüfen") { controller.repeatColorCheck() }.buttonStyle(PrimaryButtonStyle(showsArrow: false))
                    Button(controller.colorCheckContinueTitle == "Weiter zur Übung" ? "Trotzdem zur Übung" : "Trotzdem weiter") {
                        controller.finishColorCheck()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                } else {
                    Button("Farbprüfung überspringen") { controller.skipColorCheck() }
                        .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).frame(minHeight: 44)
                }
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopClap.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Zurück", action: onBack) }
        }
    }
}

// MARK: Between practice and training

struct StroopPracticeDoneView: View {
    let controller: StroopSessionController
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.screen) {
            Spacer()
            Image(systemName: "checkmark.circle").font(.system(size: 40, weight: .light)).foregroundStyle(FocusColor.sageGreen)
            Text(StroopTexts.practiceDoneTitle).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
            if controller.mode == .display {
                Text("\(controller.practiceCorrect) von \(controller.practiceTotal) Übungswörtern richtig entschieden.")
                    .focusFont(.body).foregroundStyle(FocusColor.textSecondary)
            } else {
                Text("\(controller.practiceTotal) Übungswörter gezeigt. Die App erfasst dein Klatschen nicht.")
                    .focusFont(.body).foregroundStyle(FocusColor.textSecondary)
            }
            Text(StroopTexts.practiceDoneText).focusFont(.secondary).foregroundStyle(FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Training starten") { controller.startTraining() }.buttonStyle(PrimaryButtonStyle())
            Button("Übung wiederholen") { controller.startPractice() }.buttonStyle(SecondaryButtonStyle())
        }
        .padding(.horizontal, FocusSpacing.screen)
        .padding(.bottom, FocusSpacing.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Zurück", action: onBack) }
        }
    }
}

// MARK: Cool-down (optional, 15 s, not part of the training time, no sound)

struct StroopCoolDownView: View {
    let controller: StroopSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(StroopTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                Text(StroopTexts.coolDownText).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center).padding(.horizontal, 32)
                Text("\(controller.relaxationRemainingSeconds ?? 0)").font(.title2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4)).padding(.top, 8)
                Spacer()
                Button("Überspringen") { controller.skipRelaxation() }
                    .font(.footnote).foregroundStyle(.white.opacity(0.5)).padding(.bottom, 12)
            }
            .transaction { $0.animation = nil }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

// MARK: Result

enum StroopResultText {
    static func percent(_ v: Double?) -> String { v.map { "\(Int(($0 * 100).rounded()))\u{00A0}%" } ?? "–" }
    static func ms(_ v: Double?) -> String { v.map { "\(Int($0.rounded())) ms" } ?? "–" }
    static func signedMs(_ v: Double?) -> String { v.map { "\($0 >= 0 ? "+" : "−")\(Int(abs($0).rounded())) ms" } ?? "–" }

    /// Task facts of a display session (all values counted from the stored trials).
    static func displayTask(_ m: StroopDisplayMetrics) -> [(String, String)] {
        var facts = [("Bearbeitete Wörter", "\(m.answered)"), ("Richtig", "\(m.correct)"), ("Falsch", "\(m.incorrect)"),
                     ("Genauigkeit gesamt", percent(m.accuracy)),
                     ("Genauigkeit Match", percent(m.match.accuracy)), ("Genauigkeit Konflikt", percent(m.conflict.accuracy)),
                     ("Median-RT Match", ms(m.match.medianRTMs)), ("Median-RT Konflikt", ms(m.conflict.medianRTMs)),
                     (StroopTexts.differenceLabel, signedMs(m.medianRTDifferenceMs))]
        if m.unansweredAtEnd + m.notPresentedAtEnd > 0 { facts.append(("Unbeantwortet beim Ende", "\(m.unansweredAtEnd + m.notPresentedAtEnd)")) }
        if m.cancelledByPause + m.aborted > 0 { facts.append(("Durch Pause/Abbruch nicht gewertet", "\(m.cancelledByPause + m.aborted)")) }
        if m.uncertainOnset > 0 { facts.append(("Unsichere Darstellungszeit", "\(m.uncertainOnset)")) }
        return facts
    }

    static func realWorldTask(_ r: StroopClapRecord) -> [(String, String)] {
        guard let d = r.realWorld, let c = r.configuration.realWorld else { return [] }
        var facts = [("Geplante Reize", "\(d.plannedCount)"), ("Tatsächlich gezeigt", "\(d.presentedCount)"),
                     ("Davon vollständig gezeigt", "\(d.regularPresentedCount)"),
                     ("Intervall", "\(Int(c.stimulusIntervalMs)) ms"),
                     ("Konfiguration", "\(c.conflictTrials) Konflikt · \(c.matchTrials) Match · Regel: bei Konflikt einmal klatschen")]
        if d.pauseInterruptedCount > 0 { facts.append(("Durch Pause unterbrochen", "\(d.pauseInterruptedCount)")) }
        if d.skippedCount > 0 { facts.append(("Ausgelassen (Darstellung verspätet)", "\(d.skippedCount)")) }
        return facts
    }
}

struct StroopCompletionView: View {
    let controller: StroopSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var rule: StroopRuleAnswer?
    @State private var demand: StroopDemandAnswer?

    var body: some View {
        let record = session.stroopClap
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: "\(StroopClap.name) · \(record.map { StroopHistory.title($0.modeId) } ?? "")")
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([("Trainingsmodus", record?.modeId.displayName ?? "–"),
                                  ("Absolvierte Trainingszeit", "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden")], completed: session.phase == .completed))
                if let record, let d = record.display {
                    let m = StroopDisplayMetrics(trials: d.trials, anticipationThresholdMs: record.configuration.display?.anticipationThresholdMs ?? 100)
                    FactsCard(facts: StroopResultText.displayTask(m), valueColor: FocusAccentRole.measurement.color)
                    TaskOnlyNote(text: StroopTexts.taskOnly)
                    note(StroopTexts.rtNote)
                }
                if let record, record.realWorld != nil {
                    FactsCard(facts: StroopResultText.realWorldTask(record), valueColor: FocusAccentRole.measurement.color)
                    note(StroopTexts.realWorldNoMeasurement)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: StroopTexts.ruleQuestion) {
                    ForEach(StroopRuleAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: StroopTexts.name(a), selected: rule == a) { rule = a }
                    }
                }
                ChoiceSection(question: StroopTexts.demandQuestion) {
                    ForEach(StroopDemandAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: StroopTexts.name(a), selected: demand == a) { demand = a }
                    }
                }
                note("Deine Antworten sind eine Selbstauskunft und werden als solche gespeichert.")
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if rule != nil || demand != nil {
                        controller.saveFeedback(StroopFeedback(rule: rule, demand: demand, recordedAt: .now))
                        // Stay on the screen if the answers could not be saved (the error is shown above).
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopClap.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func note(_ text: String) -> some View {
        Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
    }
}

// MARK: History (separated by mode; no comparison or ranking between the modes)

struct StroopHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(StroopMode.allCases, id: \.self) { mode in
                    let entries = StroopHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: StroopHistory.title(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: StroopHistory.summary(e), detail: nil, completed: e.completed,
                                     note: StroopHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.rule.map { "Regel umgesetzt laut Selbstauskunft: \(StroopTexts.name($0))" },
                                     flagged: false)
                    }, chart: Self.strip(entries).map { AnyView($0) })
                }
                // Stroop Classic and Stroop Movement (new variants; Stroop-Klatschen sections above unchanged).
                ForEach(StroopNamingVariant.allCases, id: \.self) { variant in
                    let entries = StroopNamingHistory.entries(model.sessions, variant: variant)
                    SessionTimeline(title: StroopNamingHistory.title(variant), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: StroopNamingHistory.summary(e), detail: nil, completed: e.completed,
                                     note: StroopNamingHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.naming.map { "Farben benannt laut Selbstauskunft: \(StroopNamingTexts.name($0))" },
                                     flagged: false)
                    })
                }
                Text("Display- und Realitätsmodus werden getrennt geführt und nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Measurement strip of one mode (D-008), from the values the history already shows: share of correct answers
    /// (display) or of completely shown stimuli (real world). Nothing new is computed; n is always shown.
    static func strip(_ entries: [StroopHistory.Entry]) -> MeasurementStrip? {
        let percent: (Double) -> String = { "\(Int($0.rounded()))\u{00A0}%" }
        if entries.first?.mode == .display {
            let measured = entries.filter { $0.accuracy != nil }
            guard let latest = measured.first, let acc = latest.accuracy else { return nil }
            let n = latest.answered ?? 0
            return MeasurementStrip(
                headline: percent(acc * 100),
                headlineDetail: "richtig · letzte Session · \(n) \(n == 1 ? "Antwort" : "Antworten")",
                caption: "Anteil richtiger Antworten je Session",
                points: measured.map { MeasurementPoint(id: $0.id, date: $0.date, value: ($0.accuracy ?? 0) * 100, configuration: $0.comparabilityKey) },
                domain: 0...100, ticks: [0, 50, 100], tickText: percent, valueText: percent)
        }
        let shown = entries.filter { ($0.planned ?? 0) > 0 && $0.presented != nil }
        guard let latest = shown.first, let presented = latest.presented, let planned = latest.planned else { return nil }
        return MeasurementStrip(
            headline: "\(presented) / \(planned)",
            headlineDetail: "vollständig gezeigt · letzte Session",
            caption: "Anteil vollständig gezeigter Reize je Session (technisch)",
            points: shown.map { MeasurementPoint(id: $0.id, date: $0.date, value: Double($0.presented ?? 0) / Double($0.planned ?? 1) * 100,
                                                 configuration: $0.comparabilityKey) },
            domain: 0...100, ticks: [0, 50, 100], tickText: percent, valueText: percent)
    }
}
#endif
