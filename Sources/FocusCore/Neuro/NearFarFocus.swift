import Foundation

// Neurodrill 02 — variant Near-Far Focus (Nah-Fern-Fokussierung), under the drill id of Konvergenz & Divergenz. Real
// world only (no simulated distances on the phone): 5 s preparation, then six cycles of 10 s looking at a near object
// (a small detail on a pen or similar, at about arm's length or a little closer, as long as it is easily seen sharp) and
// 10 s at a clearly farther object – 120 s active training time. A soft tone marks every switch (the user does not look
// at the phone), one gong ends the training.
//
// Physiology (established): looking near triggers the near response – accommodation (the ciliary muscle changes the lens
// shape via the zonular fibres; more curvature for near objects), convergence of both eyes and pupil constriction;
// looking far relaxes it. The app measures none of this: no accommodation, vergence, pupil or visual acuity value. No
// claim that myopia or hyperopia is cured, reading glasses become unnecessary, visual acuity or concentration improves,
// or that the exercise replaces eye care.

public enum NearFarPhase: String, Codable, Sendable, CaseIterable {
    case near, far
}

/// The original Konvergenz protocol and Near-Far Focus – two variants of Neurodrill 02 (training overview).
public enum ConvergenceVariant: String, Codable, Sendable, CaseIterable {
    case convergence
    case nearFar = "near-far"

    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }
}

public struct NearFarConfiguration: Codable, Sendable, Hashable {
    public var protocolVersion: Int
    public var preparationSeconds: Int
    public var cycles: Int
    public var nearSeconds: Double
    public var farSeconds: Double

    public static let currentProtocolVersion = 1

    public init(cycles: Int = 6, nearSeconds: Double = 10, farSeconds: Double = 10, preparationSeconds: Int = 5) {
        protocolVersion = Self.currentProtocolVersion
        self.preparationSeconds = preparationSeconds
        self.cycles = cycles
        self.nearSeconds = nearSeconds
        self.farSeconds = farSeconds
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var cycleMs: Double { (nearSeconds + farSeconds) * 1000 }
    public var trainingDurationMs: Double { Double(cycles) * cycleMs }
    public var phaseCount: Int { cycles * 2 }

    /// Phase index (0 … 2·cycles − 1) at active training time `t`; even = near, odd = far.
    public func phaseIndex(atTrainingMs t: Double) -> Int {
        let time = min(max(0, t.isFinite ? t : 0), trainingDurationMs)
        let cycle = min(cycles - 1, Int(time / cycleMs))
        let inCycle = time - Double(cycle) * cycleMs
        return min(phaseCount - 1, cycle * 2 + (inCycle >= nearSeconds * 1000 ? 1 : 0))
    }

    public func phase(atIndex i: Int) -> NearFarPhase { i % 2 == 0 ? .near : .far }
    /// Start of phase `i` in active training time.
    public func phaseStartMs(_ i: Int) -> Double { Double(i / 2) * cycleMs + (i % 2 == 1 ? nearSeconds * 1000 : 0) }
    public func phaseDurationMs(_ i: Int) -> Double { (i % 2 == 0 ? nearSeconds : farSeconds) * 1000 }
}

// MARK: Engine

public enum NearFarAudioCue: String, Codable, Sendable {
    /// Soft tone at a switch between near and far.
    case switchSignal
    case completionGong
}

public enum NearFarEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case phaseChanged(Int)
    case finished
    case audio(NearFarAudioCue)
}

public struct NearFarFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    public var remainingSeconds: Int?
    public var phaseRemainingSeconds: Int?
    public var trainingMs: Double
    public var phaseIndex: Int
}

/// Clock-free time frame: preparation, twelve phases, end, exactly one gong at a regular end and none at an early end.
/// Everything derives from one active time (`PausableTimeline`); a pause stops it, so no phase is shortened. Every
/// switch is announced at most once; a switch overdue by more than `lateCueToleranceMs` (frame stall) is still shown, but
/// its tone is skipped instead of being played late.
public struct NearFarEngine: Sendable {
    public let configuration: NearFarConfiguration
    public static let lateCueToleranceMs = 150.0
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var currentPhaseIndex = 0
    public private(set) var switchSignals = 0
    public private(set) var skippedLateSignals = 0
    public private(set) var audioCues: [NearFarAudioCue] = []
    /// Active training time of the last checkpoint (see `checkpoint(atMs:)`).
    public private(set) var lastCheckpointMs = 0.0
    /// Autosave interval of the running training (active time), as in Smooth Pursuit. A process end loses at most this much.
    public static let checkpointIntervalMs = 5_000.0
    private var lastCountdown: Int?

    public init(configuration: NearFarConfiguration) { self.configuration = configuration }

    private var c: NearFarConfiguration { configuration }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { if !isFinished && !isAborted { timeline.resume(atMs: ms) } }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(c.trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - c.preparationMs))
    }

    public mutating func tick(atMs ms: Double) -> [NearFarEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        let active = timeline.activeMs(atMs: ms)
        if active < c.preparationMs {
            let n = Int(((c.preparationMs - active) / 1000).rounded(.up))
            guard n != lastCountdown else { return [] }
            lastCountdown = n
            return [.preparationCountdown(n)]
        }
        var events: [NearFarEngineEvent] = []
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        let t = active - c.preparationMs
        if t < c.trainingDurationMs {
            let index = c.phaseIndex(atTrainingMs: t)
            if index > currentPhaseIndex {
                currentPhaseIndex = index
                events.append(.phaseChanged(index))
                if t - c.phaseStartMs(index) > Self.lateCueToleranceMs { skippedLateSignals += 1 } else {
                    switchSignals += 1
                    events.append(.audio(.switchSignal))
                }
            }
        } else {
            isFinished = true
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
        }
        return events
    }

    /// Active training time to autosave now, or nil. Due once per full `checkpointIntervalMs` of running training, rounded
    /// down to that full step – never more than was actually trained, never during preparation, a pause or after the end
    /// (the end is saved by itself). One write per step, not per frame.
    public mutating func checkpoint(atMs ms: Double) -> Double? {
        guard trainingStarted, !isFinished, !isAborted, !timeline.isPaused else { return nil }
        let t = trainingActiveMs(atMs: ms)
        guard t < c.trainingDurationMs else { return nil }
        let step = (t / Self.checkpointIntervalMs + 1e-9).rounded(.down) * Self.checkpointIntervalMs
        guard step > lastCheckpointMs else { return nil }
        lastCheckpointMs = step
        return step
    }

    public func frame(atMs ms: Double) -> NearFarFrame {
        let t = trainingActiveMs(atMs: ms)
        let index = c.phaseIndex(atTrainingMs: t)
        if isAborted { return NearFarFrame(stage: .aborted, trainingMs: t, phaseIndex: index) }
        if isFinished { return NearFarFrame(stage: .finished, remainingSeconds: 0, trainingMs: t, phaseIndex: index) }
        guard timeline.startedAtMs != nil else { return NearFarFrame(stage: .notStarted, trainingMs: 0, phaseIndex: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < c.preparationMs {
            return NearFarFrame(stage: paused ? .paused : .preparation, countdown: Int(((c.preparationMs - active) / 1000).rounded(.up)),
                                trainingMs: 0, phaseIndex: 0)
        }
        let phaseEnd = c.phaseStartMs(index) + c.phaseDurationMs(index)
        return NearFarFrame(stage: paused ? .paused : .training, remainingSeconds: Int(((c.trainingDurationMs - t) / 1000).rounded(.up)),
                            phaseRemainingSeconds: Int(((phaseEnd - t) / 1000).rounded(.up)), trainingMs: t, phaseIndex: index)
    }
}

// MARK: Feedback

public enum NearFarComfortAnswer: String, Codable, Sendable, CaseIterable {
    case veryComfortable, comfortable, partlyStrenuous, strenuous
}

/// Optional self-report. Unanswered questions stay nil; complaints reuse the Konvergenz symptoms.
public struct NearFarFeedback: Codable, Sendable, Hashable {
    public var comfort: NearFarComfortAnswer?
    /// Empty = "Keine" when `symptomsAnswered` is true.
    public var symptoms: [ConvergenceSymptom]
    public var symptomsAnswered: Bool
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(comfort: NearFarComfortAnswer?, symptoms: [ConvergenceSymptom], symptomsAnswered: Bool, recordedAt: Date) {
        self.comfort = comfort
        self.symptoms = symptoms
        self.symptomsAnswered = symptomsAnswered || !symptoms.isEmpty
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var reportedSymptoms: Bool { !symptoms.isEmpty }
    public var isEmpty: Bool { comfort == nil && !symptomsAnswered }
}

// MARK: Record

/// Everything a Near-Far Focus session stores (in `SessionRecord.nearFarFocus`, drill id of Konvergenz & Divergenz):
/// protocol, time frame, pauses, phases reached, switch tones, gong and the self-report. No accommodation, vergence,
/// pupil or visual acuity value.
public struct NearFarRecord: Codable, Sendable, Hashable {
    public var variant: ConvergenceVariant
    public var configuration: NearFarConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Index of the last phase reached (presentation only).
    public var lastPhaseIndex: Int
    public var switchSignals: Int
    public var skippedLateSignals: Int
    public var audioUnavailable: Bool
    /// Expected: exactly one completion gong for a completed session, none otherwise.
    public var audioCues: [NearFarAudioCue]
    public var feedback: NearFarFeedback?

    public init(configuration: NearFarConfiguration) {
        variant = .nearFar
        self.configuration = configuration
        protocolVersion = configuration.protocolVersion
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        lastPhaseIndex = 0
        switchSignals = 0
        skippedLateSignals = 0
        audioUnavailable = false
        audioCues = []
    }

    /// Completed near-far cycles (from the active time – the time frame, not a measured fixation).
    public var completedCycles: Int { Int((activeTrainingMs / configuration.cycleMs + 1e-9).rounded(.down)) }
}

public enum NearFarHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let activeSeconds: Double
        public let completed: Bool
        public let completedCycles: Int
        public let cycles: Int
        public let feedback: NearFarFeedback?
    }

    public static func entries(_ sessions: [SessionRecord]) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == Convergence.drillId, let r = s.nearFarFocus else { return nil }
            return Entry(id: s.id, date: s.createdAt, activeSeconds: r.activeTrainingMs / 1000, completed: s.phase == .completed,
                         completedCycles: r.completedCycles, cycles: r.configuration.cycles, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    /// "120 Sekunden · 6 von 6 Zyklen abgeschlossen" (full near + far cycles, `NearFarRecord.completedCycles`).
    public static func summary(_ e: Entry) -> String {
        "\(Int(e.activeSeconds.rounded())) Sekunden · \(e.completedCycles) von \(e.cycles) Zyklen abgeschlossen"
    }
}
