#if canImport(UIKit)
import UIKit
import QuartzCore
import FocusCore

/// Timing layer: drives a `TrialStateMachine` from the display refresh (CADisplayLink).
///
/// - PLANNED onset: computed by the state machine (trial start + foreperiod), in session ms.
/// - Per visual change a `PresentationTiming` is recorded:
///   MEASURED host time right before the layer change (`CACurrentMediaTime`),
///   SYSTEM-PREDICTED frame time (`CADisplayLink.targetTimestamp`) and the derived ESTIMATED display
///   time (next frame boundary if the callback ran after targetTimestamp). Never a photon measurement.
/// - MEASURED responses: `UITouch.timestamp` (hardware event time), not the time the event was delivered.
/// All host times use the same base (`CACurrentMediaTime`) and are converted via `SessionClock`.
/// See docs/TIMING.md for limitations.
@MainActor
public final class DisplayLinkTrialRunner: NSObject {
    public private(set) var machine: TrialStateMachine
    public let clock: SessionClock
    public var onTrialCompleted: ((TrialRecord) -> Void)?
    public var onFinished: (([TrialRecord]) -> Void)?
    /// Called (inside the display-link callback) when the machine holds before a block, e.g. after practice.
    public var onBlockHold: ((Int) -> Void)?

    /// Extra wait after a window deadline before closing, so touches that happened before the
    /// deadline but are delivered slightly later are still scored by their own timestamp.
    public var closeGraceMs: Double = 20

    /// Optional per-frame observation (diagnostics). nil in production; when set it only reads
    /// display-link values and does not change any timing decision.
    public var frameObserver: ((FrameSample) -> Void)?

    private weak var presenter: (any StimulusPresenter)?
    private var displayLink: CADisplayLink?
    private var frameIndex = 0

    public init(machine: TrialStateMachine, clock: SessionClock, presenter: any StimulusPresenter) {
        self.machine = machine
        self.clock = clock
        self.presenter = presenter
    }

    public var isRunning: Bool { displayLink != nil && displayLink?.isPaused == false }

    public func start() {
        guard displayLink == nil else { return }
        machine.startNextTrial(at: nowMs())
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    public func stop() {
        displayLink?.invalidate()
        displayLink = nil
        presenter?.hide()
    }

    /// Forward raw touch timestamps (`UITouch.timestamp`) here.
    @discardableResult
    public func handleResponse(hostTimestamp: TimeInterval) -> ResponseDisposition {
        machine.recordResponse(atMs: clock.sessionMs(fromHostSeconds: hostTimestamp))
    }

    /// App backgrounded / interrupted / cancelled: invalidates the active trial (with reason)
    /// and halts presentation.
    public func pause(reason: TrialInvalidReason = .interrupted) {
        presenter?.hide()
        if let record = machine.pause(atMs: nowMs(), reason: reason) { onTrialCompleted?(record) }
        displayLink?.isPaused = true
    }

    /// Cancels the run: the active trial is recorded as invalid (`sessionCancelled`), then stopped.
    public func cancel() {
        pause(reason: .sessionCancelled)
        stop()
    }

    /// Continues after a block hold (e.g. practice → main block).
    public func continueAfterHold() {
        guard machine.isHeldAtBlockBoundary else { return }
        machine.releaseHold()
        machine.startNextTrial(at: nowMs())
        displayLink?.isPaused = false
    }

    /// Visual distractors are drawn by the UI from frame callbacks; their measured timing is kept with the trial.
    public func distractorPresented(_ presentation: PresentationTiming) { machine.distractorPresented(presentation) }
    public func distractorHidden(_ presentation: PresentationTiming) { machine.distractorHidden(presentation) }

    /// Continues with a fresh trial (the interrupted one stays recorded as invalid).
    public func resume() {
        machine.resume()
        machine.startNextTrial(at: nowMs())
        displayLink?.isPaused = false
    }

    private func nowMs() -> Double { clock.sessionMs(fromHostSeconds: CACurrentMediaTime()) }

    @objc private func frame(_ link: CADisplayLink) {
        if let frameObserver {
            frameObserver(FrameSample(
                index: frameIndex,
                callbackMs: nowMs(),
                timestampMs: clock.sessionMs(fromHostSeconds: link.timestamp),
                targetTimestampMs: clock.sessionMs(fromHostSeconds: link.targetTimestamp)
            ))
        }
        frameIndex += 1

        let targetMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let frameDurationMs = max(link.targetTimestamp - link.timestamp, 0) * 1000
        let halfFrameMs = frameDurationMs / 2

        /// Timing of a layer change issued *now* in this callback.
        func presentation() -> PresentationTiming {
            PresentationTiming(callbackMs: nowMs(), targetTimestampMs: targetMs,
                               frameDurationMs: frameDurationMs > 0 ? frameDurationMs : nil)
        }

        // Several events can fall into one frame (e.g. close + next trial); bounded loop.
        for _ in 0..<4 {
            guard let event = machine.nextEvent else { return }
            switch event {
            case .presentStimulus(let plannedMs):
                // Present in the frame whose ESTIMATED display time is closest to the planned onset.
                let timing = presentation()
                guard timing.estimatedDisplayMs >= plannedMs - halfFrameMs,
                      let stimulus = machine.activeTrial?.scheduled.stimulus else { return }
                presenter?.show(stimulus, symbol: machine.activeTrial?.scheduled.symbol)
                machine.stimulusPresented(timing)

            case .hideStimulus(let atMs):
                let timing = presentation()
                guard timing.estimatedDisplayMs >= atMs - halfFrameMs else { return }
                presenter?.hide()
                machine.stimulusHidden(timing)

            case .closeTrial(let atMs):
                guard nowMs() >= atMs + closeGraceMs else { return }
                if machine.activeTrial?.isStimulusVisible == true {
                    let timing = presentation()
                    presenter?.hide()
                    machine.stimulusHidden(timing)
                }
                if let record = machine.closeActiveTrial(atMs: atMs) { onTrialCompleted?(record) }
                // Next trial starts at the logical deadline, so the schedule does not drift with frame jitter.
                if machine.startNextTrial(at: atMs) == nil {
                    if machine.isFinished {
                        stop()
                        onFinished?(machine.completed)
                        return
                    }
                    if let block = machine.heldBeforeBlock {
                        presenter?.hide()
                        displayLink?.isPaused = true
                        onBlockHold?(block)
                        return
                    }
                }
            }
        }
    }
}
#endif
