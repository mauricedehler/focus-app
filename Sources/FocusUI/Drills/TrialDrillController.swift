#if canImport(UIKit)
import UIKit
import QuartzCore
import Observation
import FocusCore

/// Runs one trial-based drill session (simple reaction / go-no-go) on the production timing path:
/// `TrialStateMachine` → `DisplayLinkTrialRunner` → `StimulusCanvasView`.
/// Owns the session lifecycle and persistence; contains no timing decisions of its own.
@MainActor
@Observable
final class TrialDrillController {
    enum Stage: Equatable {
        case readiness
        /// Optional Central Fixation primer (or "no primer") before the drill.
        case primer
        /// Discomfort was reported during/after the primer: the drill does not start automatically.
        case safetyStop
        case instructions
        case practice
        case practiceDone
        case main
        case interrupted
        case finished
        case failed(String)

        var isRunning: Bool { self == .practice || self == .main }
    }

    let drill: DrillDefinition
    let difficultyLevel: Int
    private(set) var stage: Stage = .readiness
    /// Raw self-report answers of this session's readiness check; `nil` if skipped.
    private(set) var readiness: ReadinessResponse?
    @ObservationIgnored private let readinessStartedAt = Date.now
    /// Shared by the primer session and this drill's session.
    @ObservationIgnored let flowId = UUID()
    /// Primer condition for this session; set once the primer step is done.
    private(set) var primerLink: PrimerLink?
    /// Active primer run (only while `stage == .primer`).
    private(set) var primerController: FixationPrimerController?

    /// Stable Response is preceded by the optional Central Fixation primer.
    var offersPrimer: Bool { drill.id == DrillCatalog.stableResponse.id }
    /// Completed session (raw trials + analysis), available once finished or cancelled.
    private(set) var result: SessionRecord?
    private(set) var saveError: String?
    /// DEBUG test mode: software-generated responses through the normal response path.
    var useSyntheticResponses = false

    @ObservationIgnored let canvas = StimulusCanvasView()
    @ObservationIgnored private let model: AppModel
    @ObservationIgnored private var runner: DisplayLinkTrialRunner?
    @ObservationIgnored private var clock: SessionClock?
    @ObservationIgnored private var session: SessionRecord?
    @ObservationIgnored private var stageBeforeInterruption: Stage?
    // Frame samples: only the derived observed refresh rate is persisted, never the samples themselves.
    @ObservationIgnored private(set) var frames: [FrameSample] = []
    @ObservationIgnored private var pauses: [ClosedRange<Double>] = []
    @ObservationIgnored private var pauseStartMs: Double?
    #if DEBUG
    @ObservationIgnored private var synthetic: SyntheticResponder?
    #endif

    init(drill: DrillDefinition, difficultyLevel: Int, model: AppModel) {
        self.drill = drill
        self.difficultyLevel = difficultyLevel
        self.model = model
        #if DEBUG
        // Test hook (simulator automation): SIMCTL_CHILD_FOCUS_SYNTHETIC_RESPONSES=1 xcrun simctl launch …
        useSyntheticResponses = ProcessInfo.processInfo.environment["FOCUS_SYNTHETIC_RESPONSES"] == "1"
        #endif
    }

    var difficulty: DifficultyConfiguration? { drill.difficulty(level: difficultyLevel) }
    var hasPractice: Bool { (difficulty?.structure.practiceTrials ?? 0) > 0 }

    /// DEBUG: frame statistics of the live run (interruptions excluded).
    var frameStatistics: FrameStatistics { FrameStatistics.compute(frames, excludingPauses: pauses) }

    // MARK: Flow

    /// Stores the readiness answers (all items required) and moves on to the instructions.
    func submitReadiness(_ answers: [ReadinessItemID: Int]) throws {
        guard stage == .readiness else { return }
        readiness = try ReadinessModel.v1.makeResponse(answers: answers, recordedAt: .now)
        afterReadiness()
    }

    func skipReadiness() {
        guard stage == .readiness else { return }
        readiness = nil
        afterReadiness()
    }

    func continueWithoutPrimer() {
        guard stage == .primer else { return }
        primerLink = .noPrimer
        primerController = nil
        enterInstructions()
    }

    private func afterReadiness() {
        guard offersPrimer else {
            enterInstructions()
            return
        }
        primerController = FixationPrimerController(model: model, flowId: flowId, readiness: readiness) { [weak self] link in
            self?.primerFinished(link)
        }
        stage = .primer
    }

    /// After the primer: continue automatically only if no discomfort was reported.
    private func primerFinished(_ link: PrimerLink) {
        primerLink = link
        primerController = nil
        if link.allowsAutomaticContinuation {
            enterInstructions()
        } else {
            stage = .safetyStop // no training session is created
        }
    }

    private func enterInstructions() {
        prepareSession()
        stage = .instructions
    }

    /// Creates and immediately saves the session (readiness and primer link included) before the drill starts,
    /// so nothing answered so far is lost if the app ends now.
    private func prepareSession() {
        guard session == nil else { return }
        let seed = UInt64.random(in: 1...UInt64(UInt32.max))
        var session = SessionRecord(
            userId: model.userId ?? UUID(), kind: .training,
            drill: DrillReference(drillId: drill.id, drillVersion: drill.version, difficultyLevel: difficultyLevel,
                                  stimulusSeed: seed, difficulty: difficulty),
            createdAt: readiness == nil ? .now : readinessStartedAt, appVersion: model.appVersion,
            device: DeviceContext.current(inputMethod: .touch), timingClock: .machAbsoluteTime, readiness: readiness
        )
        if readiness != nil { try? session.lifecycle.beginReadiness(at: readinessStartedAt) }
        session.flowId = flowId
        session.primer = primerLink ?? (offersPrimer ? .noPrimer : nil)
        self.session = session
        model.autosave(session)
    }

    /// Leaving the drill screen before the drill started: end the prepared session as cancelled
    /// (kept, not discarded), so it is not reported as unfinished on the next app start.
    func viewDisappeared() {
        guard runner == nil, stage != .finished, var prepared = session, !prepared.phase.isTerminal else { return }
        try? prepared.lifecycle.abort(at: .now, sessionTimeMs: nil, reason: .userCancelled)
        session = prepared
        model.autosave(prepared)
    }

    func start() {
        guard stage == .instructions else { return }
        stage = hasPractice ? .practice : .main
    }

    /// Called when the canvas is on screen.
    func canvasAppeared() {
        guard stage.isRunning else { return }
        if runner == nil {
            beginSession()
        } else if runner?.machine.isHeldAtBlockBoundary == true {
            runner?.continueAfterHold()
        } else if runner?.machine.isPaused == true {
            runner?.resume()
        }
    }

    func continueToMainBlock() {
        guard stage == .practiceDone else { return }
        stage = .main
    }

    func resumeAfterInterruption() {
        guard stage == .interrupted, let target = stageBeforeInterruption else { return }
        if let clock {
            let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
            try? session?.lifecycle.run(at: .now, sessionTimeMs: now)
            if let start = pauseStartMs { pauses.append(start...now) }
            pauseStartMs = nil
            if let session { model.autosave(session) }
        }
        stageBeforeInterruption = nil
        stage = target // canvasAppeared() resumes the runner
    }

    /// Ends the session early. The active trial is kept as invalid (`sessionCancelled`); the session is saved.
    func cancel() {
        guard runner != nil, stage != .finished else {
            stage = .finished
            return
        }
        runner?.cancel()
        let now = clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) }
        try? session?.lifecycle.abort(at: .now, sessionTimeMs: now, reason: .userCancelled)
        finalize()
    }

    func scenePhaseChanged(isActive: Bool) {
        guard !isActive, stage.isRunning, let runner, let clock else { return }
        let now = clock.sessionMs(fromHostSeconds: CACurrentMediaTime())
        runner.pause(reason: .interrupted) // closes the active trial as invalid (raw timestamps kept)
        try? session?.lifecycle.interrupt(at: .now, sessionTimeMs: now, reason: .appBackgrounded)
        pauseStartMs = now
        stageBeforeInterruption = stage
        stage = .interrupted
        if let session { model.autosave(session) } // the process may be ended while in the background
    }

    // MARK: Private

    private func beginSession() {
        if session == nil { prepareSession() }
        guard var session, let seed = session.drill?.stimulusSeed else { return }
        do {
            var machine = try TrialStateMachine(drill: drill, difficultyLevel: difficultyLevel,
                                                sessionId: session.id, userId: session.userId, seed: seed)
            if hasPractice { machine.holdBeforeBlocks = [1] }

            session.device.inputMethod = useSyntheticResponses ? .synthetic : .touch
            session.device.displayRefreshRateHz = canvas.window?.windowScene?.screen.maximumFramesPerSecond
            session.environment = RuntimeEnvironment.capture()
            let clock = SessionClock(originSeconds: CACurrentMediaTime())
            try session.lifecycle.run(at: .now, sessionTimeMs: 0)

            let runner = DisplayLinkTrialRunner(machine: machine, clock: clock, presenter: canvas)
            runner.onTrialCompleted = { [weak self] trial in self?.record(trial) }
            // Both fire inside the display-link callback → defer UI/state changes.
            runner.onBlockHold = { [weak self] _ in Task { @MainActor in self?.stage = .practiceDone } }
            runner.onFinished = { [weak self] _ in Task { @MainActor in self?.complete() } }
            canvas.onTouchDown = { [weak runner] timestamp in runner?.handleResponse(hostTimestamp: timestamp) }

            if let size = machine.difficulty.stimulusSet.sizePoints { canvas.stimulusSize = size }
            frames = []
            runner.frameObserver = { [weak self] sample in self?.observe(sample) }
            #if DEBUG
            synthetic = useSyntheticResponses ? SyntheticResponder(seed: seed) : nil
            #endif

            self.session = session
            self.clock = clock
            self.runner = runner
            model.autosave(session)
            runner.start()
        } catch {
            stage = .failed("\(error)")
        }
    }

    private func record(_ trial: TrialRecord) {
        // The canvas is reliably attached to a window once trials run (not yet at session start).
        if session?.device.displayRefreshRateHz == nil,
           let fps = canvas.window?.windowScene?.screen.maximumFramesPerSecond {
            session?.device.displayRefreshRateHz = fps
        }
        do {
            try session?.append(trial)
        } catch {
            // Never drop raw data silently: surface the problem.
            saveError = "Trial \(trial.trialIndex) konnte nicht übernommen werden: \(error)"
        }
        // Raw data first: persist after every trial (background queue, atomic write).
        if let session { model.autosave(session) }
    }

    private func complete() {
        let now = clock.map { $0.sessionMs(fromHostSeconds: CACurrentMediaTime()) }
        try? session?.lifecycle.complete(at: .now, sessionTimeMs: now)
        finalize()
    }

    private func finalize() {
        runner?.stop()
        guard var finished = session else { return }
        finished.environment?.captureEnd()
        finished.device.observedRefreshRateHz = frameStatistics.recordedRefreshRateHz
        if let scoring = drill.scoring {
            finished.analysis = SessionAnalysis.analyze(finished, configuration: scoring, at: .now)
        }
        saveError = model.save(finished)
        result = finished
        session = nil
        runner = nil
        stage = .finished
    }

    private func observe(_ sample: FrameSample) {
        frames.append(sample)
        #if DEBUG
        guard var responder = synthetic, let runner, let clock,
              let trial = runner.machine.activeTrial, let onset = trial.estimatedOnsetMs else { return }
        if let rt = responder.responseTime(for: trial.scheduled.index, isTarget: trial.scheduled.targetClass == .target),
           sample.callbackMs >= onset + rt {
            runner.handleResponse(hostTimestamp: clock.hostSeconds(fromSessionMs: onset + rt))
            responder.markResponded(trial.scheduled.index)
        }
        synthetic = responder
        #endif
    }
}

#if DEBUG
/// Seeded fake participant for simulator testing. Its sessions are labelled `InputMethod.synthetic`.
struct SyntheticResponder {
    private var rng: SeededGenerator
    private var planned: [Int: Double?] = [:]
    private var responded: Set<Int> = []

    init(seed: UInt64) { rng = SeededGenerator(seed: seed ^ 0x5EED) }

    /// Planned RT for a trial (nil = no response), drawn once per trial; nil after it responded.
    /// Non-targets (go/no-go) get a response only occasionally (commission).
    mutating func responseTime(for trial: Int, isTarget: Bool = true) -> Double? {
        guard !responded.contains(trial) else { return nil }
        if let existing = planned[trial] { return existing }
        let u = Double.random(in: 0..<1, using: &rng)
        if !isTarget {
            let rt: Double? = u < 0.15 ? Double.random(in: 240...380, using: &rng) : nil
            planned[trial] = rt
            return rt
        }
        let rt: Double? = switch u {
        case ..<0.03: nil                                              // omission
        case ..<0.08: Double.random(in: 550...900, using: &rng)        // slow response
        case ..<0.10: Double.random(in: 40...90, using: &rng)          // anticipation → premature
        default: Double.random(in: 240...380, using: &rng)
        }
        planned[trial] = rt
        return rt
    }

    mutating func markResponded(_ trial: Int) {
        responded.insert(trial)
    }
}
#endif
#endif
