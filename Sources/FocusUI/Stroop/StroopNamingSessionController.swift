#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Black stage with one centred colour word (and the practice hint below it). The word is hidden from VoiceOver during
/// the training so it never announces the word – and with it nothing of the colour answer.
final class StroopNamingStageView: UIView {
    private let wordLabel = UILabel()
    private let hintLabel = UILabel()
    private let palette: StroopPalette
    private let baseFontPoints: Double

    init(configuration: StroopNamingConfiguration) {
        palette = configuration.palette
        baseFontPoints = configuration.wordFontBasePoints
        super.init(frame: .zero)
        backgroundColor = .black
        accessibilityIgnoresInvertColors = true
        isUserInteractionEnabled = false
        wordLabel.textAlignment = .center
        wordLabel.numberOfLines = 1
        wordLabel.adjustsFontSizeToFitWidth = true
        wordLabel.minimumScaleFactor = 0.5
        wordLabel.isHidden = true
        wordLabel.isAccessibilityElement = false
        hintLabel.textAlignment = .center
        hintLabel.numberOfLines = 0
        hintLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        hintLabel.textColor = UIColor(white: 1, alpha: 0.8)
        hintLabel.isHidden = true
        addSubview(wordLabel)
        addSubview(hintLabel)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let fontPoints = (baseFontPoints * min(1.35, max(0.85, Double(bounds.width) / 393))).rounded()
        wordLabel.font = .systemFont(ofSize: fontPoints, weight: .bold)
        let h = CGFloat(fontPoints) * 1.3
        wordLabel.frame = CGRect(x: 20, y: bounds.midY - h / 2, width: bounds.width - 40, height: h)
        hintLabel.frame = CGRect(x: 20, y: wordLabel.frame.maxY + 20, width: bounds.width - 40, height: 60)
    }

    func show(_ word: StroopColor, ink: StroopColor, hint: String?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        wordLabel.text = word.word
        wordLabel.textColor = UIColor(hex: palette.hex(ink))
        wordLabel.isHidden = false
        hintLabel.text = hint
        hintLabel.isHidden = hint == nil
        CATransaction.commit()
    }

    func clear() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        wordLabel.isHidden = true
        hintLabel.isHidden = true
        CATransaction.commit()
    }
}

/// Runs one Stroop Classic / Movement session: practice (optional) → practice done → 3 s preparation + 30 words at
/// 1 500 ms → cool-down → result. All timing lives in the existing `StroopPacedEngine` (unchanged); this class draws
/// the due word in a frame and records that frame's timing – the same frame rule as Stroop-Klatschen. No answers, no
/// movement data. Autosave at training start, at every word change, pause, resume, end, abort, relaxation, feedback.
@MainActor
@Observable
final class StroopNamingSessionController: StroopColorCheckDriving {
    enum Stage: Equatable {
        case ready, colorCheck, practicing, practiceDone, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String)
    }

    let configuration: StroopNamingConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var progress = 0.0
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?
    private(set) var practiceRuns = 0
    private var pausedFromPractice = false
    /// The shared colour check of the Stroop module (same model and view as Stroop Reaction), before practice / training.
    private(set) var colorCheck: StroopColorCheck
    let colorContext: StroopColorContext

    @ObservationIgnored let stageView: StroopNamingStageView
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let seed: UInt64
    @ObservationIgnored private let sequence: StroopSequence.Result
    @ObservationIgnored private var engine: StroopPacedEngine?
    @ObservationIgnored private var practice: StroopPacedEngine?
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: StroopNamingConfiguration, model: AppModel, seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        self.configuration = configuration
        self.model = model
        self.seed = seed
        sequence = StroopNamingSequence.main(seed: seed, configuration: configuration)
        colorCheck = StroopColorCheck.make(seed: seed)
        colorContext = StroopColorContext(invertColors: UIAccessibility.isInvertColorsEnabled, grayscale: UIAccessibility.isGrayscaleEnabled,
                                          differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor,
                                          darkerSystemColors: UIAccessibility.isDarkerSystemColorsEnabled)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.relaxationSeconds) * 1000)
        stageView = StroopNamingStageView(configuration: configuration)
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var isPracticing: Bool { stage == .practicing || (isPaused && pausedFromPractice) }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        link.isPaused = true                              // nothing to draw during the colour check
        displayLink = link
        stage = .colorCheck
    }

    // MARK: Colour check (shared with Stroop Reaction; no colour-vision test, no diagnosis)

    var colorCheckPalette: StroopPalette { configuration.palette }
    var colorCheckContinueTitle: String { configuration.practice ? "Weiter zur Übung" : "Weiter zum Training" }

    func answerColor(_ c: StroopColor) {
        guard stage == .colorCheck else { return }
        colorCheck.answer(c)
    }

    func repeatColorCheck() {
        guard stage == .colorCheck else { return }
        colorCheck = StroopColorCheck.make(seed: seed &+ UInt64(colorCheck.order.count + colorCheck.answers.count))
    }

    func skipColorCheck() {
        guard stage == .colorCheck else { return }
        colorCheck.skipped = true
        afterColorCheck()
    }

    func finishColorCheck() {
        guard stage == .colorCheck, colorCheck.isComplete else { return }
        afterColorCheck()
    }

    private func afterColorCheck() {
        displayLink?.isPaused = false
        if configuration.practice { startPractice() } else { startTraining() }
    }

    private func startPractice() {
        guard let now = nowMs() else { return }
        var e = StroopPacedEngine(plan: StroopNamingSequence.practice(seed: seed &+ UInt64(practiceRuns)), intervalMs: configuration.practiceIntervalMs,
                                  preparationMs: Double(configuration.preparationSeconds) * 1000, neutralTailMs: 0, playsCompletionGong: false)
        e.start(atMs: now)
        practice = e
        practiceRuns += 1
        countdown = e.frame(atMs: now).countdown
        stage = .practicing
    }

    func repeatPractice() {
        guard stage == .practiceDone else { return }
        startPractice()
        displayLink?.isPaused = false
    }

    func startTraining() {
        guard stage == .colorCheck || stage == .practiceDone, let now = nowMs() else { return }
        practice = nil
        var e = StroopPacedEngine(plan: sequence.trials, intervalMs: configuration.stimulusIntervalMs,
                                  preparationMs: Double(configuration.preparationSeconds) * 1000, neutralTailMs: 0, playsCompletionGong: true)
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: StroopClap.drillId, drillVersion: StroopClap.version, difficultyLevel: nil,
                                                    stimulusSeed: seed),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        var r = StroopNamingRecord(configuration: configuration, seed: seed, sequence: sequence)
        r.practiceRuns = practiceRuns
        r.colorCheck = colorCheck
        r.colorContext = colorContext
        s.stroopNaming = r
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: now)
        } catch {
            stage = .failed("\(error)")
            return
        }
        session = s
        e.start(atMs: now)
        countdown = e.frame(atMs: now).countdown
        engine = e
        model.autosave(s)
        displayLink?.isPaused = false
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running || stage == .practicing, let now = nowMs() else { return }
        pausedFromPractice = stage == .practicing
        if pausedFromPractice { practice?.pause(atMs: now) } else { engine?.pause(atMs: now) }
        displayLink?.isPaused = true
        stageView.clear()
        UIApplication.shared.isIdleTimerDisabled = false
        if !pausedFromPractice {
            session?.stroopNaming?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine?.timeline.activeMs(atMs: now) ?? 0,
                                                                  startedAtSessionMs: now, durationMs: nil))
            try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
            syncTrials()
            persist()
        }
        stage = .paused(reason)
    }

    func resume() {
        guard case .paused = stage, let now = nowMs() else { return }
        if pausedFromPractice {
            practice?.resume(atMs: now)
        } else {
            engine?.resume(atMs: now)
            closeOpenPause(at: now)
            try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
            persist()
        }
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        stage = pausedFromPractice ? .practicing : .running
    }

    /// Ends early. No gong, no relaxation. Ending in the practice stores nothing (no training took place).
    func abort() {
        guard stage == .running || isPaused || stage == .practicing || stage == .practiceDone || stage == .colorCheck,
              let now = nowMs() else { return }
        engine?.abort(atMs: now)
        practice?.abort(atMs: now)
        stopDisplayLink()
        stageView.clear()
        guard session != nil else {
            UIApplication.shared.isIdleTimerDisabled = false
            stage = .aborted
            return
        }
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        saveFinal(at: now)
        stage = .aborted
    }

    func skipRelaxation() {
        guard stage == .relaxing, let now = nowMs() else { return }
        endRelaxation(.skipped, at: now)
    }

    func scenePhaseChanged(isActive: Bool) {
        guard let now = nowMs() else { return }
        switch stage {
        case .running where !isActive, .practicing where !isActive: pause(reason: .appBackgrounded)
        case .relaxing: if isActive { relaxation.resume(atMs: now) } else { relaxation.pause(atMs: now) }
        default: break
        }
    }

    func viewDisappeared() {
        if stage == .running || stage == .practicing { pause(reason: .userPaused) }
        if stage == .relaxing, let now = nowMs() { endRelaxation(.skipped, at: now) }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: StroopNamingFeedback) {
        guard var finished = result else { return }
        finished.stroopNaming?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let frameMs = max(link.targetTimestamp - link.timestamp, 0) * 1000
        // Same rule as Stroop-Klatschen: changes are decided at the estimated display time + half a frame.
        let presentation = PresentationTiming(callbackMs: now, targetTimestampMs: targetMs, frameDurationMs: frameMs > 0 ? frameMs : nil)
        let decisionMs = presentation.estimatedDisplayMs + frameMs / 2
        func timing() -> PresentationTiming {
            PresentationTiming(callbackMs: clock.sessionMs(fromHostSeconds: CACurrentMediaTime()), targetTimestampMs: targetMs,
                               frameDurationMs: frameMs > 0 ? frameMs : nil)
        }
        switch stage {
        case .relaxing: relaxationFrame(atMs: decisionMs)
        case .practicing: practiceFrame(atMs: decisionMs, timing: timing)
        case .running: trainingFrame(atMs: decisionMs, now: now, timing: timing)
        default: break
        }
    }

    private func practiceFrame(atMs ms: Double, timing: () -> PresentationTiming) {
        guard var e = practice else { return }
        for event in e.tick(atMs: ms) {
            switch event {
            case .preparationCountdown(let n): countdown = n
            case .trainingStarted: countdown = nil
            case .finished:
                stageView.clear()
                practice = e
                displayLink?.isPaused = true
                stage = .practiceDone
                return
            default: break
            }
        }
        if let p = e.pendingTrial {
            stageView.show(p.word, ink: p.ink, hint: StroopNamingTexts.practiceHint(p.ink))
            e.markPresented(trialId: p.id, timing: timing())
        }
        practice = e
        updateProgress(e, atMs: ms)
    }

    private func trainingFrame(atMs ms: Double, now: Double, timing: () -> PresentationTiming) {
        guard var e = engine else { return }
        var changed = false
        for event in e.tick(atMs: ms) {
            switch event {
            case .preparationCountdown(let n): countdown = n
            case .trainingStarted:
                countdown = nil
                session?.stroopNaming?.trainingStartedAtSessionMs = now
                changed = true
            case .trialActivated, .trialsSkipped: changed = true
            case .neutral: stageView.clear()
            case .finished:
                stageView.clear()
                engine = e
                session?.stroopNaming?.audioCues = e.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: ms)
                saveFinal(at: ms)
                startRelaxation(atMs: ms)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
        }
        if stage == .running, let p = e.pendingTrial {
            stageView.show(p.word, ink: p.ink, hint: nil)
            e.markPresented(trialId: p.id, timing: timing())
        }
        engine = e
        if changed && stage == .running {
            syncTrials()
            persist()
        }
        if stage == .running { updateProgress(e, atMs: ms) }
    }

    private func updateProgress(_ e: StroopPacedEngine, atMs ms: Double) {
        let f = e.frame(atMs: ms)
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        let p = e.trainingDurationMs > 0 ? (e.trainingActiveMs(atMs: ms) / e.trainingDurationMs * 100).rounded() / 100 : 0
        if p != progress { progress = p }
    }

    // MARK: Relaxation

    private func startRelaxation(atMs ms: Double) {
        guard configuration.relaxationSeconds > 0 else { stopDisplayLink(); stage = .finished; return }
        relaxation.start(atMs: ms)
        relaxationRemainingSeconds = relaxation.remainingSeconds(atMs: ms)
        UIApplication.shared.isIdleTimerDisabled = true
        stage = .relaxing
    }

    private func relaxationFrame(atMs ms: Double) {
        if relaxation.isElapsed(atMs: ms) { endRelaxation(.completed, at: ms); return }
        let remaining = relaxation.remainingSeconds(atMs: ms)
        if remaining != relaxationRemainingSeconds { relaxationRemainingSeconds = remaining }
    }

    private func endRelaxation(_ outcome: ConvergenceRelaxation.Outcome, at ms: Double) {
        guard stage == .relaxing else { return }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        if var finished = result {
            finished.stroopNaming?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds, outcome: outcome,
                                                                      elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncTrials() {
        guard let e = engine else { return }
        let log = e.trials.map(StroopNamingTrialLog.init)
        session?.stroopNaming?.trials = log
        session?.stroopNaming?.timing = StroopNamingTiming(log)
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.stroopNaming, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.stroopNaming = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard session != nil else { return }
        session?.stroopNaming?.activeTrainingMs = engine?.trainingActiveMs(atMs: now) ?? 0
        syncTrials()
        guard var finished = session else { return }
        finished.stroopNaming?.trainingEndedAtSessionMs = now
        finished.environment?.captureEnd()
        saveError = model.save(finished)
        session = nil
        result = finished
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func persist() { if let session { model.autosave(session) } }

    private func nowMs() -> Double? { clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) } }
}
#endif
