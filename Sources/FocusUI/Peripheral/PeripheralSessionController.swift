#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Static orange fixation cross in the centre and at most one green target. Plain layers, no animation, no movement.
/// Reports raw touch-downs (`UITouch.timestamp`, position in this view = usable training rect).
final class PeripheralTargetsView: UIView {
    private let cross = CAShapeLayer()
    private let target = CAShapeLayer()
    private let configuration: PeripheralDisplayConfiguration
    var onTouchDown: ((TimeInterval, CGPoint) -> Void)?

    init(configuration: PeripheralDisplayConfiguration) {
        self.configuration = configuration
        super.init(frame: .zero)
        backgroundColor = .black
        // Every finger counts on its own: with single-touch views UIKit drops new touches while another finger
        // (e.g. the hand holding the phone) rests on the screen. The engine accepts at most one hit per target.
        isMultipleTouchEnabled = true
        cross.strokeColor = UIColor(hex: configuration.fixationColorHex).cgColor
        cross.lineWidth = 3
        cross.lineCap = .round
        cross.fillColor = nil
        target.fillColor = UIColor(hex: configuration.targetColorHex).cgColor
        target.isHidden = true
        layer.addSublayer(cross)
        layer.addSublayer(target)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let s = configuration.fixationCrossPoints, c = CGPoint(x: bounds.midX, y: bounds.midY)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: c.x - s / 2, y: c.y)); path.addLine(to: CGPoint(x: c.x + s / 2, y: c.y))
        path.move(to: CGPoint(x: c.x, y: c.y - s / 2)); path.addLine(to: CGPoint(x: c.x, y: c.y + s / 2))
        withoutAnimation { cross.frame = bounds; cross.path = path.cgPath }
    }

    func show(_ t: PeripheralTargetRecord) {
        let d = t.diameterPoints
        withoutAnimation {
            target.frame = CGRect(x: t.x - d / 2, y: t.y - d / 2, width: d, height: d)
            target.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: d, height: d)).cgPath
            target.isHidden = false
        }
    }

    func hideTarget() { withoutAnimation { target.isHidden = true } }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { onTouchDown?(touch.timestamp, touch.location(in: self)) }
    }

    private func withoutAnimation(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }
}

/// Runs one Peripheres-Sehen-&-Tippen session (either mode) on the display refresh. Timing, target and touch decisions
/// live in the clock-free `PeripheralSessionEngine` / `ConvergenceRelaxationTimer`; this class only reads the monotonic
/// clock, draws, forwards touches, plays the single completion gong and persists the session (autosave at start,
/// training start, pause, resume, every resolved target, end, relaxation and feedback).
@MainActor
@Observable
final class PeripheralSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: PeripheralModeConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored let targetsView: PeripheralTargetsView?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private var engine: PeripheralSessionEngine
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    /// `layoutSize`: usable training rect (display mode). Returns a failed controller if no valid layout fits.
    init(configuration: PeripheralModeConfiguration, layoutSize: CGSize, model: AppModel) {
        self.configuration = configuration
        self.model = model
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.relaxationSeconds) * 1000)
        if let display = configuration.display {
            let layout = PeripheralLayout(width: layoutSize.width, height: layoutSize.height, configuration: display)
            engine = PeripheralSessionEngine(configuration: configuration, layout: layout,
                                             seed: UInt64.random(in: 1...UInt64(UInt32.max)))
            targetsView = layout == nil ? nil : PeripheralTargetsView(configuration: display)
            if layout == nil {
                stage = .failed("Auf diesem Bildschirm ist kein gültiges Ziel-Layout möglich. Das Training kann hier nicht starten.")
            }
        } else {
            engine = PeripheralSessionEngine(configuration: configuration)
            targetsView = nil
        }
        targetsView?.onTouchDown = { [weak self] timestamp, point in self?.touchDown(timestamp: timestamp, point: point) }
    }

    var mode: PeripheralMode { configuration.mode }
    var hitCount: Int { engine.hitCount }
    var timeoutCount: Int { engine.timeoutCount }
    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: PeripheralAttention.drillId, drillVersion: PeripheralAttention.version,
                                                    difficultyLevel: nil, stimulusSeed: engine.seed),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        var record = PeripheralAttentionRecord(configuration: configuration)
        if let layout = engine.layout, let seed = engine.seed { record.display = PeripheralDisplayData(seed: seed, layout: layout) }
        s.peripheralAttention = record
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
        model.autosave(s)
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        session?.peripheralAttention?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                                     startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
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
        displayLink?.isPaused = false
        stage = .running
    }

    /// Ends early. Everything so far is kept; the session is saved as aborted. No gong, no relaxation.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        targetsView?.hideTarget()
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

    func saveFeedback(_ feedback: PeripheralFeedback) {
        guard var finished = result else { return }
        finished.peripheralAttention?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Touch

    private func touchDown(timestamp: TimeInterval, point: CGPoint) {
        guard let clock else { return }
        let t = clock.sessionMs(fromHostSeconds: timestamp)
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let result = engine.touch(atMs: t, x: point.x, y: point.y, processedAtMs: now)
        if case .hit = result {
            // Deactivate at once; the next target is drawn in the next frame.
            targetsView?.hideTarget()
            syncDisplayData()
            persist()
        }
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let frameMs = max(link.targetTimestamp - link.timestamp, 0) * 1000
        // Same rule as `DisplayLinkTrialRunner`: changes are decided at the ESTIMATED display time + half a frame.
        let presentation = PresentationTiming(callbackMs: now, targetTimestampMs: targetMs, frameDurationMs: frameMs > 0 ? frameMs : nil)
        let decisionMs = presentation.estimatedDisplayMs + frameMs / 2
        if stage == .relaxing {
            relaxationFrame(atMs: decisionMs)
            return
        }
        for event in engine.tick(atMs: decisionMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.peripheralAttention?.trainingStartedAtSessionMs = now
                persist()
            case .targetTimedOut:
                targetsView?.hideTarget()
                syncDisplayData()
                persist()
            case .targetActivated:
                break
            case .finished:
                targetsView?.hideTarget()
                session?.peripheralAttention?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: decisionMs)
                saveFinal(at: decisionMs)
                startRelaxation(atMs: decisionMs)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
        }
        // Draw a due target in this frame and record the frame's timing (measured callback, predicted, estimated).
        if stage == .running, let pending = engine.pendingTarget, let view = targetsView {
            let callbackMs = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
            view.show(pending)
            engine.markPresented(targetId: pending.id, timing: PresentationTiming(callbackMs: callbackMs, targetTimestampMs: targetMs,
                                                                                  frameDurationMs: frameMs > 0 ? frameMs : nil))
        }
        if stage == .running {
            let remaining = engine.frame(atMs: decisionMs).remainingSeconds
            if remaining != remainingSeconds { remainingSeconds = remaining }
        }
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
            finished.peripheralAttention?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds,
                                                                             outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncDisplayData() {
        session?.peripheralAttention?.display?.targets = engine.targets
        session?.peripheralAttention?.display?.invalidTouches = engine.invalidTouches
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.peripheralAttention, let last = record.pauses.indices.last,
              record.pauses[last].durationMs == nil else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.peripheralAttention = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard var finished = session else { return }
        session?.peripheralAttention?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        syncDisplayData()
        finished = session ?? finished
        finished.peripheralAttention?.trainingEndedAtSessionMs = now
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
