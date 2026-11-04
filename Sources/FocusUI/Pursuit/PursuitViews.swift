#if canImport(UIKit)
import SwiftUI
import FocusCore

struct PursuitTargetRepresentable: UIViewRepresentable {
    let view: PursuitTargetView
    func makeUIView(context: Context) -> PursuitTargetView { view }
    func updateUIView(_ uiView: PursuitTargetView, context: Context) {}
}

struct PursuitSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: PursuitSessionController?
    let configuration: PursuitModeConfiguration

    private var requiresLandscape: Bool { configuration.display?.orientation == .landscape }
    /// Real-World Pursuit follows a thumb or an object; stored original sessions (no target) followed the own thumb.
    private var realWorldInstruction: String {
        if case .realWorld(let r) = configuration, r.target != nil { return "Folge dem Daumen oder Gegenstand mit den Augen." }
        return "Folge deinem Daumen mit den Augen."
    }

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let c = controller { content(c) } else if requiresLandscape { rotateHint } else { Color.black.ignoresSafeArea() }
            }
            .onAppear {
                if requiresLandscape { OrientationLock.set(.landscape) }
                startIfReady(size: geometry.size)
            }
            .onChange(of: geometry.size) { _, size in startIfReady(size: size) }
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onChange(of: controller?.stage) { _, stage in
            if stage == .relaxing || stage == .finished || stage == .aborted { OrientationLock.set(.portrait) }
        }
        .onDisappear {
            controller?.viewDisappeared()
            OrientationLock.set(.portrait)
        }
    }

    /// Starts only once the layout is landscape where required (the trajectory is laid out in the final geometry and no
    /// preparation time is lost while rotating).
    private func startIfReady(size: CGSize) {
        guard controller == nil, size.width > 0, !requiresLandscape || size.width > size.height else { return }
        let c = PursuitSessionController(configuration: configuration, model: model)
        c.targetView?.frame = CGRect(origin: .zero, size: size)
        controller = c
        c.start()
    }

    private func back() { router.path = [.neuroDrill(SmoothPursuit.drillId)] }

    private var rotateHint: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "rotate.right").font(.largeTitle).foregroundStyle(.white.opacity(0.7))
                Text("Halte dein Gerät waagerecht").font(.headline).foregroundStyle(.white)
                Text("Das Training startet im Querformat.").font(.footnote).foregroundStyle(.white.opacity(0.6))
                Button("Zurück") { if !router.path.isEmpty { router.path.removeLast() } }
                    .font(.footnote).foregroundStyle(.white.opacity(0.6)).padding(.top, 8)
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private func content(_ c: PursuitSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            PursuitCoolDownView(controller: c)
        case .finished, .aborted:
            if let session = c.result { PursuitCompletionView(controller: c, session: session, onDone: back) }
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
        default:
            training(c)
        }
    }

    private func training(_ c: PursuitSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let v = c.targetView {
                PursuitTargetRepresentable(view: v)
                displayControls(c)
            } else {
                CountdownTrainingLayout(
                    title: SmoothPursuit.name,
                    instruction: realWorldInstruction,
                    timerText: timerText(c), isPreparation: c.countdown != nil,
                    progress: c.countdown == nil ? 1 - Double(c.remainingSeconds ?? 40) / (configuration.trainingDurationMs / 1000) : nil,
                    showsControls: !c.isPaused, onClose: { c.pause() }, onPause: { c.pause() })
            }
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

    /// Countdown during the preparation, pause and end at the bottom corners (away from the path).
    private func displayControls(_ c: PursuitSessionController) -> some View {
        ZStack {
            if let n = c.countdown {
                Text("\(n)").font(.system(size: 15, weight: .medium).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 10)
            }
            if !c.isPaused {
                VStack {
                    Spacer()
                    HStack {
                        Button("Pause") { c.pause() }.buttonStyle(TrainingControlLabelStyle())
                        Spacer()
                        Button("Beenden") { c.abort() }.buttonStyle(TrainingControlLabelStyle())
                    }
                    .padding(.horizontal, 24).padding(.bottom, 8)
                }
            }
        }
    }

    private func timerText(_ c: PursuitSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Cool-down (optional, 10 s, not part of the training time, no sound)

struct PursuitCoolDownView: View {
    let controller: PursuitSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(PursuitTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                Text(PursuitTexts.coolDownText).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center).padding(.horizontal, 32)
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

// MARK: Result and optional feedback

struct PursuitCompletionView: View {
    let controller: PursuitSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var tracking: PursuitTrackingAnswer?
    @State private var strain: Int?
    @State private var noComplaints = false
    @State private var complaints: Set<PursuitComplaint> = []

    var body: some View {
        let record = session.smoothPursuit
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: record.map { PursuitHistory.title(variant: $0.configuration.variant) } ?? SmoothPursuit.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: session.phase == .completed))
                Text(record?.modeId == .display ? PursuitTexts.displayNoMeasurement : PursuitTexts.realWorldNoMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: PursuitTexts.trackingQuestion) {
                    ForEach(PursuitTrackingAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: PursuitTexts.name(a), selected: tracking == a) { tracking = a }
                    }
                }
                ChoiceSection(question: PursuitTexts.strainQuestion + " (0 = gar nicht, 10 = sehr)") {
                    ForEach(0...10, id: \.self) { v in
                        ChoiceChip(title: "\(v)", selected: strain == v) { strain = v }
                    }
                }
                ChoiceSection(question: PursuitTexts.complaintsQuestion) {
                    ChoiceChip(title: PursuitTexts.noComplaints, selected: noComplaints) { noComplaints = true; complaints = [] }
                    ForEach(PursuitComplaint.allCases, id: \.self) { c in
                        ChoiceChip(title: PursuitTexts.name(c), selected: complaints.contains(c)) {
                            noComplaints = false
                            if complaints.contains(c) { complaints.remove(c) } else { complaints.insert(c) }
                        }
                    }
                }
                if !complaints.isEmpty { SafetyNoticeCard(text: PursuitTexts.complaintNotice) }
                Text("Alle Fragen sind freiwillig. Deine Antworten sind eine Selbstauskunft und werden als solche gespeichert.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if tracking != nil || strain != nil || noComplaints || !complaints.isEmpty {
                        controller.saveFeedback(PursuitFeedback(tracking: tracking, eyeStrain: strain,
                                                                complaints: PursuitComplaint.allCases.filter(complaints.contains),
                                                                complaintsAnswered: noComplaints || !complaints.isEmpty, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(SmoothPursuit.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: PursuitRecord?) -> [(String, String)] {
        var f = [("Variante", r.map { PursuitTexts.variantName($0.configuration.variant) } ?? "–"),
                 ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden")]
        if let d = r?.display, let v = r?.configuration.variant {
            f.append(("Dargestellte Bahn", "\(d.presentedCycles) von \(d.plannedCycles) " + PursuitTexts.cycleUnit(v, plural: true)))
        }
        else { f.append(("Ausführung", "Selbstgesteuert, ohne Ton")) }
        return f
    }
}

// MARK: History (separated by mode)

struct PursuitHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(PursuitVariant.allCases, id: \.self) { variant in
                    let entries = PursuitHistory.entries(model.sessions, variant: variant)
                    SessionTimeline(title: PursuitHistory.title(variant: variant), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: PursuitHistory.summary(e), detail: nil, completed: e.completed,
                                     note: PursuitHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.tracking.map { "Zielverfolgung laut Selbstauskunft: \(PursuitTexts.name($0))" },
                                     flagged: e.feedback?.reportedComplaints == true)
                    })
                }
                Text(PursuitTexts.variantOverviewNote)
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
