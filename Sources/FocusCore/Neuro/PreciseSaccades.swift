import Foundation

// Neurodrill 01 — Präzise Sakkaden. Horizontal, deliberate gaze shifts between two fixation targets followed by a
// calm fixation. Two equal modes: a paced display mode (two dots on screen, highlight alternates at a chosen BPM)
// and a self-paced real-world mode (the user's thumbnails as targets, no pacing signals at all).
//
// Scientific limit: without eye tracking the app measures neither eye movements nor saccade accuracy. A session
// only records training parameters, presentation timing of the display highlights and the user's self-report.

public enum PreciseSaccades {
    public static let drillId = "neuro-precise-saccades"
    public static let version = 1

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: "Präzise Sakkaden",
        category: .oculomotorControl,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .guidedSaccades,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Deliberate horizontal saccades between two visual fixation targets, each followed by a calm "
                + "fixation (visual target orientation, controlled gaze shifts).",
            rationale: "Oculomotor practice drill. Without eye tracking neither eye movements nor saccade accuracy are "
                + "measured; no effect on general concentration is claimed."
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

// MARK: Modes and configuration

public enum SaccadeMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

public enum SaccadeSide: String, Codable, Sendable {
    case left
    case right
}

public enum SaccadeTargetColor: String, Codable, Sendable, CaseIterable {
    /// #77DD77 – earlier default; kept so stored sessions keep describing what was shown.
    case pastelGreen
    /// #FFB347 – earlier option; kept for stored sessions.
    case pastelOrange
    /// #9BF59B (default) – brighter green.
    case brightGreen
    /// #FFC870 – brighter orange.
    case brightOrange

    public var hex: String {
        switch self {
        case .pastelGreen: "#77DD77"
        case .pastelOrange: "#FFB347"
        case .brightGreen: "#9BF59B"
        case .brightOrange: "#FFC870"
        }
    }
}

/// Device orientation of the display training.
public enum SaccadeOrientation: String, Codable, Sendable {
    /// Device held horizontally: the targets are as far apart as the screen allows.
    case landscape
    case portrait
}

/// Display mode: two always-visible, equally bright dots. Fully self-paced: no highlight, no tempo, no switching
/// signal — the user moves the gaze as soon as the current dot is seen sharp and clear.
public struct DisplaySaccadeConfiguration: Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    /// Base target size in points (iPhone); scaled on larger screens, see `SaccadeLayout`.
    public var targetSizePoints: Double
    public var leftXFraction: Double
    public var rightXFraction: Double
    public var yFraction: Double
    public var color: SaccadeTargetColor
    /// Opacity of both targets (comfortable brightness), 0…1.
    public var targetOpacity: Double
    /// Training orientation (landscape: wider target distance). nil in records stored before it existed (portrait).
    public var orientation: SaccadeOrientation?
    /// Only in records of the removed pre-release paced variant; read and written back unchanged, never created.
    public private(set) var legacyPacing: LegacyPacedDisplayParameters?

    public init(trainingDurationSeconds: Double = 30, preparationSeconds: Int = 3, targetSizePoints: Double = 20,
                leftXFraction: Double = 0.05, rightXFraction: Double = 0.95, yFraction: Double = 0.5,
                color: SaccadeTargetColor = .brightGreen, targetOpacity: Double = 1,
                orientation: SaccadeOrientation = .landscape) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.targetSizePoints = targetSizePoints
        self.leftXFraction = leftXFraction
        self.rightXFraction = rightXFraction
        self.yFraction = yFraction
        self.color = color
        self.targetOpacity = targetOpacity
        self.orientation = orientation
    }

    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }

    public var isValid: Bool {
        trainingDurationSeconds > 0 && preparationSeconds >= 0
            && (0...1).contains(leftXFraction) && (0...1).contains(rightXFraction) && leftXFraction < rightXFraction
            && targetOpacity > 0 && targetOpacity <= 1 && targetSizePoints > 0
    }
}

/// Fields of the removed paced display variant (tempo, highlighted start side, highlight opacities). Kept so
/// older records stay readable and are re-saved without losing anything. The app never creates them.
public struct LegacyPacedDisplayParameters: Sendable, Hashable {
    public var bpm: Int?
    public var startSide: SaccadeSide?
    public var activeOpacity: Double?
    public var inactiveOpacity: Double?

    var isEmpty: Bool { bpm == nil && startSide == nil && activeOpacity == nil && inactiveOpacity == nil }
}

extension DisplaySaccadeConfiguration: Codable {
    // Legacy fields are stored flat under their original keys, exactly as before.
    private enum CodingKeys: String, CodingKey {
        case trainingDurationSeconds, preparationSeconds, targetSizePoints, leftXFraction, rightXFraction, yFraction
        case color, targetOpacity, orientation
        case bpm, startSide, activeOpacity, inactiveOpacity
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        trainingDurationSeconds = try c.decode(Double.self, forKey: .trainingDurationSeconds)
        preparationSeconds = try c.decode(Int.self, forKey: .preparationSeconds)
        targetSizePoints = try c.decode(Double.self, forKey: .targetSizePoints)
        leftXFraction = try c.decode(Double.self, forKey: .leftXFraction)
        rightXFraction = try c.decode(Double.self, forKey: .rightXFraction)
        yFraction = try c.decode(Double.self, forKey: .yFraction)
        color = try c.decode(SaccadeTargetColor.self, forKey: .color)
        targetOpacity = try c.decode(Double.self, forKey: .targetOpacity)
        orientation = try c.decodeIfPresent(SaccadeOrientation.self, forKey: .orientation)
        let legacy = LegacyPacedDisplayParameters(
            bpm: try c.decodeIfPresent(Int.self, forKey: .bpm),
            startSide: try c.decodeIfPresent(SaccadeSide.self, forKey: .startSide),
            activeOpacity: try c.decodeIfPresent(Double.self, forKey: .activeOpacity),
            inactiveOpacity: try c.decodeIfPresent(Double.self, forKey: .inactiveOpacity))
        legacyPacing = legacy.isEmpty ? nil : legacy
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(trainingDurationSeconds, forKey: .trainingDurationSeconds)
        try c.encode(preparationSeconds, forKey: .preparationSeconds)
        try c.encode(targetSizePoints, forKey: .targetSizePoints)
        try c.encode(leftXFraction, forKey: .leftXFraction)
        try c.encode(rightXFraction, forKey: .rightXFraction)
        try c.encode(yFraction, forKey: .yFraction)
        try c.encode(color, forKey: .color)
        try c.encode(targetOpacity, forKey: .targetOpacity)
        try c.encodeIfPresent(orientation, forKey: .orientation)
        try c.encodeIfPresent(legacyPacing?.bpm, forKey: .bpm)
        try c.encodeIfPresent(legacyPacing?.startSide, forKey: .startSide)
        try c.encodeIfPresent(legacyPacing?.activeOpacity, forKey: .activeOpacity)
        try c.encodeIfPresent(legacyPacing?.inactiveOpacity, forKey: .inactiveOpacity)
    }
}

/// Real-world mode: self-paced, no BPM, no metronome, no pacing signals of any kind.
public struct RealWorldSaccadeConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int

    public init(trainingDurationSeconds: Double = 30, preparationSeconds: Int = 3) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
    }

    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }
}

public enum SaccadeModeConfiguration: Codable, Sendable, Hashable {
    case display(DisplaySaccadeConfiguration)
    case realWorld(RealWorldSaccadeConfiguration)

    public var mode: SaccadeMode {
        switch self {
        case .display: .display
        case .realWorld: .realWorld
        }
    }

    public var trainingDurationMs: Double {
        switch self {
        case .display(let c): c.trainingDurationMs
        case .realWorld(let c): c.trainingDurationMs
        }
    }

    public var preparationMs: Double {
        switch self {
        case .display(let c): Double(c.preparationSeconds) * 1000
        case .realWorld(let c): Double(c.preparationSeconds) * 1000
        }
    }

    public var display: DisplaySaccadeConfiguration? {
        if case .display(let c) = self { return c }
        return nil
    }
}

// MARK: Layout

/// Target geometry inside the usable (safe-area) training rect. Pure, so it can be checked for any device.
public enum SaccadeLayout {
    /// Reference width (points) for the base target size; larger screens scale up to `maximumScale`.
    public static let referenceShortSide = 402.0
    public static let maximumScale = 1.6

    public struct Target: Sendable, Hashable {
        public var side: SaccadeSide
        public var centerX: Double
        public var centerY: Double
        public var diameter: Double
    }

    /// `x, y, width, height`: usable training rect in view coordinates (safe areas already excluded).
    public static func targets(x: Double, y: Double, width: Double, height: Double,
                               configuration c: DisplaySaccadeConfiguration) -> [Target] {
        let scale = min(maximumScale, max(1, min(width, height) / referenceShortSide))
        let diameter = c.targetSizePoints * scale
        let cy = y + height * c.yFraction
        func clampX(_ v: Double) -> Double { min(max(v, x + diameter / 2), x + width - diameter / 2) }
        return [Target(side: .left, centerX: clampX(x + width * c.leftXFraction), centerY: cy, diameter: diameter),
                Target(side: .right, centerX: clampX(x + width * c.rightXFraction), centerY: cy, diameter: diameter)]
    }
}

// MARK: Engine

/// Pause-aware active time on the monotonic session clock (ms). Active time never advances while paused,
/// so countdown and training time continue exactly where they stopped (no drift, no catch-up).
public struct PausableTimeline: Codable, Sendable, Hashable {
    public private(set) var startedAtMs: Double?
    public private(set) var pausedAtMs: Double?
    public private(set) var pausedTotalMs: Double = 0

    public init() {}

    public mutating func start(atMs ms: Double) { if startedAtMs == nil { startedAtMs = ms } }
    public mutating func pause(atMs ms: Double) { if startedAtMs != nil, pausedAtMs == nil { pausedAtMs = ms } }
    public mutating func resume(atMs ms: Double) {
        guard let p = pausedAtMs else { return }
        pausedTotalMs += max(0, ms - p)
        pausedAtMs = nil
    }

    public var isPaused: Bool { pausedAtMs != nil }

    /// Active (non-paused) time since start.
    public func activeMs(atMs ms: Double) -> Double {
        guard let s = startedAtMs else { return 0 }
        let end = pausedAtMs ?? ms
        return max(0, end - s - pausedTotalMs)
    }
}

public enum SaccadeAudioCue: String, Codable, Sendable {
    /// The only audio signal of a session: one soft gong when the training time is over.
    case completionGong
}

public enum SaccadeEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case finished
    case audio(SaccadeAudioCue)
}

/// What the screen shows at a given moment.
public struct SaccadeFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    /// Preparation: 3 → 2 → 1. nil otherwise.
    public var countdown: Int?
    /// Training: remaining whole seconds (30 → 0), rounded up.
    public var remainingSeconds: Int?
}

/// Clock-free session engine for both (self-paced) modes: preparation countdown, training timer, end and gong. The presentation layer passes monotonic session ms; the engine never
/// reads a clock. State is always derived from the current active time, never from accumulated intervals.
public struct SaccadeSessionEngine: Sendable {
    public let configuration: SaccadeModeConfiguration
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var lastCountdown: Int?
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [SaccadeAudioCue] = []

    public init(configuration: SaccadeModeConfiguration) { self.configuration = configuration }

    public var preparationMs: Double { configuration.preparationMs }
    public var trainingDurationMs: Double { configuration.trainingDurationMs }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    /// Active training time (excludes preparation and pauses), capped at the training duration.
    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    /// Advances to `ms` and returns what changed. Late frames jump straight to the current state.
    public mutating func tick(atMs ms: Double) -> [SaccadeEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [SaccadeEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted { trainingStarted = true; events.append(.trainingStarted) }
        let training = active - preparationMs
        if training >= trainingDurationMs {
            isFinished = true
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
            return events
        }
        return events
    }

    /// Pure view of the state at `ms` (does not advance the engine).
    public func frame(atMs ms: Double) -> SaccadeFrame {
        if isAborted { return SaccadeFrame(phase: .aborted) }
        if isFinished { return SaccadeFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return SaccadeFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return SaccadeFrame(phase: paused ? .paused : .preparation,
                                countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        let remaining = Int(((trainingDurationMs - training) / 1000).rounded(.up))
        return SaccadeFrame(phase: paused ? .paused : .training, remainingSeconds: remaining)
    }
}

// MARK: Session data

public enum FixationClarityAnswer: String, Codable, Sendable, CaseIterable {
    case yesThroughout
    case mostly
    case partially
    case no
}

public enum SaccadeSymptom: String, Codable, Sendable, CaseIterable {
    case eyeStrain
    case headache
    case dizziness
    case visualDisturbance
}

/// Subjective self-report after a session. Never an objective quality measure.
public struct SaccadeFeedback: Codable, Sendable, Hashable {
    public var fixationClarity: FixationClarityAnswer?
    /// Empty = "Nein" (no symptoms) when `symptomsAnswered` is true.
    public var symptoms: [SaccadeSymptom]
    public var symptomsAnswered: Bool
    public var recordedAt: Date

    public init(fixationClarity: FixationClarityAnswer?, symptoms: [SaccadeSymptom], symptomsAnswered: Bool, recordedAt: Date) {
        self.fixationClarity = fixationClarity
        self.symptoms = symptoms
        self.symptomsAnswered = symptomsAnswered
        self.recordedAt = recordedAt
    }

    public var reportedSymptoms: Bool { !symptoms.isEmpty }
    /// With any reported symptom there is no automatic progression and a safety notice is shown.
    public var allowsProgression: Bool { symptomsAnswered && symptoms.isEmpty }
}

public struct SaccadePause: Codable, Sendable, Hashable {
    public var reason: InterruptionReason
    /// Active time (incl. preparation) at which the pause began.
    public var atActiveMs: Double
    public var startedAtSessionMs: Double
    public var durationMs: Double?

    public init(reason: InterruptionReason, atActiveMs: Double, startedAtSessionMs: Double, durationMs: Double?) {
        self.reason = reason
        self.atActiveMs = atActiveMs
        self.startedAtSessionMs = startedAtSessionMs
        self.durationMs = durationMs
    }
}

/// One highlight phase of the removed paced display variant. Only present in older records; kept read-only.
public struct LegacySaccadeBeat: Codable, Sendable, Hashable {
    public var beat: Int
    public var side: SaccadeSide
    public var plannedActiveMs: Double
    public var plannedSessionMs: Double?
    public var presentation: PresentationTiming?
    public var skipped: Bool
}

/// Timing summary of the removed paced display variant. Only present in older records; kept read-only.
public struct LegacySaccadeTimingSummary: Codable, Sendable, Hashable {
    public var plannedBeats: Int
    public var presentedBeats: Int
    public var skippedBeats: Int
    public var lateMsMedian: Double?
    public var lateMsMax: Double?
    public var beyondOneFrame: Int
    public var callbacksAfterTarget: Int
}

/// Everything a Präzise-Sakkaden session stores (in `SessionRecord.preciseSaccades`). Training parameters, durations,
/// pauses, layout and self-report only — no eye-movement or saccade-quality values.
public struct PreciseSaccadesRecord: Codable, Sendable, Hashable {
    public var modeId: SaccadeMode
    public var configuration: SaccadeModeConfiguration
    public var plannedDurationSeconds: Double
    /// Active training time (preparation and pauses excluded).
    public var activeTrainingMs: Double
    public var pauses: [SaccadePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Older records of the removed paced variant only (stored as "beats" / "timing"); never written by the app.
    public private(set) var legacyBeats: [LegacySaccadeBeat]?
    public private(set) var legacyTiming: LegacySaccadeTimingSummary?
    /// Audio cues issued (expected: exactly one completion gong for a completed session).
    public var audioCues: [SaccadeAudioCue]
    /// Display mode: usable training rect (points) the targets were laid out in.
    public var layoutWidthPoints: Double?
    public var layoutHeightPoints: Double?
    public var targetDiameterPoints: Double?
    public var feedback: SaccadeFeedback?

    public init(configuration: SaccadeModeConfiguration) {
        modeId = configuration.mode
        self.configuration = configuration
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
    }

    private enum CodingKeys: String, CodingKey {
        case modeId, configuration, plannedDurationSeconds, activeTrainingMs, pauses, trainingStartedAtSessionMs
        case trainingEndedAtSessionMs, audioCues, layoutWidthPoints, layoutHeightPoints, targetDiameterPoints, feedback
        case legacyBeats = "beats", legacyTiming = "timing"
    }
}

/// History of the drill, separated by mode. Descriptive lines only (no scores, no rankings, no measured precision).
public enum PreciseSaccadesHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: SaccadeMode
        public let activeSeconds: Double
        /// Sessions of the removed paced pre-release variant only.
        public let legacyBPM: Int?
        public let completed: Bool
        public let feedback: SaccadeFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: SaccadeMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == PreciseSaccades.drillId, let r = s.preciseSaccades, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, activeSeconds: r.activeTrainingMs / 1000,
                         legacyBPM: r.configuration.display?.legacyPacing?.bpm, completed: s.phase == .completed, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }
}
