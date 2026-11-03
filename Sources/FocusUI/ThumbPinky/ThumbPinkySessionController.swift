#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one Thumb–Pinky Switch session (real world only). Time lives in the clock-free `ThumbPinkyEngine`; a display
/// link only asks it what is due (countdown, end) – no second clock. Nothing is measured. Audio: the single
/// `CompletionGongPlayer` (`.ambient`, follows the silent switch). Autosave at start, training start, pause, resume, end,
/// abort and feedback.
@MainActor
@Observable
final class ThumbPinkySessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), finished, aborted, failed(String) }

    let configuration: ThumbPinkyConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var progress = 0.0
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private var engine: ThumbPinkyEngine
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: ThumbPinkyConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = ThumbPinkyEngine(configuration: configuration)
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: ThumbPinkySwitch.drillId, drillVersion: ThumbPinkySwitch.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.thumbPinkySwitch = ThumbPinkyRecord(configuration: configuration)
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
            MainActor.assumeIsolated { if began { self?.session?.thumbPinkySwitch?.audioUnavailable = true } }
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
        UIApplication.shared.isIdleTimerDisabled = false
        session?.thumbPinkySwitch?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                                  startedAtSessionMs: now, durationMs: nil))
        session?.thumbPinkySwitch?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        persist()
        stage = .paused(reason)
    }

    func resume() {
        guard isPaused, let now = nowMs() else { return }
        engine.resume(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
        persist()
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        stage = .running
    }

    /// Ends early. No gong; the stored active time is what was actually trained.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        stopDisplayLink()
        saveFinal(at: now)
        stage = .aborted
    }

    func scenePhaseChanged(isActive: Bool) {
        if stage == .running && !isActive { pause(reason: .appBackgrounded) }
    }

    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        stopDisplayLink()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: ThumbPinkyFeedback) {
        guard var finished = result else { return }
        finished.thumbPinkySwitch?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in engine.tick(atMs: targetMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.thumbPinkySwitch?.trainingStartedAtSessionMs = targetMs
                persist()
                if UIAccessibility.isVoiceOverRunning {
                    UIAccessibility.post(notification: .announcement, argument: ThumbPinkyTexts.levelInstruction(configuration.level))
                }
            case .finished:
                session?.thumbPinkySwitch?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                stopDisplayLink()
                saveFinal(at: targetMs)
                stage = .finished                                        // the gong event follows in the same batch
            case .audio(.completionGong):
                gong.playOnce()
            }
        }
        guard stage == .running else { return }
        let f = engine.frame(atMs: targetMs)
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        let p = (f.trainingMs / configuration.trainingDurationMs * 100).rounded() / 100
        if p != progress { progress = p }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.thumbPinkySwitch, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.thumbPinkySwitch = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        guard var finished = session else { return }
        finished.thumbPinkySwitch?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        finished.thumbPinkySwitch?.audioCues = engine.audioCues
        finished.thumbPinkySwitch?.trainingEndedAtSessionMs = now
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
