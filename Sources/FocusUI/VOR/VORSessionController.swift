#if canImport(UIKit)
import UIKit
import QuartzCore
import CoreMotion
import Observation
import FocusCore

/// Thin wrapper around `CMMotionManager` (device motion, gravity-referenced frame). Delivers on the main queue; never
/// produces values itself – without hardware support `isAvailable` is false and nothing is started.
@MainActor
final class VORMotionService {
    private let manager = CMMotionManager()

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start(rateHz: Double, handler: @escaping (CMDeviceMotion?, (any Error)?) -> Void) -> Bool {
        guard manager.isDeviceMotionAvailable else { return false }
        manager.deviceMotionUpdateInterval = 1 / rateHz
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main, withHandler: handler)
        return true
    }

    func stop() {
        if manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
    }
}

/// Runs one VOR-Unterdrückung session (either mode). Timing lives in the clock-free `VORSessionEngine`, sample rules in
/// `VORMotionRecorder`, the analysis in `VORMotionAnalyzer`; this class only reads the monotonic clock (display link),
/// forwards Core Motion samples, plays the single completion gong and persists the session. Autosave at start, training
/// start, pause, resume, end, abort, relaxation and feedback, plus a motion checkpoint every 10 s of active time – never
/// one write per sample.
@MainActor
@Observable
final class VORSessionController {
    enum Stage: Equatable { case ready, running, paused(InterruptionReason), relaxing, finished, aborted, failed(String) }

    static let checkpointIntervalMs = 10_000.0

    let configuration: VORModeConfiguration
    private(set) var stage: Stage = .ready
    private(set) var countdown: Int?
    private(set) var remainingSeconds: Int?
    private(set) var relaxationRemainingSeconds: Int?
    private(set) var result: SessionRecord?
    private(set) var saveError: String?
    private(set) var sensorStatus: VORSensorStatus?

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let gong = CompletionGongPlayer()
    @ObservationIgnored private let motion = VORMotionService()
    @ObservationIgnored private var engine: VORSessionEngine
    @ObservationIgnored private var recorder: VORMotionRecorder?
    @ObservationIgnored private var relaxation: ConvergenceRelaxationTimer
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var lastCheckpointActiveMs = 0.0

    init(configuration: VORModeConfiguration, model: AppModel) {
        self.configuration = configuration
        self.model = model
        engine = VORSessionEngine(configuration: configuration)
        relaxation = ConvergenceRelaxationTimer(durationMs: Double(configuration.relaxationSeconds) * 1000)
        if let d = configuration.display {
            recorder = VORMotionRecorder(configuration: d.motion)
            sensorStatus = motion.isAvailable ? .available : .unavailable
        }
    }

    var mode: VORMode { configuration.mode }
    var isPaused: Bool { if case .paused = stage { true } else { false } }

    // MARK: Flow

    func start() {
        guard stage == .ready else { return }
        gong.prepare()
        var device = DeviceContext.current(inputMethod: .touch)
        device.displayRefreshRateHz = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
        var s = SessionRecord(userId: model.userId ?? UUID(), kind: .training,
                              drill: DrillReference(drillId: VORCancellation.drillId, drillVersion: VORCancellation.version,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: .now, appVersion: model.appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = RuntimeEnvironment.capture()
        s.vorCancellation = VORCancellationRecord(configuration: configuration, sensor: sensorStatus)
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
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
        stage = .running
    }

    func pause(reason: InterruptionReason = .userPaused) {
        guard stage == .running, let now = nowMs() else { return }
        engine.pause(atMs: now)
        stopMotion()                      // pauses never count as active movement
        displayLink?.isPaused = true
        UIApplication.shared.isIdleTimerDisabled = false
        session?.vorCancellation?.pauses.append(ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: now),
                                                                 startedAtSessionMs: now, durationMs: nil))
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: reason)
        syncMotion()
        persist()
        stage = .paused(reason)
    }

    func resume() {
        guard case .paused = stage, let now = nowMs() else { return }
        engine.resume(atMs: now)
        closeOpenPause(at: now)
        try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
        if engine.isTraining { startMotion() }   // new segment; nothing spans the pause
        persist()
        UIApplication.shared.isIdleTimerDisabled = true
        displayLink?.isPaused = false
        stage = .running
    }

    /// Ends early. Everything so far is kept; saved as aborted. No gong, no relaxation.
    func abort() {
        guard stage == .running || isPaused, let now = nowMs() else { return }
        engine.abort(atMs: now)
        stopMotion()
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
        stopMotion()
        stopDisplayLink()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func saveFeedback(_ feedback: VORFeedback) {
        guard var finished = result else { return }
        finished.vorCancellation?.feedback = feedback
        saveError = model.save(finished)
        result = finished
    }

    // MARK: Motion (display mode only)

    private func startMotion() {
        guard var r = recorder, sensorStatus == .available else { return }
        let token = r.begin()
        recorder = r
        let started = motion.start(rateHz: configuration.display?.motion.targetSampleRateHz ?? 50) { [weak self] m, error in
            MainActor.assumeIsolated { self?.motionUpdate(m, error: error, token: token) }
        }
        if !started { markSensorFailed("Bewegungssensoren konnten nicht gestartet werden.") }
    }

    private func stopMotion() {
        motion.stop()
        recorder?.stop()
    }

    private func motionUpdate(_ m: CMDeviceMotion?, error: (any Error)?, token: Int) {
        guard let clock, recorder != nil else { return }
        if let error {
            markSensorFailed(error.localizedDescription)
            return
        }
        guard let m else { return }
        let t = clock.sessionMs(fromHostSeconds: m.timestamp)
        // Active training time at the sample's own timestamp; outside the training window nothing is stored.
        let active: Double? = {
            guard engine.isTraining, let start = session?.vorCancellation?.trainingStartedAtSessionMs, t >= start else { return nil }
            let a = engine.timeline.activeMs(atMs: t) - engine.preparationMs
            return a >= 0 && a < engine.trainingDurationMs ? a : nil
        }()
        let raw = VORRawMotion(sensorSessionMs: t,
                               rotationRate: VORVector(m.rotationRate.x, m.rotationRate.y, m.rotationRate.z),
                               gravity: VORVector(m.gravity.x, m.gravity.y, m.gravity.z),
                               userAcceleration: VORVector(m.userAcceleration.x, m.userAcceleration.y, m.userAcceleration.z))
        recorder?.ingest(raw, generation: token, activeTrainingMs: active)
    }

    private func markSensorFailed(_ message: String) {
        stopMotion()
        sensorStatus = .failed
        session?.vorCancellation?.motion?.sensor = .failed
        session?.vorCancellation?.motion?.sensorError = message
    }

    private func syncMotion() {
        guard let r = recorder else { return }
        session?.vorCancellation?.motion?.samples = r.samples
        session?.vorCancellation?.motion?.rejected = Dictionary(uniqueKeysWithValues: r.rejected.map { ($0.key.rawValue, $0.value) })
    }

    // MARK: Display link

    @objc private func frame(_ link: CADisplayLink) {
        guard let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        if stage == .relaxing {
            relaxationFrame(atMs: now)
            return
        }
        for event in engine.tick(atMs: now) {
            switch event {
            case .preparationCountdown(let n):
                countdown = n
            case .trainingStarted:
                countdown = nil
                session?.vorCancellation?.trainingStartedAtSessionMs = now
                startMotion()
                persist()
            case .finished:
                stopMotion()
                session?.vorCancellation?.audioCues = engine.audioCues
                try? session?.lifecycle.complete(at: .now, sessionTimeMs: now)
                saveFinal(at: now)
                startRelaxation(atMs: now)
            case .audio(let cue):
                if cue == .completionGong { gong.playOnce() }
            }
        }
        guard stage == .running else { return }
        let active = engine.trainingActiveMs(atMs: now)
        if active - lastCheckpointActiveMs >= Self.checkpointIntervalMs {
            lastCheckpointActiveMs = active
            syncMotion()
            persist()
        }
        let remaining = engine.frame(atMs: now).remainingSeconds
        if remaining != remainingSeconds { remainingSeconds = remaining }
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
            finished.vorCancellation?.relaxation = ConvergenceRelaxation(plannedSeconds: configuration.relaxationSeconds,
                                                                        outcome: outcome, elapsedMs: relaxation.elapsedMs(atMs: ms))
            saveError = model.save(finished)
            result = finished
        }
        stage = .finished
    }

    // MARK: Private

    private func closeOpenPause(at now: Double) {
        guard var record = session?.vorCancellation, let last = record.pauses.indices.last, record.pauses[last].durationMs == nil
        else { return }
        record.pauses[last].durationMs = now - record.pauses[last].startedAtSessionMs
        session?.vorCancellation = record
    }

    private func saveFinal(at now: Double) {
        UIApplication.shared.isIdleTimerDisabled = false
        guard session != nil else { return }
        session?.vorCancellation?.activeTrainingMs = engine.trainingActiveMs(atMs: now)
        syncMotion()
        if let record = session?.vorCancellation { session?.vorCancellation?.motion?.metrics = record.recomputedMetrics() }
        guard var finished = session else { return }
        finished.vorCancellation?.trainingEndedAtSessionMs = now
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
