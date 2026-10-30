#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one Blickstabilisation session (either mode). Time lives in the clock-free `GazeStabSessionEngine`; a display
/// link only asks it what is due at each frame's `targetTimestamp` (countdown, phase, hints, cues, end) – no second
/// phase clock, no audio timer. The display anchor is static and never redrawn. Autosave at start, training start,
/// pause, resume, end, abort, relaxation and feedback (never per frame).
@MainActor
@Observable
final class GazeStabSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: GazeStabConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var phase: GazeStabPhase = .horizontal
    private(set) var showsPreAnnouncement = false
    private(set) var showsPhaseHint = false
    private(set) var progress = 0.0
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var coolDownPart: GazeStabCoolDownPart = .stopMovement
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let cues = GazeStabCuePlayer()
    @ObservationIgnored private var engine: GazeStabSessionEngine
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: GazeStabConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = GazeStabSessionEngine(configuration: configuration)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.protocolConfiguration.relaxationSeconds) * 1000)
    }

    var mode: GazeStabMode { configuration.mode }
    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        cues.prepare(for: configuration.audio)
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: GazeStabilization.drillId, drillVersion: GazeStabilization.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.gazeStabilization = GazeStabRecord(configuration: configuration)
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
        interruptionObserver = NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                                                      queue: .main) { [weak self] note in
            let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated { if began { self?.audioInterrupted() } }
        }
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
        cues.stopAll()                                   // nothing sounds during the pause
        UIApplication.shared.isIdleTimerDisabled = false
        session?.gazeStabilization?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                                   startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        syncAudio()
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
        displayLink?.isPaused = false                    // phase and cue plan continue at the same active time
        stage = .running
    }

    /// Ends early. No gong, no relaxation; the stored active time is what was actually trained.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        cues.deactivate()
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
        cues.stopAll()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: GazeStabFeedback) {
        guard var finished = result else { return }
        finished.gazeStabilization?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        if stage == .relaxing {
            relaxationFrame(atMs: now)
            return
        }
        // Predicted display time of the frame being prepared: text changes and cues line up with what is shown.
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in engine.tick(atMs: targetMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.gazeStabilization?.trainingStartedAtSessionMs = targetMs
                persist()
            case .preAnnouncement:
                announce(GazeStabTexts.preAnnouncement)
            case .phaseChanged:
                announce(GazeStabTexts.phaseHint)
            case .finished:
                cues.stopAll()
                session?.gazeStabilization?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                saveFinal(at: targetMs)
                startRelaxation(atMs: targetMs)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() } else { cues.play(cue) }
            }
        }
        guard stage == .running else { return }
        let f = engine.frame(atMs: targetMs)
        if f.phase != phase { phase = f.phase }
        if f.showsPreAnnouncement != showsPreAnnouncement { showsPreAnnouncement = f.showsPreAnnouncement }
        if f.showsPhaseHint != showsPhaseHint { showsPhaseHint = f.showsPhaseHint }
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        let p = (f.trainingMs / engine.trainingDurationMs * 100).rounded() / 100   // ≤ 100 updates per session
        if p != progress { progress = p }
    }

    /// VoiceOver only: the phase hints are spoken; nothing is said otherwise (the session has no voice).
    private func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func audioInterrupted() {
        guard stage == .running || isPaused else { return }
        cues.stopAll()
        session?.gazeStabilization?.audio.outputUnavailable = true
    }

    // MARK: Relaxation (after a completed session only; not part of the training time, no audio)

    private func startRelaxation(atMs ms: Double) {
        guard configuration.protocolConfiguration.relaxationSeconds > 0 else {
            stopDisplayLink()
            stage = .finished
            return
        }
        relaxation.start(atMs: ms)
        relaxationRemainingSeconds = relaxation.remainingSeconds(atMs: ms)
        coolDownPart = .stopMovement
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
        let part = GazeStabCoolDownPart.at(elapsedMs: relaxation.elapsedMs(atMs: ms), durationMs: relaxation.durationMs)
        if part != coolDownPart { coolDownPart = part }
    }

    private func endRelaxation(_ outcome: ConvergenceRelaxation.Outcome, at ms: Double) {
        guard stage == .relaxing else { return }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        if var finished = result {
            finished.gazeStabilization?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.protocolConfiguration.relaxationSeconds,
                                                                           outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncAudio() {
        session?.gazeStabilization?.audio.issuedCues = engine.issuedCues
        session?.gazeStabilization?.audio.skippedLateCues = engine.skippedLateCues
        if cues.outputUnavailable { session?.gazeStabilization?.audio.outputUnavailable = true }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.gazeStabilization, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.gazeStabilization = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        guard session != nil else { return }
        session?.gazeStabilization?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        syncAudio()
        guard var finished = session else { return }
        finished.gazeStabilization?.trainingEndedAtSessionMs = now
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
