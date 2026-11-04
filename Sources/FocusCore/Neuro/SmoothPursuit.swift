import Foundation

// Neurodrill 06 — Unendlicher Daumen-Kreis (Infinity Thumb Pursuit), training family smooth pursuit. Two equal modes:
// - Display mode: landscape, one green dot moves along a lying figure eight (Lissajous 1:2, 40 s / 6 ≈ 6.67 s per full eight); the user
//   follows it with the eyes. Its position is computed directly from the active training time.
// - Real-world mode: the user draws a slow lying eight in the air with the own thumb and follows it with the eyes; the app
//   only provides the time frame (silent – no audio guide asset exists yet).
//
// Smooth Pursuit 2.0 (`PursuitVariant`): four variants under the same drill id – 01 Infinity Tracking (the original
// display eight, unchanged), 02 Variable Speed Tracking (45 s, oval, speed changes gradually between slow and moderate),
// 03 Directional Tracking (45 s, a smooth Lissajous path with gentle direction changes – no jumps between target
// positions, so it stays a pursuit task) and 04 Real-World Pursuit (60 s, a slowly moved thumb or object, self-paced; the
// successor of the original real-world mode under the same mode id). Every target position is still computed from the
// active training time only.
//
// Scientific limit: eye movements are not measured – no pursuit gain, no catch-up saccades, no measure of sustained
// attention, no brain-area activation, no DMN reduction, no effect on digital eye strain, no medical efficacy.

public enum SmoothPursuit {
    public static let drillId = "neuro-infinity-thumb"
    public static let version = 1
    public static let name = "Unendlicher Daumen-Kreis"
    public static let englishName = "Infinity Thumb Pursuit"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .oculomotorControl,
        primarySkill: .sustainedAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .smoothPursuit,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Continuous visual tracking of a smoothly moving target (smooth pursuit) and keeping the visual "
                + "task binding over 40 s.",
            rationale: "Neuro-athletic practice drill. Eye movements are not measured (no pursuit gain, no catch-up saccades); "
                + "no effect on general sustained attention, brain-area activation, the DMN, digital eye strain or any "
                + "medical outcome is claimed."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 40,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Modes and configuration

public enum PursuitMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

/// Real-world audio. V1: only `silent` exists – a guide is offered only once a checked audio asset is part of the app.
public enum PursuitAudio: String, Codable, Sendable, CaseIterable {
    case silent
    case guided
}

/// Geometry of the figure eight in the usable landscape training rect (safe areas excluded). Amplitudes are fractions of
/// the rect's width / height, capped in points (no unlimited growth on tablets) and reduced so the whole target always
/// stays inside the rect. Documented, versioned configuration.
public struct PursuitGeometry: Codable, Sendable, Hashable {
    public var version: Int
    public var amplitudeXFraction: Double
    public var amplitudeYFraction: Double
    public var maxAmplitudeXPoints: Double
    public var maxAmplitudeYPoints: Double
    /// Free space between the target's edge and the rect's edge.
    public var edgeMarginPoints: Double

    public init(version: Int = 1, amplitudeXFraction: Double = 0.35, amplitudeYFraction: Double = 0.22,
                maxAmplitudeXPoints: Double = 320, maxAmplitudeYPoints: Double = 200, edgeMarginPoints: Double = 8) {
        self.version = version
        self.amplitudeXFraction = amplitudeXFraction
        self.amplitudeYFraction = amplitudeYFraction
        self.maxAmplitudeXPoints = maxAmplitudeXPoints
        self.maxAmplitudeYPoints = maxAmplitudeYPoints
        self.edgeMarginPoints = edgeMarginPoints
    }
}

public struct PursuitDisplayConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    /// One full lying eight (both loops). Configuration v2: 40 s / 6 ≈ 6.67 s (v1 was 8 s), so the 40 s end exactly
    /// after six full eights, back in the centre.
    public var cycleSeconds: Double
    public var targetDiameterPoints: Double
    public var coreDiameterPoints: Double
    public var targetColorHex: String
    public var coreColorHex: String
    public var geometry: PursuitGeometry
    /// Path of the target. nil = the original lying eight (stored configurations of the original mode have no key).
    public var path: PursuitPath?
    /// Requested display-link rate (the real rate depends on the device and is observed, not guaranteed).
    public var preferredFramesPerSecond: Int
    public var orientation: SaccadeOrientation

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10,
                cycleSeconds: Double = 40.0 / 6.0, targetDiameterPoints: Double = 24, coreDiameterPoints: Double = 4,
                targetColorHex: String = "#77DD77", coreColorHex: String = "#0B1A0E", geometry: PursuitGeometry = .init(),
                preferredFramesPerSecond: Int = 120, orientation: SaccadeOrientation = .landscape, path: PursuitPath? = nil) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.cycleSeconds = cycleSeconds
        self.targetDiameterPoints = targetDiameterPoints
        self.coreDiameterPoints = coreDiameterPoints
        self.targetColorHex = targetColorHex
        self.coreColorHex = coreColorHex
        self.geometry = geometry
        self.preferredFramesPerSecond = preferredFramesPerSecond
        self.orientation = orientation
        self.path = path
    }

    public var pathKind: PursuitPath { path ?? .infinity }
    public var cycleMs: Double { cycleSeconds * 1000 }
    public var plannedCycles: Int { PursuitCycles.completed(trainingDurationSeconds * 1000, cycleMs: cycleMs) }
}

/// Counts full eights. Tolerant of floating point: 40 000 ms / (40 000 / 6) ms is exactly six, never 5.999….
public enum PursuitCycles {
    public static func completed(_ trainingMs: Double, cycleMs: Double) -> Int {
        guard trainingMs.isFinite, cycleMs > 0 else { return 0 }
        return Int((max(0, trainingMs) / cycleMs + 1e-9).rounded(.down))
    }
}

public struct PursuitRealWorldConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var audio: PursuitAudio
    /// What the eyes follow. nil = the original protocol (own thumb drawing a lying eight, 40 s).
    public var target: PursuitRealWorldTarget?

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10,
                audio: PursuitAudio = .silent, target: PursuitRealWorldTarget? = nil) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.audio = audio
        self.target = target
    }
}

public enum PursuitRealWorldTarget: String, Codable, Sendable, CaseIterable {
    /// Real-World Pursuit: a slowly moved thumb or object, any smooth path, self-paced.
    case thumbOrObject = "thumb-or-object"
}

// MARK: Variants (Smooth Pursuit 2.0)

/// Path of the display target. All paths are smooth and computed from the active training time.
public enum PursuitPath: String, Codable, Sendable, CaseIterable {
    /// Lying eight (Lissajous 1:2), constant phase speed – the original.
    case infinity
    /// Oval; the phase speed changes gradually (sine) between slow and moderate – no jump in speed.
    case variableSpeedOval = "variable-speed-oval"
    /// Lissajous 2:3 (x = sin 2φ, y = sin 3φ): continuous closed path with gentle direction changes – no jump in position,
    /// no standstill, no cusp.
    case smoothDirectional = "smooth-directional"

    /// Variable speed: relative speed 1 ± depth (0.5 … 1.5 of the mean speed), one full speed wave per period.
    public static let speedModulationDepth = 0.5
    public static let speedModulationPeriodSeconds = 15.0
    /// Directional: phase offset of the vertical component. 0 keeps the speed above zero everywhere (≈ 0.4 × mean) and
    /// starts in the centre; π/4 or 3π/4 would make both velocity components vanish together – a cusp where the target
    /// stops and reverses by 180°.
    public static let directionalPhaseOffset = 0.0
}

/// The four variants of the module (training overview). Infinity Tracking and Real-World Pursuit keep the mode ids of
/// the original modes ("display" / "real-world"), so their instructions, history and adaptive keys continue.
public enum PursuitVariant: String, Codable, Sendable, CaseIterable {
    case infinity
    case variableSpeed = "variable-speed"
    case directional
    case realWorld = "real-world"

    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }
    public var mode: PursuitMode { self == .realWorld ? .realWorld : .display }

    /// Key of the instructions and the adaptive navigation (the two original modes keep theirs).
    public var modeKey: String {
        switch self {
        case .infinity: PursuitMode.display.rawValue
        case .realWorld: PursuitMode.realWorld.rawValue
        case .variableSpeed, .directional: rawValue
        }
    }

    public static func of(modeKey key: String) -> PursuitVariant? { allCases.first { $0.modeKey == key } }

    public var configuration: PursuitModeConfiguration {
        switch self {
        case .infinity: .display(PursuitDisplayConfiguration())
        case .variableSpeed: .display(PursuitDisplayConfiguration(trainingDurationSeconds: 45, cycleSeconds: 7.5, path: .variableSpeedOval))
        case .directional: .display(PursuitDisplayConfiguration(trainingDurationSeconds: 45, cycleSeconds: 15, path: .smoothDirectional))
        case .realWorld: .realWorld(PursuitRealWorldConfiguration(trainingDurationSeconds: 60, target: .thumbOrObject))
        }
    }
}

public enum PursuitModeConfiguration: Codable, Sendable, Hashable {
    case display(PursuitDisplayConfiguration)
    case realWorld(PursuitRealWorldConfiguration)

    public var mode: PursuitMode {
        switch self {
        case .display: .display
        case .realWorld: .realWorld
        }
    }

    public var trainingDurationMs: Double {
        switch self {
        case .display(let c): c.trainingDurationSeconds * 1000
        case .realWorld(let c): c.trainingDurationSeconds * 1000
        }
    }

    public var preparationMs: Double {
        switch self {
        case .display(let c): Double(c.preparationSeconds) * 1000
        case .realWorld(let c): Double(c.preparationSeconds) * 1000
        }
    }

    public var relaxationSeconds: Int {
        switch self {
        case .display(let c): c.relaxationSeconds
        case .realWorld(let c): c.relaxationSeconds
        }
    }

    public var display: PursuitDisplayConfiguration? {
        if case .display(let c) = self { return c }
        return nil
    }

    /// Variant of a (stored) configuration: the original display eight → Infinity Tracking, every real-world
    /// configuration → Real-World Pursuit (also the original 40 s thumb eight).
    public var variant: PursuitVariant {
        switch self {
        case .realWorld: .realWorld
        case .display(let c):
            switch c.pathKind {
            case .infinity: .infinity
            case .variableSpeedOval: .variableSpeed
            case .smoothDirectional: .directional
            }
        }
    }
}

// MARK: Trajectory

/// The figure eight laid out in a concrete rect (points). Pure and testable without UI.
public struct PursuitTrajectory: Sendable, Hashable {
    public let width: Double
    public let height: Double
    public let centerX: Double
    public let centerY: Double
    /// Horizontal and vertical amplitude in points (A, B).
    public let amplitudeX: Double
    public let amplitudeY: Double
    public let cycleMs: Double
    public let path: PursuitPath
    public let trainingDurationMs: Double

    /// nil if the rect cannot hold the target at all.
    public init?(width: Double, height: Double, configuration c: PursuitDisplayConfiguration) {
        let radius = c.targetDiameterPoints / 2
        let maxX = width / 2 - radius - c.geometry.edgeMarginPoints
        let maxY = height / 2 - radius - c.geometry.edgeMarginPoints
        guard width > 0, height > 0, maxX > 0, maxY > 0, c.cycleSeconds > 0 else { return nil }
        self.width = width
        self.height = height
        centerX = width / 2
        centerY = height / 2
        amplitudeX = min(width * c.geometry.amplitudeXFraction, c.geometry.maxAmplitudeXPoints, maxX)
        amplitudeY = min(height * c.geometry.amplitudeYFraction, c.geometry.maxAmplitudeYPoints, maxY)
        cycleMs = c.cycleMs
        path = c.pathKind
        trainingDurationMs = c.trainingDurationSeconds * 1000
    }

    /// Phase (radians) at active training time `t` (ms). Constant speed 2π·t/T for the eight and the directional path;
    /// the variable-speed oval integrates the speed 2π/T·(1 + m·sin(2π·t/P)):
    /// phase = 2π·t/T + m·P/T·(1 − cos(2π·t/P)) – continuous with a continuous speed (no jump).
    public func phase(atTrainingMs t: Double) -> Double {
        let time = t.isFinite ? max(0, t) : 0
        let base = 2 * Double.pi * time / cycleMs
        guard path == .variableSpeedOval else { return base }
        let m = PursuitPath.speedModulationDepth, p = PursuitPath.speedModulationPeriodSeconds * 1000
        return base + m * p / cycleMs * (1 - cos(2 * Double.pi * time / p))
    }

    /// Position (points, origin top left) at active training time `t` (ms):
    /// eight: x = A·sin(φ), y = B·sin(2φ) (t = 0, T/2, T … → centre) · oval: x = A·sin(φ), y = −B·cos(φ) (starts at the top)
    /// · directional: x = A·sin(2φ), y = B·sin(3φ) (starts in the centre).
    public func position(atTrainingMs t: Double) -> (x: Double, y: Double) {
        let phase = phase(atTrainingMs: t)
        switch path {
        case .infinity: return (centerX + amplitudeX * sin(phase), centerY + amplitudeY * sin(2 * phase))
        case .variableSpeedOval: return (centerX + amplitudeX * sin(phase), centerY - amplitudeY * cos(phase))
        case .smoothDirectional:
            return (centerX + amplitudeX * sin(2 * phase), centerY + amplitudeY * sin(3 * phase + PursuitPath.directionalPhaseOffset))
        }
    }

    /// Completed full cycles of the path after `t` ms (from the phase, so also exact for the variable speed).
    public func completedCycles(atTrainingMs t: Double) -> Int {
        guard path == .variableSpeedOval else { return PursuitCycles.completed(t, cycleMs: cycleMs) }
        return Int((phase(atTrainingMs: t) / (2 * Double.pi) + 1e-9).rounded(.down))
    }
}

// MARK: Session timing engine

public enum PursuitAudioCue: String, Codable, Sendable {
    case completionGong
}

public enum PursuitEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case finished
    case audio(PursuitAudioCue)
}

public struct PursuitFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    public var countdown: Int?
    public var remainingSeconds: Int?
    /// Active training time (0…duration): the single source of the target position, progress bar and end.
    public var trainingMs: Double
}

/// Clock-free time frame of both modes: 3 s preparation, 40 s active training, end, one gong. Countdown, target
/// position, progress, end and gong all derive from the same active time (`PausableTimeline`) – no second clock.
public struct PursuitSessionEngine: Sendable {
    public let preparationMs: Double
    public let trainingDurationMs: Double
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var audioCues: [PursuitAudioCue] = []
    /// Active training time of the last checkpoint (see `checkpoint(atMs:)`).
    public private(set) var lastCheckpointMs = 0.0
    /// Autosave interval of the running training (active time). A process end loses at most this much.
    public static let checkpointIntervalMs = 5_000.0

    public init(configuration: PursuitModeConfiguration) {
        preparationMs = configuration.preparationMs
        trainingDurationMs = configuration.trainingDurationMs
    }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    public mutating func tick(atMs ms: Double) -> [PursuitEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [PursuitEngineEvent] = []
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
        if active - preparationMs >= trainingDurationMs {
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
        guard t < trainingDurationMs else { return nil }
        let step = (t / Self.checkpointIntervalMs + 1e-9).rounded(.down) * Self.checkpointIntervalMs
        guard step > lastCheckpointMs else { return nil }
        lastCheckpointMs = step
        return step
    }

    public func frame(atMs ms: Double) -> PursuitFrame {
        let training = trainingActiveMs(atMs: ms)
        if isAborted { return PursuitFrame(phase: .aborted, trainingMs: training) }
        if isFinished { return PursuitFrame(phase: .finished, remainingSeconds: 0, trainingMs: training) }
        guard timeline.startedAtMs != nil else { return PursuitFrame(phase: .notStarted, trainingMs: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return PursuitFrame(phase: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)),
                                trainingMs: 0)
        }
        return PursuitFrame(phase: paused ? .paused : .training,
                            remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)), trainingMs: training)
    }
}

// MARK: Rendering diagnostics (summary only – no per-frame data in the session)

/// Observed display-link behaviour of one session: frame intervals (target timestamps), late callbacks, variability.
/// Descriptive diagnostics, never a performance value.
public struct PursuitRenderingStats: Codable, Sendable, Hashable {
    public var preferredFramesPerSecond: Int
    public var frames: Int
    /// Callback ran after its own target timestamp.
    public var lateCallbacks: Int
    /// Interval longer than 1.5 × the median interval (a frame was dropped).
    public var longIntervals: Int
    public var medianIntervalMs: Double?
    public var p95IntervalMs: Double?
    public var maxIntervalMs: Double?
    public var intervalSDMs: Double?
    public var observedRateHz: Double? { medianIntervalMs.map { 1000 / $0 } }

    public init(preferredFramesPerSecond: Int, intervalsMs: [Double], lateCallbacks: Int) {
        self.preferredFramesPerSecond = preferredFramesPerSecond
        let valid = intervalsMs.filter { $0.isFinite && $0 > 0 }
        frames = valid.count
        self.lateCallbacks = lateCallbacks
        medianIntervalMs = Statistics.median(valid)
        p95IntervalMs = Statistics.percentile(valid, 0.95)
        maxIntervalMs = valid.max()
        intervalSDMs = valid.count >= 2 ? Statistics.standardDeviation(valid) : nil
        longIntervals = medianIntervalMs.map { m in valid.filter { $0 > 1.5 * m }.count } ?? 0
    }
}

/// Collects frame intervals during the training (pauses excluded: the first frame after a resume starts a new interval).
public struct PursuitFrameRecorder: Sendable {
    public private(set) var intervalsMs: [Double] = []
    public private(set) var lateCallbacks = 0
    private var lastTargetMs: Double?

    public init() {}

    public mutating func record(targetMs: Double, callbackMs: Double) {
        if let last = lastTargetMs, targetMs > last { intervalsMs.append(targetMs - last) }
        lastTargetMs = targetMs
        if callbackMs > targetMs { lateCallbacks += 1 }
    }

    /// Call on pause: the gap across the pause is no frame interval.
    public mutating func breakSequence() { lastTargetMs = nil }

    public func stats(preferredFramesPerSecond: Int) -> PursuitRenderingStats {
        PursuitRenderingStats(preferredFramesPerSecond: preferredFramesPerSecond, intervalsMs: intervalsMs, lateCallbacks: lateCallbacks)
    }
}

// MARK: Feedback

public enum PursuitTrackingAnswer: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partly, difficult
}

public enum PursuitComplaint: String, Codable, Sendable, CaseIterable {
    case eyeFatigue, blurredVision, headache, dizziness, otherComplaints
}

/// Optional self-report. Unanswered questions stay nil – never stored as 0.
public struct PursuitFeedback: Codable, Sendable, Hashable {
    public var tracking: PursuitTrackingAnswer?
    /// 0…10, nil = not answered.
    public var eyeStrain: Int?
    /// Empty with `complaintsAnswered` = "Keine".
    public var complaints: [PursuitComplaint]
    public var complaintsAnswered: Bool
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(tracking: PursuitTrackingAnswer?, eyeStrain: Int?, complaints: [PursuitComplaint], complaintsAnswered: Bool,
                recordedAt: Date) {
        self.tracking = tracking
        self.eyeStrain = eyeStrain.map { min(10, max(0, $0)) }
        self.complaints = complaints
        self.complaintsAnswered = complaintsAnswered
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var reportedComplaints: Bool { !complaints.isEmpty }
}

// MARK: Records

public struct PursuitDisplayData: Codable, Sendable, Hashable {
    public var cycleMs: Double
    public var plannedCycles: Int
    /// Active training time up to the last frame actually drawn (the presented progress of the eight).
    public var presentedTrainingMs: Double
    /// Full eights actually presented.
    public var presentedCycles: Int
    public var rectWidthPoints: Double?
    public var rectHeightPoints: Double?
    public var amplitudeXPoints: Double?
    public var amplitudeYPoints: Double?
    public var rendering: PursuitRenderingStats?

    public init(configuration c: PursuitDisplayConfiguration, trajectory: PursuitTrajectory?) {
        cycleMs = c.cycleMs
        plannedCycles = c.plannedCycles
        presentedTrainingMs = 0
        presentedCycles = 0
        rectWidthPoints = trajectory?.width
        rectHeightPoints = trajectory?.height
        amplitudeXPoints = trajectory?.amplitudeX
        amplitudeYPoints = trajectory?.amplitudeY
    }
}

/// Everything a Unendlicher-Daumen-Kreis session stores (in `SessionRecord.smoothPursuit`). No eye or thumb measurement.
public struct PursuitRecord: Codable, Sendable, Hashable {
    public var modeId: PursuitMode
    public var configuration: PursuitModeConfiguration
    public var configurationVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audioCues: [PursuitAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: PursuitFeedback?
    /// Display mode only.
    public var display: PursuitDisplayData?

    /// 2: cycle 8 s → 40 s / 6 (six eights instead of five). Older sessions keep their stored version.
    public static let currentConfigurationVersion = 2

    public init(configuration: PursuitModeConfiguration, trajectory: PursuitTrajectory? = nil) {
        modeId = configuration.mode
        self.configuration = configuration
        configurationVersion = Self.currentConfigurationVersion
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
        if let d = configuration.display { display = PursuitDisplayData(configuration: d, trajectory: trajectory) }
    }

    /// Comparable only with the same key: drill, version, mode, configuration version and the full configuration
    /// (cycle duration, geometry, training duration, audio).
    public var comparabilityKey: String {
        var key = "\(SmoothPursuit.drillId)|v\(SmoothPursuit.version)|\(modeId.rawValue)|c\(configurationVersion)"
        if let data = try? FocusJSON.encoder().encode(configuration) {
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

public enum PursuitHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: PursuitMode
        public let variant: PursuitVariant
        public let activeSeconds: Double
        public let completed: Bool
        public let presentedCycles: Int?
        public let comparabilityKey: String
        public let feedback: PursuitFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: PursuitMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == SmoothPursuit.drillId, let r = s.smoothPursuit, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, variant: r.configuration.variant, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, presentedCycles: r.display?.presentedCycles,
                         comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    /// Sessions of one variant (stored sessions of the original modes belong to Infinity Tracking / Real-World Pursuit).
    public static func entries(_ sessions: [SessionRecord], variant: PursuitVariant) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == SmoothPursuit.drillId, let r = s.smoothPursuit, r.configuration.variant == variant else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, variant: r.configuration.variant, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, presentedCycles: r.display?.presentedCycles,
                         comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(variant: PursuitVariant) -> String {
        String(format: "%02d ", variant.number) + PursuitTexts.variantName(variant)
    }

    public static func title(_ mode: PursuitMode) -> String {
        mode == .display ? "Unendlicher Daumen-Kreis – Display" : "Unendlicher Daumen-Kreis – Realität"
    }

    /// "40 Sekunden · 6 vollständige Achten dargestellt" / "40 Sekunden · Selbstgesteuert".
    public static func summary(_ e: Entry) -> String {
        let duration = "\(Int(e.activeSeconds.rounded())) Sekunden"
        if e.mode == .display, let n = e.presentedCycles {
            let unit: (String, String) = switch e.variant {
            case .variableSpeed: ("vollständige Runde", "vollständige Runden")
            case .directional: ("vollständiger Bahndurchlauf", "vollständige Bahndurchläufe")
            case .infinity, .realWorld: ("vollständige Acht", "vollständige Achten")
            }
            return "\(duration) · \(n) \(n == 1 ? unit.0 : unit.1) dargestellt"
        }
        return duration + " · Selbstgesteuert"
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}

// MARK: Texts (German UI copy)

public enum PursuitTexts {
    public static let displayTitle = "Display-Modus"
    public static let realWorldTitle = "Realitätsmodus"
    public static let displaySubtitle = "Display-Training"
    public static let realWorldSubtitle = "Realitäts-Training"
    /// New wording (mode cards / introduction).
    public static let displayDescription = "Folge einem grünen Punkt, der eine liegende Acht auf dem Bildschirm zeichnet, möglichst fließend mit den Augen."
    public static let realWorldDescription = "Zeichne mit deinem Daumen langsam eine liegende Acht in die Luft und folge ihm mit den Augen."
    public static let introDescription = "Eine Übung zur kontinuierlichen visuellen Zielverfolgung (Smooth Pursuit): Du folgst einem langsam bewegten Ziel möglichst fließend mit den Augen."
    public static let introNote = "Die App misst keine Augenbewegungen. Im Display-Modus wird nur gespeichert, wie lange die Bahn dargestellt wurde; im Realitätsmodus nur die Übungszeit."

    /// Spec, verbatim.
    public static let displaySteps = [
        "Halte dein Smartphone bequem vor dein Gesicht.",
        "Fixiere den grünen Punkt.",
        "Folge seiner Bewegung möglichst fließend mit den Augen.",
        "Halte deinen Kopf möglichst ruhig und entspannt.",
        "Blinzle bei Bedarf ganz normal.",
        "Bewege dich nur so weit, wie es angenehm bleibt.",
        "Bei Schwindel, Doppelbildern oder anderen Beschwerden die Übung beenden.",
    ]
    /// Spec, verbatim.
    public static let realWorldSteps = [
        "Setze dich aufrecht und entspannt hin.",
        "Halte einen Arm bequem vor dein Gesicht.",
        "Richte den Daumen nach oben.",
        "Fixiere einen Punkt auf dem Daumennagel.",
        "Zeichne langsam eine liegende Acht in die Luft.",
        "Folge deinem Daumen möglichst fließend mit den Augen.",
        "Halte deinen Kopf möglichst ruhig und entspannt.",
        "Wähle einen angenehmen Bewegungsumfang.",
        "Bei Beschwerden sofort beenden.",
    ]
    /// New wording: the arm need not be fully extended (spec requirement).
    public static let armNote = "Der Arm muss nicht vollständig durchgestreckt sein."

    /// Safety notice: the spec's own safety steps plus the shared notices of all neurodrills.
    public static var displaySafetyItems: [String] {
        [displaySteps[3], displaySteps[5], displaySteps[6], NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]
    }
    public static var realWorldSafetyItems: [String] {
        [realWorldSteps[6], realWorldSteps[7], realWorldSteps[8], NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]
    }

    /// Cool-down: title new, text spec verbatim.
    public static let coolDownTitle = "Entspanne deinen Blick"
    public static let coolDownText = """
        Lass deinen Arm sinken und richte deinen Blick entspannt geradeaus.

        Blinzle einige Male und entspanne dich.
        """

    /// Feedback (spec).
    public static let trackingQuestion = "Wie gut konntest du dem Ziel folgen?"
    public static let strainQuestion = "Wie anstrengend war die Übung für deine Augen?"
    public static let complaintsQuestion = "Hast du Beschwerden bemerkt?"
    public static let noComplaints = "Keine"

    /// Seconds for display, German decimal comma, at most one decimal: 8 → "8", 6.667 → "6,7".
    public static func seconds(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
    }

    public static func name(_ a: PursuitTrackingAnswer) -> String {
        switch a {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partly: "Teilweise"
        case .difficult: "Schwierig"
        }
    }

    public static func name(_ c: PursuitComplaint) -> String {
        switch c {
        case .eyeFatigue: "Augenmüdigkeit"
        case .blurredVision: "Unscharfes Sehen"
        case .headache: "Kopfschmerzen"
        case .dizziness: "Schwindel"
        case .otherComplaints: "Andere Beschwerden"
        }
    }

    public static let complaintNotice = "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden fachlich abklären."
    public static let displayNoMeasurement = "Gespeichert wird, wie lange die Bahn dargestellt wurde. Deine Augenbewegungen werden nicht gemessen."
    public static let realWorldNoMeasurement = "Die App misst weder Augen- noch Daumenbewegungen. Gespeichert werden die Übungszeit und deine Rückmeldung."
    public static let silentNote = "Ohne Ton: keine Ansagen, kein Takt – nur ein sanfter Gong am Ende. Eine Audioführung ist noch nicht verfügbar."

    public static var allUserFacing: [String] {
        [displayTitle, realWorldTitle, displaySubtitle, realWorldSubtitle, displayDescription, realWorldDescription, introDescription,
         introNote, armNote, coolDownTitle, coolDownText, trackingQuestion, strainQuestion, complaintsQuestion, noComplaints,
         complaintNotice, displayNoMeasurement, realWorldNoMeasurement, silentNote] + displaySteps + realWorldSteps
    }
}
