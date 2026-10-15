#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Runs one Central Fixation primer: intro → fixation (fixed duration) → optional self-report → saved.
/// Saves its own `SessionRecord` (kind `.primer`) and hands a `PrimerLink` to the following training session.
/// No objective fixation metrics are produced (no eye tracking).
@MainActor
@Observable
final class FixationPrimerController {
    enum Stage: Equatable {
        case intro
        case running
        case interrupted
        case selfReport
        case finished
    }

    private(set) var stage: Stage = .intro
    var durationSeconds = FixationConfiguration.defaultDurationSeconds
    /// Whole seconds left, updated once per second (no animation).
    private(set) var remainingSeconds = FixationConfiguration.defaultDurationSeconds
    private(set) var saveError: String?
    private(set) var configuration = FixationConfiguration.standard

    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private let flowId: UUID
    @ObservationIgnored private let readiness: ReadinessResponse?
    @ObservationIgnored private let onFinished: (PrimerLink) -> Void
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var clockOrigin: CFTimeInterval = 0
    @ObservationIgnored private var runningSince: CFTimeInterval?
    @ObservationIgnored private var accumulatedMs: Double = 0
    @ObservationIgnored private var reachedPlannedDuration = false
    @ObservationIgnored private var timer: Timer?

    init(model: AppModel, flowId: UUID, readiness: ReadinessResponse?, onFinished: @escaping (PrimerLink) -> Void) {
        self.model = model
        self.flowId = flowId
        self.readiness = readiness
        self.onFinished = onFinished
        #if DEBUG
        // Test hook: FOCUS_PRIMER_SECONDS=5 shortens the run. Such sessions are marked and never comparable.
        if let value = ProcessInfo.processInfo.environment["FOCUS_PRIMER_SECONDS"], let seconds = Int(value) {
            debugDurationSeconds = seconds
        }
        #endif
    }

    #if DEBUG
    @ObservationIgnored private var debugDurationSeconds: Int?
    var isDebugShortened: Bool { debugDurationSeconds != nil }
    #endif

    var targetDiameterPoints: Double { configuration.targetDiameterPoints }

    func start() {
        guard stage == .intro else { return }
        do {
            configuration = try FixationConfiguration(durationSeconds: durationSeconds)
            #if DEBUG
            if let seconds = debugDurationSeconds { configuration = .debugOverride(durationSeconds: seconds) }
            #endif
            var device = DeviceContext.current(inputMethod: .touch)
            device.displayRefreshRateHz = UIApplication.shared.connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.screen.maximumFramesPerSecond }.first
            var session = try CentralFixationSession.make(
                userId: model.userId ?? UUID(), flowId: flowId, configuration: configuration, createdAt: .now,
                appVersion: model.appVersion, device: device, readiness: readiness
            )
            session.environment = RuntimeEnvironment.capture()
            try session.lifecycle.run(at: .now, sessionTimeMs: 0)
            session.fixation?.startedAt = .now
            self.session = session
            clockOrigin = CACurrentMediaTime()
            accumulatedMs = 0
            remainingSeconds = configuration.durationSeconds
            stage = .running
            model.autosave(session)
            resumeTimer()
        } catch {
            saveError = "Primer konnte nicht starten: \(error)"
        }
    }

    /// User pressed "Stopp" (or ended after an interruption): go to the self-report without completing.
    func stop() {
        guard stage == .running || stage == .interrupted else { return }
        pauseTimer()
        reachedPlannedDuration = false
        stage = .selfReport
        persistProgress()
    }

    func scenePhaseChanged(isActive: Bool) {
        if !isActive, stage == .running {
            pauseTimer()
            try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: sessionTimeMs, reason: .appBackgrounded)
            stage = .interrupted
            persistProgress() // the process may be ended while in the background
        } else if !isActive, stage == .selfReport {
            persistProgress()
        }
    }

    func resume() {
        guard stage == .interrupted else { return }
        try? session?.lifecycle.run(at: .now, sessionTimeMs: sessionTimeMs)
        stage = .running
        persistProgress()
        resumeTimer()
    }

    /// Finishes with the (optional) self-report, saves the primer session and hands over the link.
    func finish(selfReport: PrimerSelfReport?) {
        guard stage == .selfReport, var finished = session else { return }
        do {
            try CentralFixationSession.finish(
                &finished, at: .now, completedDurationMs: accumulatedMs, sessionTimeMs: sessionTimeMs,
                reachedPlannedDuration: reachedPlannedDuration, selfReport: selfReport
            )
        } catch {
            saveError = "Primer konnte nicht abgeschlossen werden: \(error)"
        }
        finished.environment?.captureEnd()
        if let error = model.save(finished) { saveError = error }
        session = nil
        stage = .finished
        onFinished(PrimerLink(primerSession: finished))
    }

    // MARK: Private

    private var sessionTimeMs: Double { (CACurrentMediaTime() - clockOrigin) * 1000 }

    /// Saves the unfinished primer (fixation time so far, outcome still open) in the background.
    private func persistProgress() {
        guard var current = session else { return }
        current.fixation?.completedDurationMs = accumulatedMs
        session = current
        model.autosave(current)
    }

    private func resumeTimer() {
        runningSince = CACurrentMediaTime()
        // The fixation screen gets no touches; without this, auto-lock would interrupt the run.
        UIApplication.shared.isIdleTimerDisabled = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func pauseTimer() {
        timer?.invalidate()
        timer = nil
        if let since = runningSince { accumulatedMs += (CACurrentMediaTime() - since) * 1000 }
        runningSince = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func tick() {
        guard let since = runningSince else { return }
        let elapsed = accumulatedMs + (CACurrentMediaTime() - since) * 1000
        let planned = Double(configuration.durationSeconds) * 1000
        let remaining = max(0, Int(((planned - elapsed) / 1000).rounded(.up)))
        if remaining != remainingSeconds { remainingSeconds = remaining }
        if elapsed >= planned {
            pauseTimer()
            accumulatedMs = planned
            reachedPlannedDuration = true
            stage = .selfReport
            persistProgress()
        }
    }
}
#endif
