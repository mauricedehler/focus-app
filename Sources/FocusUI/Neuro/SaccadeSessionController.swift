#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Two always-visible, equally bright targets. Plain layers, no highlight, no animation, no movement.
final class SaccadeTargetsView: UIView {
    private let layers: [SaccadeSide: CAShapeLayer] = [.left: CAShapeLayer(), .right: CAShapeLayer()]
    var configuration: DisplaySaccadeConfiguration { didSet { applyStyle(); setNeedsLayout() } }
    private(set) var targets: [SaccadeLayout.Target] = []

    init(configuration: DisplaySaccadeConfiguration) {
        self.configuration = configuration
        super.init(frame: .zero)
        backgroundColor = .black
        isUserInteractionEnabled = false
        for layer in layers.values { self.layer.addSublayer(layer) }
        applyStyle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        targets = SaccadeLayout.targets(x: 0, y: 0, width: bounds.width, height: bounds.height, configuration: configuration)
        withoutAnimation {
            for t in targets {
                let rect = CGRect(x: t.centerX - t.diameter / 2, y: t.centerY - t.diameter / 2, width: t.diameter, height: t.diameter)
                layers[t.side]?.frame = rect
                layers[t.side]?.path = UIBezierPath(ovalIn: CGRect(origin: .zero, size: rect.size)).cgPath
            }
        }
    }

    private func applyStyle() {
        let color = UIColor(hex: configuration.color.hex).cgColor
        withoutAnimation {
            for layer in layers.values {
                layer.fillColor = color
                layer.opacity = Float(configuration.targetOpacity)
            }
        }
    }

    private func withoutAnimation(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }
}

extension UIColor {
    convenience init(hex: String) {
        let v = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                  blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}

/// Runs one Präzise-Sakkaden session (either mode) on the display refresh. Timing decisions live in the
/// clock-free `SaccadeSessionEngine`; this class only reads the monotonic clock, updates the countdown, plays the
/// single completion gong and persists the session (autosave at start, pauses, training start and end).
@MainActor
@Observable
final class SaccadeSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), finished, aborted, failed(String) }

    let configuration: SaccadeModeConfiguration
    private(set) var stage: Stage = .ready
    /// Updated at most once per second (countdown / remaining time), never per frame.
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?

    @ObservationIgnored let targetsView: SaccadeTargetsView?
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private var engine: SaccadeSessionEngine
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?

    init(configuration: SaccadeModeConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = SaccadeSessionEngine(configuration: configuration)
        targetsView = configuration.display.map { SaccadeTargetsView(configuration: $0) }
    }

    var mode: SaccadeMode { configuration.mode }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: PreciseSaccades.drillId, drillVersion: PreciseSaccades.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.preciseSaccades = PreciseSaccadesRecord(configuration: configuration)
        do {
            try s.lifecycle.run(at: .now, sessionTimeMs: 0)
        } catch {
            stage = .failed("\(error)")
            return
        }
        let clock = SessionClock(originSeconds: CACurrentMediaTime())
        self.clock = clock
        session = s
        engine.start(atMs: 0)
        apply(engine.frame(atMs: 0))
        model.autosave(s)
        UIApplication.shared.isIdleTimerDisabled = true
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        session?.preciseSaccades?.pauses.append(SaccadePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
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

    /// Ends early. Everything so far is kept; the session is saved as aborted.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        finalize(at: now)
        stage = .aborted
    }

    func scenePhaseChanged(isActive: Bool) {
        if !isActive, stage == .running { pause(reason: .appBackgrounded) }
    }

    /// Leaving the screen without ending: stop presenting and keep the session recoverable.
    func viewDisappeared() {
        if stage == .running { pause(reason: .userPaused) }
        displayLink?.invalidate()
        displayLink = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: SaccadeFeedback) {
        guard var finished = result else { return }
        finished.preciseSaccades?.feedback = feedback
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
        for event in engine.tick(atMs: decisionMs) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.preciseSaccades?.trainingStartedAtSessionMs = now
                if let view = targetsView {
                    session?.preciseSaccades?.layoutWidthPoints = view.bounds.width
                    session?.preciseSaccades?.layoutHeightPoints = view.bounds.height
                    session?.preciseSaccades?.targetDiameterPoints = view.targets.first?.diameter
                }
                persist()
            case .finished:
                // The engine issues the completion gong together with `.finished`; record it before saving.
                session?.preciseSaccades?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: decisionMs)
                finalize(at: decisionMs)
                stage = .finished
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
        }
        let remaining = engine.frame(atMs: decisionMs).remainingSeconds
        if remaining != remainingSeconds { remainingSeconds = remaining }
    }

    // MARK: Private

    private func apply(_ frame: SaccadeFrame) {
        countdown = frame.countdown
        remainingSeconds = frame.remainingSeconds
    }

    private func closeOpenPause(at now: Double) {
        guard var record = session?.preciseSaccades, let last = record.pauses.indices.last,
              record.pauses[last].durationMs == nil else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.preciseSaccades = record
    }

    private func finalize(at now: Double) {
        displayLink?.invalidate()
        displayLink = nil
        UIApplication.shared.isIdleTimerDisabled = false
        guard var finished = session else { return }
        finished.preciseSaccades?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        finished.preciseSaccades?.trainingEndedAtSessionMs = now
        finished.environment?.captureEnd()
        saveError = model.save(finished)
        session = nil
        result = finished
    }

    private func persist() {
        if let session { model.autosave(session) }
    }

    private func nowMs() -> Double? { clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) } }
}
#endif
