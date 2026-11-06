import Foundation

// BREATH-001 Phase C1: one session as pure, clock-free logic. The engine (`BreathSessionEngine`, one `PausableTimeline`)
// is the only time base; the UI controller merely supplies session-ms timestamps from the one `SessionClock` (per
// display frame), persists the record and plays the optional end sound. Phases, cycles, end and everything stored are
// derived from the engine's active time – there is no timer per phase and no second clock.

public struct BreathSessionRun: Sendable {
    public enum State: Equatable, Sendable {
        case ready
        case running
        case paused(InterruptionReason)
        /// Regular end: the planned number of full cycles (Quick Reset) or the cycle that passes the target time (Daily).
        case completed
        /// Ended early by the user. Never a completed session.
        case aborted
    }

    public private(set) var engine: BreathSessionEngine
    public private(set) var session: SessionRecord
    public private(set) var state: State = .ready
    /// Frame intervals during the training (display-link target timestamps), for the rendering summary.
    private var frames = PursuitFrameRecorder()
    /// Preferred display rate requested by the UI (stored with the rendering summary).
    public var preferredFramesPerSecond = 120

    public init(configuration: BreathModeConfiguration, userId: UUID, appVersion: String, device: DeviceContext,
                createdAt: Date, environment: RuntimeEnvironment? = nil) {
        engine = BreathSessionEngine(configuration: configuration)
        var s = SessionRecord(userId: userId, kind: .training,
                              drill: DrillReference(drillId: configuration.drillId, drillVersion: configuration.drillVersion,
                                                    difficultyLevel: nil, stimulusSeed: nil),
                              createdAt: createdAt, appVersion: appVersion, device: device, timingClock: .machAbsoluteTime)
        s.environment = environment
        s.breathwork = BreathRecord(configuration: configuration)
        session = s
    }

    public var configuration: BreathModeConfiguration { engine.configuration }
    public var record: BreathRecord? { session.breathwork }
    public var isPaused: Bool { if case .paused = state { true } else { false } }
    public var isEnded: Bool { state == .completed || state == .aborted }

    public func frame(atMs ms: Double) -> BreathFrame { engine.frame(atMs: ms) }

    // MARK: Flow

    /// Starts the preparation at session time 0 (the origin of the session clock).
    public mutating func start(at date: Date) throws {
        guard state == .ready else { return }
        try session.lifecycle.run(at: date, sessionTimeMs: 0)
        engine.start(atMs: 0)
        state = .running
    }

    /// Advances to `ms` (session time of the frame). Records the training start, every phase start (planned vs. detected
    /// active time), completed cycles and the regular end. Returns the engine events for the UI (countdown, phase
    /// changes for haptics / VoiceOver, optional end sound) – the UI never decides anything on its own clock.
    ///
    /// `presentation`: display-link timing of this frame (callback = measured host time, `targetTimestamp` = system
    /// prediction, estimate = derived). It is attached to the phase starts detected in this frame. iOS offers no
    /// measured on-screen (photon) time, so none is stored – the prediction is never recorded as a measurement.
    public mutating func advance(toMs ms: Double, at date: Date, presentation: PresentationTiming? = nil) -> [BreathEngineEvent] {
        guard state == .running else { return [] }
        let wasTraining = engine.trainingStarted
        let events = engine.tick(atMs: ms)
        let training = engine.trainingActiveMs(atMs: ms)
        if let presentation, wasTraining || engine.trainingStarted {
            frames.record(targetMs: presentation.targetTimestampMs, callbackMs: presentation.callbackMs)
        }
        for event in events {
            switch event {
            case .trainingStarted:
                update { $0.trainingStartedAtSessionMs = ms }
            case .phaseStarted(let mark):
                update { $0.phaseTransitions.append(BreathPhaseTransition(mark: mark, detectedTrainingMs: training, presentation: presentation)) }
            case .cycleCompleted(let n):
                update { $0.completedCycles = n }
                // Keep active time and full cycles current, so an autosave after each cycle survives an app end.
                if n < engine.plannedCycles { captureTotals(atMs: ms, endsTraining: false) }
            case .finished:
                captureTotals(atMs: ms)
                try? session.lifecycle.complete(at: date, sessionTimeMs: ms)
                state = .completed
            case .preparationCountdown, .audio:
                break
            }
        }
        return events
    }

    /// Pause by the user or an interruption (background, system alert). The curve stops exactly: active time is frozen.
    public mutating func pause(atMs ms: Double, reason: InterruptionReason, at date: Date) {
        guard state == .running else { return }
        engine.pause(atMs: ms)
        frames.breakSequence()                                                // the pause is no frame interval
        let pause = ConvergencePause(reason: reason, atActiveMs: engine.timeline.activeMs(atMs: ms), startedAtSessionMs: ms, durationMs: nil)
        update { $0.pauses.append(pause) }
        captureTotals(atMs: ms, endsTraining: false)
        try? session.lifecycle.interrupt(at: date, sessionTimeMs: ms, reason: reason)
        state = .paused(reason)
    }

    /// Continues at the same point of the curve.
    public mutating func resume(atMs ms: Double, at date: Date) {
        guard isPaused else { return }
        engine.resume(atMs: ms)
        closeOpenPause(atMs: ms)
        // BREATH-004: a pause inside a cycle restarts it – keep the interrupted cycles and the totals current.
        if engine.restartsInterruptedCycle {
            let interrupted = engine.interruptedCycles
            update { $0.interruptedCycles = interrupted }
            captureTotals(atMs: ms, endsTraining: false)
        }
        try? session.lifecycle.run(at: date, sessionTimeMs: ms)
        state = .running
    }

    /// Ends early: stored as aborted with the active time and the full cycles actually done – never as completed.
    public mutating func abort(atMs ms: Double, at date: Date) {
        guard state == .running || isPaused else { return }
        engine.abort(atMs: ms)
        closeOpenPause(atMs: ms)
        captureTotals(atMs: ms)
        try? session.lifecycle.abort(at: date, sessionTimeMs: ms, reason: .userCancelled)
        state = .aborted
    }

    public mutating func captureEnvironmentEnd() { session.environment?.captureEnd() }

    // MARK: Private

    private mutating func update(_ change: (inout BreathRecord) -> Void) {
        guard var r = session.breathwork else { return }
        change(&r)
        session.breathwork = r
    }

    /// Active time, full cycles and sound cues from the engine; the training end time only when the training ends.
    private mutating func captureTotals(atMs ms: Double, endsTraining: Bool = true) {
        // Actually guided time (BREATH-004 incl. interrupted cycles; identical to the program time for BREATH-001/-002).
        let active = engine.guidedTrainingMs(atMs: ms)
        let cycles = engine.completedCycles(atMs: ms)
        let cues = engine.audioCues
        let rendering = frames.intervalsMs.isEmpty ? nil : frames.stats(preferredFramesPerSecond: preferredFramesPerSecond)
        update { r in
            r.activeTrainingMs = active
            r.completedCycles = cycles
            r.audioCues = cues
            r.rendering = rendering
            if endsTraining, r.trainingStartedAtSessionMs != nil { r.trainingEndedAtSessionMs = ms }
        }
    }

    private mutating func closeOpenPause(atMs ms: Double) {
        update { r in
            guard let last = r.pauses.indices.last, r.pauses[last].durationMs == nil else { return }
            r.pauses[last].durationMs = ms - r.pauses[last].startedAtSessionMs
        }
    }
}

// MARK: History (separated by mode)

public enum BreathHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: BreathMode
        public let completed: Bool
        public let completedCycles: Int
        public let plannedCycles: Int
        public let activeSeconds: Double
        public let comparabilityKey: String
        /// BREATH-004: cycles interrupted by a pause and started anew (0 for the other drills).
        public var interruptedCycles: Int = 0
        /// BREATH-004: the chosen tempo (nil for the other drills).
        public var fourSevenEightVariant: FourSevenEightVariant? = nil
    }

    public static func entries(_ sessions: [SessionRecord], mode: BreathMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == mode.drillId, let r = s.breathwork, r.modeId == mode else { return nil }
            var entry = Entry(id: s.id, date: s.createdAt, mode: r.modeId, completed: s.phase == .completed,
                              completedCycles: r.completedCycles, plannedCycles: r.plannedCycles,
                              activeSeconds: r.activeTrainingMs / 1000, comparabilityKey: r.comparabilityKey)
            if case .fourSevenEight(let c) = r.configuration {
                entry.interruptedCycles = r.interruptedCycles?.count ?? 0
                entry.fourSevenEightVariant = c.variant
            }
            return entry
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: BreathMode) -> String {
        // One-mode drills (4-7-8) are named once, not "4-7-8 Breathing – 4-7-8 Breathing".
        mode.drillName == BreathTexts.modeTitle(mode) ? mode.drillName : "\(mode.drillName) – \(BreathTexts.modeTitle(mode))"
    }

    /// "3 Atemzyklen · 26 Sekunden" / "35 Atemzyklen · 5:08 min".
    public static func summary(_ e: Entry) -> String {
        // BREATH-004: tempo, full of planned cycles and the restarted ones – an interrupted cycle is never a full one.
        if let v = e.fourSevenEightVariant {
            let restarted = e.interruptedCycles == 0 ? "" : " · \(e.interruptedCycles) neu begonnen"
            return "\(FourSevenEightTexts.variantTitle(v)) · \(e.completedCycles) von \(e.plannedCycles) Zyklen\(restarted) · "
                + BreathTexts.duration(e.activeSeconds)
        }
        return "\(BreathTexts.cycles(e.completedCycles)) · \(BreathTexts.duration(e.activeSeconds))"
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
