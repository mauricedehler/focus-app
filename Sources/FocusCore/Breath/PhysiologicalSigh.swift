import Foundation

// BREATH-001 – Physiologischer Seufzer (Physiological Sigh). Phase A: definition, breathing pattern, modelled breath
// curve, clock-free session engine and session record. No UI, no metrics, no score.
//
// The breath curve is a *modelled guide* for the visualisation – never a measured lung volume. The user is not asked
// to breathe exactly in sync with it. There is no hold phase and no forced stop after the exhale (Brief §27).

public enum PhysiologicalSigh {
    public static let drillId = "breath-physiological-sigh"
    /// Product code of the breathwork library.
    public static let code = "BREATH-001"
    public static let version = 1
    public static let name = "Physiologischer Seufzer"
    public static let englishName = "Physiological Sigh"
    /// The three phases of one cycle, in this order. There is deliberately no hold phase.
    public static let phases: [BreathPhase] = [.inhale, .topUp, .exhale]

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .breathRegulation,
        primarySkill: .arousalControl,
        secondarySkills: [],
        phase: .regulate,
        paradigm: .pacedBreathing,
        // Classification (reviewed for Phase A):
        // - E2: controlled research exists for the drill's own function – regulation of arousal and subjective
        //   stress/mood (Balban et al. 2023, remote RCT, 5 min daily for one month; mindfulness as comparator). Not E3:
        //   this implementation (paced curve, fixed design timing) is not validated. The tier is one value per drill;
        //   Quick Reset (1–3 sighs) is not covered by that trial and on its own would be E1. No evidence for a direct
        //   improvement of concentration or attention performance – the tier must never be used for such wording.
        // - cognitiveCore, in its "behavioral core drill" sense: a breathing technique that addresses the target
        //   (arousal control) more directly than any neuro drill. Model limitation: there is no dedicated role for
        //   respiratory / physiological self-regulation; not neuroCore (no sensory/oculomotor/vestibular drill), not
        //   neuroPrimer (no evidence that it improves subsequent training – a primer role would first need the A/B
        //   test of Brief §16). The role does not make it a cognitive performance measure.
        evidence: EvidenceMetadata(
            tier: .e2ResearchSupported,
            neuroRoles: [.cognitiveCore],
            functionalTarget: "Regulation of physical arousal and subjective stress through a guided breathing pattern: two "
                + "inhales through the nose (the second one shorter), then a prolonged exhale through the mouth, at the user's "
                + "own pace.",
            rationale: "Breathwork drill for self-regulation. A remote randomized trial found that 5 min of daily cyclic "
                + "sighing over one month improved positive affect and lowered resting respiratory rate more than mindfulness "
                + "meditation; state anxiety decreased in all groups. Single study, comparator without inactive control, our "
                + "implementation not validated; Quick Reset (1–3 cycles) not studied. Breathing is not measured (no respiration "
                + "rate, no lung volume, no HRV); the curve is a modelled guide. No claim about concentration or attention "
                + "performance, stress hormones, the nervous system or any medical outcome. Timing values are design "
                + "parameters, not a validated optimal dose.",
            references: ["Balban MY, Neri E, Kogon MM, et al. Brief structured respiration practices enhance mood and reduce "
                         + "physiological arousal. Cell Rep Med. 2023;4(1):100895. doi:10.1016/j.xcrm.2022.100895 (NCT05304000)"]
        ),
        safety: SafetyMetadata(
            loadedModalities: [],
            stopCriteria: [.meaningfulDizziness, .nausea, .unusualNeurologicalSymptoms, .worseningWellbeing],
            neverDuring: UnsafeContext.allCases,
            // Breath-specific signs stay here for now – `SafetyStopCriterion` is shared by all drills and stays unchanged.
            notes: "No breath holds, no hyperventilation. On dizziness, light-headedness, tingling (e.g. hands or lips), "
                + "discomfort or shortness of breath: return to normal breathing and end the exercise."
        ),
        nominalDurationSeconds: 300,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Breathing pattern

/// Phases of the breathwork techniques. BREATH-001 uses INHALE → TOP_UP → EXHALE (no hold, `PhysiologicalSigh.phases`);
/// BREATH-002 adds the two holds (B1). The raw values are stored – existing ones never change.
public enum BreathPhase: String, Codable, Sendable, CaseIterable {
    case inhale
    case topUp = "top-up"
    case exhale
    /// Hold after the inhale (BREATH-002).
    case holdFull = "hold-full"
    /// Hold after the exhale (BREATH-002).
    case holdEmpty = "hold-empty"
}

/// Timing and shape of one breathing cycle. Design parameters (not a validated dose), versioned and configurable.
/// The next cycle starts directly after the exhale – no pause is inserted.
public struct BreathPattern: Codable, Sendable, Hashable {
    public var version: Int
    public var inhaleMs: Double
    public var topUpMs: Double
    public var exhaleMs: Double
    /// Modelled level (0…1) reached by the first inhale; the top-up adds the rest up to 1.
    public var inhaleLevel: Double

    public static let currentVersion = 1

    public init(inhaleMs: Double = 2000, topUpMs: Double = 800, exhaleMs: Double = 6000, inhaleLevel: Double = 0.8) {
        version = Self.currentVersion
        self.inhaleMs = inhaleMs
        self.topUpMs = topUpMs
        self.exhaleMs = exhaleMs
        self.inhaleLevel = inhaleLevel
    }

    /// Design default of v1 (INHALE 2.0 s, TOP_UP 0.8 s, EXHALE 6.0 s).
    public static let designDefault = BreathPattern()

    public var cycleMs: Double { inhaleMs + topUpMs + exhaleMs }

    public func durationMs(_ phase: BreathPhase) -> Double {
        switch phase {
        case .inhale: inhaleMs
        case .topUp: topUpMs
        case .exhale: exhaleMs
        case .holdFull, .holdEmpty: 0 // not part of the sigh
        }
    }

    /// Offset of the phase start within a cycle.
    public func startMs(_ phase: BreathPhase) -> Double {
        switch phase {
        case .inhale: 0
        case .topUp: inhaleMs
        case .exhale: inhaleMs + topUpMs
        case .holdFull, .holdEmpty: cycleMs // not part of the sigh (zero length at the end of the cycle)
        }
    }

    /// Structural rules of the physiological sigh: every phase lasts, the top-up is shorter than the first inhale, the
    /// exhale is longer than both inhales together, the first inhale reaches a clear but not full level.
    public func validationIssues() -> [String] {
        var issues: [String] = []
        if !(inhaleMs > 0 && topUpMs > 0 && exhaleMs > 0) { issues.append("every phase must last > 0 ms") }
        if topUpMs >= inhaleMs { issues.append("top-up must be shorter than the first inhale") }
        if exhaleMs <= inhaleMs + topUpMs { issues.append("exhale must be longer than both inhales together") }
        if !(inhaleLevel > 0 && inhaleLevel < 1) { issues.append("inhale level must lie in (0, 1)") }
        return issues
    }
}

// MARK: Breath curve (pure)

/// One point of the modelled breath curve.
public struct BreathCurveSample: Equatable, Sendable {
    public var phase: BreathPhase
    /// 0…1 within the phase.
    public var phaseProgress: Double
    /// Modelled level 0…1 (visualisation only, not a lung volume).
    public var level: Double
}

/// Modelled breathing curve: clear rise (inhale), small additional rise (top-up), slow continuous fall (exhale).
/// Each phase uses a cosine ease, so the curve is continuous with continuous slope at every phase and cycle boundary,
/// and strictly monotonic inside each phase (no plateau = no hold). Used for both the static drawing and the animation.
public struct BreathCurve: Sendable, Hashable {
    public let pattern: BreathPattern

    public init(pattern: BreathPattern) { self.pattern = pattern }

    /// Sample at any time; times beyond one cycle wrap into the following cycles, negative times are clamped to 0.
    public func sample(atMs t: Double) -> BreathCurveSample {
        let cycle = pattern.cycleMs
        guard cycle > 0 else { return BreathCurveSample(phase: .inhale, phaseProgress: 0, level: 0) }
        var x = max(0, t).truncatingRemainder(dividingBy: cycle)
        if x < 0 { x = 0 }
        let phase: BreathPhase = x < pattern.startMs(.topUp) ? .inhale : x < pattern.startMs(.exhale) ? .topUp : .exhale
        let p = min(1, max(0, (x - pattern.startMs(phase)) / pattern.durationMs(phase)))
        return BreathCurveSample(phase: phase, phaseProgress: p, level: level(phase, progress: p))
    }

    public func level(atMs t: Double) -> Double { sample(atMs: t).level }

    /// Level within a phase for a progress 0…1.
    public func level(_ phase: BreathPhase, progress p: Double) -> Double {
        let e = Self.ease(min(1, max(0, p)))
        let low = pattern.inhaleLevel
        switch phase {
        case .inhale: return low * e
        case .topUp: return low + (1 - low) * e
        case .exhale: return 1 - e
        case .holdFull: return 1 // not part of the sigh
        case .holdEmpty: return 0 // not part of the sigh
        }
    }

    /// `count` evenly spaced points over one cycle (including both ends) for a static drawing.
    public func points(count: Int) -> [(ms: Double, level: Double)] {
        guard count > 1 else { return [(0, 0)] }
        return (0..<count).map { i in
            let ms = pattern.cycleMs * Double(i) / Double(count - 1)
            // The very end of the cycle is the end of the exhale (level 0), not the start of the next cycle.
            return (ms, i == count - 1 ? level(.exhale, progress: 1) : level(atMs: ms))
        }
    }

    /// Cosine ease-in-out: 0 → 1 with zero slope at both ends.
    static func ease(_ p: Double) -> Double { (1 - cos(.pi * p)) / 2 }
}

// MARK: Modes and configuration

public enum BreathMode: String, Codable, Sendable, CaseIterable {
    case quickReset = "quick-reset"
    case dailyRegulation = "daily-regulation"
    /// BREATH-002: 4-4-4-4 s, target 3 min (B1: data only, no UI yet).
    case classicBox = "classic-box"
    /// BREATH-002: the four phases and the duration within fixed limits (B1: data only, no UI yet).
    case customBox = "custom-box"
    /// BREATH-004 4-7-8 Breathing (both timings – Classic and Gentle start – are variants of its configuration).
    case fourSevenEight = "four-seven-eight"

    /// The drill the mode belongs to.
    public var drillId: String {
        switch self {
        case .quickReset, .dailyRegulation: PhysiologicalSigh.drillId
        case .classicBox, .customBox: BoxBreathing.drillId
        case .fourSevenEight: FourSevenEight.drillId
        }
    }

    /// Modes of one drill, in display order. Lists of a drill's modes use this – never `allCases`, which holds the
    /// modes of all breathwork drills.
    public static func modes(forDrill drillId: String) -> [BreathMode] { allCases.filter { $0.drillId == drillId } }
}

/// Quick Reset: 1–3 full cycles chosen before the start (default 1).
public struct BreathQuickResetConfiguration: Codable, Sendable, Hashable {
    public static let allowedCycles = 1...3
    public static let defaultCycles = 1

    public private(set) var cycles: Int
    public var preparationSeconds: Int
    public var pattern: BreathPattern
    /// Optional, off by default.
    public var hapticCues: Bool
    /// Optional end sound, off by default (no mandatory acoustic signal).
    public var completionSound: Bool

    /// `cycles` outside 1…3 are clamped.
    public init(cycles: Int = defaultCycles, preparationSeconds: Int = 3, pattern: BreathPattern = .designDefault,
                hapticCues: Bool = false, completionSound: Bool = false) {
        self.cycles = min(Self.allowedCycles.upperBound, max(Self.allowedCycles.lowerBound, cycles))
        self.preparationSeconds = preparationSeconds
        self.pattern = pattern
        self.hapticCues = hapticCues
        self.completionSound = completionSound
    }
}

/// Daily Regulation: target time 5 min; once it is reached, the current cycle is completed, then the session ends.
public struct BreathDailyConfiguration: Codable, Sendable, Hashable {
    public var targetDurationSeconds: Double
    public var preparationSeconds: Int
    public var pattern: BreathPattern
    public var hapticCues: Bool
    public var completionSound: Bool

    public init(targetDurationSeconds: Double = 300, preparationSeconds: Int = 3, pattern: BreathPattern = .designDefault,
                hapticCues: Bool = false, completionSound: Bool = false) {
        self.targetDurationSeconds = targetDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.pattern = pattern
        self.hapticCues = hapticCues
        self.completionSound = completionSound
    }

    /// Full cycles needed to reach the target (never cuts a cycle). Tolerant of floating point.
    public var plannedCycles: Int {
        let cycle = pattern.cycleMs
        guard cycle > 0 else { return 0 }
        return max(1, Int((targetDurationSeconds * 1000 / cycle - 1e-9).rounded(.up)))
    }
}

/// The configuration of one session. The existing cases keep their stored form; the box cases are additive (B1).
public enum BreathModeConfiguration: Codable, Sendable, Hashable {
    case quickReset(BreathQuickResetConfiguration)
    case dailyRegulation(BreathDailyConfiguration)
    case classicBox(BoxBreathingConfiguration)
    case customBox(BoxBreathingConfiguration)
    case fourSevenEight(FourSevenEightConfiguration)

    public var mode: BreathMode {
        switch self {
        case .quickReset: .quickReset
        case .dailyRegulation: .dailyRegulation
        case .classicBox: .classicBox
        case .customBox: .customBox
        case .fourSevenEight: .fourSevenEight
        }
    }

    public var drillId: String { mode.drillId }

    public var drillVersion: Int {
        switch self {
        case .quickReset, .dailyRegulation: PhysiologicalSigh.version
        case .classicBox, .customBox: BoxBreathing.version
        case .fourSevenEight: FourSevenEight.version
        }
    }

    /// The physiological-sigh pattern; nil for box breathing (use `sequence`).
    public var pattern: BreathPattern? {
        switch self {
        case .quickReset(let c): c.pattern
        case .dailyRegulation(let c): c.pattern
        case .classicBox, .customBox, .fourSevenEight: nil
        }
    }

    /// The phase sequence of one cycle – what the engine times, for every technique.
    public var sequence: BreathSequence {
        switch self {
        case .quickReset(let c): c.pattern.sequence
        case .dailyRegulation(let c): c.pattern.sequence
        case .classicBox(let c), .customBox(let c): c.pattern.sequence
        case .fourSevenEight(let c): c.sequence
        }
    }

    public var preparationMs: Double {
        switch self {
        case .quickReset(let c): Double(c.preparationSeconds) * 1000
        case .dailyRegulation(let c): Double(c.preparationSeconds) * 1000
        case .classicBox(let c), .customBox(let c): Double(c.preparationSeconds) * 1000
        case .fourSevenEight(let c): Double(c.preparationSeconds) * 1000
        }
    }

    public var plannedCycles: Int {
        switch self {
        case .quickReset(let c): c.cycles
        case .dailyRegulation(let c): c.plannedCycles
        case .classicBox(let c), .customBox(let c): c.plannedCycles
        case .fourSevenEight(let c): c.cycles
        }
    }

    /// Target time of the time-based modes (Daily Regulation, both box modes); the planned duration may be slightly
    /// longer, to finish the cycle. Nil for Quick Reset.
    public var targetDurationSeconds: Double? {
        switch self {
        case .quickReset, .fourSevenEight: nil
        case .dailyRegulation(let c): c.targetDurationSeconds
        case .classicBox(let c), .customBox(let c): c.targetDurationSeconds
        }
    }

    public var plannedTrainingMs: Double { Double(plannedCycles) * sequence.cycleMs }

    public var hapticCues: Bool {
        switch self {
        case .quickReset(let c): c.hapticCues
        case .dailyRegulation(let c): c.hapticCues
        case .classicBox(let c), .customBox(let c): c.hapticCues
        case .fourSevenEight(let c): c.hapticCues
        }
    }

    public var completionSound: Bool {
        switch self {
        case .quickReset(let c): c.completionSound
        case .dailyRegulation(let c): c.completionSound
        case .classicBox(let c), .customBox(let c): c.completionSound
        case .fourSevenEight(let c): c.completionSound
        }
    }

    /// BREATH-004 only: after a pause the session does not continue inside the interrupted cycle but starts a new,
    /// full cycle (never in the middle of a hold). False for BREATH-001 and BREATH-002 – their behaviour is unchanged.
    public var restartsInterruptedCycle: Bool {
        if case .fourSevenEight = self { true } else { false }
    }
}

// MARK: Session timing engine

public enum BreathAudioCue: String, Codable, Sendable {
    case completionSound
}

/// A planned phase start: cycle (1-based), phase and its planned offset in active training time.
public struct BreathPhaseMark: Equatable, Sendable, Codable, Hashable {
    public var cycle: Int
    public var phase: BreathPhase
    public var plannedTrainingMs: Double
}

public enum BreathEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case phaseStarted(BreathPhaseMark)
    case cycleCompleted(Int)
    case finished
    case audio(BreathAudioCue)
}

public struct BreathFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    /// Active training time (0…planned): the single source of the curve position, cycle count, progress and end.
    public var trainingMs: Double
    /// Curve sample; nil before the training starts.
    public var sample: BreathCurveSample?
    /// Current cycle (1-based) while training.
    public var cycle: Int?
    public var completedCycles: Int
    /// 0…1 of the planned training time.
    public var progress: Double
}

/// Clock-free time frame of every breathwork mode: preparation countdown, training (cycles of the configuration's phase
/// sequence – INHALE → TOP_UP → EXHALE for BREATH-001, INHALE → HOLD_FULL → EXHALE → HOLD_EMPTY for BREATH-002), end.
/// Everything derives from one active time (`PausableTimeline`) – pauses stop the curve, nothing runs on a second clock.
/// Phase starts are emitted in order, also when one frame crosses several boundaries.
public struct BreathSessionEngine: Sendable {
    public let configuration: BreathModeConfiguration
    /// Phase sequence of one cycle (holds of 0 s are not part of it).
    public let sequence: BreathSequence
    public let preparationMs: Double
    public let plannedCycles: Int
    public var trainingDurationMs: Double { Double(plannedCycles) * sequence.cycleMs }

    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var audioCues: [BreathAudioCue] = []
    /// Index of the next phase start not emitted yet (cycle-major: one per segment of the sequence).
    private var nextMark = 0
    /// Highest `cycleCompleted` already emitted (a restarted cycle never reports an earlier cycle twice).
    private var emittedCompletedCycles = 0
    /// BREATH-004: resume starts a new full cycle (`BreathModeConfiguration.restartsInterruptedCycle`).
    public let restartsInterruptedCycle: Bool
    /// Guided time of interrupted cycles that was set back on resume (0 unless `restartsInterruptedCycle`).
    public private(set) var discardedMs: Double = 0
    /// The cycles interrupted by a pause (BREATH-004); never counted as completed.
    public private(set) var interruptedCycles: [BreathInterruptedCycle] = []

    public init(configuration: BreathModeConfiguration) {
        self.configuration = configuration
        sequence = configuration.sequence
        preparationMs = configuration.preparationMs
        plannedCycles = configuration.plannedCycles
        restartsInterruptedCycle = configuration.restartsInterruptedCycle
    }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }

    /// Continues after a pause. BREATH-001/-002: exactly where it stopped. BREATH-004 (`restartsInterruptedCycle`): a
    /// pause inside a cycle (in any phase) sets the program back to the start of that cycle – the full cycles done stay,
    /// the interrupted part is recorded (`interruptedCycles`) and remains guided time, and the cycle's phases are
    /// emitted again from its inhale. A pause in the preparation continues unchanged; on an exact cycle boundary nothing
    /// is interrupted, and the next cycle still starts with its inhale cue.
    public mutating func resume(atMs ms: Double) {
        if restartsInterruptedCycle, timeline.isPaused, trainingStarted, !isFinished, !isAborted,
           let pausedAt = timeline.pausedAtMs, sequence.cycleMs > 0 {
            let position = programMs(atMs: pausedAt)
            let done = Int((position / sequence.cycleMs + 1e-9).rounded(.down))
            let intoCycle = position - Double(done) * sequence.cycleMs
            if done < plannedCycles {
                if intoCycle > 1e-6 {
                    interruptedCycles.append(BreathInterruptedCycle(cycle: done + 1, phase: sequence.sample(atMs: position).phase,
                                                                    guidedMs: intoCycle, pausedAtSessionMs: pausedAt))
                    discardedMs += intoCycle
                }
                // The resumed cycle always starts with its inhale cue – also when the pause fell exactly on a boundary.
                nextMark = done * phasesPerCycle
            }
        }
        timeline.resume(atMs: ms)
    }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    /// Position in the planned program (cycles × sequence): drives phases, cycles, the figure and the end.
    public func trainingActiveMs(atMs ms: Double) -> Double {
        // After the regular end exactly the planned duration (the end is detected with a tolerance of 1e-6 ms).
        if isFinished { return trainingDurationMs }
        return programMs(atMs: ms)
    }

    /// Actually guided breathing time: the program position plus the guided part of interrupted cycles (BREATH-004).
    /// Identical to `trainingActiveMs` for BREATH-001 and BREATH-002 (`discardedMs` stays 0).
    public func guidedTrainingMs(atMs ms: Double) -> Double { trainingActiveMs(atMs: ms) + discardedMs }

    private func programMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs - discardedMs))
    }

    /// Fully completed cycles at a given time (an exhale counts only when it has ended).
    public func completedCycles(atMs ms: Double) -> Int {
        let cycle = sequence.cycleMs
        guard cycle > 0 else { return 0 }
        return min(plannedCycles, Int((trainingActiveMs(atMs: ms) / cycle + 1e-9).rounded(.down)))
    }

    /// Phase starts per cycle (3 for BREATH-001; 2–4 for BREATH-002, depending on the holds).
    public var phasesPerCycle: Int { sequence.segments.count }

    /// Planned phase start number `index` (0-based, `phasesPerCycle` per cycle).
    public func mark(_ index: Int) -> BreathPhaseMark {
        let n = max(1, phasesPerCycle)
        let segment = index % n
        let cycle = index / n
        return BreathPhaseMark(cycle: cycle + 1, phase: sequence.segments[segment].phase,
                               plannedTrainingMs: Double(cycle) * sequence.cycleMs + sequence.startMs(ofSegment: segment))
    }

    public mutating func tick(atMs ms: Double) -> [BreathEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [BreathEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        let training = trainingActiveMs(atMs: ms)
        let ended = active - preparationMs - discardedMs >= trainingDurationMs - 1e-6
        while nextMark < plannedCycles * phasesPerCycle {
            let m = mark(nextMark)
            guard m.plannedTrainingMs <= training + 1e-6, !(ended && m.plannedTrainingMs >= trainingDurationMs - 1e-6) else { break }
            if nextMark % phasesPerCycle == 0 && m.cycle > 1 && m.cycle - 1 > emittedCompletedCycles {
                emittedCompletedCycles = m.cycle - 1
                events.append(.cycleCompleted(m.cycle - 1))
            }
            events.append(.phaseStarted(m))
            nextMark += 1
        }
        if ended {
            nextMark = plannedCycles * phasesPerCycle
            isFinished = true
            emittedCompletedCycles = plannedCycles
            events.append(.cycleCompleted(plannedCycles))
            events.append(.finished)
            if configuration.completionSound && !audioCues.contains(.completionSound) {
                audioCues.append(.completionSound)
                events.append(.audio(.completionSound))
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> BreathFrame {
        let training = trainingActiveMs(atMs: ms)
        let completed = completedCycles(atMs: ms)
        let progress = trainingDurationMs > 0 ? training / trainingDurationMs : 0
        if isAborted { return BreathFrame(stage: .aborted, trainingMs: training, completedCycles: completed, progress: progress) }
        if isFinished {
            return BreathFrame(stage: .finished, trainingMs: training, sample: sequence.sample(atMs: max(0, trainingDurationMs - 1e-6)),
                               completedCycles: completed, progress: 1)
        }
        guard timeline.startedAtMs != nil else { return BreathFrame(stage: .notStarted, trainingMs: 0, completedCycles: 0, progress: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return BreathFrame(stage: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)),
                               trainingMs: 0, completedCycles: 0, progress: 0)
        }
        return BreathFrame(stage: paused ? .paused : .training, trainingMs: training, sample: sequence.sample(atMs: training),
                           cycle: min(plannedCycles, completed + 1), completedCycles: completed, progress: progress)
    }
}

// MARK: Record

/// A phase change: planned (active training time from the pattern) vs. detected (active time of the frame that showed
/// it) vs. presented (display-link timing, session ms; nil when not available, e.g. in tests). Never called "actual".
public struct BreathPhaseTransition: Codable, Sendable, Hashable {
    public var cycle: Int
    public var phase: BreathPhase
    public var plannedTrainingMs: Double
    public var detectedTrainingMs: Double
    public var presentation: PresentationTiming?

    public init(mark: BreathPhaseMark, detectedTrainingMs: Double, presentation: PresentationTiming? = nil) {
        cycle = mark.cycle
        phase = mark.phase
        plannedTrainingMs = mark.plannedTrainingMs
        self.detectedTrainingMs = detectedTrainingMs
        self.presentation = presentation
    }

    /// Detected minus planned (≥ 0: the frame came at or after the planned time).
    public var detectionLagMs: Double { detectedTrainingMs - plannedTrainingMs }
}

/// Everything a breathwork session stores (in `SessionRecord.breathwork`; BREATH-001 and BREATH-002). Drill id and version live in
/// `SessionRecord.drill`. No breathing measurement, no score.
public struct BreathRecord: Codable, Sendable, Hashable {
    public var modeId: BreathMode
    /// Incl. the configured breathing parameters (`pattern`), cycles / target time, haptics and sound options.
    public var configuration: BreathModeConfiguration
    public var configurationVersion: Int
    public var plannedCycles: Int
    public var plannedTrainingMs: Double
    /// Daily Regulation only.
    public var targetDurationSeconds: Double?
    public var completedCycles: Int
    /// Active training time actually done (pauses excluded) – the "actual exercise duration".
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var phaseTransitions: [BreathPhaseTransition]
    public var audioCues: [BreathAudioCue]
    /// Observed display-link behaviour during the training (technical quality check only, never a performance value).
    /// Same summary type as the pursuit drill; nil when no frames were recorded.
    public var rendering: PursuitRenderingStats?
    /// BREATH-004: cycles interrupted by a pause (restarted as a new full cycle, never completed). Nil for BREATH-001
    /// and BREATH-002 (not written, so their records stay unchanged).
    public var interruptedCycles: [BreathInterruptedCycle]?

    public static let currentConfigurationVersion = 1

    public init(configuration: BreathModeConfiguration) {
        modeId = configuration.mode
        self.configuration = configuration
        configurationVersion = Self.currentConfigurationVersion
        plannedCycles = configuration.plannedCycles
        plannedTrainingMs = configuration.plannedTrainingMs
        targetDurationSeconds = configuration.targetDurationSeconds
        completedCycles = 0
        activeTrainingMs = 0
        pauses = []
        phaseTransitions = []
        audioCues = []
        interruptedCycles = configuration.restartsInterruptedCycle ? [] : nil
    }

    /// Guided time of interrupted cycles (part of `activeTrainingMs`, not of a completed cycle). 0 for BREATH-001/-002.
    public var interruptedGuidedMs: Double { (interruptedCycles ?? []).reduce(0) { $0 + $1.guidedMs } }

    /// Wall time of the training (start to end, pauses included), session ms; nil while not ended.
    public var sessionDurationMs: Double? {
        guard let s = trainingStartedAtSessionMs, let e = trainingEndedAtSessionMs else { return nil }
        return max(0, e - s)
    }

    /// Comparable only with the same drill, version, mode, configuration version and full configuration.
    public var comparabilityKey: String {
        var key = "\(configuration.drillId)|v\(configuration.drillVersion)|\(modeId.rawValue)|c\(configurationVersion)"
        if let data = try? FocusJSON.encoder().encode(configuration) {
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325 // FNV-1a 64
            for byte in data { hash ^= UInt64(byte); hash = hash &* 0x0000_0100_0000_01b3 }
            key += "|\(String(hash, radix: 16))"
        }
        return key
    }
}

// MARK: Texts (German UI copy; functional, no physiological claims)

public enum BreathTexts {
    public static func phaseTitle(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen"
        case .topUp: "Noch einmal kurz einatmen"
        case .exhale: "Langsam ausatmen"
        case .holdFull, .holdEmpty: BoxBreathingTexts.phaseTitle(phase)
        }
    }

    /// VoiceOver announcement at the start of a phase.
    public static func announcement(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen durch die Nase"
        case .topUp: "Noch einmal kurz einatmen"
        case .exhale: "Langsam durch den Mund ausatmen"
        case .holdFull, .holdEmpty: BoxBreathingTexts.announcement(phase)
        }
    }

    public static let ownPace = "Atme in deinem eigenen Tempo. Die Kurve ist eine Orientierung, kein Takt, dem du exakt folgen musst."
    public static let curveNote = "Die Kurve zeigt einen modellierten Atemverlauf, kein gemessenes Lungenvolumen."

    // MARK: DISCOVER

    /// The one sentence that explains the technique.
    public static let coreStatement = "Zwei Einatmungen durch die Nase. Eine lange Ausatmung durch den Mund."

    /// Short phase name (DISCOVER, instructions).
    public static func phaseName(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Einatmen"
        case .topUp: "Nachatmen"
        case .exhale: "Ausatmen"
        case .holdFull, .holdEmpty: BoxBreathingTexts.phaseName(phase)
        }
    }

    /// How to breathe in the phase. Calm and without force – never "as deep as possible".
    public static func phaseInstruction(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Atme ruhig und tief durch die Nase ein."
        case .topUp: "Atme unmittelbar ein zweites Mal kurz durch die Nase ein, ohne dazwischen auszuatmen."
        case .exhale: "Atme langsam und entspannt durch den Mund aus."
        case .holdFull, .holdEmpty: BoxBreathingTexts.phaseInstruction(phase)
        }
    }

    public static let introDescription = "Der physiologische Seufzer ist ein einfaches Atemmuster, mit dem du dich kurz "
        + "selbst regulieren kannst. Du brauchst nichts außer deiner Atmung."
    public static let whenTitle = "Wann du ihn einsetzen kannst"
    public static let whenToUse = [
        "Wenn du merkst, dass du angespannt oder aufgewühlt bist",
        "Als ruhiger Übergang vor oder nach einer fordernden Situation",
        "Als tägliche Atemroutine von fünf Minuten",
    ]
    public static let introNote = "Ohne Anstrengung atmen – kein Atemzug muss maximal sein. Vor dem ersten Üben führt dich "
        + "eine kurze Anleitung durch das Muster und die Sicherheitshinweise."

    public static let goal = "Kurzfristige Selbstregulation"
    public static let equipment = "Nur deine Atmung"
    public static let durationTile = "1–3 Zyklen oder 5 Minuten"
    /// Breathwork card in the library (short form of `durationTile`).
    public static let cardMeta = "1–3 Zyklen oder 5 Min"
    public static let cardMetaSpoken = "1 bis 3 Zyklen oder 5 Minuten"

    // MARK: Modes

    public static func modeTitle(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "Quick Reset"
        case .dailyRegulation: "Daily Regulation"
        case .classicBox, .customBox: BoxBreathingTexts.modeTitle(mode)
        case .fourSevenEight: FourSevenEight.name
        }
    }

    public static func modeDescription(_ mode: BreathMode, pattern: BreathPattern = .designDefault) -> String {
        switch mode {
        case .quickReset:
            let r = BreathQuickResetConfiguration.allowedCycles
            let shortest = Int((Double(r.lowerBound) * pattern.cycleMs / 1000).rounded())
            let longest = Int((Double(r.upperBound) * pattern.cycleMs / 1000).rounded())
            return "\(r.lowerBound)–\(r.upperBound) Atemzyklen zur kurzfristigen Selbstregulation, etwa \(shortest) bis \(longest) Sekunden."
        case .dailyRegulation:
            return "Fünf Minuten wiederholtes Cyclic Sighing. Der letzte Zyklus wird immer vollständig ausgeatmet."
        case .classicBox, .customBox:
            return BoxBreathingTexts.modeDescription(mode)
        case .fourSevenEight:
            return FourSevenEightTexts.modeDescription
        }
    }

    /// What the evidence says about the mode (shown with the mode, not hidden).
    public static func modeEvidence(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "Diese kurze Anwendung wurde in der großen Stanford-Studie nicht direkt untersucht."
        case .dailyRegulation: "Dieser Modus orientiert sich am Protokoll der Stanford-Studie: fünf Minuten täglich."
        case .classicBox, .customBox: BoxBreathingTexts.modeEvidence
        case .fourSevenEight: FourSevenEightTexts.modeEvidence
        }
    }

    /// e.g. "2,0 s · 0,8 s · 6,0 s".
    public static func timing(_ pattern: BreathPattern = .designDefault) -> String {
        [pattern.inhaleMs, pattern.topUpMs, pattern.exhaleMs]
            .map { String(format: "%.1f s", $0 / 1000).replacingOccurrences(of: ".", with: ",") }
            .joined(separator: " · ")
    }

    /// Timing of any configuration: the sigh pattern as before ("2,0 s · 0,8 s · 6,0 s"), box breathing per phase.
    public static func timing(_ configuration: BreathModeConfiguration) -> String {
        switch configuration {
        case .quickReset(let c): timing(c.pattern)
        case .dailyRegulation(let c): timing(c.pattern)
        case .classicBox(let c), .customBox(let c): BoxBreathingTexts.timing(c.pattern)
        case .fourSevenEight(let c): FourSevenEightTexts.timing(c.variant)
        }
    }

    public static func designParameterNote(_ pattern: BreathPattern = .designDefault) -> String {
        "Die festen Atemzeiten unserer Animation (\(timing(pattern))) sind Designparameter und keine wissenschaftlich "
            + "validierte optimale Atemfrequenz."
    }

    public static let modesNote = "Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen."

    // MARK: Instructions (UNDERSTAND)

    public static let positionTitle = "Position"
    public static let position = "Setz dich aufrecht und bequem hin oder stell dich sicher hin. Schultern und Kiefer bleiben locker."

    public static func modeInstruction(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "Quick Reset: ein bis drei Atemzyklen, danach atmest du normal weiter."
        case .dailyRegulation: "Daily Regulation: Du wiederholst das Muster ruhig fünf Minuten lang."
        case .classicBox, .customBox: BoxBreathingTexts.modeDescription(mode)
        case .fourSevenEight: FourSevenEightTexts.modeDescription
        }
    }

    public static let inhaleNote = "Ein ruhiger, tiefer Atemzug – nicht bis zum Maximum."
    public static let topUpNote = "Der zweite Atemzug ist kurz und leicht."
    public static let exhaleNote = "Danach beginnt der nächste Zyklus – ohne die Luft anzuhalten."

    public static let safetyTitle = "Sicher üben"
    public static let safetyItems = [
        "Übe in einer sicheren Position, zum Beispiel im Sitzen.",
        "Atme ruhig und ohne Anstrengung.",
        "Erzwinge keinen Atemzug.",
        "Bei Schwindel, Benommenheit, Kribbeln, Atemnot oder Unwohlsein abbrechen und normal weiteratmen.",
        "Nicht während des Autofahrens oder anderer sicherheitskritischer Tätigkeiten üben.",
    ]

    // MARK: Ready, session, result (Phase C1)

    public static func readySubtitle(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "Quick Reset · 1 bis 3 vollständige Atemzyklen"
        case .dailyRegulation: "Daily Regulation · 5 Minuten, der letzte Zyklus wird vollständig ausgeatmet"
        case .classicBox, .customBox: BoxBreathingTexts.modeTitle(mode)
        case .fourSevenEight: "\(FourSevenEight.name) · \(FourSevenEightTexts.durationText)"
        }
    }

    public static let readyPoints = [
        "Sicher sitzen oder stehen, Schultern locker",
        "Zweimal durch die Nase einatmen, lang durch den Mund ausatmen",
        "Im eigenen Tempo atmen – ohne Anstrengung",
    ]

    /// Short safety notice before the start (the full list is the last instruction step).
    public static let readySafety = [
        "Ruhig und ohne Anstrengung atmen, keinen Atemzug erzwingen.",
        "Bei Schwindel, Benommenheit, Kribbeln, Atemnot oder Unwohlsein abbrechen und normal weiteratmen.",
        "Nicht während des Autofahrens oder anderer sicherheitskritischer Tätigkeiten üben.",
    ]

    public static let cyclesChoiceTitle = "Atemzyklen"
    public static let hapticsTitle = "Haptik bei Phasenwechsel"
    public static let hapticsNote = "Ein leichter Impuls zu Beginn jeder Atemphase. Standardmäßig aus."
    public static let soundTitle = "Endton"
    public static let soundNote = "Ein sanfter Ton am Ende. Standardmäßig aus – die Übung braucht keinen Ton."

    public static func flowNote(_ configuration: BreathModeConfiguration) -> String {
        let prep = "Nach \(Int(configuration.preparationMs / 1000)) Sekunden Vorbereitung beginnt der erste Atemzyklus. "
        let end: String
        switch configuration {
        case .quickReset(let c): end = "Die Übung endet nach \(cycles(c.cycles))."
        case .dailyRegulation: end = "Nach fünf Minuten wird der laufende Zyklus noch vollständig ausgeatmet, dann endet die Übung."
        case .classicBox, .customBox: end = BoxBreathingTexts.endNote
        case .fourSevenEight: end = FourSevenEightTexts.endNote
        }
        return prep + end + " Beim Sperren des iPhones oder Verlassen der App pausiert die Übung. " + noMeasurement
    }

    public static let noMeasurement = "Deine Atmung wird nicht gemessen."
    public static let preparationTitle = "Gleich geht es los"
    public static let preparationInstruction = "Atme normal und komm zur Ruhe."
    public static let completedTitle = "Atemübung abgeschlossen"
    public static let abortedTitle = "Atemübung beendet"

    /// "1 Atemzyklus" / "3 Atemzyklen".
    public static func cycles(_ n: Int) -> String { n == 1 ? "1 Atemzyklus" : "\(n) Atemzyklen" }

    /// "26 Sekunden" below one minute, otherwise "5:08 min".
    public static func duration(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s < 60 ? "\(s) Sekunden" : String(format: "%d:%02d min", s / 60, s % 60)
    }

    /// Daily Regulation: the chosen target, e.g. "Trainingsziel: 5:00 Min".
    public static func targetText(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return String(format: "Trainingsziel: %d:%02d Min", s / 60, s % 60)
    }

    /// Daily Regulation after the target time: the running cycle is completed.
    public static let finishingNote = "Letzten Atemzyklus vollständig beenden."

    /// VoiceOver announcement at a phase start: one short word, so it fits into the 0.8 s top-up and a new phase
    /// interrupts a still running announcement instead of queueing behind it.
    public static func spokenCue(_ phase: BreathPhase) -> String { phaseName(phase) }

    /// Cycle progress during a session, e.g. "Zyklus 2 von 3".
    public static func cycleProgress(_ current: Int, of total: Int) -> String { "Zyklus \(current) von \(total)" }

    private static var sighModes: [BreathMode] { BreathMode.modes(forDrill: PhysiologicalSigh.drillId) }

    /// Every BREATH-001 text (box breathing texts: `BoxBreathingTexts.allUserFacing`).
    public static var allUserFacing: [String] {
        PhysiologicalSigh.phases.flatMap { [phaseTitle($0), announcement($0), phaseName($0), phaseInstruction($0)] }
            + sighModes.flatMap { [modeTitle($0), modeDescription($0), modeEvidence($0), modeInstruction($0)] }
            + [ownPace, curveNote, coreStatement, introDescription, whenTitle, introNote, goal, equipment, durationTile, cardMeta, cardMetaSpoken,
               designParameterNote(), modesNote, positionTitle, position, inhaleNote, topUpNote, exhaleNote, safetyTitle]
            + whenToUse + safetyItems
            + sighModes.map(readySubtitle) + readyPoints + readySafety
            + [cyclesChoiceTitle, hapticsTitle, hapticsNote, soundTitle, soundNote, noMeasurement, preparationTitle,
               preparationInstruction, completedTitle, abortedTitle, finishingNote, targetText(300),
               flowNote(.quickReset(.init())), flowNote(.dailyRegulation(.init()))]
    }
}
