#if canImport(UIKit)
import SwiftUI
import FocusCore

// Neurodrill 02 – variant overview (Konvergenz & Divergenz, Near-Far Focus) and the Near-Far Focus flow: UNDERSTAND
// (preparation, execution, "Was passiert in deinen Augen?", "Warum diese Übung?", safety), ready screen, EXECUTE,
// completion with the optional self-report.

enum NearFarIntro {
    static var steps: [InstructionStep] {
        let t = NearFarTexts.self
        return [
            InstructionStep(id: 0, title: "Vorbereitung", paragraphs: t.preparationItems + [t.nearTargetNote, t.farTargetNote],
                            visual: .illustration(.nearFar)),
            InstructionStep(id: 1, title: "Nah und fern", paragraphs: ["\(t.nearTitle): \(t.nearInstruction)", "\(t.farTitle): \(t.farInstruction)",
                                                                    t.rhythmNote, t.blinkNote], visual: .illustration(.nearFar)),
            InstructionStep(id: 2, title: t.scienceTitle, paragraphs: [t.accommodation, t.convergence, t.pupil, t.nearResponse],
                            visual: .illustration(.nearFar)),
            InstructionStep(id: 3, title: t.whyTitle, paragraphs: [t.whyText, t.scienceLimit], visual: .illustration(.nearFar)),
            InstructionStep(id: 4, title: "Sicher trainieren", paragraphs: t.safety + [NeuroSafety.urgent], visual: .safety),
        ]
    }

    static let points = ["Stift oder Gegenstand, ein kleines Detail darauf", "Ein gut sichtbares fernes Ziel",
                         "Je 10 Sekunden NAH und FERN, sechsmal", "Normal blinzeln, nichts erzwingen"]
}

/// The two variants of Neurodrill 02 (after DISCOVER).
struct ConvergenceVariantSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Variante wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(ConvergenceVariant.allCases, id: \.self) { v in card(v) }
                Text(NearFarTexts.overviewNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(Convergence.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ v: ConvergenceVariant) -> some View {
        Button { router.show(InstructionGate.entryRoute(v == .nearFar ? .nearFar : .convergence)) } label: {
            FocusCard {
                NeuroIllustration(visual: v == .nearFar ? .nearFar : .convergence).frame(maxWidth: .infinity).frame(height: 96)
                    .accessibilityHidden(true)
                Text(String(format: "%02d ", v.number) + NearFarTexts.variantName(v)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.m)
                if v == .nearFar {
                    Text(NearFarTexts.subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary).padding(.top, 2)
                }
                Text(NearFarTexts.variantFocus(v)).focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Text(NearFarTexts.variantDescription(v)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(NearFarTexts.variantName(v)) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(NearFarTexts.variantName(v)), \(NearFarTexts.variantFocus(v))")
        .accessibilityHint(NearFarTexts.variantDescription(v))
    }
}

struct NearFarInstructionsView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillInstructionsView(steps: NearFarIntro.steps,
                              onFinish: { InstructionGate.markCompleted(.nearFar); router.show(.nearFarReady) },
                              onSkip: { router.show(.nearFarReady) })
            .navigationTitle(NearFarTexts.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct NearFarReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = NearFarConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: NearFarTexts.name,
            subtitle: "\(NearFarTexts.subtitle) · Realitätsmodus",
            instructionsRoute: InstructionGate.instructionsRoute(.nearFar),
            facts: [("Aktive Zeit", "\(Int(configuration.trainingDurationMs / 1000)) Sekunden"),
                    ("Ablauf", "\(configuration.cycles) × \(Int(configuration.nearSeconds)) s nah + \(Int(configuration.farSeconds)) s fern"),
                    ("Equipment", "Stift oder Gegenstand")],
            points: NearFarIntro.points,
            safety: NearFarTexts.safety,
            flowNote: "Nach \(configuration.preparationSeconds) Sekunden Vorbereitung beginnt die Übung mit NAH. " + NearFarTexts.rhythmNote
                + " Am Ende ein sanfter Gong. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. " + NearFarTexts.noMeasurement
        ) {
            EmptyView()
        } onStart: {
            router.show(.nearFarSession(configuration))
        }
    }
}

// MARK: EXECUTE

struct NearFarSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: NearFarSessionController?
    let configuration: NearFarConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = NearFarSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(Convergence.drillId)] }

    @ViewBuilder
    private func content(_ c: NearFarSessionController) -> some View {
        switch c.stage {
        case .finished, .aborted:
            if let session = c.result { NearFarCompletionView(controller: c, session: session, onDone: back) }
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
            ZStack {
                CountdownTrainingLayout(
                    title: c.countdown != nil ? NearFarTexts.preparationTitle : (c.phase == .near ? NearFarTexts.nearTitle : NearFarTexts.farTitle),
                    instruction: instruction(c),
                    timerText: timerText(c), isPreparation: c.countdown != nil,
                    progress: c.countdown == nil ? c.progress : nil,
                    showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
                if c.isPaused {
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
        }
    }

    private func instruction(_ c: NearFarSessionController) -> String {
        if c.countdown != nil { return NearFarTexts.preparationInstruction }
        return NearFarTexts.cycleLine(c.cycle, of: configuration.cycles) + "\n"
            + (c.phase == .near ? NearFarTexts.nearInstruction : NearFarTexts.farInstruction)
    }

    /// The seconds of the current phase (near / far) – what the user needs; the total is shown by the progress bar.
    private func timerText(_ c: NearFarSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.phaseRemainingSeconds ?? Int(configuration.nearSeconds)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Completion and optional self-report

struct NearFarCompletionView: View {
    let controller: NearFarSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var comfort: NearFarComfortAnswer?
    @State private var noComplaints = false
    @State private var symptoms: Set<ConvergenceSymptom> = []

    private var completed: Bool { session.phase == .completed }

    var body: some View {
        let record = session.nearFarFocus
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: completed,
                             title: completed ? "Training abgeschlossen" : "Training beendet", subtitle: NearFarTexts.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([
                    ("Variante", "\(NearFarTexts.name) · \(NearFarTexts.subtitle)"),
                    ("Aktive Trainingszeit", "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                    ("Abgeschlossene Zyklen", "\(record?.completedCycles ?? 0) von \(record?.configuration.cycles ?? 0)"),
                    ("Ausführung", "Realitätsmodus, ohne Messung"),
                ], completed: completed))
                Text(NearFarTexts.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                if completed {
                    ChoiceSection(question: NearFarTexts.comfortQuestion) {
                        ForEach(NearFarComfortAnswer.allCases, id: \.self) { a in
                            ChoiceChip(title: NearFarTexts.name(a), selected: comfort == a) { comfort = comfort == a ? nil : a }
                        }
                    }
                    ChoiceSection(question: NearFarTexts.complaintsQuestion) {
                        ChoiceChip(title: NearFarTexts.noComplaints, selected: noComplaints) {
                            noComplaints.toggle()
                            if noComplaints { symptoms = [] }
                        }
                        ForEach(ConvergenceSymptom.allCases, id: \.self) { s in
                            ChoiceChip(title: s.displayName, selected: symptoms.contains(s)) {
                                noComplaints = false
                                if symptoms.contains(s) { symptoms.remove(s) } else { symptoms.insert(s) }
                            }
                        }
                    }
                    if !symptoms.isEmpty { SafetyNoticeCard(text: NearFarTexts.complaintNotice) }
                    Text(NearFarTexts.selfReportNote)
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    let f = NearFarFeedback(comfort: comfort, symptoms: ConvergenceSymptom.allCases.filter(symptoms.contains),
                                            symptomsAnswered: noComplaints, recordedAt: .now)
                    if completed && !f.isEmpty {
                        controller.saveFeedback(f)
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(NearFarTexts.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}
#endif
