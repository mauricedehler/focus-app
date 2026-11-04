#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one Near-Far Focus session (Neurodrill 02, real world only). Time lives in the clock-free `NearFarEngine`; a
/// display link only asks it what is due (countdown, switch, end) – no second clock, no audio timer. Nothing is measured.
/// Audio reuses the existing players: the soft phase-change tone of `GazeStabCuePlayer` at every switch (the user looks at
/// the objects, not at the phone) and the single `CompletionGongPlayer`. Autosave at start, training start, every switch,
/// every full 5 s of active time (recovery checkpoint), pause, resume, end, abort and feedback.
@MainActor
@Observable
final class NearFarSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), finished, aborted, failed(String) }

    let configuration: NearFarConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var phaseRemainingSeconds: Int?
    private(set) var phaseIndex = 0
    private(set) var progress = 0.0
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let tones = GazeStabCuePlayer()
    @ObservationIgnored private var engine: NearFarEngine
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: NearFarConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = NearFarEngine(configuration: configuration)
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var phase: NearFarPhase { configuration.phase(atIndex: phaseIndex) }
    var cycle: Int { phaseIndex / 2 + 1 }

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        tones.prepare(for: .selfPaced)                                    // its only tone: the soft phase change
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: Convergence.drillId, drillVersion: Convergence.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.nearFarFocus = NearFarRecord(configuration: configuration)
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
            MainActor.assumeIsolated {
                if began { self?.tones.stopAll(); self?.session?.nearFarFocus?.audioUnavailable = true }
            }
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
        tones.stopAll()
        UIApplication.shared.isIdleTimerDisabled = false
        session?.nearFarFocus?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                              startedAtSessionMs: now, durationMs: nil))
        syncRecord(atMs: now)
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
        displayLink?.isPaused = false                                    // same phase, same active time
        stage = .running
    }

    /// Ends early. No gong; the stored active time is what was actually trained.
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

    func scenePhaseChanged(isActive: Bool) {
        if stage == .running && !isActive { pause(reason: .appBackgrounded) }
    }

    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        stopDisplayLink()
        tones.stopAll()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: NearFarFeedback) {
        guard var finished = result else { return }
        finished.nearFarFocus?.feedback = feedback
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
                session?.nearFarFocus?.trainingStartedAtSessionMs = targetMs
                persist()
                announce(NearFarTexts.nearTitle)
            case .phaseChanged(let i):
                phaseIndex = i
                syncRecord(atMs: targetMs)
                persist()
                announce(configuration.phase(atIndex: i) == .near ? NearFarTexts.nearTitle : NearFarTexts.farTitle)
            case .finished:
                tones.stopAll()
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: targetMs)
                stopDisplayLink()
                saveFinal(at: targetMs)
                stage = .finished                                        // the gong event follows in the same batch
            case .audio(let cue):
                switch cue {
                case .completionGong: gong.playOnce()
                case .switchSignal: tones.play(.phaseChange)
                }
            }
        }
        guard stage == .running else { return }
        let f = engine.frame(atMs: targetMs)
        if f.phaseIndex != phaseIndex { phaseIndex = f.phaseIndex }
        if f.remainingSeconds != remainingSeconds { remainingSeconds = f.remainingSeconds }
        if f.phaseRemainingSeconds != phaseRemainingSeconds { phaseRemainingSeconds = f.phaseRemainingSeconds }
        let p = (f.trainingMs / configuration.trainingDurationMs * 100).rounded() / 100
        if p != progress { progress = p }
        if let checkpointMs = engine.checkpoint(atMs: targetMs) { saveCheckpoint(checkpointMs) }
    }

    /// Recovery checkpoint (every full 5 s of active time): a process end keeps the time trained up to it; the session
    /// is then ended as not completed by the existing recovery. Same file, same id – no second session, no gong.
    private func saveCheckpoint(_ trainingMs: Double) {
        guard let stored = session?.nearFarFocus?.activeTrainingMs else { return }
        session?.nearFarFocus?.activeTrainingMs = max(stored, trainingMs)    // never undercuts a switch or pause value
        session?.nearFarFocus?.lastPhaseIndex = engine.currentPhaseIndex
        persist()
    }

    private func announce(_ text: String) {
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: text) }
    }

    private func syncRecord(atMs ms: Double) {
        session?.nearFarFocus?.activeTrainingMs = engine.trainingActiveMs(atMs: ms)
        session?.nearFarFocus?.lastPhaseIndex = engine.currentPhaseIndex
        session?.nearFarFocus?.switchSignals = engine.switchSignals
        session?.nearFarFocus?.skippedLateSignals = engine.skippedLateSignals
        if tones.outputUnavailable { session?.nearFarFocus?.audioUnavailable = true }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.nearFarFocus, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.nearFarFocus = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        guard session != nil else { return }
        syncRecord(atMs: now)
        session?.nearFarFocus?.audioCues = engine.audioCues
        guard var finished = session else { return }
        finished.nearFarFocus?.trainingEndedAtSessionMs = now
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
