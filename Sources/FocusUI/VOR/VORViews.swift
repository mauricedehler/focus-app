#if canImport(UIKit)
import SwiftUI
import FocusCore

/// The static fixation target: a #77DD77 circle of 24 pt at the exact centre of the usable training rect. No animation,
/// never moved by the gyroscope.
struct VORFixationDot: View {
    let configuration: VORDisplayConfiguration

    var body: some View {
        GeometryReader { g in
            let c = VORFixationLayout.center(width: g.size.width, height: g.size.height)
            Circle()
                .fill(Color(uiColor: UIColor(hex: configuration.targetColorHex)))
                .frame(width: configuration.targetDiameterPoints, height: configuration.targetDiameterPoints)
                .position(x: c.x, y: c.y)
        }
        .transaction { $0.animation = nil }
        .accessibilityHidden(true)
    }
}

struct VORSessionView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller: VORSessionController?
    let configuration: VORModeConfiguration

    var body: some View {
        Group {
            if let c = controller { content(c) } else { Color.black.ignoresSafeArea() }
        }
        .onAppear {
            OrientationLock.set(.portrait)
            guard controller == nil else { return }
            let c = VORSessionController(configuration: configuration, model: model)
            controller = c
            c.start()
        }
        .onChange(of: scenePhase) { _, phase in controller?.scenePhaseChanged(isActive: phase == .active) }
        .onDisappear { controller?.viewDisappeared() }
    }

    private func back() { router.path = [.neuroDrill(VORCancellation.drillId)] }

    @ViewBuilder
    private func content(_ c: VORSessionController) -> some View {
        switch c.stage {
        case .relaxing:
            VORCoolDownView(controller: c)
        case .finished, .aborted:
            if let session = c.result { VORCompletionView(controller: c, session: session, onDone: back) }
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

    private func training(_ c: VORSessionController) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let display = configuration.display {
                VORFixationDot(configuration: display)
                displayOverlay(c)
            } else {
                CountdownTrainingLayout(
                    title: VORCancellation.name, instruction: "Fixiere deinen Daumennagel.",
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

    /// Discreet countdown at the top; pause and end always reachable. Nothing else on the black screen.
    private func displayOverlay(_ c: VORSessionController) -> some View {
        VStack {
            HStack {
                Text(timerText(c)).focusFont(.statLabel).monospacedDigit()
                    .foregroundStyle(TrainingChrome.textSecondary.opacity(0.6))
                Spacer()
                if !c.isPaused {
                    Button("Pause") { c.pause() }.buttonStyle(TrainingControlLabelStyle())
                    Button("Beenden") { c.abort() }.buttonStyle(TrainingControlLabelStyle()).padding(.leading, 20)
                }
            }
            .padding(.horizontal, 20)
            .frame(height: 44)
            Spacer()
        }
    }

    private func timerText(_ c: VORSessionController) -> String {
        if let n = c.countdown { return "\(n)" }
        let s = c.remainingSeconds ?? Int(configuration.trainingDurationMs / 1000)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

// MARK: Cool-down (optional, 10 s, not part of the training time, no sound)

struct VORCoolDownView: View {
    let controller: VORSessionController

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text(VORTexts.coolDownTitle).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                Text(VORTexts.coolDownText).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center).padding(.horizontal, 32)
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

enum VORResultText {
    static func degPerSec(_ v: Double?) -> String { v.map { "\(Int($0.rounded()))\u{00A0}°/s" } ?? "–" }

    static func quality(_ m: VORMotionMetrics) -> String {
        switch m.quality {
        case .reliable: "Ausreichend (\(Int((m.coverage * 100).rounded()))\u{00A0}% der erwarteten Messpunkte)"
        case .insufficient: "Nicht ausreichend"
        case .unavailable: "Nicht verfügbar"
        }
    }

    /// Device-motion facts. Only shown as values when the data quality is reliable.
    static func motionFacts(_ m: VORMotionMetrics) -> [(String, String)] {
        guard m.isReliable else { return [("Datenqualität", quality(m))] }
        return [("Durchschnittliche Drehgeschwindigkeit", degPerSec(m.meanAbsoluteDegPerSec)),
                ("Maximale Drehgeschwindigkeit", degPerSec(m.peakAbsoluteDegPerSec)),
                ("Richtungswechsel", "\(m.directionChanges)"),
                ("Auffällige Bewegungsänderungen", "\(m.abruptEvents)"),
                ("Datenqualität", quality(m))]
    }
}

/// Device-motion section of the result and the session detail (display mode).
struct VORMotionSection: View {
    let record: VORCancellationRecord

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: VORTexts.motionTitle).padding(.horizontal, 4)
            if let m = record.motion {
                if m.sensor != .available {
                    note(VORTexts.sensorUnavailable)
                } else if let metrics = m.metrics ?? record.recomputedMetrics() {
                    if !metrics.isReliable { note(VORTexts.insufficientData) }
                    FactsCard(facts: VORResultText.motionFacts(metrics), valueColor: FocusAccentRole.measurement.color)
                    if metrics.isReliable {
                        ForEach(VORTexts.metricExplanations, id: \.self) { note($0) }
                    }
                }
            }
            note(VORTexts.motionOnly)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
    }
}

struct VORCompletionView: View {
    let controller: VORSessionController
    let session: SessionRecord
    let onDone: () -> Void
    @State private var gaze: VORGazeAnswer?
    @State private var noComplaints = false
    @State private var complaints: Set<VORTolerance> = []

    var body: some View {
        let record = session.vorCancellation
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ResultHeader(arrival: true, activeSeconds: TrainingActivity.activeSeconds(session), completed: session.phase == .completed,
                             title: session.phase == .completed ? VORTexts.resultTitle : "Training beendet",
                             subtitle: record.map { VORHistory.title($0.modeId) } ?? VORCancellation.name)
                    .padding(.top, FocusSpacing.s)
                FactsCard(facts: ArrivalFacts.trimmed([("Trainingsmodus", record?.modeId.displayName ?? "–"),
                                  ("Aktive Trainingszeit", "\(Int(((record?.activeTrainingMs ?? 0) / 1000).rounded())) Sekunden"),
                                  ("Ausführung", "Selbstgesteuert, sitzend")], completed: session.phase == .completed))
                if let record, record.modeId == .display {
                    VORMotionSection(record: record)
                } else {
                    Text(VORTexts.realWorldNoMeasurement).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                }
                if let error = controller.saveError {
                    FocusCard { Text(error).focusFont(.secondary).foregroundStyle(FocusColor.error) }
                }
                ChoiceSection(question: VORTexts.gazeQuestion) {
                    ForEach(VORGazeAnswer.allCases, id: \.self) { a in
                        ChoiceChip(title: VORTexts.name(a), selected: gaze == a) { gaze = a }
                    }
                }
                ChoiceSection(question: VORTexts.toleranceQuestion) {
                    ChoiceChip(title: VORTexts.noComplaints, selected: noComplaints) { noComplaints = true; complaints = [] }
                    ForEach(VORTolerance.allCases, id: \.self) { t in
                        ChoiceChip(title: VORTexts.name(t), selected: complaints.contains(t)) {
                            noComplaints = false
                            if complaints.contains(t) { complaints.remove(t) } else { complaints.insert(t) }
                        }
                    }
                }
                if !complaints.isEmpty { SafetyNoticeCard(text: VORTexts.complaintNotice) }
                Text("Deine Antworten sind eine Selbstauskunft und werden als solche gespeichert.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StickyActionBar {
                Button("Training beenden") {
                    if gaze != nil || noComplaints || !complaints.isEmpty {
                        controller.saveFeedback(VORFeedback(gaze: gaze, complaints: VORTolerance.allCases.filter(complaints.contains),
                                                            toleranceAnswered: noComplaints || !complaints.isEmpty, recordedAt: .now))
                        if controller.saveError != nil { return }
                    }
                    onDone()
                }
                .buttonStyle(PrimaryButtonStyle(showsArrow: false))
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(VORCancellation.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
    }
}

// MARK: History (separated by mode; no comparison between the modes)

struct VORHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                ForEach(VORMode.allCases, id: \.self) { mode in
                    let entries = VORHistory.entries(model.sessions, mode: mode)
                    SessionTimeline(title: VORHistory.title(mode), items: entries.map { e in
                        TimelineItem(id: e.id, date: e.date, title: VORHistory.summary(e), detail: nil, completed: e.completed,
                                     note: VORHistory.differsFromLatest(e, in: entries)
                                        ? "Andere Konfiguration – nicht direkt vergleichbar"
                                        : e.feedback?.gaze.map { "Blick auf dem Ziel laut Selbstauskunft: \(VORTexts.name($0))" },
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
