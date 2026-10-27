#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// Runs one BREATH-001 session. All session logic and every stored value live in `BreathSessionRun` (FocusCore) on the
/// engine's single time base. This controller only feeds it the session time of each display frame (one
/// `SessionClock`, `CADisplayLink.targetTimestamp`), persists the record, keeps the screen awake and triggers the
/// optional haptics / end sound and the VoiceOver announcements from the run's events – nothing runs on its own clock.
/// C1: the display link drives the run and the text layout. The animated curve, 120 Hz and the presentation timing of
/// the phase changes follow in C2.
@MainActor
@Observable
final class BreathworkSessionController {
    enum Stage: Equatable { case ready, preparation, breathing, paused(InterruptionReason), finished, aborted, failed(String) }

    let configuration: BreathModeConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var phase: BreathPhase?
    private(set) var cycle: Int?
    /// Remaining planned training time in whole seconds (Daily: up to the end of the last full cycle).
    private(set) var remainingSeconds: Int?
    /// Share of the planned training time, in steps of 0.5 % (the view is not re-rendered for invisible changes).
    private(set) var progress: Double = 0
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private var run: BreathSessionRun
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let haptics = UIImpactFeedbackGenerator(style: .soft)
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?

    init(configuration: BreathModeConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        run = BreathSessionRun(configuration: configuration, userId: model.userId ?? UUID(), appVersion: model.appVersion,
                               device: device, createdAt: .now, environment: RuntimeEnvironment.capture())
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var isRunning: Bool { stage == .preparation || stage == .breathing }
    var plannedCycles: Int { configuration.plannedCycles }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        do {
            try run.start(at: .now)
        } catch {
            stage = .failed("\(error)")
            return
        }
        if configuration.completionSound { gong.prepare() }
        if configuration.hapticCues { haptics.prepare() }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        apply(run.frame(atMs: 0))
        model.autosave(run.session)
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    /// User pause or interruption (background, system dialog, call). The curve stops exactly where it is.
    func pause(reason: InterruptionReason = .userPaused) {
        guard isRunning, let now = nowMs() else { return }
        run.pause(atMs: now, reason: reason, at: .now)
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        persist()
        stage = .paused(reason)
    }

    func resume() {
        guard isPaused, let now = nowMs() else { return }
        run.resume(atMs: now, at: .now)
        persist()
        UIApplication.shared.isIdleTimerDisabled = true
        apply(run.frame(atMs: now))
        displayLink?.isPaused = false
    }

    /// Ends early: stored as aborted (never completed), with the active time and the full cycles actually done.
    func abort() {
        guard isRunning || isPaused, let now = nowMs() else { return }
        run.abort(atMs: now, at: .now)
        stopDisplayLink()
        saveFinal()
        stage = .aborted
    }

    func scenePhaseChanged(isActive: Bool) {
        if !isActive && isRunning { pause(reason: .appBackgrounded) }
    }

    /// Leaving the screen (e.g. back gesture) pauses; the open session stays recoverable.
    func viewDisappeared() {
        if isRunning { pause(reason: .userPaused) }
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock, isRunning else { return }
        // Predicted display time of the frame being prepared – the one time base for everything shown and stored.
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in run.advance(toMs: targetMs, at: .now) {
            switch event {
            case .trainingStarted:
                persist()
            case .phaseStarted(let mark):
                if configuration.hapticCues { haptics.impactOccurred(); haptics.prepare() }
                if UIAccessibility.isVoiceOverRunning {
                    UIAccessibility.post(notification: .announcement, argument: BreathTexts.phaseName(mark.phase))
                }
            case .audio(let cue):
                if cue == .completionSound { gong.playOnce() }
            case .finished:
                stopDisplayLink()
                saveFinal()
                stage = .finished
            case .preparationCountdown, .cycleCompleted:
                break
            }
        }
        guard isRunning else { return }
        apply(run.frame(atMs: targetMs))
    }

    // MARK: Private

    /// Publishes only values that changed (the frame callback runs at display rate).
    private func apply(_ f: BreathFrame) {
        let newStage: Stage = f.countdown != nil ? .preparation : .breathing
        if stage != newStage, f.stage == .preparation || f.stage == .training { stage = newStage }
        if countdown != f.countdown { countdown = f.countdown }
        let p = f.countdown == nil ? f.sample?.phase : nil
        if phase != p { phase = p }
        if cycle != f.cycle { cycle = f.cycle }
        let remaining = f.countdown == nil ? Int(((run.engine.trainingDurationMs - f.trainingMs) / 1000).rounded(.up)) : nil
        if remainingSeconds != remaining { remainingSeconds = remaining }
        let stepped = (f.progress * 200).rounded(.down) / 200
        if progress != stepped { progress = stepped }
    }

    private func saveFinal() {
        UIApplication.shared.isIdleTimerDisabled = false
        run.captureEnvironmentEnd()
        let finished = run.session
        saveError = model.save(finished)
        result = finished
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func persist() { model.autosave(run.session) }

    private func nowMs() -> Double? { clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) } }
}
#endif
