#if DEBUG && canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// DEBUG-only driver for timing diagnostics. Uses the production path unchanged:
/// `TrialStateMachine` → `DisplayLinkTrialRunner` → `StimulusCanvasView`.
/// It only adds read-only observation (frame samples, trial records, events) and storage.
@MainActor
@Observable
final class TimingDiagnosticsController {
    enum Phase: Equatable {
        case idle
        case running
        case finished
        case failed(String)
    }

    var configuration = TimingDiagnosticConfiguration.standard
    var useFixedSeed = true
    private(set) var phase: Phase = .idle
    private(set) var completedTrials = 0
    private(set) var lastOnsetErrorMs: Double?
    private(set) var liveRefreshHz: Double?
    private(set) var isInterrupted = false
    private(set) var summary: TimingDiagnosticSummary?
    private(set) var savedFileURL: URL?
    private(set) var lastRun: TimingDiagnosticRun?

    /// Rendering surface handed to the runner as presenter.
    @ObservationIgnored let canvas = StimulusCanvasView()
    @ObservationIgnored private var runner: DisplayLinkTrialRunner?
    @ObservationIgnored private var run: TimingDiagnosticRun?
    @ObservationIgnored private var clock: SessionClock?
    // Frames are collected outside observation so SwiftUI is not invalidated every frame.
    @ObservationIgnored private var frames: [FrameSample] = []

    var totalTrials: Int { configuration.trialCount }

    /// Device automation hook: `FOCUS_DIAG_AUTORUN="trials,minFP,maxFP,stimulus,window"`
    /// (e.g. via `xcrun devicectl device process launch -e '{"FOCUS_DIAG_AUTORUN":"120,500,1500,200,400"}' …`).
    /// Opens the diagnostics screen and starts one run with the fixed standard seed. No responses are generated.
    static var autorunConfiguration: TimingDiagnosticConfiguration? {
        guard let spec = ProcessInfo.processInfo.environment["FOCUS_DIAG_AUTORUN"] else { return nil }
        let v = spec.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard v.count == 5, v[0] >= 1 else { return nil }
        return TimingDiagnosticConfiguration(
            trialCount: Int(v[0]), minForeperiodMs: v[1], maxForeperiodMs: v[2],
            stimulusDurationMs: v[3], responseWindowMs: v[4], seed: TimingDiagnosticConfiguration.standard.seed
        )
    }
    @ObservationIgnored private var autorunConsumed = false

    /// Starts the automation run once, if one was requested at launch.
    func startAutorunIfRequested() {
        guard !autorunConsumed, let config = Self.autorunConfiguration else { return }
        autorunConsumed = true
        configuration = config
        useFixedSeed = true
        requestStart()
    }

    /// Called by the view; the actual run begins once the canvas is on screen (`beginRun`).
    func requestStart() {
        guard phase != .running else { return }
        if !useFixedSeed { configuration.seed = UInt64.random(in: 1...UInt64(UInt32.max)) }
        completedTrials = 0
        lastOnsetErrorMs = nil
        liveRefreshHz = nil
        summary = nil
        savedFileURL = nil
        phase = .running
    }

    func beginRun() {
        guard phase == .running, runner == nil else { return }
        let uptime = ProcessInfo.processInfo.systemUptime
        let media = CACurrentMediaTime()
        let clock = SessionClock(originSeconds: media)
        let maxFPS = canvas.window?.windowScene?.screen.maximumFramesPerSecond
        var device = DeviceContext.current()
        device.displayRefreshRateHz = maxFPS

        var newRun = TimingDiagnosticRun(
            startedAt: .now, device: device, maximumFramesPerSecond: maxFPS, isSimulator: device.isSimulator,
            configuration: configuration, clockStart: ClockReading(sessionMs: 0, wallClock: .now)
        )
        newRun.hostClockOffsetMs = (uptime - media) * 1000
        newRun.environment = RuntimeEnvironment.capture()

        do {
            let machine = try TrialStateMachine(
                drill: configuration.makeDrill(), difficultyLevel: 1,
                sessionId: newRun.id, userId: UUID(), seed: configuration.seed
            )
            let runner = DisplayLinkTrialRunner(machine: machine, clock: clock, presenter: canvas)
            runner.frameObserver = { [weak self] sample in self?.record(sample) }
            runner.onTrialCompleted = { [weak self] trial in self?.record(trial) }
            // Deferred: onFinished fires inside the runner's own display-link callback.
            runner.onFinished = { [weak self] _ in
                Task { @MainActor in self?.finish(cancelled: false) }
            }
            canvas.onTouchDown = { [weak runner] timestamp in runner?.handleResponse(hostTimestamp: timestamp) }

            frames = []
            frames.reserveCapacity(configuration.trialCount * 200)
            newRun.events.append(DiagnosticEvent(kind: .runStarted, sessionMs: 0, wallClock: .now))
            self.run = newRun
            self.clock = clock
            self.runner = runner
            // Runs without touches would otherwise hit auto-lock (backgrounding = interruption).
            UIApplication.shared.isIdleTimerDisabled = true
            runner.start()
        } catch {
            phase = .failed("\(error)")
        }
    }

    func cancel() {
        guard phase == .running else { return }
        finish(cancelled: true)
    }

    /// App backgrounded / became inactive: same pause/resume path a drill screen will use.
    func scenePhaseChanged(isActive: Bool) {
        guard phase == .running, let runner, let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        if !isActive, !isInterrupted {
            runner.pause()
            isInterrupted = true
            run?.events.append(DiagnosticEvent(kind: .interruptionBegan, sessionMs: now, wallClock: .now))
        } else if isActive, isInterrupted {
            run?.events.append(DiagnosticEvent(kind: .interruptionEnded, sessionMs: now, wallClock: .now))
            isInterrupted = false
            runner.resume()
        }
    }

    // MARK: Private

    private func record(_ sample: FrameSample) {
        frames.append(sample)
        // Live refresh estimate every 60 frames from the most recent intervals.
        if frames.count % 60 == 0, frames.count >= 61 {
            let recent = frames.suffix(61)
            let intervals = zip(recent, recent.dropFirst()).map { $1.timestampMs - $0.timestampMs }
            if let median = Statistics.median(intervals), median > 0 { liveRefreshHz = 1000 / median }
        }
    }

    private func record(_ trial: TrialRecord) {
        run?.trials.append(trial)
        completedTrials = run?.trials.count ?? 0
        if let error = trial.estimatedOnsetErrorMs { lastOnsetErrorMs = error }
    }

    private func finish(cancelled: Bool) {
        // On cancel, close the active trial as invalid first so it stays in the raw data.
        if cancelled, !isInterrupted { runner?.pause() }
        guard var finished = run, let clock else { return }
        runner?.stop()
        UIApplication.shared.isIdleTimerDisabled = false
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        finished.frames = frames
        finished.environment?.captureEnd()
        // The canvas may not have been attached to a window when the run began.
        if finished.maximumFramesPerSecond == nil, let fps = canvas.window?.windowScene?.screen.maximumFramesPerSecond {
            finished.maximumFramesPerSecond = fps
            finished.device.displayRefreshRateHz = fps
        }
        finished.clockEnd = ClockReading(sessionMs: now, wallClock: .now)
        finished.events.append(DiagnosticEvent(kind: cancelled ? .runCancelled : .runFinished, sessionMs: now, wallClock: .now))

        summary = TimingDiagnosticSummary.compute(finished)
        finished.device.observedRefreshRateHz = summary?.frameInterval.flatMap {
            FrameStatistics.recordedRefreshRate(medianIntervalMs: $0.median, intervalCount: $0.count)
        }
        lastRun = finished
        do {
            savedFileURL = try DiagnosticRunStore.applicationSupport().save(finished)
        } catch {
            savedFileURL = nil
        }
        runner = nil
        run = nil
        self.clock = nil
        frames = []
        isInterrupted = false
        phase = .finished
    }

}
#endif
