import Foundation

// Neurodrill 09 — Anti-Sakkaden (Anti-Saccades), training family oculomotor inhibition control, Neuro Core. The user
// fixates a centre point; one of two outer targets briefly rotates (the cue); the user suppresses the stimulus-driven
// glance towards it and deliberately looks to the opposite, still target, then back to the centre.
// - Display mode: landscape, black background, centre #77DD77, two muted outer targets. Cue times come from the
//   pause-aware active session time (never from frame counts); every cue records when it was actually presented, and a
//   late or pause-interrupted cue is flagged instead of being treated as precise. A short practice round comes first.
// - Real-world mode: a second person moves one of two fingers; the app only provides the time frame (no rating).
//
// Scientific limit: the eyes are not measured (no eye tracking, no error rate, no saccade latency, no inhibition score).
// No claim about brain areas, concentration, ADHD or smartphone self-control. The only error information is the
// user's own optional estimate, stored as such.

public enum AntiSaccades {
    public static let drillId = "neuro-anti-saccades"
    public static let version = 1
    public static let name = "Anti-Sakkaden"
    public static let englishName = "Anti-Saccades"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .oculomotorControl,
        primarySkill: .inhibitoryControl,
        secondarySkills: [],
        phase: .resist,
        paradigm: .antiSaccades,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Suppressing a stimulus-driven glance towards a briefly rotating peripheral target and making "
                + "a rule-guided saccade to the opposite side instead (oculomotor inhibition control).",
            rationale: "The anti-saccade task is an established research paradigm for oculomotor inhibition. Here it is a "
                + "practice drill: eye movements are not measured (no error rate, no latency, no inhibition score); transfer "
                + "to everyday self-control, concentration or ADHD is not claimed, no brain area is said to be activated."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 30,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Modes and protocol

public enum AntiSaccadeMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

/// Timing of one trial kind (ms). A trial: fixation (foreperiod) → cue (rotation) → response window (look opposite,
/// then back to the centre). The next trial follows directly.
public struct AntiSaccadeTiming: Codable, Sendable, Hashable {
    /// Possible foreperiods, drawn per trial (variable, so the cue cannot be anticipated).
    public var foreperiodsMs: [Double]
    public var cueMs: Double
    public var responseMs: Double

    public init(foreperiodsMs: [Double], cueMs: Double, responseMs: Double) {
        self.foreperiodsMs = foreperiodsMs
        self.cueMs = cueMs
        self.responseMs = responseMs
    }
}

/// V1 protocol (product configuration, not a clinical dose): 3 s preparation, 30 s training; practice round of 4 slower
/// trials with an on-screen hint first (display mode).
public struct AntiSaccadeProtocol: Codable, Sendable, Hashable {
    public var version: Int
    public var preparationSeconds: Int
    public var trainingDurationSeconds: Int
    public var relaxationSeconds: Int
    public var training: AntiSaccadeTiming
    public var practice: AntiSaccadeTiming
    public var practiceTrials: Int
    /// No more than this many cues in a row on the same side.
    public var maxSameSideRun: Int

    public static let currentVersion = 1

    public init(version: Int = AntiSaccadeProtocol.currentVersion) {
        self.version = version
        preparationSeconds = 3
        trainingDurationSeconds = 30
        relaxationSeconds = 10
        training = AntiSaccadeTiming(foreperiodsMs: [900, 1100, 1300, 1500], cueMs: 400, responseMs: 1200)
        practice = AntiSaccadeTiming(foreperiodsMs: [1500], cueMs: 600, responseMs: 2000)
        practiceTrials = 4
        maxSameSideRun = 2
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { Double(trainingDurationSeconds) * 1000 }
}

/// Display geometry: landscape, targets at 10 % / 90 % of the usable width (a comfortable, not maximal eye movement).
public struct AntiSaccadeDisplay: Codable, Sendable, Hashable {
    public var centerDiameterPoints: Double
    public var centerCoreDiameterPoints: Double
    public var centerColorHex: String
    public var targetDiameterPoints: Double
    public var targetColorHex: String
    public var targetOpacity: Double
    public var leftXFraction: Double
    public var rightXFraction: Double
    public var backgroundHex: String
    public var orientation: SaccadeOrientation
    /// Late-presentation tolerance: a cue shown more than this after its planned onset is flagged.
    public var lateToleranceMs: Double

    public init() {
        centerDiameterPoints = 24
        centerCoreDiameterPoints = 4
        centerColorHex = "#77DD77"
        targetDiameterPoints = 30
        targetColorHex = "#77DD77"
        targetOpacity = 0.6
        leftXFraction = 0.1
        rightXFraction = 0.9
        backgroundHex = "#000000"
        orientation = .landscape
        lateToleranceMs = 25
    }
}

public struct AntiSaccadeConfiguration: Codable, Sendable, Hashable {
    public var mode: AntiSaccadeMode
    public var protocolConfiguration: AntiSaccadeProtocol
    /// Display mode only.
    public var display: AntiSaccadeDisplay?
    /// Display mode only: run the practice round before the training.
    public var practice: Bool

    public init(mode: AntiSaccadeMode, practice: Bool = true) {
        self.mode = mode
        protocolConfiguration = AntiSaccadeProtocol()
        display = mode == .display ? AntiSaccadeDisplay() : nil
        self.practice = mode == .display && practice
    }
}

// MARK: Stimulus sequence

/// One planned cue. Times are active training time (ms) from the start of the run (training or practice).
public struct AntiSaccadeTrial: Codable, Sendable, Hashable {
    public var index: Int
    /// The side that rotates (the user looks to the opposite side).
    public var cueSide: SaccadeSide
    public var cueOnsetMs: Double
    public var cueEndMs: Double
    public var endMs: Double

    /// The side the user should look to.
    public var targetSide: SaccadeSide { cueSide == .left ? .right : .left }
}

/// Reproducible pseudo-random sequence: foreperiods drawn from the protocol list until the run is full, sides balanced
/// (difference ≤ 1) and never more than `maxSameSideRun` in a row (Fisher–Yates with rejection). Same seed → same
/// sequence. `fixtureSeed` is the documented sequence used in the tests.
public enum AntiSaccadeSequence {
    public static let fixtureSeed: UInt64 = 0x0A57_1500_09

    public static func trials(seed: UInt64, timing: AntiSaccadeTiming, durationMs: Double, maxRun: Int) -> [AntiSaccadeTrial] {
        var rng = StroopRandom(seed: seed)
        var plan: [(onset: Double, end: Double)] = []
        var t = 0.0
        while true {
            let fore = timing.foreperiodsMs[rng.int(timing.foreperiodsMs.count)]
            let end = t + fore + timing.cueMs + timing.responseMs
            guard end <= durationMs else { break }
            plan.append((t + fore, end))
            t = end
        }
        let n = plan.count
        var sides: [SaccadeSide] = Array(repeating: .left, count: n / 2) + Array(repeating: .right, count: n - n / 2)
        if n % 2 == 1, rng.int(2) == 0 { sides[n - 1] = .left }                             // odd count: either side once more
        var candidate = sides
        for _ in 0..<1000 {
            candidate = rng.shuffled(sides)
            if longestRun(candidate) <= maxRun { break }
        }
        if longestRun(candidate) > maxRun { candidate = (0..<n).map { $0 % 2 == 0 ? .left : .right } }   // never reached in practice
        return plan.enumerated().map { i, p in
            AntiSaccadeTrial(index: i, cueSide: candidate[i], cueOnsetMs: p.onset, cueEndMs: p.onset + timing.cueMs, endMs: p.end)
        }
    }

    /// Practice: fixed and short (left, right, right, left) – the same for everybody, so it can be explained.
    public static func practiceTrials(_ p: AntiSaccadeProtocol) -> [AntiSaccadeTrial] {
        let sides: [SaccadeSide] = [.left, .right, .right, .left]
        var t = 0.0
        return (0..<p.practiceTrials).map { i in
            let onset = t + p.practice.foreperiodsMs[0]
            let end = onset + p.practice.cueMs + p.practice.responseMs
            defer { t = end }
            return AntiSaccadeTrial(index: i, cueSide: sides[i % sides.count], cueOnsetMs: onset, cueEndMs: onset + p.practice.cueMs, endMs: end)
        }
    }

    public static func longestRun(_ s: [SaccadeSide]) -> Int {
        var best = 0, run = 0
        var last: SaccadeSide?
        for x in s { run = x == last ? run + 1 : 1; last = x; best = max(best, run) }
        return best
    }
}

// MARK: Session timing engine

public enum AntiSaccadeEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case cueOnset(Int)
    case finished
    case completionGong
}

public struct AntiSaccadeFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    public var remainingSeconds: Int?
    public var trainingMs: Double
    /// Index of the trial whose cue is due at this time (nil = no cue): the display shows it only if the trial was not
    /// interrupted by a pause.
    public var cueTrial: Int?
    /// 0…1 progress of the cue (rotation angle derives from it – the time, never the frame count).
    public var cueProgress: Double?
    /// Index of the trial in progress (foreperiod, cue or response window).
    public var currentTrial: Int?
}

/// Clock-free engine of one run (practice or training): optional preparation, the planned trials, end. Everything comes
/// from one active time (`PausableTimeline`); pauses stop it. A pause inside a trial marks that trial interrupted (its
/// remaining cue is not shown after the resume). Each cue onset is reported once.
public struct AntiSaccadeEngine: Sendable {
    public let trials: [AntiSaccadeTrial]
    public let preparationMs: Double
    public let durationMs: Double
    public let isPractice: Bool
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var nextCue = 0
    public private(set) var interrupted: Set<Int> = []
    public private(set) var gongIssued = false

    public init(trials: [AntiSaccadeTrial], preparationMs: Double, durationMs: Double, isPractice: Bool = false) {
        self.trials = trials
        self.preparationMs = preparationMs
        self.durationMs = durationMs
        self.isPractice = isPractice
    }

    public static func training(_ c: AntiSaccadeConfiguration, seed: UInt64) -> AntiSaccadeEngine {
        let p = c.protocolConfiguration
        let trials = c.mode == .display
            ? AntiSaccadeSequence.trials(seed: seed, timing: p.training, durationMs: p.trainingDurationMs, maxRun: p.maxSameSideRun) : []
        return AntiSaccadeEngine(trials: trials, preparationMs: p.preparationMs, durationMs: p.trainingDurationMs)
    }

    public static func practice(_ c: AntiSaccadeConfiguration) -> AntiSaccadeEngine {
        let trials = AntiSaccadeSequence.practiceTrials(c.protocolConfiguration)
        return AntiSaccadeEngine(trials: trials, preparationMs: 0, durationMs: trials.last?.endMs ?? 0, isPractice: true)
    }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }

    public mutating func pause(atMs ms: Double) {
        guard !isFinished, !isAborted, timeline.startedAtMs != nil, !timeline.isPaused else { return }
        let t = runMs(atMs: ms)
        if let i = trials.firstIndex(where: { t >= $0.cueOnsetMs - 0.001 && t < $0.endMs }) { interrupted.insert(i) }
        timeline.pause(atMs: ms)
    }

    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }

    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    /// Active time of the run after the preparation (0…duration).
    public func runMs(atMs ms: Double) -> Double { min(durationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs)) }

    public mutating func tick(atMs ms: Double) -> [AntiSaccadeEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [AntiSaccadeEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted { trainingStarted = true; events.append(.trainingStarted) }
        let t = runMs(atMs: ms)
        while nextCue < trials.count, trials[nextCue].cueOnsetMs <= t {
            if !interrupted.contains(nextCue) { events.append(.cueOnset(nextCue)) }
            nextCue += 1
        }
        if active - preparationMs >= durationMs {
            isFinished = true
            events.append(.finished)
            if !isPractice && !gongIssued { gongIssued = true; events.append(.completionGong) }
        }
        return events
    }

    public func frame(atMs ms: Double) -> AntiSaccadeFrame {
        let t = runMs(atMs: ms)
        if isAborted { return AntiSaccadeFrame(stage: .aborted, trainingMs: t) }
        if isFinished { return AntiSaccadeFrame(stage: .finished, remainingSeconds: 0, trainingMs: t) }
        guard timeline.startedAtMs != nil else { return AntiSaccadeFrame(stage: .notStarted, trainingMs: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return AntiSaccadeFrame(stage: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)),
                                    trainingMs: 0)
        }
        let current = trials.firstIndex { t >= ($0.index == 0 ? 0 : trials[$0.index - 1].endMs) && t < $0.endMs }
        var cue: Int?
        var progress: Double?
        if let i = trials.firstIndex(where: { t >= $0.cueOnsetMs && t < $0.cueEndMs }), !interrupted.contains(i) {
            cue = i
            progress = (t - trials[i].cueOnsetMs) / (trials[i].cueEndMs - trials[i].cueOnsetMs)
        }
        return AntiSaccadeFrame(stage: paused ? .paused : .training, remainingSeconds: Int(((durationMs - t) / 1000).rounded(.up)),
                                trainingMs: t, cueTrial: cue, cueProgress: progress, currentTrial: current)
    }
}

// MARK: Presentation log (what was actually shown – no eye data)

public struct AntiSaccadePresentation: Codable, Sendable, Hashable {
    public var index: Int
    public var cueSide: SaccadeSide
    public var plannedOnsetMs: Double
    /// Active run time of the first frame that showed the cue (its display time); nil if it was never shown.
    public var presentedOnsetMs: Double?
    /// The cue appeared later than the tolerance – the trial is flagged, not treated as precisely presented.
    public var late: Bool
    /// A pause fell into this trial: the rest of its cue was not shown.
    public var interruptedByPause: Bool

    public init(trial: AntiSaccadeTrial) {
        index = trial.index
        cueSide = trial.cueSide
        plannedOnsetMs = trial.cueOnsetMs
        late = false
        interruptedByPause = false
    }

    public var latenessMs: Double? { presentedOnsetMs.map { $0 - plannedOnsetMs } }
    public var isRegular: Bool { presentedOnsetMs != nil && !late && !interruptedByPause }
}

public struct AntiSaccadeDisplayData: Codable, Sendable, Hashable {
    public var seed: UInt64
    public var presentations: [AntiSaccadePresentation]
    public var practiceCompleted: Bool
    public var practiceRuns: Int

    public init(seed: UInt64, trials: [AntiSaccadeTrial]) {
        self.seed = seed
        presentations = trials.map(AntiSaccadePresentation.init(trial:))
        practiceCompleted = false
        practiceRuns = 0
    }

    public var shownCues: Int { presentations.filter { $0.presentedOnsetMs != nil }.count }
    public var regularCues: Int { presentations.filter(\.isRegular).count }
    public var flaggedCues: Int { presentations.filter { $0.late || $0.interruptedByPause }.count }
}

// MARK: Feedback

/// Self-estimate: how often did you look to the moving target by mistake? Never an automatic hit rate.
public enum AntiSaccadeMistakeEstimate: String, Codable, Sendable, CaseIterable {
    case never, oneOrTwo = "1-2", threeOrFour = "3-4", fiveOrMore = "5+", notSure = "not-sure"
}

public struct AntiSaccadeFeedback: Codable, Sendable, Hashable {
    public var mistakes: AntiSaccadeMistakeEstimate?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(mistakes: AntiSaccadeMistakeEstimate?, recordedAt: Date) {
        self.mistakes = mistakes
        self.recordedAt = recordedAt
        isSelfReport = true
    }
}

// MARK: Record

/// Everything an Anti-Sakkaden session stores (in `SessionRecord.antiSaccades`): mode, protocol, seed and the cue log
/// (display), time frame, pauses, relaxation and the self-estimate. No eye metric of any kind.
public struct AntiSaccadeRecord: Codable, Sendable, Hashable {
    public var modeId: AntiSaccadeMode
    public var configuration: AntiSaccadeConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var display: AntiSaccadeDisplayData?
    public var completionGong: Bool
    public var relaxation: ConvergenceRelaxation?
    public var feedback: AntiSaccadeFeedback?

    public init(configuration: AntiSaccadeConfiguration, seed: UInt64, trials: [AntiSaccadeTrial]) {
        modeId = configuration.mode
        self.configuration = configuration
        protocolVersion = configuration.protocolConfiguration.version
        plannedDurationSeconds = configuration.protocolConfiguration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        completionGong = false
        if configuration.mode == .display { display = AntiSaccadeDisplayData(seed: seed, trials: trials) }
    }

    /// Comparable only with the same key: drill, version, mode, protocol version and configuration (seed excluded –
    /// every session has its own sequence by design).
    public var comparabilityKey: String {
        var key = "\(AntiSaccades.drillId)|v\(AntiSaccades.version)|\(modeId.rawValue)|p\(protocolVersion)"
        var c = configuration
        c.practice = false
        if let data = try? FocusJSON.encoder().encode(c) {
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325 // FNV-1a 64
            for byte in data {
                hash ^= UInt64(byte)
                hash = hash &* 0x0000_0100_0000_01b3
            }
            key += "|" + String(hash, radix: 16)
        }
        return key
    }
}

// MARK: History

public enum AntiSaccadeHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: AntiSaccadeMode
        public let activeSeconds: Double
        public let completed: Bool
        public let shownCues: Int?
        public let comparabilityKey: String
        public let feedback: AntiSaccadeFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: AntiSaccadeMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == AntiSaccades.drillId, let r = s.antiSaccades, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, shownCues: r.display?.shownCues, comparabilityKey: r.comparabilityKey,
                         feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: AntiSaccadeMode) -> String {
        mode == .display ? "Anti-Sakkaden – Display" : "Anti-Sakkaden – Realität"
    }

    /// "30 Sekunden · 11 Reize gezeigt" / "30 Sekunden · Mit Partner".
    public static func summary(_ e: Entry) -> String {
        let d = "\(Int(e.activeSeconds.rounded())) Sekunden"
        if let n = e.shownCues { return "\(d) · \(n) \(n == 1 ? "Reiz" : "Reize") gezeigt" }
        return d + " · Mit Partner"
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
