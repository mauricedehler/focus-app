#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one Zungen-Kreis session (any variant, real world only). Time lives in the clock-free `TongueSessionEngine`; a
/// display link only asks it what is due (countdown, phase, tones, end) – no second phase clock, no audio timer. Nothing
/// is measured. Audio reuses the existing players: the soft phase-change tone of `GazeStabCuePlayer` (optional) and the
/// single `CompletionGongPlayer`. Autosave at start, training start, pause, resume, end, abort, relaxation and feedback.
@MainActor
@Observable
final class TongueSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    let configuration: TongueConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var phaseIndex = 0
    private(set) var progress = 0.0
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var coolDownPart: TongueCoolDownPart = .releaseJaw
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let tones = GazeStabCuePlayer()
    @ObservationIgnored private var engine: TongueSessionEngine
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: TongueConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = TongueSessionEngine(configuration: configuration)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.protocolConfiguration.relaxationSeconds) * 1000)
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var phase: TonguePhase { configuration.protocolConfiguration.phases[phaseIndex] }
    var nextPhase: TonguePhase? { configuration.protocolConfiguration.nextPhase(after: phaseIndex) }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        if configuration.audio == .phaseTones { tones.prepare(for: .selfPaced) }    // its only tone: the soft phase change
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: TongueCircles.drillId, drillVersion: TongueCircles.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.tongueCircles = TongueRecord(configuration: configuration)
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
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)   // text only, no motion
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        tones.stopAll()                                  // no sound during the pause
        UIApplication.shared.isIdleTimerDisabled = false
        session?.tongueCircles?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                               startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        syncProgress()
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
        displayLink?.isPaused = false                    // same phase, same active time
        stage = .running
    }

    /// Ends early. No gong, no relaxation; the stored active time is what was actually trained.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        tones.deactivate()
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
        tones.stopAll()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: TongueFeedback) {
        guard var finished = result else { return }
        finished.tongueCircles?.feedback = feedback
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
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in engine.tick(atMs: targetMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.tongueCircles?.trainingStartedAtSessionMs = targetMs
                persist()
            case .phaseChanged(let kind):
                // VoiceOver only: one announcement per phase change (the engine issues each change once).
                if UIAccessibility.isVoiceOverRunning {
                    UIAccessibility.post(notification: .announcement, argument: TongueTexts.phaseTitle(kind))
                }
            case .finished:
                tones.stopAll()
                session?.tongueCircles?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                saveFinal(at: targetMs)
                startRelaxation(atMs: targetMs)
            case .audio(let cue):
                switch cue {
                case .completionGong: gong.playOnce()
                case .phaseChange: tones.play(.phaseChange)
                }
            }
        }
        guard stage == .running else { return }
        let f = engine.frame(atMs: targetMs)
        if f.phaseIndex != phaseIndex { phaseIndex = f.phaseIndex }
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        let p = (f.trainingMs / engine.trainingDurationMs * 100).rounded() / 100
        if p != progress { progress = p }
    }

    private func audioInterrupted() {
        guard stage == .running || isPaused else { return }
        tones.stopAll()
        session?.tongueCircles?.audioUnavailable = true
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
        coolDownPart = .releaseJaw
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
        let part = TongueCoolDownPart.at(elapsedMs: relaxation.elapsedMs(atMs: ms), durationMs: relaxation.durationMs)
        if part != coolDownPart { coolDownPart = part }
    }

    private func endRelaxation(_ outcome: ConvergenceRelaxation.Outcome, at ms: Double) {
        guard stage == .relaxing else { return }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
        if var finished = result {
            finished.tongueCircles?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.protocolConfiguration.relaxationSeconds,
                                                                       outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func syncProgress() {
        session?.tongueCircles?.lastPhaseIndex = engine.currentPhaseIndex
        session?.tongueCircles?.phaseTones = engine.phaseTones
        session?.tongueCircles?.skippedLateTones = engine.skippedLateTones
        if tones.outputUnavailable { session?.tongueCircles?.audioUnavailable = true }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.tongueCircles, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.tongueCircles = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        guard session != nil else { return }
        session?.tongueCircles?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        syncProgress()
        guard var finished = session else { return }
        finished.tongueCircles?.trainingEndedAtSessionMs = now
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
