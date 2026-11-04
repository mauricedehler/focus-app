#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Black training rect with exactly one moving dot (24 pt #77DD77, 4 pt dark core) and a very subtle progress line at
/// the top. Plain layers, implicit animations disabled: the dot is placed per frame, never animated, no trail.
final class PursuitTargetView: UIView {
    private let target = CAShapeLayer()
    private let core = CAShapeLayer()
    private let progressTrack = CALayer()
    private let progressBar = CALayer()
    let configuration: PursuitDisplayConfiguration
    private(set) var trajectory: PursuitTrajectory?

    init(configuration: PursuitDisplayConfiguration) {
        self.configuration = configuration
        super.init(frame: .zero)
        backgroundColor = .black
        isUserInteractionEnabled = false
        accessibilityIgnoresInvertColors = true
        let d = configuration.targetDiameterPoints, k = configuration.coreDiameterPoints
        target.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: d, height: d)).cgPath
        target.fillColor = UIColor(hex: configuration.targetColorHex).cgColor
        target.bounds = CGRect(x: 0, y: 0, width: d, height: d)
        core.path = UIBezierPath(ovalIn: CGRect(x: (d - k) / 2, y: (d - k) / 2, width: k, height: k)).cgPath
        core.fillColor = UIColor(hex: configuration.coreColorHex).cgColor
        core.frame = target.bounds
        target.addSublayer(core)
        progressTrack.backgroundColor = UIColor(white: 1, alpha: 0.06).cgColor
        progressBar.backgroundColor = UIColor(white: 1, alpha: 0.18).cgColor
        layer.addSublayer(progressTrack)
        layer.addSublayer(progressBar)
        layer.addSublayer(target)
        for l in [target, core, progressTrack, progressBar] { l.actions = ["position": NSNull(), "bounds": NSNull(), "hidden": NSNull()] }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        trajectory = PursuitTrajectory(width: Double(bounds.width), height: Double(bounds.height), configuration: configuration)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        progressTrack.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 2)
        CATransaction.commit()
    }

    /// Places the dot for active training time `t` and updates the progress line (0…1).
    func render(trainingMs t: Double, progress: Double, visible: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let tr = trajectory {
            let p = tr.position(atTrainingMs: t)
            target.position = CGPoint(x: p.x, y: p.y)
        }
        target.isHidden = !visible
        progressBar.frame = CGRect(x: 0, y: 0, width: bounds.width * CGFloat(min(1, max(0, progress))), height: 2)
        CATransaction.commit()
    }
}

/// Runs one Unendlicher-Daumen-Kreis session (either mode). Time lives in the clock-free `PursuitSessionEngine`; the
/// dot's position is computed from the engine's active training time at each frame's `targetTimestamp` (the predicted
/// display time) – no frame integration, no second animation clock. Autosave at start, training start, pause, resume,
/// end, abort, relaxation and feedback (never per frame).
@MainActor
@Observable
final class PursuitSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: PursuitModeConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored let targetView: PursuitTargetView?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private var engine: PursuitSessionEngine
    @ObservationIgnored private var frames = PursuitFrameRecorder()
    @ObservationIgnored private var presentedTrainingMs = 0.0
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: PursuitModeConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = PursuitSessionEngine(configuration: configuration)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.relaxationSeconds) * 1000)
        targetView = configuration.display.map { PursuitTargetView(configuration: $0) }
    }

    var mode: PursuitMode { configuration.mode }
    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        if let v = targetView {
            v.layoutIfNeeded()
            guard v.trajectory != nil else {
                stage = .failed("Auf diesem Bildschirm ist keine gültige Bahn möglich. Das Training kann hier nicht starten.")
                return
            }
        }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: SmoothPursuit.drillId, drillVersion: SmoothPursuit.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.smoothPursuit = PursuitRecord(configuration: configuration, trajectory: targetView?.trajectory)
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: 0)
        } catch {
            stage = .failed("\(error)")
            return
        }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        session = s
        engine.start(atMs: 0)
        countdown = engine.frame(atMs: 0).countdown
        targetView?.render(trainingMs: 0, progress: 0, visible: true)
        model.autosave(s)
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        let fps = Float(configuration.display?.preferredFramesPerSecond ?? 60)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: max(60, fps), preferred: fps)
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        frames.breakSequence()
        let f = engine.frame(atMs: now)
        targetView?.render(trainingMs: f.trainingMs, progress: progress(f.trainingMs), visible: false)   // dot hidden
        UIApplication.shared.isIdleTimerDisabled = false
        session?.smoothPursuit?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                               startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        storeActiveTime(engine.trainingActiveMs(atMs: now))             // exact time trained up to the pause
        syncDisplay()
        persist()
        stage = .paused(reason)
    }

    func resume() {
        guard case .paused = stage, let now = nowMs() else { return }
        engine.resume(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
        persist()
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false          // the next frame shows the dot at the same phase (active time continues)
        stage = .running
    }

    /// Ends early. No gong, no relaxation; the stored active time is what was actually trained.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        stopDisplayLink()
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
        case .running where !isActive: pause(reason: .appBackgrounded)
        case .relaxing: if isActive { relaxation.resume(atMs: now) } else { relaxation.pause(atMs: now) }
        default: break
        }
    }

    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        if stage == .relaxing, let now = nowMs() { endRelaxation(.skipped, at: now) }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: PursuitFeedback) {
        guard var finished = result else { return }
        finished.smoothPursuit?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        // Predicted display time of the frame being prepared: the dot is placed where it belongs when it is shown.
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        if stage == .relaxing {
            relaxationFrame(atMs: now)
            return
        }
        for event in engine.tick(atMs: targetMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.smoothPursuit?.trainingStartedAtSessionMs = targetMs
                persist()
            case .finished:
                presentedTrainingMs = engine.trainingDurationMs
                targetView?.render(trainingMs: engine.trainingDurationMs, progress: 1, visible: true)
                session?.smoothPursuit?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                saveFinal(at: targetMs)
                startRelaxation(atMs: targetMs)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
        }
        guard stage == .running else { return }
        let f = engine.frame(atMs: targetMs)
        if f.phase == .training {
            frames.record(targetMs: targetMs, callbackMs: now)
            presentedTrainingMs = max(presentedTrainingMs, f.trainingMs)
        }
        targetView?.render(trainingMs: f.trainingMs, progress: progress(f.trainingMs), visible: true)
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        if let checkpointMs = engine.checkpoint(atMs: targetMs) { saveCheckpoint(checkpointMs) }
    }

    /// Recovery checkpoint (every full 5 s of active time): a process end keeps the time trained up to it; the session
    /// is then ended as not completed by the existing recovery. Same file, same id – no second session.
    private func saveCheckpoint(_ trainingMs: Double) {
        storeActiveTime(trainingMs)
        syncDisplay()
        persist()
    }

    /// Active time in the record only grows (a checkpoint never undercuts the exact value saved at a pause).
    private func storeActiveTime(_ ms: Double) {
        guard let stored = session?.smoothPursuit?.activeTrainingMs else { return }
        session?.smoothPursuit?.activeTrainingMs = max(stored, ms)
    }

    private func progress(_ trainingMs: Double) -> Double { trainingMs / engine.trainingDurationMs }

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
            finished.smoothPursuit?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds,
                                                                      outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncDisplay() {
        guard let d = configuration.display else { return }
        session?.smoothPursuit?.display?.presentedTrainingMs = presentedTrainingMs
        session?.smoothPursuit?.display?.presentedCycles = targetView?.trajectory?.completedCycles(atTrainingMs: presentedTrainingMs)
            ?? PursuitCycles.completed(presentedTrainingMs, cycleMs: d.cycleMs)
        session?.smoothPursuit?.display?.rendering = frames.stats(preferredFramesPerSecond: d.preferredFramesPerSecond)
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.smoothPursuit, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.smoothPursuit = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard session != nil else { return }
        session?.smoothPursuit?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        syncDisplay()
        guard var finished = session else { return }
        finished.smoothPursuit?.trainingEndedAtSessionMs = now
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
