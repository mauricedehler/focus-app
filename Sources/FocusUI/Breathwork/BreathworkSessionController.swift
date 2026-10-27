#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// Runs one BREATH-001 session. All session logic and every stored value live in `BreathSessionRun` (FocusCore) on the
/// engine's single time base. This controller only feeds it the session time of each display frame (one
/// `SessionClock`, `CADisplayLink.targetTimestamp`), persists the record, keeps the screen awake and triggers the
/// optional haptics / end sound and the VoiceOver announcements from the run's events – nothing runs on its own clock.
/// The golden curve (`BreathCurveView`) and the labels are rendered from the same engine frame; each frame's display-link
/// timing (`PresentationTiming`) is stored with the phase changes detected in it, plus a frame-rate summary.
@MainActor
@Observable
final class BreathworkSessionController {
    enum Stage: Equatable { case ready, preparation, breathing, paused(InterruptionReason), finished, aborted, failed(String) }

    let configuration: BreathModeConfiguration
    @ObservationIgnored private let curvePattern: BreathPattern
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    /// Phase word, cycle / target text – published only when they change (the curve itself is drawn by UIKit layers).
    private(set) var labels: BreathSessionLabels
    /// Daily target progress in steps of 0.5 % (no SwiftUI update for invisible changes).
    private(set) var targetProgress: Double?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored let curveView: BreathCurveView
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
        run.preferredFramesPerSecond = min(120, device.displayRefreshRateHz ?? 60)
        // The golden curve is BREATH-001 only. No box route exists before C2 (its square figure is drawn there, without gold).
        curvePattern = configuration.pattern ?? .designDefault
        curveView = BreathCurveView(pattern: curvePattern)
        labels = BreathSessionLabels(frame: run.frame(atMs: 0), configuration: configuration)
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
        // 120 Hz where the display supports it (ProMotion), otherwise 60 Hz; the drawing depends on time, not on frames.
        let fps = Float(run.preferredFramesPerSecond)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: max(60, fps), preferred: fps)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    /// User pause or interruption (background, system dialog, call). The curve stops exactly where it is.
    func pause(reason: InterruptionReason = .userPaused) {
        guard isRunning, let now = nowMs() else { return }
        run.pause(atMs: now, reason: reason, at: .now)
        displayLink?.isPaused = true
        apply(run.frame(atMs: now))                                           // the whole drawing stops (dimmed) right here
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
        // Measured: the callback time; system-predicted: targetTimestamp; estimated: derived by PresentationTiming.
        let callbackMs = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let timing = PresentationTiming(callbackMs: callbackMs, targetTimestampMs: targetMs,
                                        frameDurationMs: link.targetTimestamp > link.timestamp ? (link.targetTimestamp - link.timestamp) * 1000 : nil)
        for event in run.advance(toMs: targetMs, at: .now, presentation: timing) {
            switch event {
            case .trainingStarted:
                persist()
            case .phaseStarted(let mark):
                if configuration.hapticCues { haptics.impactOccurred(); haptics.prepare() }
                announce(mark.phase)
            case .audio(let cue):
                if cue == .completionSound { gong.playOnce() }
            case .finished:
                stopDisplayLink()
                apply(run.frame(atMs: targetMs))                              // dot rests at the end of the last exhale
                saveFinal()
                stage = .finished
            case .cycleCompleted:
                // One autosave per full cycle (≈ 9 s, never per frame): an app end keeps the cycles and time done.
                if !run.isEnded { persist() }
            case .preparationCountdown:
                break
            }
        }
        guard isRunning else { return }
        apply(run.frame(atMs: targetMs))
    }

    // MARK: Private

    /// Renders the curve and publishes the labels from one engine frame (only values that changed reach SwiftUI).
    private func apply(_ f: BreathFrame) {
        let style: BreathCurvePresentation.Style = UIAccessibility.isReduceMotionEnabled ? .reducedMotion : .animated
        curveView.render(BreathCurvePresentation(frame: f, pattern: curvePattern, style: style))
        if f.stage == .preparation || f.stage == .training {
            let newStage: Stage = f.countdown != nil ? .preparation : .breathing
            if stage != newStage { stage = newStage }
        }
        if countdown != f.countdown { countdown = f.countdown }
        let l = BreathSessionLabels(frame: f, configuration: configuration)
        if labels != l { labels = l }
        let stepped = l.targetProgress.map { ($0 * 200).rounded(.down) / 200 }
        if targetProgress != stepped { targetProgress = stepped }
    }

    /// One short word per phase. It interrupts a still running announcement (no queue), so "Ausatmen" is never spoken
    /// late behind the 0.8 s "Nachatmen".
    private func announce(_ phase: BreathPhase) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        let cue = NSAttributedString(string: BreathTexts.spokenCue(phase), attributes: [.accessibilitySpeechQueueAnnouncement: false])
        UIAccessibility.post(notification: .announcement, argument: cue)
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
