#if canImport(UIKit)
import UIKit
import QuartzCore
import FocusCore

/// Timing layer: drives a `TrialStateMachine` from the display refresh (CADisplayLink).
///
/// - Planned onset: computed by the state machine (trial start + foreperiod), in session ms.
/// - Actual onset: `CADisplayLink.targetTimestamp` of the frame in which the stimulus layer was
///   changed — the system's *predicted* display time of that frame, not a photon measurement.
/// - Responses: `UITouch.timestamp` (hardware event time), not the time the event was delivered.
/// All host times use the same base (`CACurrentMediaTime`) and are converted via `SessionClock`.
/// See docs/TIMING.md for limitations.
@MainActor
public final class DisplayLinkTrialRunner: NSObject {
    public private(set) var machine: TrialStateMachine
    public let clock: SessionClock
    public var onTrialCompleted: ((TrialRecord) -> Void)?
    public var onFinished: (([TrialRecord]) -> Void)?

    /// Extra wait after a window deadline before closing, so touches that happened before the
    /// deadline but are delivered slightly later are still scored by their own timestamp.
    public var closeGraceMs: Double = 20

    private weak var presenter: (any StimulusPresenter)?
    private var displayLink: CADisplayLink?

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

    /// App backgrounded / interrupted: invalidates the active trial and halts presentation.
    public func pause() {
        presenter?.hide()
        if let record = machine.pause(atMs: nowMs()) { onTrialCompleted?(record) }
        displayLink?.isPaused = true
    }

    /// Continues with a fresh trial (the interrupted one stays recorded as invalid).
    public func resume() {
        machine.resume()
        machine.startNextTrial(at: nowMs())
        displayLink?.isPaused = false
    }

    private func nowMs() -> Double { clock.sessionMs(fromHostSeconds: CACurrentMediaTime()) }

    @objc private func frame(_ link: CADisplayLink) {
        // Predicted display time of the frame being prepared now.
        let frameMs = clock.sessionMs(fromHostSeconds: link.targetTimestamp)
        let halfFrameMs = max(link.targetTimestamp - link.timestamp, 0) * 500

        // Several events can fall into one frame (e.g. close + next trial); bounded loop.
        for _ in 0..<4 {
            guard let event = machine.nextEvent else { return }
            switch event {
            case .presentStimulus(let plannedMs):
                // Present in the frame whose display time is closest to the planned onset.
                guard frameMs >= plannedMs - halfFrameMs, let stimulus = machine.activeTrial?.scheduled.stimulus else { return }
                presenter?.show(stimulus)
                machine.stimulusPresented(atMs: frameMs)

            case .hideStimulus(let atMs):
                guard frameMs >= atMs - halfFrameMs else { return }
                presenter?.hide()
                machine.stimulusHidden(atMs: frameMs)

            case .closeTrial(let atMs):
                guard nowMs() >= atMs + closeGraceMs else { return }
                if machine.activeTrial?.isStimulusVisible == true {
                    presenter?.hide()
                    machine.stimulusHidden(atMs: frameMs)
                }
                if let record = machine.closeActiveTrial(atMs: atMs) { onTrialCompleted?(record) }
                // Next trial starts at the logical deadline, so the schedule does not drift with frame jitter.
                if machine.startNextTrial(at: atMs) == nil, machine.isFinished {
                    stop()
                    onFinished?(machine.completed)
                    return
                }
            }
        }
    }
}
#endif
