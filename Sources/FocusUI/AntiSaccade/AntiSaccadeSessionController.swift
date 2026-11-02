#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Black landscape stage: the green centre point (24 pt, 4 pt dark core) and two muted outer targets (ring with a cross,
/// so a rotation is visible). Plain layers with implicit animations disabled; the cue's rotation angle is set per frame
/// from the active time (one full turn over the cue), never animated by Core Animation.
final class AntiSaccadeStageView: UIView {
    private let centerDot = CAShapeLayer()
    private let centerCore = CAShapeLayer()
    private var targets: [SaccadeSide: CALayer] = [:]
    let display: AntiSaccadeDisplay

    init(display: AntiSaccadeDisplay) {
        self.display = display
        super.init(frame: .zero)
        backgroundColor = .black
        isUserInteractionEnabled = false
        accessibilityIgnoresInvertColors = true
        let d = display.centerDiameterPoints, k = display.centerCoreDiameterPoints
        centerDot.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: d, height: d)).cgPath
        centerDot.fillColor = UIColor(hex: display.centerColorHex).cgColor
        centerDot.bounds = CGRect(x: 0, y: 0, width: d, height: d)
        centerCore.path = UIBezierPath(ovalIn: CGRect(x: (d - k) / 2, y: (d - k) / 2, width: k, height: k)).cgPath
        centerCore.fillColor = UIColor(hex: "#0B1A0E").cgColor
        centerCore.frame = centerDot.bounds
        centerDot.addSublayer(centerCore)
        layer.addSublayer(centerDot)
        for side in [SaccadeSide.left, .right] {
            let t = Self.targetLayer(display)
            layer.addSublayer(t)
            targets[side] = t
        }
        for l in [centerDot, centerCore] + Array(targets.values) {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "transform": NSNull(), "hidden": NSNull()]
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private static func targetLayer(_ d: AntiSaccadeDisplay) -> CALayer {
        let s = d.targetDiameterPoints
        let container = CAShapeLayer()
        container.bounds = CGRect(x: 0, y: 0, width: s, height: s)
        container.path = UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: s - 2, height: s - 2)).cgPath
        container.fillColor = UIColor.clear.cgColor
        container.lineWidth = 2
        let color = UIColor(hex: d.targetColorHex).withAlphaComponent(d.targetOpacity).cgColor
        container.strokeColor = color
        let cross = CAShapeLayer()
        let p = UIBezierPath()
        p.move(to: CGPoint(x: s / 2, y: 6)); p.addLine(to: CGPoint(x: s / 2, y: s - 6))
        p.move(to: CGPoint(x: 6, y: s / 2)); p.addLine(to: CGPoint(x: s - 6, y: s / 2))
        cross.path = p.cgPath
        cross.strokeColor = color
        cross.lineWidth = 2
        cross.lineCap = .round
        cross.frame = container.bounds
        container.addSublayer(cross)
        container.actions = ["transform": NSNull(), "position": NSNull()]
        return container
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let w = bounds.width, h = bounds.height
        centerDot.position = CGPoint(x: w / 2, y: h / 2)
        let r = display.targetDiameterPoints / 2
        targets[.left]?.position = CGPoint(x: max(r, w * display.leftXFraction), y: h / 2)
        targets[.right]?.position = CGPoint(x: min(w - r, w * display.rightXFraction), y: h / 2)
        CATransaction.commit()
    }

    /// Rotates the cue target (one full turn over the cue); the other target and the centre never move.
    func render(cueSide: SaccadeSide?, progress: Double?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (side, t) in targets {
            let angle = side == cueSide ? 2 * Double.pi * min(1, max(0, progress ?? 0)) : 0
            t.setAffineTransform(CGAffineTransform(rotationAngle: angle))
        }
        CATransaction.commit()
    }
}

/// Runs one Anti-Sakkaden session. Display: practice round (optional) → practice done → 3 s preparation + 30 s training →
/// cool-down → result. Real world: preparation + 30 s → cool-down → result. Time lives in the clock-free
/// `AntiSaccadeEngine`; the display link asks it what is due at each frame's `targetTimestamp`. The cue log records when
/// each cue was actually shown and flags late or pause-interrupted cues. Autosave at training start, pause, resume, end,
/// abort, relaxation and feedback (never per frame).
@MainActor
@Observable
final class AntiSaccadeSessionController {
    enum Stage: Equatable { case ready, practicing, practiceDone, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: AntiSaccadeConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var progress = 0.0
    /// Practice only: the side to look at while a practice cue is shown (the on-screen hint).
    private(set) var practiceHint: SaccadeSide?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?
    private(set) var practiceRuns = 0
    private var pausedFromPractice = false

    @ObservationIgnored let stageView: AntiSaccadeStageView?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let seed: UInt64
    @ObservationIgnored private var engine: AntiSaccadeEngine
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: AntiSaccadeConfiguration, model: AppModel, seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        self.configuration = configuration
        self.model = model
        self.seed = seed
        engine = configuration.practice ? .practice(configuration) : .training(configuration, seed: seed)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.protocolConfiguration.relaxationSeconds) * 1000)
        stageView = configuration.display.map(AntiSaccadeStageView.init(display:))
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
        displayLink = link
        if configuration.practice { startPractice() } else { startTraining() }
    }

    private func startPractice() {
        guard let now = nowMs() else { return }
        engine = .practice(configuration)
        engine.start(atMs: now)
        practiceRuns += 1
        stage = .practicing
    }

    func repeatPractice() {
        guard stage == .practiceDone else { return }
        startPractice()
        displayLink?.isPaused = false
    }

    /// Starts the training after the practice (or directly). The session record exists from here on.
    func startTraining() {
        guard stage == .ready || stage == .practiceDone, let now = nowMs() else { return }
        engine = .training(configuration, seed: seed)
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: AntiSaccades.drillId, drillVersion: AntiSaccades.version,
                                                    difficultyLevel: nil, stimulusSeed: configuration.mode == .display ? seed : nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        var r = AntiSaccadeRecord(configuration: configuration, seed: seed, trials: engine.trials)
        r.display?.practiceRuns = practiceRuns
        r.display?.practiceCompleted = practiceRuns > 0
        s.antiSaccades = r
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: now)
        } catch {
            stage = .failed("\(error)")
            return
        }
        session = s
        engine.start(atMs: now)
        countdown = engine.frame(atMs: now).countdown
        model.autosave(s)
        displayLink?.isPaused = false
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running || stage == .practicing, let now = nowMs() else { return }
        pausedFromPractice = stage == .practicing
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        stageView?.render(cueSide: nil, progress: nil)
        practiceHint = nil
        UIApplication.shared.isIdleTimerDisabled = false
        if !pausedFromPractice {
            session?.antiSaccades?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                                  startedAtSessionMs: now, durationMs: nil))
            try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
            syncLog()
            persist()
        }
        stage = .paused(reason)
    }

    func resume() {
        guard case .paused = stage, let now = nowMs() else { return }
        engine.resume(atMs: now)
        if !pausedFromPractice {
            closeOpenPause(at: now)
            try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
            persist()
        }
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        stage = pausedFromPractice ? .practicing : .running
    }

    /// Ends early. No gong, no relaxation. Ending during the practice stores nothing (no training took place).
    func abort() {
        guard stage == .running || isPaused || stage == .practicing || stage == .practiceDone, let now = nowMs() else { return }
        engine.abort(atMs: now)
        stopDisplayLink()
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

    func saveFeedback(_ feedback: AntiSaccadeFeedback) {
        guard var finished = result else { return }
        finished.antiSaccades?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        if stage == .relaxing { relaxationFrame(atMs: now); return }
        guard stage == .running || stage == .practicing else { return }
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in engine.tick(atMs: targetMs) {
            switch event {
            case .preparationCountdown(let n): countdown = n
            case .trainingStarted:
                countdown = nil
                if !engine.isPractice {
                    session?.antiSaccades?.trainingStartedAtSessionMs = targetMs
                    persist()
                }
            case .cueOnset: break                                    // shown below, from the frame state
            case .finished:
                stageView?.render(cueSide: nil, progress: nil)
                practiceHint = nil
                if engine.isPractice {
                    displayLink?.isPaused = true
                    stage = .practiceDone
                    return
                }
                session?.antiSaccades?.completionGong = true
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                saveFinal(at: targetMs)
                startRelaxation(atMs: targetMs)
            case .completionGong:
                gong.playOnce()
            }
        }
        guard stage == .running || stage == .practicing else { return }
        let f = engine.frame(atMs: targetMs)
        let cueSide = f.cueTrial.map { engine.trials[$0].cueSide }
        stageView?.render(cueSide: cueSide, progress: f.cueProgress)
        if let i = f.cueTrial, !engine.isPractice { logPresentation(i, atRunMs: f.trainingMs) }
        if engine.isPractice {
            // Hint from the cue onset until the end of the trial: the side to look at.
            let hint = f.currentTrial.flatMap { i in f.trainingMs >= engine.trials[i].cueOnsetMs ? engine.trials[i].targetSide : nil }
            if hint != practiceHint { practiceHint = hint }
        }
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        let p = engine.durationMs > 0 ? (f.trainingMs / engine.durationMs * 100).rounded() / 100 : 0
        if p != progress { progress = p }
    }

    /// First frame showing cue `i`: its display time is the presented onset; later than the tolerance → flagged.
    private func logPresentation(_ i: Int, atRunMs t: Double) {
        guard var log = session?.antiSaccades?.display?.presentations, i < log.count, log[i].presentedOnsetMs == nil else { return }
        log[i].presentedOnsetMs = t
        log[i].late = t - log[i].plannedOnsetMs > (configuration.display?.lateToleranceMs ?? 25)
        session?.antiSaccades?.display?.presentations = log
    }

    // MARK: Relaxation

    private func startRelaxation(atMs ms: Double) {
        guard configuration.protocolConfiguration.relaxationSeconds > 0 else { stopDisplayLink(); stage = .finished; return }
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
            finished.antiSaccades?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.protocolConfiguration.relaxationSeconds,
                                                                      outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncLog() {
        guard var log = session?.antiSaccades?.display?.presentations else { return }
        for i in engine.interrupted where i < log.count { log[i].interruptedByPause = true }
        session?.antiSaccades?.display?.presentations = log
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.antiSaccades, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.antiSaccades = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard session != nil else { return }
        session?.antiSaccades?.activeTrainingMs = engine.runMs(atMs: now)
        syncLog()
        guard var finished = session else { return }
        finished.antiSaccades?.trainingEndedAtSessionMs = now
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
