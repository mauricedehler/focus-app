#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Runs one Konvergenz-&-Divergenz session on the display refresh. Timing decisions live in the clock-free
/// `ConvergenceSessionEngine` / `ConvergenceRelaxationTimer`; this class only reads the monotonic clock, updates the
/// countdown, plays the single completion gong and persists the session (autosave at start, training start, pause,
/// resume, end, relaxation and feedback). The screen shows nothing that moves — only the countdown.
@MainActor
@Observable
final class ConvergenceSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: ConvergenceConfiguration
    private(set) var stage: Stage = .ready
    /// Updated at most once per second (countdown / remaining time), never per frame.
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private var engine: ConvergenceSessionEngine
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: ConvergenceConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = ConvergenceSessionEngine(configuration: configuration)
        relaxation = ConvergenceRelaxationTimer(durationMs: configuration.relaxationMs)
    }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.convergence = ConvergenceRecord(configuration: configuration)
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: 0)
        } catch {
            stage = .failed("\(error)")
            return
        }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        session = s
        engine.start(atMs: 0)
        apply(engine.frame(atMs: 0))
        model.autosave(s)
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        session?.convergence?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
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
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        stopDisplayLink()
        saveFinal(at: now)
        stage = .aborted
    }

    /// Ends the optional relaxation early and continues to the result.
    func skipRelaxation() {
        guard stage == .relaxing, let now = nowMs() else { return }
        endRelaxation(.skipped, at: now)
    }

    func scenePhaseChanged(isActive: Bool) {
        guard let now = nowMs() else { return }
        switch stage {
        case .running where !isActive: pause(reason: .appBackgrounded)
        // The relaxation countdown only runs while the app is visible.
        case .relaxing: if isActive { relaxation.resume(atMs: now) } else { relaxation.pause(atMs: now) }
        default: break
        }
    }

    /// Leaving the screen without ending: stop presenting and keep the session recoverable.
    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        if stage == .relaxing, let now = nowMs() { endRelaxation(.skipped, at: now) }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: ConvergenceFeedback) {
        guard var finished = result else { return }
        finished.convergence?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let frameMs = max(link.targetTimestamp - link.timestamp, 0) * 1000
        // Same rule as `DisplayLinkTrialRunner`: countdown, timer and the end are shown in the frame whose ESTIMATED
        // display time is closest to the planned time (decide at that display time + half a frame).
        let presentation = PresentationTiming(callbackMs: now, targetTimestampMs: targetMs,
                                              frameDurationMs: frameMs > 0 ? frameMs : nil)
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
                session?.convergence?.trainingStartedAtSessionMs = now
                persist()
            case .finished:
                // The engine issues the completion gong together with `.finished`; record it before saving.
                session?.convergence?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: decisionMs)
                saveFinal(at: decisionMs)
                startRelaxation(atMs: decisionMs)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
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
            finished.convergence?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds,
                                                                     outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func apply(_ frame: ConvergenceFrame) {
        countdown = frame.countdown
        remainingSeconds = frame.remainingSeconds
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.convergence, let last = record.pauses.indices.last,
              record.pauses[last].durationMs == nil else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.convergence = record
    }

    /// Saves the completed or aborted session (training time only; relaxation and feedback are added later).
    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard var finished = session else { return }
        finished.convergence?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        finished.convergence?.trainingEndedAtSessionMs = now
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
