#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one Neuro Ball Control session (any V2 variant, real world only). Time lives in the clock-free `BallControlEngine`;
/// a display link only asks it what is due (countdown, section end, next section) – no second clock, no audio timer.
/// Before every change of eye patch or standing leg the engine waits for `confirm()`; the active time does not run there.
/// Nothing is measured. Audio reuses the existing players only: the soft phase tone of `GazeStabCuePlayer` and the single
/// `CompletionGongPlayer` (`.ambient`, follows the silent switch) – no voice. Autosave at start, every section boundary,
/// confirmation, skip, pause, resume, end, abort and feedback.
@MainActor
@Observable
final class BallControlSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), awaitingConfirmation, finished, aborted, failed(String) }

    let configuration: BallControlConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var sectionRemainingSeconds: Int?
    private(set) var sectionIndex = 0
    private(set) var progress = 0.0
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let tones = GazeStabCuePlayer()
    @ObservationIgnored private var engine: BallControlEngine
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: BallControlConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = BallControlEngine(configuration: configuration)
    }

    var plan: BallControlProtocol { configuration.plan }
    var section: BallSection { plan.sections[sectionIndex] }
    var previousSection: BallSection? { sectionIndex > 0 ? plan.sections[sectionIndex - 1] : nil }
    var nextSection: BallSection? { sectionIndex + 1 < plan.sections.count ? plan.sections[sectionIndex + 1] : nil }
    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var canSkip: Bool { plan.allowsSkipping }
    /// Stance used in the current section (the two-leg alternative, if chosen).
    var stance: BallStance { engine.stance(of: sectionIndex) }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        tones.prepare(for: .selfPaced)                                    // its only tone: the soft phase change
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: NeuroBallControl.drillId, drillVersion: NeuroBallControl.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: DeviceContext.current(inputMethod: .touch),
                              timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.ballControl = BallControlRecord(configuration: configuration)
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: 0)
        } catch {
            stage = .failed("\(error)")
            return
        }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        session = s
        handle(engine.start(atMs: 0), atMs: 0)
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
        if stage == .ready { stage = .running }
        syncFrame(atMs: 0)
    }

    /// The new setup (eye patch / standing leg) is in place: countdown, then the section. `bothFeet` = safer alternative.
    func confirm(bothFeet: Bool = false) {
        guard stage == .awaitingConfirmation, let now = nowMs() else { return }
        handle(engine.confirm(atMs: now, bothFeet: bothFeet), atMs: now)
        stage = .running
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        syncFrame(atMs: now)
        persist()
    }

    /// Complete Session: skips the waiting, counting-down or running (paused) section.
    func skipSection() {
        guard canSkip, stage == .awaitingConfirmation || isPaused || stage == .running, let now = nowMs() else { return }
        if isPaused {
            closeOpenPause(at: now)
            try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
        }
        stage = .running
        handle(engine.skip(atMs: now), atMs: now)
        displayLink?.isPaused = stage != .running
        syncFrame(atMs: now)
        persist()
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        tones.stopAll()
        UIApplication.shared.isIdleTimerDisabled = false
        session?.ballControl?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.activeMs(atMs: now),
                                                             startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        syncRecord(atMs: now)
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
        displayLink?.isPaused = false                                  // same section, same active time
        stage = .running
    }

    /// Ends early. No gong; the stored active time is what was actually trained.
    func abort() {
        guard stage == .running || isPaused || stage == .awaitingConfirmation, let now = nowMs() else { return }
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

    func saveFeedback(_ feedback: BallControlFeedback) {
        guard var finished = result else { return }
        finished.ballControl?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock, stage == .running else { return }
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let events = engine.tick(atMs: targetMs)
        if !events.isEmpty { handle(events, atMs: targetMs) }
        if stage == .running { syncFrame(atMs: targetMs) }
    }

    private func handle(_ events: [BallEngineEvent], atMs ms: Double) {
        var boundary = false
        for event in events {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .sectionStarted(let i):
                countdown = nil
                sectionIndex = i
                if session?.ballControl?.trainingStartedAtSessionMs == nil { session?.ballControl?.trainingStartedAtSessionMs = ms }
                boundary = true
                announce(BallControlTexts.sectionTitle(plan.sections[i], stance: engine.stance(of: i)))
            case .sectionCompleted, .sectionSkipped:
                boundary = true
            case .awaitingConfirmation(let i):
                sectionIndex = i
                countdown = nil
                stage = .awaitingConfirmation
                displayLink?.isPaused = true                             // nothing runs until the confirmation
                UIApplication.shared.isIdleTimerDisabled = false
                boundary = true
                announce(BallControlTexts.transitionTitle(from: i > 0 ? plan.sections[i - 1] : nil, to: plan.sections[i]))
            case .finished:
                tones.stopAll()
                session?.ballControl?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: ms)
                stopDisplayLink()
                saveFinal(at: ms)
                stage = .finished                                        // the gong event follows in the same batch
            case .audio(let cue):
                switch cue {
                case .completionGong: gong.playOnce()
                case .phaseSignal: tones.play(.phaseChange)
                }
            }
        }
        if boundary && stage != .finished {
            syncRecord(atMs: ms)
            persist()                                                    // every boundary is on disk
        }
    }

    private func announce(_ text: String) {
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: text) }
    }

    private func syncFrame(atMs ms: Double) {
        let f = engine.frame(atMs: ms)
        if f.countdown != countdown { countdown = f.countdown }
        if f.sectionRemainingSeconds != sectionRemainingSeconds { sectionRemainingSeconds = f.sectionRemainingSeconds }
        if let i = engine.currentIndex, i != sectionIndex { sectionIndex = i }
        let p = (f.activeMs / engine.plannedActiveMs * 100).rounded() / 100
        if p != progress { progress = p }
    }

    private func audioInterrupted() {
        guard stage == .running || isPaused || stage == .awaitingConfirmation else { return }
        tones.stopAll()
        session?.ballControl?.audioUnavailable = true
    }

    // MARK: Private

    private func syncRecord(atMs ms: Double) {
        session?.ballControl?.activeTrainingMs = engine.activeMs(atMs: ms)
        session?.ballControl?.sections = engine.sections
        session?.ballControl?.transitions = engine.transitions
        session?.ballControl?.lastPhaseIndex = engine.currentIndex ?? sectionIndex
        session?.ballControl?.phaseSignals = engine.phaseSignals
        session?.ballControl?.skippedLateSignals = engine.skippedLateSignals
        if tones.outputUnavailable { session?.ballControl?.audioUnavailable = true }
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.ballControl, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.ballControl = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        guard session != nil else { return }
        syncRecord(atMs: now)
        session?.ballControl?.audioCues = engine.audioCues
        guard var finished = session else { return }
        finished.ballControl?.trainingEndedAtSessionMs = now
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
