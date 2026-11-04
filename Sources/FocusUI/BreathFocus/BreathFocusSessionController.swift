#if canImport(UIKit)
import UIKit
import QuartzCore
import AVFoundation
import Observation
import FocusCore

/// Runs one BREATH-003 Interoceptive Focus session. All logic lives in the clock-free `BreathFocusRun` (FocusCore); this
/// controller only feeds it session-ms from the one `SessionClock` (display link, 15 Hz – text only, no motion), keeps
/// the display awake while the run says so, plays the end signals the run returns (each at most once), autosaves and
/// posts the two VoiceOver announcements (start of the training time, end). Nothing is measured.
@MainActor
@Observable
final class BreathFocusSessionController {
    enum Stage: Equatable { case ready, preparing, running, paused(InterruptionReason), completed, cancelled, failed(String) }

    let configuration: BreathFocusConfiguration
    private(set) var stage: Stage = .ready
    private(set) var preparationSecondsLeft: Int?
    private(set) var remainingSeconds: Int
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let haptic = UINotificationFeedbackGenerator()
    @ObservationIgnored private let screenAwake = ScreenAwakeGuard()
    @ObservationIgnored private var run: BreathFocusRun
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    init(configuration: BreathFocusConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        remainingSeconds = Int(configuration.trainingDurationMs / 1000)
        run = BreathFocusRun(configuration: configuration, userId: model.userId ?? UUID(), appVersion: model.appVersion,
                             device: DeviceContext.current(inputMethod: .touch), createdAt: .now, environment: RuntimeEnvironment.capture())
    }

    var isPaused: Bool { if case .paused = stage { true } else { false } }
    var isActive: Bool { stage == .preparing || stage == .running }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        if configuration.completionSound { gong.prepare() }
        do {
            try run.start(at: .now)
        } catch {
            stage = .failed("\(error)")
            screenAwake.release()
            return
        }
        clock = SessionClock(originSeconds: CACurrentMediaTime())
        apply(run.frame(atMs: 0))
        stage = .preparing
        persist()
        interruptionObserver = NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                                                      queue: .main) { [weak self] note in
            let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated { if began { self?.markAudioUnavailable() } }
        }
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 15, preferred: 15)   // text only, no motion
        link.add(to: .main, forMode: .common)
        displayLink = link
        syncScreenAwake()
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard isActive, let now = nowMs() else { return }
        run.pause(atMs: now, reason: reason, at: .now)
        displayLink?.isPaused = true
        stage = .paused(reason)
        syncScreenAwake()
        persist()
    }

    /// Deliberate user action only – never called on return from the background (E5).
    func resume() {
        guard isPaused, let now = nowMs() else { return }
        run.resume(atMs: now, at: .now)
        stage = run.state == .preparing ? .preparing : .running
        displayLink?.isPaused = false
        syncScreenAwake()
        persist()
    }

    /// Magic Tap (two-finger double tap): pause or continue.
    func togglePause() { isPaused ? resume() : pause() }

    func cancel() {
        guard isActive || isPaused, let now = nowMs() else { return }
        run.cancel(atMs: now, at: .now)
        stopDisplayLink()
        stage = .cancelled
        saveFinal()
    }

    /// Lock, app switch, notification centre: pause, never count the background time, never resume on its own.
    func scenePhaseChanged(isActive active: Bool) {
        guard !active, isActive, let now = nowMs() else { return }
        run.appLeftForeground(atMs: now, at: .now)
        displayLink?.isPaused = true
        stage = .paused(.appBackgrounded)
        syncScreenAwake()
        persist()
    }

    /// Leaving the screen (back gesture is hidden, but e.g. a tab switch): pause and always release the display lock.
    func viewDisappeared() {
        if isActive { pause(reason: .userPaused) }
        stopDisplayLink()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        screenAwake.release()
    }

    func saveReflection(returnEase: BreathFocusReflection.ReturnEase?, feeling: BreathFocusReflection.Feeling?) {
        run.setReflection(BreathFocusReflection(returnEase: returnEase, feeling: feeling, recordedAt: .now))
        guard returnEase != nil || feeling != nil || result?.breathFocus?.reflection != nil else { return }
        saveError = model.save(run.session)
        result = run.session
    }

    // MARK: Frame

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let ms = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        for event in run.advance(toMs: ms, at: .now) {
            switch event {
            case .preparationCountdown, .finished:
                break
            case .trainingStarted:
                stage = .running
                persist()
                if configuration.completionHaptic { haptic.prepare() }
                announce(BreathFocusTexts.announcementStart)
            case .minuteCompleted:
                persist()
                if remainingSeconds <= 70, configuration.completionHaptic { haptic.prepare() }   // ready shortly before the end
            case .endSignal(.completionGong):
                gong.playOnce()
            case .endSignal(.completionHaptic):
                haptic.notificationOccurred(.success)
            }
        }
        apply(run.frame(atMs: ms))
        if run.state == .completed, stage != .completed {
            stopDisplayLink()
            stage = .completed
            announce(BreathFocusTexts.announcementEnd)
            saveFinal()
        }
    }

    private func apply(_ f: BreathFocusFrame) {
        if f.preparationSecondsLeft != preparationSecondsLeft { preparationSecondsLeft = f.preparationSecondsLeft }
        if let r = f.remainingSeconds, r != remainingSeconds { remainingSeconds = r }
    }

    // MARK: Private

    private func markAudioUnavailable() { run.markAudioUnavailable() }

    private func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func syncScreenAwake() {
        if run.keepsScreenAwake { screenAwake.hold() } else { screenAwake.release() }
    }

    private func saveFinal() {
        syncScreenAwake()
        if let o = interruptionObserver { NotificationCenter.default.removeObserver(o); interruptionObserver = nil }
        run.captureEnvironmentEnd()
        saveError = model.save(run.session)
        result = run.session
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func persist() { model.autosave(run.session) }

    private func nowMs() -> Double? { clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) } }
}

/// Prevents the display auto-lock only while held, and restores exactly the value that was set before (the system
/// setting itself is never touched). Releasing twice, or without holding, does nothing.
@MainActor
final class ScreenAwakeGuard {
    private var previous: Bool?

    func hold() {
        guard previous == nil else { return }
        previous = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func release() {
        guard let previous else { return }
        UIApplication.shared.isIdleTimerDisabled = previous
        self.previous = nil
    }
}
#endif
