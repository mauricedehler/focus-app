#if canImport(UIKit)
import SwiftUI
import FocusCore

struct BallControlSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: BallControlSessionController?
    let configuration: BallControlConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = BallControlSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(NeuroBallControl.drillId)] }

    @ViewBuilder
    private func content(_ c: BallControlSessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result { BallControlCompletionView(controller: c, session: session, onDone: back) }
        case .awaitingConfirmation:
            BallTransitionView(controller: c)
        case .failed(let message):
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Start nicht möglich").font(.headline).foregroundStyle(.white)
                    Text(message).font(.footnote).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                    Button("Zurück", action: back).foregroundStyle(.white.opacity(0.7)).frame(minHeight: 44)
                }
                .padding(32)
            }
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
        default:
            training(c)
        }
    }

    /// The shared real-world training layout: the section (what is covered / which leg first) as the title, one short
    /// instruction, the remaining active time of the section large in the centre, progress of the whole variant, close and
    /// pause. No animation.
    private func training(_ c: BallControlSessionController) -> some View {
        ZStack {
            CountdownTrainingLayout(
                title: c.countdown != nil ? BallControlTexts.preparationTitle : BallControlTexts.sectionTitle(c.section, stance: c.stance),
                instruction: instruction(c),
                timerText: timerText(c), isPreparation: c.countdown != nil,
                progress: c.progress,
                showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
            if c.isPaused {
                ZStack {
                    Color.black.ignoresSafeArea()
                    TrainingPausedOverlay(backgrounded: c.stage == .paused(.appBackgrounded), onResume: { c.resume() }, onEnd: { c.abort() })
                    if c.canSkip { BallSkipButton(controller: c) }
                }
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func instruction(_ c: BallControlSessionController) -> String {
        let counter = c.plan.sections.count > 1 ? BallControlTexts.sectionCounter(c.section.number, of: c.plan.sections.count) + "\n" : ""
        if c.countdown != nil {
            return counter + BallControlTexts.sectionTitle(c.section, stance: c.stance) + " · " + BallControlTexts.holdBall
        }
        return counter + BallControlTexts.sectionInstruction(c.section, stance: c.stance) + "\n" + BallControlTexts.next(c.nextSection)
    }

    private func timerText(_ c: BallControlSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.sectionRemainingSeconds ?? Int(c.section.durationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

/// Complete Session, paused: skip the current section (same frozen pause-overlay look as its two buttons).
struct BallSkipButton: View {
    let controller: BallControlSessionController

    var body: some View {
        Button(BallControlTexts.skipSection) { controller.skipSection() }
            .buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 260)
            .padding(.bottom, FocusSpacing.xl)
            .frame(maxHeight: .infinity, alignment: .bottom)
    }
}

// MARK: Confirmed setup change (eye patch, standing leg) – the active time does not run here

struct BallTransitionView: View {
    let controller: BallControlSessionController

    var body: some View {
        let next = controller.section
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: FocusSpacing.m) {
                    Text(BallControlTexts.transitionLabel.uppercased()).focusFont(.screenLabel).foregroundStyle(TrainingChrome.textSecondary)
                        .padding(.top, FocusSpacing.xl)
                    if controller.plan.sections.count > 1 {
                        Text(BallControlTexts.sectionCounter(next.number, of: controller.plan.sections.count))
                            .focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
                    }
                    Text(BallControlTexts.transitionTitle(from: controller.previousSection, to: next))
                        .focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary).multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: FocusSpacing.s) {
                        if let covered = next.coveredEye, let open = next.openEye {
                            row("eye.slash", BallControlTexts.coveredLine(covered), strong: true)
                            row("eye", BallControlTexts.openLine(open), strong: false)
                        } else {
                            row("eye", BallControlTexts.eyesOpen, strong: false)
                        }
                        row("figure.stand", BallControlTexts.stanceInstruction(next.stance),
                            strong: next.stance.isOneLeg)
                        row("hand.raised", BallControlTexts.holdBall, strong: false)
                    }
                    .padding(FocusSpacing.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FocusColor.backgroundPrimary.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, FocusSpacing.l)
                    Button(BallControlTexts.confirm) { controller.confirm() }
                        .buttonStyle(TrainingPrimaryButtonStyle()).frame(maxWidth: 280).padding(.top, FocusSpacing.s)
                    if next.stance.isOneLeg {
                        Button(BallControlTexts.bothFeetAlternative) { controller.confirm(bothFeet: true) }
                            .buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 280)
                        Text(BallControlTexts.bothFeetNote).focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, FocusSpacing.l)
                    }
                    if controller.canSkip {
                        Button(BallControlTexts.skipSection) { controller.skipSection() }
                            .buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 280)
                    }
                    Button("Training beenden") { controller.abort() }
                        .focusFont(.secondary).foregroundStyle(TrainingChrome.textSecondary)
                        .frame(minWidth: 160, minHeight: 44).contentShape(Rectangle())
                        .padding(.bottom, FocusSpacing.l)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .transaction { $0.animation = nil }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    private func row(_ symbol: String, _ text: String, strong: Bool) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(strong ? TrainingChrome.textPrimary : TrainingChrome.textSecondary)
        } icon: {
            Image(systemName: symbol).foregroundStyle(strong ? FocusColor.sageGreen : TrainingChrome.textSecondary).accessibilityHidden(true)
        }
        .focusFont(strong ? .body : .secondary)
    }
}

// MARK: Result and optional feedback

struct BallControlCompletionView: View {
    let controller: BallControlSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var form = BallFeedbackForm()

    private var completed: Bool { session.phase == .completed }

    var body: some View {
        let record = session.ballControl
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: completed,
                             title: completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: record.map { BallControlHistory.title($0.variant) } ?? NeuroBallControl.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: completed))
                Text(BallControlTexts.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                if completed { feedback }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if completed, let f = form.feedback(recordedAt: .now) {
                        controller.saveFeedback(f)
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(NeuroBallControl.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    /// Optional questions after a regular end only (an aborted session asks nothing). All state lives in `form`.
    @ViewBuilder
    private var feedback: some View {
        ChoiceSection(question: BallControlTexts.controlQuestion) {
            ForEach(BallCatchControl.allCases, id: \.self) { a in
                ChoiceChip(title: BallControlTexts.name(a), selected: form.catchControl == a) { form.toggle(a) }
            }
        }
        ChoiceSection(question: BallControlTexts.exertionQuestion + " (0 = gar nicht, 10 = sehr)") {
            ForEach(BallFeedbackForm.exertionRange, id: \.self) { v in
                ChoiceChip(title: "\(v)", selected: form.exertion == v) { form.toggle(exertion: v) }
                    .accessibilityLabel("\(v) von 10")
            }
        }
        ChoiceSection(question: BallControlTexts.dropsQuestion) {
            ForEach(BallDrops.allCases, id: \.self) { d in
                ChoiceChip(title: BallControlTexts.name(d), selected: form.drops == d) { form.toggle(d) }
            }
        }
        Text(BallControlTexts.selfReportNote)
            .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
    }

    private func facts(_ r: BallControlRecord?) -> [(String, String)] {
        var f = [("Variante", r.map { BallControlTexts.variantName($0.variant) } ?? "–"),
                 ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                 ("Ausführung", "Selbstgesteuert, ohne Messung")]
        if let r, r.plannedSections > 1 {
            f.append(("Abschnitte", "\(r.completedSections) von \(r.plannedSections)"))
            if !r.skippedSections.isEmpty { f.append(("Übersprungen", r.skippedSections.map { String(format: "%02d", $0) }.joined(separator: ", "))) }
            if r.sections?.contains(where: { $0.stance == .bothFeet && r.configuration.protocolConfiguration?.sections[$0.index].stance.isOneLeg == true }) == true {
                f.append(("Stand", "Zweibeinstand statt Einbeinstand gewählt"))
            }
        }
        return f
    }
}

// MARK: History (one timeline per variant; version-1 sessions separately)

struct BallControlHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(BallControlVariant.offered, id: \.self) { variant in
                    let entries = BallControlHistory.entries(model.sessions, variant: variant)
                    SessionTimeline(title: BallControlHistory.title(variant), items: items(entries))
                }
                let legacy = BallControlHistory.legacyEntries(model.sessions)
                if !legacy.isEmpty {
                    SessionTimeline(title: "Frühere Version", items: items(legacy))
                }
                Text(BallControlTexts.overviewNote + " Selbstauskünfte werden nicht mit Messwerten verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func items(_ entries: [BallControlHistory.Entry]) -> [TimelineItem] {
        entries.map { e in
            TimelineItem(id: e.id, date: e.date, title: BallControlHistory.summary(e), detail: nil, completed: e.completed,
                         note: BallControlHistory.differsFromLatest(e, in: entries)
                            ? "Andere Konfiguration – nicht direkt vergleichbar"
                            : BallControlHistory.feedbackNote(e),
                         flagged: false)
        }
    }
}
#endif
