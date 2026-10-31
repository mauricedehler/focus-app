#if canImport(UIKit)
import SwiftUI
import FocusCore

struct TongueSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: TongueSessionController?
    let configuration: TongueConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = TongueSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(TongueCircles.drillId)] }

    @ViewBuilder
    private func content(_ c: TongueSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            TongueCoolDownView(controller: c)
        case .finished, .aborted:
            if let session = c.result { TongueCompletionView(controller: c, session: session, onDone: back) }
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

    /// The real-world training layout shared by all screen-free drills: phase as the title, what to do and what comes
    /// next as the instruction, the remaining time large in the centre, progress, close and pause.
    private func training(_ c: TongueSessionController) -> some View {
        ZStack {
            CountdownTrainingLayout(
                title: c.countdown != nil ? "Gleich geht es los" : TongueTexts.phaseTitle(c.phase.kind),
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

    private func instruction(_ c: TongueSessionController) -> String {
        if c.countdown != nil {
            let first = configuration.protocolConfiguration.phases[0]
            return "Zuerst: \(TongueTexts.phaseTitle(first.kind)). Lippen locker, Zähne leicht auseinander."
        }
        return [TongueTexts.phaseInstruction(c.phase.kind), TongueTexts.next(c.nextPhase)].joined(separator: "\n")
    }

    private func timerText(_ c: TongueSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.protocolConfiguration.trainingDurationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Cool-down (optional, 10 s in two parts, not part of the training time, no sound)

struct TongueCoolDownView: View {
    let controller: TongueSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(TongueTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    .accessibilityAddTraits(.isHeader)
                Text(TongueTexts.coolDownText(controller.coolDownPart))
                    .foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center).padding(.horizontal, 32)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(controller.relaxationRemainingSeconds ?? 0)").font(.title2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.4)).padding(.top, 8)
                    .accessibilityLabel("Noch \(controller.relaxationRemainingSeconds ?? 0) Sekunden")
                Spacer()
                Button("Überspringen") { controller.skipRelaxation() }
                    .font(.footnote).foregroundStyle(.white.opacity(0.55))
                    .frame(minWidth: 120, minHeight: 44).contentShape(Rectangle())
                    .padding(.bottom, 8)
            }
            .transaction { $0.animation = nil }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

// MARK: Result and optional feedback

struct TongueCompletionView: View {
    let controller: TongueSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var control: TongueControlAnswer?
    @State private var relaxation: TongueRelaxationAnswer?
    @State private var noComplaints = false
    @State private var complaints: Set<TongueComplaint> = []
    @State private var attention: Int?

    var body: some View {
        let record = session.tongueCircles
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: record.map { TongueHistory.title($0.variant) } ?? TongueCircles.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: session.phase == .completed))
                Text(TongueTexts.noMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: TongueTexts.controlQuestion) {
                    ForEach(TongueControlAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: TongueTexts.name(a), selected: control == a) { control = control == a ? nil : a }
                    }
                }
                ChoiceSection(question: TongueTexts.relaxationQuestion) {
                    ForEach(TongueRelaxationAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: TongueTexts.name(a), selected: relaxation == a) { relaxation = relaxation == a ? nil : a }
                    }
                }
                ChoiceSection(question: TongueTexts.complaintsQuestion) {
                    ChoiceChip(title: TongueTexts.noComplaints, selected: noComplaints) {
                        noComplaints.toggle()
                        if noComplaints { complaints = [] }
                    }
                    ForEach(TongueComplaint.allCases, id: \.self) { c in
                        ChoiceChip(title: TongueTexts.name(c), selected: complaints.contains(c)) {
                            noComplaints = false
                            if complaints.contains(c) { complaints.remove(c) } else { complaints.insert(c) }
                        }
                    }
                }
                if !complaints.isEmpty { SafetyNoticeCard(text: TongueTexts.complaintNotice) }
                ChoiceSection(question: TongueTexts.attentionQuestion + " (0 = gar nicht, 10 = sehr)") {
                    ForEach(0...10, id: \.self) { v in
                        ChoiceChip(title: "\(v)", selected: attention == v) { attention = attention == v ? nil : v }
                            .accessibilityLabel("\(v) von 10")
                    }
                }
                Text(TongueTexts.attentionNote + " " + TongueTexts.selfReportNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if control != nil || relaxation != nil || attention != nil || noComplaints || !complaints.isEmpty {
                        controller.saveFeedback(TongueFeedback(control: control, relaxation: relaxation,
                                                               complaints: TongueComplaint.allCases.filter(complaints.contains),
                                                               complaintsAnswered: noComplaints || !complaints.isEmpty,
                                                               attentionNow: attention, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(TongueCircles.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: TongueRecord?) -> [(String, String)] {
        [("Variante", r.map { TongueTexts.variantName($0.variant) } ?? "–"),
         ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
         ("Ausführung", "Selbstgesteuert, ohne Messung"),
         ("Ton", r.map { TongueTexts.audioName($0.configuration.audio) } ?? "–")]
    }
}

// MARK: History (one timeline per variant)

struct TongueHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(TongueVariant.allCases, id: \.self) { variant in
                    let entries = TongueHistory.entries(model.sessions, variant: variant)
                    SessionTimeline(title: TongueHistory.title(variant), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: TongueHistory.summary(e), detail: nil, completed: e.completed,
                                     note: TongueHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.control.map { "Bewegung laut Selbstauskunft: \(TongueTexts.name($0))" },
                                     flagged: e.feedback?.reportedComplaints == true)
                    })
                }
                Text("Die drei Varianten werden getrennt geführt und nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.m)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
