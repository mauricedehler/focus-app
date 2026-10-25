import Foundation

// Neurodrill 05 — VOR-Unterdrückung (VOR cancellation). The user fixates a target that moves together with the head:
// head, trunk and target turn slowly together, seated, self-paced. Two equal modes with separate data and history:
// - Display mode: a static green dot in the centre of the phone; phone, head and trunk move together. Core Motion
//   records the DEVICE motion (rotation about the vertical axis in the room).
// - Real-world mode: the user fixates the own thumbnail; head, trunk and hands move together. The phone does not move
//   and nothing is measured – the app only provides the time frame.
//
// Scientific limit: the app does not measure the VOR, eye movements, cerebellar function or "neural stability" and cannot
// show that the VOR was actually suppressed. Display metrics describe the phone's motion only. No effect on general
// concentration or cognitive inhibition is claimed; no diagnosis, no score.

public enum VORCancellation {
    public static let drillId = "neuro-vor-cancellation"
    public static let version = 1
    public static let name = "VOR-Unterdrückung"
    public static let englishName = "VOR Cancellation"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .vestibuloOcularCoordination,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .vorCancellation,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Vestibulo-ocular coordination while head and gaze target move together: visual fixation, "
                + "vestibular processing, sensorimotor coordination and goal-directed binding of attention to the target.",
            rationale: "Neuro-athletic practice drill. Neither the VOR, eye movements, cerebellar function nor any neural "
                + "measure is recorded; the display mode only records the device motion. It cannot be shown that the VOR "
                + "was suppressed. No effect on general concentration or cognitive inhibition is claimed."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual, .vestibular, .proprioceptive],
                               stopCriteria: SafetyStopCriterion.allCases, neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 40,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Modes and configuration

public enum VORMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

/// Core Motion capture settings (versioned; part of the comparability key).
public struct VORMotionConfiguration: Codable, Sendable, Hashable {
    public var version: Int
    /// Requested rate; the real rate depends on the device and is derived from the sample timestamps.
    public var targetSampleRateHz: Double
    /// `CMAttitudeReferenceFrame` used (gravity-referenced; yaw origin arbitrary, not needed).
    public var referenceFrame: String
    /// Hard cap per session (40 s × 50 Hz ≈ 2 000; headroom for faster delivery). Further samples are counted, not stored.
    public var maxStoredSamples: Int

    public init(version: Int = 1, targetSampleRateHz: Double = 50, referenceFrame: String = "xArbitraryZVertical",
                maxStoredSamples: Int = 3_000) {
        self.version = version
        self.targetSampleRateHz = targetSampleRateHz
        self.referenceFrame = referenceFrame
        self.maxStoredSamples = maxStoredSamples
    }

    public var nominalIntervalMs: Double { 1000 / targetSampleRateHz }
}

/// Signal processing and event rules (versioned analytics). Technical V1 defaults to describe the recording – not
/// performance norms, not medical thresholds.
public struct VORAnalysisConfiguration: Codable, Sendable, Hashable {
    public var version: Int
    /// Time constant of the first-order low-pass filter: alpha = dt / (tau + dt), dt from the real timestamps.
    public var filterTauMs: Double
    /// Interval between two consecutive samples (same recording segment) from which it counts as a sensor gap.
    public var gapThresholdMs: Double
    /// Filtered |ω| from which the device counts as rotating ("aktive Rotation").
    public var activeRotationDegPerSec: Double
    /// Direction change hysteresis: the opposite direction must exceed this speed …
    public var directionThresholdDegPerSec: Double
    /// … continuously for at least this long (prevents counting jitter or a pause at the turning point).
    public var directionMinDurationMs: Double
    /// Filtered angular acceleration from which a change counts as abrupt.
    public var abruptAccelerationDegPerSec2: Double
    /// Minimum distance between two abrupt events (one jerk is counted once).
    public var abruptRefractoryMs: Double
    /// Data quality: minimum share of the expected samples and longest acceptable single gap.
    public var minimumCoverage: Double
    public var maximumGapMs: Double

    public init(version: Int = 1, filterTauMs: Double = 100, gapThresholdMs: Double = 100, activeRotationDegPerSec: Double = 10,
                directionThresholdDegPerSec: Double = 8, directionMinDurationMs: Double = 150,
                abruptAccelerationDegPerSec2: Double = 400, abruptRefractoryMs: Double = 500,
                minimumCoverage: Double = 0.8, maximumGapMs: Double = 1_000) {
        self.version = version
        self.filterTauMs = filterTauMs
        self.gapThresholdMs = gapThresholdMs
        self.activeRotationDegPerSec = activeRotationDegPerSec
        self.directionThresholdDegPerSec = directionThresholdDegPerSec
        self.directionMinDurationMs = directionMinDurationMs
        self.abruptAccelerationDegPerSec2 = abruptAccelerationDegPerSec2
        self.abruptRefractoryMs = abruptRefractoryMs
        self.minimumCoverage = minimumCoverage
        self.maximumGapMs = maximumGapMs
    }
}

public struct VORDisplayConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var targetDiameterPoints: Double
    public var targetColorHex: String
    public var motion: VORMotionConfiguration
    public var analysis: VORAnalysisConfiguration

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10,
                targetDiameterPoints: Double = 24, targetColorHex: String = "#77DD77",
                motion: VORMotionConfiguration = .init(), analysis: VORAnalysisConfiguration = .init()) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.targetDiameterPoints = targetDiameterPoints
        self.targetColorHex = targetColorHex
        self.motion = motion
        self.analysis = analysis
    }
}

/// Real-world mode: only the time frame. No measurement.
public struct VORRealWorldConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
    }
}

public enum VORModeConfiguration: Codable, Sendable, Hashable {
    case display(VORDisplayConfiguration)
    case realWorld(VORRealWorldConfiguration)

    public var mode: VORMode {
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

    public var display: VORDisplayConfiguration? {
        if case .display(let c) = self { return c }
        return nil
    }
}

/// The static fixation target: exact centre of the usable training rect. Never moved, never animated.
public enum VORFixationLayout {
    public static func center(width: Double, height: Double) -> (x: Double, y: Double) { (width / 2, height / 2) }
}

// MARK: Session timing engine

public enum VORAudioCue: String, Codable, Sendable {
    /// The only audio signal: one soft gong when the active training time is over.
    case completionGong
}

public enum VOREngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case finished
    case audio(VORAudioCue)
}

public struct VORFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    public var countdown: Int?
    public var remainingSeconds: Int?
}

/// Clock-free time frame of both modes: 3 s preparation, 40 s active training, end, the single gong. The presentation
/// layer passes monotonic session ms. Pauses never count (`PausableTimeline`).
public struct VORSessionEngine: Sendable {
    public let preparationMs: Double
    public let trainingDurationMs: Double
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var audioCues: [VORAudioCue] = []

    public init(configuration: VORModeConfiguration) {
        preparationMs = configuration.preparationMs
        trainingDurationMs = configuration.trainingDurationMs
    }

    public var isTraining: Bool { trainingStarted && !isFinished && !isAborted && !timeline.isPaused }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    /// Active training time (preparation excluded) at session time `ms`, clamped to 0…duration.
    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    public mutating func tick(atMs ms: Double) -> [VOREngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [VOREngineEvent] = []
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

    public func frame(atMs ms: Double) -> VORFrame {
        if isAborted { return VORFrame(phase: .aborted) }
        if isFinished { return VORFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return VORFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return VORFrame(phase: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        return VORFrame(phase: paused ? .paused : .training, remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)))
    }
}

// MARK: Motion math

public struct VORVector: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public var length: Double { (x * x + y * y + z * z).squareRoot() }
    public var isFinite: Bool { x.isFinite && y.isFinite && z.isFinite }
    public func dot(_ o: VORVector) -> Double { x * o.x + y * o.y + z * o.z }
}

/// Coordinate conventions (Apple Core Motion): device frame x to the right, y to the top of the screen, z out of the
/// screen; `rotationRate` in rad/s, right-handed about these axes; `gravity` in g, pointing towards the earth.
///
/// Rotation about the room's vertical axis = projection of the rotation vector onto the "up" direction
/// (−gravity, normalised). Positive = counter-clockwise seen from above = turning to the LEFT; negative = to the right.
/// This holds for any device orientation (upright, tilted, flat), so `rotationRate.z` alone is never used.
public enum VORMotionMath {
    /// Minimum gravity magnitude (g) for a usable direction (protects against zero vectors / sensor faults).
    public static let minimumGravity = 0.2

    /// Vertical angular velocity in rad/s, or nil if the inputs are invalid.
    public static func verticalAngularVelocity(rotationRate w: VORVector, gravity g: VORVector) -> Double? {
        guard w.isFinite, g.isFinite else { return nil }
        let len = g.length
        guard len >= minimumGravity else { return nil }
        let up = VORVector(-g.x / len, -g.y / len, -g.z / len)
        let v = w.dot(up)
        return v.isFinite ? v : nil
    }

    public static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}

// MARK: Samples and recording

/// One raw Core Motion sample, already converted to session ms (from `CMLogItem.timestamp`).
public struct VORRawMotion: Sendable, Hashable {
    public var sensorSessionMs: Double
    public var rotationRate: VORVector
    public var gravity: VORVector
    public var userAcceleration: VORVector

    public init(sensorSessionMs: Double, rotationRate: VORVector, gravity: VORVector, userAcceleration: VORVector) {
        self.sensorSessionMs = sensorSessionMs
        self.rotationRate = rotationRate
        self.gravity = gravity
        self.userAcceleration = userAcceleration
    }
}

/// A stored, valid sample. Encoded compactly as one number array:
/// [sensorSessionMs, activeTrainingMs, segment, ωx, ωy, ωz, gx, gy, gz, ax, ay, az, vertical rad/s].
public struct VORMotionSample: Codable, Sendable, Hashable {
    public var sensorSessionMs: Double
    /// Active training time at the sample (pauses excluded).
    public var activeTrainingMs: Double
    /// Recording segment (a new one starts at training start and after every resume; no interval spans a pause).
    public var segment: Int
    public var rotationRate: VORVector
    public var gravity: VORVector
    public var userAcceleration: VORVector
    public var verticalRadPerSec: Double

    public init(sensorSessionMs: Double, activeTrainingMs: Double, segment: Int, rotationRate: VORVector, gravity: VORVector,
                userAcceleration: VORVector, verticalRadPerSec: Double) {
        self.sensorSessionMs = sensorSessionMs
        self.activeTrainingMs = activeTrainingMs
        self.segment = segment
        self.rotationRate = rotationRate
        self.gravity = gravity
        self.userAcceleration = userAcceleration
        self.verticalRadPerSec = verticalRadPerSec
    }

    public var verticalDegPerSec: Double { VORMotionMath.degrees(verticalRadPerSec) }

    public init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        func next() throws -> Double { try c.decode(Double.self) }
        sensorSessionMs = try next()
        activeTrainingMs = try next()
        segment = Int(try next())
        rotationRate = VORVector(try next(), try next(), try next())
        gravity = VORVector(try next(), try next(), try next())
        userAcceleration = VORVector(try next(), try next(), try next())
        verticalRadPerSec = try next()
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        func r(_ v: Double, _ places: Double = 10_000) -> Double { (v * places).rounded() / places }
        for v in [r(sensorSessionMs, 1000), r(activeTrainingMs, 1000), Double(segment), r(rotationRate.x), r(rotationRate.y),
                  r(rotationRate.z), r(gravity.x), r(gravity.y), r(gravity.z), r(userAcceleration.x), r(userAcceleration.y),
                  r(userAcceleration.z), r(verticalRadPerSec, 100_000)] {
            try c.encode(v)
        }
    }
}

public enum VORSampleRejection: String, Codable, Sendable, CaseIterable {
    /// Not in the active training (preparation, pause, after the end) or from a stopped earlier recording.
    case notRecording
    /// NaN / infinite values or a gravity vector too short for a direction.
    case invalidValues
    /// Timestamp not after the previous sample (duplicate / out of order).
    case nonMonotonicTimestamp
    /// Storage cap reached.
    case capacity
}

/// Availability of device motion for a display session.
public enum VORSensorStatus: String, Codable, Sendable {
    case available
    /// `isDeviceMotionAvailable` false (e.g. simulator): guided exercise without motion data.
    case unavailable
    /// Core Motion reported an error during the session.
    case failed
}

/// Accepts samples for one session only (generation token), only while the training is active, and never stores
/// invalid or out-of-order values. Pure; the UI layer feeds it from `CMMotionManager`.
public struct VORMotionRecorder: Sendable {
    public let configuration: VORMotionConfiguration
    /// Token of the current recording; a callback of an earlier recording (other session / before a pause) carries an
    /// older token and is rejected.
    public private(set) var generation = 0
    public private(set) var isRecording = false
    public private(set) var segment = -1
    public private(set) var samples: [VORMotionSample] = []
    public private(set) var rejected: [VORSampleRejection: Int] = [:]
    private var lastSensorMs: Double?

    public init(configuration: VORMotionConfiguration) { self.configuration = configuration }

    /// Starts a new segment (training start or resume) and returns its generation token.
    @discardableResult
    public mutating func begin() -> Int {
        generation += 1
        segment += 1
        isRecording = true
        return generation
    }

    /// Stops accepting samples (pause, end, abort). Later callbacks with this token are rejected.
    public mutating func stop() {
        isRecording = false
        generation += 1
    }

    /// `activeTrainingMs`: active training time at the sample's timestamp (nil outside the training).
    @discardableResult
    public mutating func ingest(_ raw: VORRawMotion, generation token: Int, activeTrainingMs: Double?) -> VORSampleRejection? {
        func reject(_ r: VORSampleRejection) -> VORSampleRejection { rejected[r, default: 0] += 1; return r }
        guard isRecording, token == generation, let active = activeTrainingMs else { return reject(.notRecording) }
        guard raw.sensorSessionMs.isFinite, raw.userAcceleration.isFinite,
              let vertical = VORMotionMath.verticalAngularVelocity(rotationRate: raw.rotationRate, gravity: raw.gravity)
        else { return reject(.invalidValues) }
        if let last = lastSensorMs, raw.sensorSessionMs <= last { return reject(.nonMonotonicTimestamp) }
        guard samples.count < configuration.maxStoredSamples else { return reject(.capacity) }
        lastSensorMs = raw.sensorSessionMs
        samples.append(VORMotionSample(sensorSessionMs: raw.sensorSessionMs, activeTrainingMs: active, segment: segment,
                                       rotationRate: raw.rotationRate, gravity: raw.gravity, userAcceleration: raw.userAcceleration,
                                       verticalRadPerSec: vertical))
        return nil
    }

    public var rejectedCount: Int { rejected.values.reduce(0, +) }
}

// MARK: Analysis

public enum VORDataQuality: String, Codable, Sendable {
    /// Enough valid samples without long interruptions: metrics are shown.
    case reliable
    /// Too few samples or a long interruption: metrics are not shown as reliable.
    case insufficient
    /// No device motion (sensor unavailable or failed, or real-world mode).
    case unavailable
}

public struct VORMotionEvent: Codable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable {
        /// The established rotation direction changed (hysteresis + minimum duration).
        case directionChange
        /// Filtered angular acceleration above the abrupt threshold.
        case abruptChange
        /// Interval between two samples of one segment above the gap threshold.
        case sensorGap
    }
    public var kind: Kind
    public var activeTrainingMs: Double
    /// Direction change: new direction (+1 left, −1 right). Abrupt: acceleration °/s². Gap: length ms.
    public var value: Double
}

/// Device-motion metrics of one display session. They describe the PHONE's motion only.
public struct VORMotionMetrics: Codable, Sendable, Hashable {
    public var analysisVersion: Int
    public var quality: VORDataQuality
    public var validSamples: Int
    public var expectedSamples: Int
    /// validSamples / expected samples at the target rate (0…1).
    public var coverage: Double
    public var medianIntervalMs: Double?
    public var observedRateHz: Double?
    public var gapCount: Int
    public var longestGapMs: Double
    /// Time-weighted mean of |filtered vertical angular velocity| (°/s).
    public var meanAbsoluteDegPerSec: Double?
    public var peakAbsoluteDegPerSec: Double?
    public var medianAbsoluteDegPerSec: Double?
    public var p90AbsoluteDegPerSec: Double?
    /// Share of the recorded time with |ω| ≥ the active-rotation threshold.
    public var activeRotationShare: Double?
    public var directionChanges: Int
    public var abruptEvents: Int
    public var events: [VORMotionEvent]

    public var isReliable: Bool { quality == .reliable }
}

/// Deterministic analysis of the stored samples: time-constant low-pass filter (real dt), gap detection, direction
/// changes with hysteresis and minimum duration, abrupt changes with refractory period, distribution, data quality.
/// Same raw data → same result. A normal direction change, slow movement or a short standstill is never an error.
public enum VORMotionAnalyzer {
    /// Filtered vertical angular velocity (°/s) per sample. The filter restarts at every segment start and after a gap.
    public static func filtered(_ samples: [VORMotionSample], configuration c: VORAnalysisConfiguration) -> [Double] {
        var out: [Double] = []
        out.reserveCapacity(samples.count)
        var previous: VORMotionSample?
        var y = 0.0
        for s in samples {
            let x = s.verticalDegPerSec
            if let p = previous, p.segment == s.segment, s.sensorSessionMs - p.sensorSessionMs <= c.gapThresholdMs {
                let dt = s.sensorSessionMs - p.sensorSessionMs
                let alpha = dt / (c.filterTauMs + dt)
                y += alpha * (x - y)
            } else {
                y = x
            }
            out.append(y)
            previous = s
        }
        return out
    }

    public static func analyze(_ samples: [VORMotionSample], activeTrainingMs: Double, sensor: VORSensorStatus,
                               motion: VORMotionConfiguration, configuration c: VORAnalysisConfiguration) -> VORMotionMetrics {
        let expected = Int((activeTrainingMs / 1000 * motion.targetSampleRateHz).rounded())
        var m = VORMotionMetrics(analysisVersion: c.version, quality: .unavailable, validSamples: samples.count,
                                 expectedSamples: expected, coverage: expected > 0 ? min(1, Double(samples.count) / Double(expected)) : 0,
                                 gapCount: 0, longestGapMs: 0, directionChanges: 0, abruptEvents: 0, events: [])
        guard sensor == .available, !samples.isEmpty else { return m }
        let f = filtered(samples, configuration: c)
        var intervals: [Double] = []
        var weighted = 0.0, totalTime = 0.0, activeTime = 0.0
        var direction = 0, candidate = 0
        var candidateSince: Double?
        var lastAbrupt = -Double.infinity
        for i in samples.indices {
            let s = samples[i]
            let speed = abs(f[i])
            m.peakAbsoluteDegPerSec = max(m.peakAbsoluteDegPerSec ?? 0, speed)
            guard i > 0, samples[i - 1].segment == s.segment else {
                // First sample of a segment: direction tracking continues, nothing spans the pause.
                candidate = 0; candidateSince = nil
                continue
            }
            let dt = s.sensorSessionMs - samples[i - 1].sensorSessionMs
            if dt > c.gapThresholdMs {
                m.gapCount += 1
                m.longestGapMs = max(m.longestGapMs, dt)
                m.events.append(VORMotionEvent(kind: .sensorGap, activeTrainingMs: s.activeTrainingMs, value: dt))
                candidate = 0; candidateSince = nil
                continue
            }
            intervals.append(dt)
            let mid = (abs(f[i]) + abs(f[i - 1])) / 2
            weighted += mid * dt
            totalTime += dt
            if mid >= c.activeRotationDegPerSec { activeTime += dt }
            // Direction with hysteresis: a new direction counts once it lasted `directionMinDurationMs` above threshold.
            let sign = f[i] > c.directionThresholdDegPerSec ? 1 : (f[i] < -c.directionThresholdDegPerSec ? -1 : 0)
            if sign == 0 || sign == direction {
                // Below the threshold (slow movement, standstill at the turning point) or same direction: no candidate.
                candidate = 0; candidateSince = nil
            } else {
                if candidate != sign { candidate = sign; candidateSince = samples[i - 1].sensorSessionMs }
                if let since = candidateSince, s.sensorSessionMs - since >= c.directionMinDurationMs {
                    if direction != 0 {
                        m.directionChanges += 1
                        m.events.append(VORMotionEvent(kind: .directionChange, activeTrainingMs: s.activeTrainingMs, value: Double(sign)))
                    }
                    direction = sign
                    candidate = 0; candidateSince = nil
                }
            }
            // Abrupt change: filtered angular acceleration, counted once per refractory window.
            let accel = abs(f[i] - f[i - 1]) / (dt / 1000)
            if accel >= c.abruptAccelerationDegPerSec2, s.sensorSessionMs - lastAbrupt >= c.abruptRefractoryMs {
                m.abruptEvents += 1
                lastAbrupt = s.sensorSessionMs
                m.events.append(VORMotionEvent(kind: .abruptChange, activeTrainingMs: s.activeTrainingMs, value: accel))
            }
        }
        if totalTime > 0 {
            m.meanAbsoluteDegPerSec = weighted / totalTime
            m.activeRotationShare = activeTime / totalTime
        }
        let speeds = f.map(abs)
        m.medianAbsoluteDegPerSec = Statistics.median(speeds)
        m.p90AbsoluteDegPerSec = Statistics.percentile(speeds, 0.9)
        m.medianIntervalMs = Statistics.median(intervals)
        m.observedRateHz = m.medianIntervalMs.map { 1000 / $0 }
        m.quality = m.coverage >= c.minimumCoverage && m.longestGapMs <= c.maximumGapMs ? .reliable : .insufficient
        if m.quality != .reliable {
            // Not shown as values: no zeros or partial numbers pretend to be real motion values.
            m.meanAbsoluteDegPerSec = nil; m.peakAbsoluteDegPerSec = nil; m.medianAbsoluteDegPerSec = nil
            m.p90AbsoluteDegPerSec = nil; m.activeRotationShare = nil
        }
        return m
    }
}

// MARK: Feedback

public enum VORGazeAnswer: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partly, difficult
}

public enum VORTolerance: String, Codable, Sendable, CaseIterable {
    case slightlyUncomfortable, dizziness, nausea, otherComplaints
}

/// Subjective self-report. Never an objective measure.
public struct VORFeedback: Codable, Sendable, Hashable {
    public var gaze: VORGazeAnswer?
    /// Empty with `toleranceAnswered` = "Ohne Beschwerden".
    public var complaints: [VORTolerance]
    public var toleranceAnswered: Bool
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(gaze: VORGazeAnswer?, complaints: [VORTolerance], toleranceAnswered: Bool, recordedAt: Date) {
        self.gaze = gaze
        self.complaints = complaints
        self.toleranceAnswered = toleranceAnswered
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var reportedComplaints: Bool { !complaints.isEmpty }
}

// MARK: Records

/// Display-mode motion data: sensor status, raw samples (capped), rejections and the analysis snapshot (recomputable).
public struct VORDisplayMotionData: Codable, Sendable, Hashable {
    public var sensor: VORSensorStatus
    public var sensorError: String?
    public var samples: [VORMotionSample]
    public var rejected: [String: Int]
    public var metrics: VORMotionMetrics?

    public init(sensor: VORSensorStatus) {
        self.sensor = sensor
        samples = []
        rejected = [:]
    }
}

/// Everything a VOR-Unterdrückung session stores (in `SessionRecord.vorCancellation`). Real world: time frame only.
public struct VORCancellationRecord: Codable, Sendable, Hashable {
    public var modeId: VORMode
    public var configuration: VORModeConfiguration
    public var plannedDurationSeconds: Double
    /// Active training time (preparation, pauses and cool-down excluded).
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audioCues: [VORAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: VORFeedback?
    /// Display mode only.
    public var motion: VORDisplayMotionData?

    public init(configuration: VORModeConfiguration, sensor: VORSensorStatus? = nil) {
        modeId = configuration.mode
        self.configuration = configuration
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
        if configuration.mode == .display { motion = VORDisplayMotionData(sensor: sensor ?? .unavailable) }
    }

    /// Comparable only with the same key: drill, version, mode, sensor availability and the full configuration
    /// (motion config incl. sampling, analysis/filter version and parameters).
    public var comparabilityKey: String {
        var key = "\(VORCancellation.drillId)|v\(VORCancellation.version)|\(modeId.rawValue)"
        if let m = motion { key += "|sensor:\(m.sensor == .available ? "yes" : "no")" }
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

    /// Recomputes the analysis from the stored raw samples (authoritative).
    public func recomputedMetrics() -> VORMotionMetrics? {
        guard let m = motion, let c = configuration.display else { return nil }
        return VORMotionAnalyzer.analyze(m.samples, activeTrainingMs: activeTrainingMs, sensor: m.sensor, motion: c.motion,
                                         configuration: c.analysis)
    }
}

// MARK: History

public enum VORHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: VORMode
        public let activeSeconds: Double
        public let completed: Bool
        public let motionRecorded: Bool
        public let comparabilityKey: String
        public let feedback: VORFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: VORMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == VORCancellation.drillId, let r = s.vorCancellation, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, motionRecorded: r.motion?.metrics?.isReliable == true,
                         comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: VORMode) -> String {
        mode == .display ? "VOR-Unterdrückung – Display" : "VOR-Unterdrückung – Realität"
    }

    /// "40 Sekunden · Gerätebewegung erfasst" / "… · Bewegungsdaten nicht verfügbar" / "… · Selbstgesteuert".
    public static func summary(_ e: Entry) -> String {
        let duration = "\(Int(e.activeSeconds.rounded())) Sekunden"
        switch e.mode {
        case .display: return duration + (e.motionRecorded ? " · Gerätebewegung erfasst" : " · Bewegungsdaten nicht verfügbar")
        case .realWorld: return duration + " · Selbstgesteuert"
        }
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
