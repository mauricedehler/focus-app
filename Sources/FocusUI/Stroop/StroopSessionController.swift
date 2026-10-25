#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// One answer button (MATCH / KONFLIKT). Reports raw touch-downs with `UITouch.timestamp`. Its look never changes
/// during the session (no blinking between words); whether a touch counts is decided by the engine.
final class StroopAnswerButton: UIView {
    let response: StroopResponse
    private let label = UILabel()
    var onTouchDown: ((TimeInterval) -> Void)?

    init(response: StroopResponse, colorHex: String) {
        self.response = response
        super.init(frame: .zero)
        backgroundColor = UIColor(hex: colorHex)
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        isMultipleTouchEnabled = true
        label.text = response == .match ? "MATCH" : "KONFLIKT"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        addSubview(label)
        isAccessibilityElement = true
        accessibilityLabel = label.text
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 8, dy: 4)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { onTouchDown?(touch.timestamp) }
    }
}

/// Training surface of both modes: pure black, one colour word in the centre (plain label, no animation), an optional
/// hint line (practice) and – display mode only – the two answer buttons at fixed positions above the home indicator.
/// Inverting colours is suppressed for this view: the ink colours are part of the task.
final class StroopStimulusView: UIView {
    private let wordLabel = UILabel()
    private let hintLabel = UILabel()
    private let palette: StroopPalette
    private let baseFontPoints: Double
    private(set) var buttons: [StroopAnswerButton] = []
    private let minimumButtonHeight: CGFloat
    /// Word size used on this screen (stored with the session).
    private(set) var wordFontPoints: Double = 0
    var onResponse: ((TimeInterval, StroopResponse) -> Void)?

    init(configuration: StroopModeConfiguration) {
        palette = configuration.palette
        switch configuration {
        case .display(let c):
            baseFontPoints = c.wordFontBasePoints
            minimumButtonHeight = CGFloat(c.minimumButtonHeightPoints)
            buttons = [StroopAnswerButton(response: .match, colorHex: c.matchButtonHex),
                       StroopAnswerButton(response: .conflict, colorHex: c.conflictButtonHex)]
        case .realWorld(let c):
            baseFontPoints = c.wordFontBasePoints
            minimumButtonHeight = 0
        }
        super.init(frame: .zero)
        backgroundColor = .black
        accessibilityIgnoresInvertColors = true
        isMultipleTouchEnabled = true
        wordLabel.textAlignment = .center
        wordLabel.numberOfLines = 1
        wordLabel.adjustsFontSizeToFitWidth = true
        wordLabel.minimumScaleFactor = 0.5
        wordLabel.isHidden = true
        hintLabel.textAlignment = .center
        hintLabel.numberOfLines = 0
        hintLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        hintLabel.textColor = UIColor(white: 1, alpha: 0.75)
        hintLabel.isHidden = true
        addSubview(wordLabel)
        addSubview(hintLabel)
        for b in buttons {
            b.onTouchDown = { [weak self] t in self?.onResponse?(t, b.response) }
            addSubview(b)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Bottom edge of the word area (above the buttons).
    private var buttonTop: CGFloat {
        guard !buttons.isEmpty else { return bounds.height - safeAreaInsets.bottom }
        return bounds.height - safeAreaInsets.bottom - 28 - buttonHeight
    }
    private var buttonHeight: CGFloat { max(minimumButtonHeight, 76) }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side: CGFloat = 20, gap: CGFloat = 16
        // Word size: base size adapted to the screen width (393 pt reference), never cut off (fits the width).
        wordFontPoints = (baseFontPoints * min(1.35, max(0.85, Double(bounds.width) / 393))).rounded()
        wordLabel.font = .systemFont(ofSize: wordFontPoints, weight: .bold)
        let top = safeAreaInsets.top + 44
        let area = CGRect(x: side, y: top, width: bounds.width - 2 * side, height: max(0, buttonTop - top))
        let wordHeight = CGFloat(wordFontPoints) * 1.3
        wordLabel.frame = CGRect(x: area.minX, y: area.midY - wordHeight / 2, width: area.width, height: wordHeight)
        hintLabel.frame = CGRect(x: area.minX, y: wordLabel.frame.maxY + 18, width: area.width, height: 64)
        guard buttons.count == 2 else { return }
        let w = (bounds.width - 2 * side - gap) / 2
        for (i, b) in buttons.enumerated() {
            b.frame = CGRect(x: side + CGFloat(i) * (w + gap), y: buttonTop, width: w, height: buttonHeight)
        }
    }

    func showWord(_ word: StroopColor, ink: StroopColor) {
        withoutAnimation {
            wordLabel.text = word.word
            wordLabel.textColor = UIColor(hex: palette.hex(ink))
            wordLabel.isHidden = false
        }
    }

    func hideWord() { withoutAnimation { wordLabel.isHidden = true } }

    func setHint(_ text: String?, color: UIColor = UIColor(white: 1, alpha: 0.75)) {
        withoutAnimation {
            hintLabel.text = text
            hintLabel.textColor = color
            hintLabel.isHidden = text == nil
        }
    }

    func setButtonsHidden(_ hidden: Bool) { withoutAnimation { buttons.forEach { $0.isHidden = hidden } } }

    private func withoutAnimation(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }
}

/// Runs one Stroop-Klatschen session (either mode) from the colour check to the result. Timing, trial and touch decisions
/// live in the clock-free `StroopDisplayEngine` / `StroopPacedEngine` / `ConvergenceRelaxationTimer`; this class only
/// reads the monotonic clock, draws, forwards touches, plays the single completion gong and persists the session
/// (autosave at start, training start, every resolved / presented trial, pause, resume, end, abort, relaxation,
/// feedback). The session file is created only when the training starts – colour check and practice are no training.
@MainActor
@Observable
final class StroopSessionController {
    enum Stage: Equatable {
        case colorCheck, practice, practiceDone, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String)
    }

    let configuration: StroopModeConfiguration
    private(set) var stage: Stage = .colorCheck
    private(set) var colorCheck: StroopColorCheck
    let colorContext: StroopColorContext
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var practiceCorrect = 0
    private(set) var practiceTotal = 0
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored let stimulusView: StroopStimulusView
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let seed: UInt64
    @ObservationIgnored private var displayEngine: StroopDisplayEngine?
    @ObservationIgnored private var pacedEngine: StroopPacedEngine?
    @ObservationIgnored private var displayPractice: StroopDisplayPractice?
    @ObservationIgnored private var pacedPractice: StroopPacedEngine?
    @ObservationIgnored private var practiceLocked = false
    @ObservationIgnored private var practiceRuns = 0
    @ObservationIgnored private var practiceTrials: [StroopPracticeTrial] = []
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: StroopModeConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        seed = UInt64.random(in: 1...UInt64(UInt32.max))
        colorCheck = StroopColorCheck.make(seed: seed)
        colorContext = StroopColorContext(invertColors: UIAccessibility.isInvertColorsEnabled, grayscale: UIAccessibility.isGrayscaleEnabled,
                                          differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor,
                                          darkerSystemColors: UIAccessibility.isDarkerSystemColorsEnabled)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.relaxationSeconds) * 1000)
        stimulusView = StroopStimulusView(configuration: configuration)
        switch configuration {
        case .display(let c):
            displayEngine = StroopDisplayEngine(configuration: c, seed: seed)
        case .realWorld(let c):
            let s = StroopSequence.realWorld(seed: seed, configuration: c)
            pacedEngine = StroopPacedEngine(plan: s.trials, intervalMs: c.stimulusIntervalMs, preparationMs: Double(c.preparationSeconds) * 1000,
                                            neutralTailMs: c.neutralTailMs, playsCompletionGong: true)
            realWorldRulesRelaxed = s.rulesRelaxed
            if !c.isConsistent { stage = .failed("Die Konfiguration des Realitätsmodus ist nicht stimmig. Das Training kann nicht starten.") }
        }
        stimulusView.onResponse = { [weak self] timestamp, response in self?.response(timestamp: timestamp, response) }
    }

    @ObservationIgnored private var realWorldRulesRelaxed = false

    var mode: StroopMode { configuration.mode }
    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Colour check (before practice; no diagnosis)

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
        startPractice()
    }

    func finishColorCheck() {
        guard stage == .colorCheck, colorCheck.isComplete else { return }
        startPractice()
    }

    // MARK: Practice (not part of the session, never in the metrics)

    func startPractice() {
        guard stage == .colorCheck || stage == .practiceDone else { return }
        practiceRuns += 1
        practiceTrials = []
        stage = .practice
        UIApplication.shared.isIdleTimerDisabled = true
        switch configuration {
        case .display(let c):
            displayPractice = StroopDisplayPractice(seed: seed &+ UInt64(practiceRuns) &* 7919, configuration: c)
            practiceLocked = false
            showPracticeWord()
        case .realWorld(let c):
            let plan = StroopSequence.practice(seed: seed &+ UInt64(practiceRuns) &* 7919, mode: .realWorld,
                                               matches: c.practiceMatchTrials, conflicts: c.practiceConflictTrials)
            var e = StroopPacedEngine(plan: plan, intervalMs: c.practiceIntervalMs, preparationMs: Double(c.preparationSeconds) * 1000,
                                      neutralTailMs: 0, playsCompletionGong: false)
            clock = SessionClock(originSeconds: CACurrentMediaTime())
            e.start(atMs: 0)
            pacedPractice = e
            countdown = e.frame(atMs: 0).countdown
            stimulusView.hideWord()
            stimulusView.setHint(nil)
            startDisplayLink()
        }
    }

    private func showPracticeWord() {
        guard let p = displayPractice?.current else {
            finishPractice()
            return
        }
        stimulusView.setHint(nil)
        stimulusView.showWord(p.word, ink: p.ink)
    }

    private func practiceAnswer(_ response: StroopResponse) {
        guard !practiceLocked, var practice = displayPractice, let p = practice.current else { return }
        let correct = practice.answer(response) ?? false
        displayPractice = practice
        practiceLocked = true
        stimulusView.hideWord()
        stimulusView.setHint(StroopDisplayPractice.feedback(for: p, correct: correct),
                             color: correct ? UIColor(hex: "#77DD77") : UIColor(white: 1, alpha: 0.9))
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(correct ? 700 : 2200))
            guard let self, self.stage == .practice else { return }
            self.practiceLocked = false
            self.showPracticeWord()
        }
    }

    private func finishPractice() {
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        stimulusView.hideWord()
        stimulusView.setHint(nil)
        if let d = displayPractice {
            practiceTrials = d.trials
            practiceCorrect = d.correctCount
            practiceTotal = d.plan.count
        } else if let p = pacedPractice {
            practiceTrials = p.trials.map { StroopPracticeTrial(word: $0.word, ink: $0.ink, condition: $0.condition, expected: $0.expected) }
            practiceTotal = p.trials.count
        }
        displayPractice = nil
        pacedPractice = nil
        clock = nil
        countdown = nil
        stage = .practiceDone
    }

    // MARK: Training

    func startTraining() {
        guard stage == .practiceDone else { return }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: StroopClap.drillId, drillVersion: StroopClap.version,
                                                    difficultyLevel: nil, stimulusSeed: seed),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        let plan = displayEngine?.plan ?? pacedEngine?.trials.map { StroopTrialPlan(id: $0.id, block: nil, stimulus: $0.stimulus, mode: .realWorld) } ?? []
        var record = StroopClapRecord(configuration: configuration, seed: seed, plannedSequence: plan,
                                      sequenceRulesRelaxed: displayEngine?.rulesRelaxed ?? realWorldRulesRelaxed)
        record.colorCheck = colorCheck
        record.colorContext = colorContext
        record.practice = StroopPracticeSummary(runs: practiceRuns, trials: practiceTrials)
        record.display?.wordFontPoints = stimulusView.wordFontPoints
        record.display?.screenWidthPoints = Double(stimulusView.bounds.width)
        record.display?.screenHeightPoints = Double(stimulusView.bounds.height)
        record.realWorld?.wordFontPoints = stimulusView.wordFontPoints
        s.stroopClap = record
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: 0)
        } catch {
            stage = .failed("\(error)")
            return
        }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        session = s
        displayEngine?.start(atMs: 0)
        pacedEngine?.start(atMs: 0)
        countdown = displayEngine?.frame(atMs: 0).countdown ?? pacedEngine?.frame(atMs: 0).countdown
        stimulusView.hideWord()
        stimulusView.setHint(nil)
        model.autosave(s)
        UIApplication.shared.isIdleTimerDisabled = true
        startDisplayLink()
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        displayEngine?.pause(atMs: now)
        pacedEngine?.pause(atMs: now)
        // Both modes: the word on screen is withdrawn by the engine and never shown again after resuming.
        stimulusView.hideWord()
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        let active = displayEngine?.timeline.activeMs(atMs: now) ?? pacedEngine?.timeline.activeMs(atMs: now) ?? 0
        session?.stroopClap?.pauses.append(ConvergencePause(reason: reason, atActiveMs: active, startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        syncTrials()
        persist()
        stage = .paused(reason)
    }

    func resume() {
        guard case .paused = stage, let now = nowMs() else { return }
        displayEngine?.resume(atMs: now)
        pacedEngine?.resume(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
        persist()
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        stage = .running
    }

    /// Ends early. Everything so far is kept; the session is saved as aborted. No gong, no relaxation.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        displayEngine?.abort(atMs: now)
        pacedEngine?.abort(atMs: now)
        stimulusView.hideWord()
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        stopDisplayLink()
        saveFinal(at: now)
        stage = .aborted
    }

    /// Leaves the practice (no session exists yet, nothing is stored).
    func cancelPractice() {
        guard stage == .practice || stage == .practiceDone || stage == .colorCheck else { return }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        displayPractice = nil
        pacedPractice = nil
    }

    func skipRelaxation() {
        guard stage == .relaxing, let now = nowMs() else { return }
        endRelaxation(.skipped, at: now)
    }

    func scenePhaseChanged(isActive: Bool) {
        guard let now = nowMs() else { return }
        switch stage {
        case .running where !isActive: pause(reason: .appBackgrounded)
        case .relaxing: if isActive { relaxation.resume(atMs: now) } else { relaxation.pause(atMs: now) }
        case .practice where !isActive && pacedPractice != nil:
            // Real-world practice is timed: restart it instead of continuing with a gap.
            finishPractice()
        default: break
        }
    }

    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        if stage == .relaxing, let now = nowMs() { endRelaxation(.skipped, at: now) }
        cancelPractice()
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: StroopFeedback) {
        guard var finished = result else { return }
        finished.stroopClap?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Touch

    private func response(timestamp: TimeInterval, _ response: StroopResponse) {
        if stage == .practice {
            practiceAnswer(response)
            return
        }
        guard let clock, displayEngine != nil else { return }
        let t = clock.sessionMs(fromHostSeconds: timestamp)
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        if case .answered = displayEngine?.respond(response, atMs: t, processedAtMs: now) {
            // Withdraw at once; the next word follows after the inter-trial interval.
            stimulusView.hideWord()
            syncTrials()
            persist()
        } else {
            syncTrials()
        }
    }

    // MARK: Display link

    private func startDisplayLink() {
        stopDisplayLink()
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let frameMs = max(link.targetTimestamp - link.timestamp, 0) * 1000
        // Same rule as `DisplayLinkTrialRunner`: changes are decided at the ESTIMATED display time + half a frame.
        let presentation = PresentationTiming(callbackMs: now, targetTimestampMs: targetMs, frameDurationMs: frameMs > 0 ? frameMs : nil)
        let decisionMs = presentation.estimatedDisplayMs + frameMs / 2
        func timing() -> PresentationTiming {
            PresentationTiming(callbackMs: clock.sessionMs(fromHostSeconds: CACurrentMediaTime()), targetTimestampMs: targetMs,
                               frameDurationMs: frameMs > 0 ? frameMs : nil)
        }
        switch stage {
        case .relaxing:
            relaxationFrame(atMs: decisionMs)
        case .practice:
            practiceFrame(atMs: decisionMs, timing: timing)
        case .running:
            if displayEngine != nil { displayFrame(atMs: decisionMs, now: now, timing: timing) } else { pacedFrame(atMs: decisionMs, now: now, timing: timing) }
        default:
            break
        }
    }

    private func practiceFrame(atMs ms: Double, timing: () -> PresentationTiming) {
        guard var e = pacedPractice else { return }
        for event in e.tick(atMs: ms) {
            switch event {
            case .preparationCountdown(let n): countdown = n
            case .trainingStarted: countdown = nil
            case .neutral: stimulusView.hideWord()
            case .finished:
                pacedPractice = e
                finishPractice()
                return
            default: break
            }
        }
        if let p = e.pendingTrial {
            stimulusView.showWord(p.word, ink: p.ink)
            stimulusView.setHint(StroopTexts.practiceHint(p.expected))
            e.markPresented(trialId: p.id, timing: timing())
        }
        pacedPractice = e
    }

    private func displayFrame(atMs ms: Double, now: Double, timing: () -> PresentationTiming) {
        guard var e = displayEngine else { return }
        for event in e.tick(atMs: ms) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.stroopClap?.trainingStartedAtSessionMs = now
                displayEngine = e
                persist()
            case .finished:
                stimulusView.hideWord()
                stimulusView.setButtonsHidden(true)
                displayEngine = e
                session?.stroopClap?.audioCues = e.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: ms)
                saveFinal(at: ms)
                startRelaxation(atMs: ms)
            case .audio(let cue):
                play(cue)
            default:
                break
            }
        }
        // Draw a due word in this frame and record the frame's timing (measured callback, predicted, estimated).
        if stage == .running, let p = e.pendingTrial {
            stimulusView.showWord(p.word, ink: p.ink)
            e.markPresented(trialId: p.id, timing: timing())
        }
        displayEngine = e
        updateRemaining(e.frame(atMs: ms).remainingSeconds)
    }

    private func pacedFrame(atMs ms: Double, now: Double, timing: () -> PresentationTiming) {
        guard var e = pacedEngine else { return }
        var changed = false
        for event in e.tick(atMs: ms) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.stroopClap?.trainingStartedAtSessionMs = now
                changed = true
            case .trialActivated, .trialsSkipped:
                changed = true
            case .neutral:
                stimulusView.hideWord()
                changed = true
            case .finished:
                stimulusView.hideWord()
                pacedEngine = e
                session?.stroopClap?.audioCues = e.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: ms)
                saveFinal(at: ms)
                startRelaxation(atMs: ms)
            case .audio(let cue):
                play(cue)
            }
        }
        if stage == .running, let p = e.pendingTrial {
            stimulusView.showWord(p.word, ink: p.ink)
            e.markPresented(trialId: p.id, timing: timing())
        }
        pacedEngine = e
        if changed && stage == .running {
            syncTrials()
            persist()
        }
        if stage == .running { updateRemaining(e.frame(atMs: ms).remainingSeconds) }
    }

    /// The only sound of the drill: the existing soft completion gong, at most once per session.
    private func play(_ cue: ConvergenceAudioCue) {
        if cue == .completionGong { gong.playOnce() }
    }

    private func updateRemaining(_ remaining: Int?) {
        guard stage == .running, remaining != remainingSeconds else { return }
        remainingSeconds = remaining
    }

    // MARK: Relaxation (after a completed session only; not part of the training time, no audio)

    private func startRelaxation(atMs ms: Double) {
        guard configuration.relaxationSeconds > 0 else {
            stopDisplayLink()
            stage = .finished
            return
        }
        relaxation.start(atMs: ms)
        relaxationRemainingSeconds = relaxation.remainingSeconds(atMs: ms)
        UIApplication.shared.isIdleTimerDisabled = true
        stage = .relaxing
    }

    private func relaxationFrame(atMs ms: Double) {
        if relaxation.isElapsed(atMs: ms) {
            endRelaxation(.completed, at: ms)
            return
        }
        let remaining = relaxation.remainingSeconds(atMs: ms)
        if remaining != relaxationRemainingSeconds { relaxationRemainingSeconds = remaining }
    }

    private func endRelaxation(_ outcome: ConvergenceRelaxation.Outcome, at ms: Double) {
        guard stage == .relaxing else { return }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        if var finished = result {
            finished.stroopClap?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds,
                                                                    outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncTrials() {
        if let e = displayEngine {
            session?.stroopClap?.display?.trials = e.trials
            session?.stroopClap?.display?.invalidTouches = e.invalidTouches
        }
        if let e = pacedEngine { session?.stroopClap?.realWorld?.trials = e.trials }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.stroopClap, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.stroopClap = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard session != nil else { return }
        session?.stroopClap?.activeTrainingMs = displayEngine?.trainingActiveMs(atMs: now) ?? pacedEngine?.trainingActiveMs(atMs: now) ?? 0
        syncTrials()
        guard var finished = session else { return }
        finished.stroopClap?.trainingEndedAtSessionMs = now
        finished.environment?.captureEnd()
        saveError = model.save(finished)
        session = nil
        result = finished
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func persist() {
        if let session { model.autosave(session) }
    }

    private func nowMs() -> Double? { clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) } }
}
#endif
