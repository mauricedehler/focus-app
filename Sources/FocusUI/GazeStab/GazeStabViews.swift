#if canImport(UIKit)
import SwiftUI
import FocusCore

/// The display anchor: 24 pt #77DD77 circle with a 4 pt dark core, placed in the exact centre of the full screen
/// (safe areas ignored). Static: no animation, no pulsing, no colour or brightness change, never moves.
struct GazeStabAnchorView: View {
    let anchor: GazeStabAnchor

    var body: some View {
        GeometryReader { g in
            let c = anchor.center(width: g.size.width, height: g.size.height)
            ZStack {
                Circle().fill(Color(uiColor: UIColor(hex: anchor.colorHex))).frame(width: anchor.diameterPoints, height: anchor.diameterPoints)
                Circle().fill(Color(uiColor: UIColor(hex: anchor.coreColorHex))).frame(width: anchor.coreDiameterPoints, height: anchor.coreDiameterPoints)
            }
            .position(x: c.x, y: c.y)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transaction { $0.animation = nil }
    }
}

struct GazeStabSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: GazeStabSessionController?
    let configuration: GazeStabConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = GazeStabSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(GazeStabilization.drillId)] }

    @ViewBuilder
    private func content(_ c: GazeStabSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            GazeStabCoolDownView(controller: c)
        case .finished, .aborted:
            if let session = c.result { GazeStabCompletionView(controller: c, session: session, onDone: back) }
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

    private func training(_ c: GazeStabSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let anchor = configuration.anchor {
                GazeStabAnchorView(anchor: anchor)
                displayChrome(c)
            } else {
                CountdownTrainingLayout(
                    title: GazeStabTexts.phaseName(c.phase), instruction: instruction(c),
                    timerText: timerText(c), isPreparation: c.countdown != nil,
                    progress: c.countdown == nil ? c.progress : nil,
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

    /// Real world: the phase hint replaces the instruction line while it is shown.
    private func instruction(_ c: GazeStabSessionController) -> String {
        if c.countdown != nil { return GazeStabTexts.phaseInstruction(.horizontal) }
        if c.showsPhaseHint { return GazeStabTexts.phaseHint }
        if c.showsPreAnnouncement { return GazeStabTexts.preAnnouncement }
        return GazeStabTexts.phaseInstruction(c.phase)
    }

    /// Display mode: phase and time small at the top, hints below them, pause and end at the bottom – far from the
    /// anchor, muted, no motion. The anchor itself is drawn separately and never shifts.
    private func displayChrome(_ c: GazeStabSessionController) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(c.countdown != nil ? "Vorbereitung" : GazeStabTexts.phaseName(c.phase))
                Text("·").accessibilityHidden(true)
                Text(timerText(c)).monospacedDigit()
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(TrainingChrome.textSecondary.opacity(0.7))
            .accessibilityElement(children: .combine)
            Text(hintText(c) ?? " ")
                .font(.system(size: 15))
                .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                .accessibilityHidden(hintText(c) == nil)
            Spacer()
            if !c.isPaused {
                HStack {
                    Button("Pause") { c.pause() }.buttonStyle(TrainingControlLabelStyle())
                        .frame(minWidth: 64, minHeight: 44).contentShape(Rectangle())
                        .accessibilityLabel("Training pausieren")
                    Spacer()
                    Button("Beenden") { c.abort() }.buttonStyle(TrainingControlLabelStyle())
                        .frame(minWidth: 64, minHeight: 44).contentShape(Rectangle())
                        .accessibilityLabel("Training beenden")
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .transaction { $0.animation = nil }
    }

    private func hintText(_ c: GazeStabSessionController) -> String? {
        if c.countdown != nil { return GazeStabTexts.phaseInstruction(.horizontal) }
        if c.showsPhaseHint { return GazeStabTexts.phaseHint }
        if c.showsPreAnnouncement { return GazeStabTexts.preAnnouncement }
        return nil
    }

    private func timerText(_ c: GazeStabSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? configuration.protocolConfiguration.phaseSeconds * 2
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Cool-down (optional, 15 s in three calm parts, not part of the training time, no sound)

struct GazeStabCoolDownView: View {
    let controller: GazeStabSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(GazeStabTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    .accessibilityAddTraits(.isHeader)
                Text(GazeStabTexts.coolDownText(controller.coolDownPart, mode: controller.mode))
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

struct GazeStabCompletionView: View {
    let controller: GazeStabSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var clarity: GazeStabClarity?
    @State private var noComplaints = false
    @State private var complaints: Set<GazeStabTolerance> = []
    @State private var exertion: Int?

    var body: some View {
        let record = session.gazeStabilization
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? "Training abgeschlossen" : "Training beendet",
                             subtitle: record.map { GazeStabHistory.title($0.modeId) } ?? GazeStabilization.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed(facts(record), completed: session.phase == .completed))
                Text(record?.modeId == .display ? GazeStabTexts.displayNoMeasurement : GazeStabTexts.realWorldNoMeasurement)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                if record?.audio.outputUnavailable == true {
                    Text(GazeStabTexts.audioUnavailable).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: GazeStabTexts.clarityQuestion) {
                    ForEach(GazeStabClarity.allCases, id: \.self) { a in
                        ChoiceChip(title: GazeStabTexts.name(a), selected: clarity == a) { clarity = clarity == a ? nil : a }
                    }
                }
                ChoiceSection(question: GazeStabTexts.toleranceQuestion) {
                    ChoiceChip(title: GazeStabTexts.noComplaints, selected: noComplaints) {
                        noComplaints.toggle()
                        if noComplaints { complaints = [] }
                    }
                    ForEach(GazeStabTolerance.allCases, id: \.self) { t in
                        ChoiceChip(title: GazeStabTexts.name(t), selected: complaints.contains(t)) {
                            noComplaints = false
                            if complaints.contains(t) { complaints.remove(t) } else { complaints.insert(t) }
                        }
                    }
                }
                if !complaints.isEmpty { SafetyNoticeCard(text: GazeStabTexts.complaintNotice) }
                ChoiceSection(question: GazeStabTexts.exertionQuestion + " (0 = gar nicht, 10 = sehr)") {
                    ForEach(0...10, id: \.self) { v in
                        ChoiceChip(title: "\(v)", selected: exertion == v) { exertion = exertion == v ? nil : v }
                            .accessibilityLabel("\(v) von 10")
                    }
                }
                Text(GazeStabTexts.selfReportNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if clarity != nil || exertion != nil || noComplaints || !complaints.isEmpty {
                        controller.saveFeedback(GazeStabFeedback(clarity: clarity,
                                                                 complaints: GazeStabTolerance.allCases.filter(complaints.contains),
                                                                 toleranceAnswered: noComplaints || !complaints.isEmpty,
                                                                 exertion: exertion, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(GazeStabilization.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }

    private func facts(_ r: GazeStabRecord?) -> [(String, String)] {
        [("Trainingsmodus", r?.modeId.displayName ?? "–"),
         ("Aktive Trainingszeit", "\(Int(((r?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
         ("Ablauf", "\(Int((r?.horizontalActiveMs ?? 0) / 1000)) s horizontal · \(Int((r?.verticalActiveMs ?? 0) / 1000)) s vertikal"),
         ("Ton", r.map { GazeStabTexts.audioName($0.configuration.audio) } ?? "–")]
    }
}

// MARK: History (separated by mode)

struct GazeStabHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(GazeStabMode.allCases, id: \.self) { mode in
                    let entries = GazeStabHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: GazeStabHistory.title(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: GazeStabHistory.summary(e), detail: nil, completed: e.completed,
                                     note: GazeStabHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.clarity.map { "Ziel laut Selbstauskunft: \(GazeStabTexts.name($0))" },
                                     flagged: e.feedback?.reportedComplaints == true)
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
}
#endif
