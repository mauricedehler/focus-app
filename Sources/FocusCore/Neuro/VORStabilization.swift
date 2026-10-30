import Foundation

// Neurodrill 07 — Blickstabilisation (VOR Gaze Stabilization), a VOR-×1-like gaze stabilisation task. The head moves
// slowly, the target stays still: 15 s horizontal (left / right), then 15 s vertical (nodding). Two equal modes:
// - Display mode: the phone stands still on a stable holder at eye level; a green anchor (24 pt, 4 pt dark core) sits
//   exactly in the screen centre and never moves.
// - Real-world mode: the own thumb, held still in front of the face, is the target.
// Not to be confused with Neurodrill 05 (VOR cancellation: head and target move together).
//
// Optional audio (guided, 60 BPM): left / right accented stereo cues (horizontal) and two pitches (vertical) – an
// orientation aid only, no obligation to follow it. Default: self-paced (no beat, a short phase-change tone only).
//
// Scientific limit: no camera, no eye tracking, no head measurement (a phone standing still does not measure the head),
// no VOR gain, no neural score, no claim about concentration, brain areas or any medical effect.

public enum GazeStabilization {
    public static let drillId = "neuro-vor-stabilization"
    public static let version = 1
    public static let name = "Blickstabilisation"
    public static let englishName = "VOR Gaze Stabilization"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .vestibuloOcularCoordination,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .vorGazeStabilization,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Keeping the gaze on a stationary target during slow active head movement (VOR-×1-like "
                + "gaze stabilisation), horizontal then vertical, and keeping the visual task binding over 30 s.",
            rationale: "Neuro-athletic practice drill. Neither the VOR, its gain, eye or head movements nor any neural "
                + "measure is recorded. No effect on general concentration, vigilance, brain-area activation or any "
                + "medical outcome is claimed; it is no diagnosis and no treatment of vestibular disorders."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual, .vestibular, .proprioceptive],
                               stopCriteria: SafetyStopCriterion.allCases, neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 30,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Modes, audio, protocol

public enum GazeStabMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

/// Self-paced (default): no beat, only a short tone at the phase change. Guided: 60 BPM orientation cues.
public enum GazeStabAudioMode: String, Codable, Sendable, CaseIterable {
    case selfPaced = "self-paced"
    case guided
}

/// Movement direction of the head in a training phase (the target never moves).
public enum GazeStabPhase: String, Codable, Sendable, CaseIterable {
    case horizontal
    case vertical
}

/// V1 product protocol (not a clinical dose): 3 s preparation, 15 s horizontal, 15 s vertical, optional 15 s cool-down.
public struct GazeStabProtocol: Codable, Sendable, Hashable {
    public var version: Int
    public var preparationSeconds: Int
    /// Duration of each of the two phases (horizontal, then vertical).
    public var phaseSeconds: Int
    public var relaxationSeconds: Int
    /// The optional "Gleich vertikal." hint starts this many seconds before the phase change.
    public var preAnnouncementSeconds: Int
    /// The "Jetzt langsam nicken." hint stays visible this long after the phase change.
    public var phaseHintSeconds: Double
    /// Guided mode only.
    public var guidedBeatsPerMinute: Int

    public static let currentVersion = 1

    public init(version: Int = GazeStabProtocol.currentVersion, preparationSeconds: Int = 3, phaseSeconds: Int = 15,
                relaxationSeconds: Int = 15, preAnnouncementSeconds: Int = 2, phaseHintSeconds: Double = 2.5,
                guidedBeatsPerMinute: Int = 60) {
        self.version = version
        self.preparationSeconds = preparationSeconds
        self.phaseSeconds = phaseSeconds
        self.relaxationSeconds = relaxationSeconds
        self.preAnnouncementSeconds = preAnnouncementSeconds
        self.phaseHintSeconds = phaseHintSeconds
        self.guidedBeatsPerMinute = guidedBeatsPerMinute
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var phaseMs: Double { Double(phaseSeconds) * 1000 }
    public var trainingDurationMs: Double { 2 * phaseMs }
    public var beatIntervalMs: Double { 60_000 / Double(max(1, guidedBeatsPerMinute)) }

    /// Phase at active training time `t` (ms): horizontal for 0 ≤ t < 15 s, vertical from 15 s on.
    public func phase(atTrainingMs t: Double) -> GazeStabPhase { t < phaseMs ? .horizontal : .vertical }
}

/// Display anchor: 24 pt #77DD77 circle with a 4 pt dark core, exactly in the screen centre, portrait. Never animated.
public struct GazeStabAnchor: Codable, Sendable, Hashable {
    public var diameterPoints: Double
    public var coreDiameterPoints: Double
    public var colorHex: String
    public var coreColorHex: String
    public var backgroundHex: String
    public var orientation: SaccadeOrientation

    public init(diameterPoints: Double = 24, coreDiameterPoints: Double = 4, colorHex: String = "#77DD77",
                coreColorHex: String = "#0B1A0E", backgroundHex: String = "#000000", orientation: SaccadeOrientation = .portrait) {
        self.diameterPoints = diameterPoints
        self.coreDiameterPoints = coreDiameterPoints
        self.colorHex = colorHex
        self.coreColorHex = coreColorHex
        self.backgroundHex = backgroundHex
        self.orientation = orientation
    }

    /// Centre of the anchor in a screen of `width` × `height` points: the exact centre, independent of time.
    public func center(width: Double, height: Double) -> (x: Double, y: Double) { (width / 2, height / 2) }
}

public struct GazeStabConfiguration: Codable, Sendable, Hashable {
    public var mode: GazeStabMode
    public var audio: GazeStabAudioMode
    public var protocolConfiguration: GazeStabProtocol
    /// Display mode only.
    public var anchor: GazeStabAnchor?

    public init(mode: GazeStabMode, audio: GazeStabAudioMode = .selfPaced, protocolConfiguration: GazeStabProtocol = .init()) {
        self.mode = mode
        self.audio = audio
        self.protocolConfiguration = protocolConfiguration
        anchor = mode == .display ? GazeStabAnchor() : nil
    }
}

// MARK: Audio cue plan (deterministic, derived from the configuration)

public enum GazeStabAudioCue: String, Codable, Sendable, CaseIterable {
    /// Guided, horizontal: accented on the left / right channel.
    case left, right
    /// Guided, vertical: higher pitch (up) and lower pitch (down), centred.
    case up, down
    /// Self-paced: one short soft tone at the phase change.
    case phaseChange
    case completionGong
}

public struct GazeStabScheduledCue: Codable, Sendable, Hashable {
    public var atTrainingMs: Double
    public var cue: GazeStabAudioCue
}

public enum GazeStabCuePlan {
    /// Cues during the training (the completion gong is not part of the plan – it is issued once at the end).
    /// Guided: one cue per beat for 0 ≤ t < 30 s; each phase starts with its first side / pitch (left, up).
    /// Self-paced: only the phase-change tone at 15 s.
    public static func cues(_ c: GazeStabConfiguration) -> [GazeStabScheduledCue] {
        let p = c.protocolConfiguration
        switch c.audio {
        case .selfPaced:
            return [GazeStabScheduledCue(atTrainingMs: p.phaseMs, cue: .phaseChange)]
        case .guided:
            var cues: [GazeStabScheduledCue] = []
            var k = 0
            while true {
                let t = Double(k) * p.beatIntervalMs
                guard t < p.trainingDurationMs - 1e-6 else { break }
                let phase = p.phase(atTrainingMs: t)
                let phaseStart = phase == .horizontal ? 0 : p.phaseMs
                let index = Int(((t - phaseStart) / p.beatIntervalMs + 1e-9).rounded(.down))
                let cue: GazeStabAudioCue = phase == .horizontal ? (index % 2 == 0 ? .left : .right) : (index % 2 == 0 ? .up : .down)
                cues.append(GazeStabScheduledCue(atTrainingMs: t, cue: cue))
                k += 1
            }
            return cues
        }
    }
}

// MARK: Session timing engine

public enum GazeStabEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    /// Optional hint before the phase change ("Gleich vertikal.").
    case preAnnouncement
    case phaseChanged(GazeStabPhase)
    case finished
    case audio(GazeStabAudioCue)
}

public struct GazeStabFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    public var remainingSeconds: Int?
    /// Active training time (0…30 s): the single source of the phase, the hints, progress, end and every cue.
    public var trainingMs: Double
    public var phase: GazeStabPhase
    public var showsPreAnnouncement: Bool
    public var showsPhaseHint: Bool
}

/// Clock-free time frame of both modes. Countdown, phase, hints, cues, end and gong all derive from the same active time
/// (`PausableTimeline`) – no second phase clock, no audio timer. Pauses stop the active time, so nothing drifts and no cue
/// falls into a pause. A cue that is more than `lateCueToleranceMs` overdue (e.g. after a frame stall) is skipped instead
/// of being played late; every cue is issued at most once.
public struct GazeStabSessionEngine: Sendable {
    public let configuration: GazeStabConfiguration
    public let plan: [GazeStabScheduledCue]
    public static let lateCueToleranceMs = 150.0
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var preAnnounced = false
    public private(set) var phaseChanged = false
    public private(set) var nextCueIndex = 0
    public private(set) var issuedCues = 0
    public private(set) var skippedLateCues = 0
    public private(set) var audioCues: [GazeStabAudioCue] = []

    public init(configuration: GazeStabConfiguration) {
        self.configuration = configuration
        plan = GazeStabCuePlan.cues(configuration)
    }

    private var p: GazeStabProtocol { configuration.protocolConfiguration }
    public var trainingDurationMs: Double { p.trainingDurationMs }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(p.trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - p.preparationMs))
    }

    public mutating func tick(atMs ms: Double) -> [GazeStabEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [GazeStabEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < p.preparationMs {
            let n = Int(((p.preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        let t = min(p.trainingDurationMs, active - p.preparationMs)
        if !preAnnounced, t >= p.phaseMs - Double(p.preAnnouncementSeconds) * 1000, t < p.phaseMs {
            preAnnounced = true
            events.append(.preAnnouncement)
        }
        if !phaseChanged, t >= p.phaseMs {
            phaseChanged = true
            preAnnounced = true
            events.append(.phaseChanged(.vertical))
        }
        while nextCueIndex < plan.count, plan[nextCueIndex].atTrainingMs <= t, plan[nextCueIndex].atTrainingMs < p.trainingDurationMs {
            let cue = plan[nextCueIndex]
            nextCueIndex += 1
            if t - cue.atTrainingMs > Self.lateCueToleranceMs {
                skippedLateCues += 1
            } else {
                issuedCues += 1
                events.append(.audio(cue.cue))
            }
        }
        if active - p.preparationMs >= p.trainingDurationMs {
            isFinished = true
            nextCueIndex = plan.count
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> GazeStabFrame {
        let t = trainingActiveMs(atMs: ms)
        let phase = p.phase(atTrainingMs: t)
        let pre = t >= p.phaseMs - Double(p.preAnnouncementSeconds) * 1000 && t < p.phaseMs
        let hint = t >= p.phaseMs && t < p.phaseMs + p.phaseHintSeconds * 1000
        if isAborted {
            return GazeStabFrame(stage: .aborted, trainingMs: t, phase: phase, showsPreAnnouncement: false, showsPhaseHint: false)
        }
        if isFinished {
            return GazeStabFrame(stage: .finished, remainingSeconds: 0, trainingMs: t, phase: phase, showsPreAnnouncement: false,
                                 showsPhaseHint: false)
        }
        guard timeline.startedAtMs != nil else {
            return GazeStabFrame(stage: .notStarted, trainingMs: 0, phase: .horizontal, showsPreAnnouncement: false, showsPhaseHint: false)
        }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < p.preparationMs {
            return GazeStabFrame(stage: paused ? .paused : .preparation, countdown: Int(((p.preparationMs - active) / 1000).rounded(.up)),
                                 trainingMs: 0, phase: .horizontal, showsPreAnnouncement: false, showsPhaseHint: false)
        }
        return GazeStabFrame(stage: paused ? .paused : .training,
                             remainingSeconds: Int(((p.trainingDurationMs - t) / 1000).rounded(.up)), trainingMs: t, phase: phase,
                             showsPreAnnouncement: pre, showsPhaseHint: hint)
    }
}

// MARK: Cool-down (15 s, three calm parts, not part of the training time)

public enum GazeStabCoolDownPart: Int, Codable, Sendable, CaseIterable {
    case stopMovement = 0, restingGaze, relaxShoulders

    /// Part at `elapsedMs` of the cool-down: 0–5 s, 5–10 s, 10–15 s.
    public static func at(elapsedMs: Double, durationMs: Double = 15_000) -> GazeStabCoolDownPart {
        let third = durationMs / 3
        if elapsedMs < third { return .stopMovement }
        if elapsedMs < 2 * third { return .restingGaze }
        return .relaxShoulders
    }
}

// MARK: Feedback

public enum GazeStabClarity: String, Codable, Sendable, CaseIterable {
    case clearThroughout, mostlyClear, sometimesBlurred, oftenBlurred
}

public enum GazeStabTolerance: String, Codable, Sendable, CaseIterable {
    case slightlyUnpleasant, dizziness, nausea, otherComplaints
}

/// Optional self-report. Unanswered questions stay nil – never stored as 0.
public struct GazeStabFeedback: Codable, Sendable, Hashable {
    public var clarity: GazeStabClarity?
    /// Empty with `toleranceAnswered` = "Ohne Beschwerden".
    public var complaints: [GazeStabTolerance]
    public var toleranceAnswered: Bool
    /// 0…10, nil = not answered.
    public var exertion: Int?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(clarity: GazeStabClarity?, complaints: [GazeStabTolerance], toleranceAnswered: Bool, exertion: Int?, recordedAt: Date) {
        self.clarity = clarity
        self.complaints = complaints
        self.toleranceAnswered = toleranceAnswered || !complaints.isEmpty
        self.exertion = exertion.map { min(10, max(0, $0)) }
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var reportedComplaints: Bool { !complaints.isEmpty }
}

// MARK: Records

/// What the audio actually did (counts only, no per-cue log). Nothing is measured.
public struct GazeStabAudioSummary: Codable, Sendable, Hashable {
    public var mode: GazeStabAudioMode
    public var plannedCues: Int
    public var issuedCues: Int
    public var skippedLateCues: Int
    /// Audio output could not be used (interruption, no route, engine error); the session ran silently.
    public var outputUnavailable: Bool

    public init(mode: GazeStabAudioMode, plannedCues: Int) {
        self.mode = mode
        self.plannedCues = plannedCues
        issuedCues = 0
        skippedLateCues = 0
        outputUnavailable = false
    }
}

/// Everything a Blickstabilisation session stores (in `SessionRecord.gazeStabilization`). No head, eye or VOR values.
public struct GazeStabRecord: Codable, Sendable, Hashable {
    public var modeId: GazeStabMode
    public var configuration: GazeStabConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audio: GazeStabAudioSummary
    /// Expected: exactly one completion gong for a completed session, none otherwise.
    public var audioCues: [GazeStabAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: GazeStabFeedback?

    public init(configuration: GazeStabConfiguration) {
        modeId = configuration.mode
        self.configuration = configuration
        protocolVersion = configuration.protocolConfiguration.version
        plannedDurationSeconds = configuration.protocolConfiguration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audio = GazeStabAudioSummary(mode: configuration.audio, plannedCues: GazeStabCuePlan.cues(configuration).count)
        audioCues = []
    }

    /// Active time per phase, derived from the active training time (the phases follow it strictly).
    public var horizontalActiveMs: Double { min(activeTrainingMs, configuration.protocolConfiguration.phaseMs) }
    public var verticalActiveMs: Double { max(0, activeTrainingMs - configuration.protocolConfiguration.phaseMs) }

    /// Comparable only with the same key: drill, version, mode, protocol version and the full configuration
    /// (protocol, audio mode, anchor).
    public var comparabilityKey: String {
        var key = "\(GazeStabilization.drillId)|v\(GazeStabilization.version)|\(modeId.rawValue)|p\(protocolVersion)"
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

public enum GazeStabHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: GazeStabMode
        public let audio: GazeStabAudioMode
        public let activeSeconds: Double
        public let completed: Bool
        public let comparabilityKey: String
        public let feedback: GazeStabFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: GazeStabMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == GazeStabilization.drillId, let r = s.gazeStabilization, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, audio: r.configuration.audio,
                         activeSeconds: r.activeTrainingMs / 1000, completed: s.phase == .completed,
                         comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: GazeStabMode) -> String {
        mode == .display ? "Blickstabilisation – Display" : "Blickstabilisation – Realität"
    }

    /// "30 Sekunden · Selbstgesteuert" / "30 Sekunden · Geführt, 60 BPM".
    public static func summary(_ e: Entry) -> String {
        "\(Int(e.activeSeconds.rounded())) Sekunden · \(GazeStabTexts.audioName(e.audio))"
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.mode == e.mode }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}

// MARK: Cue sounds (synthesized, no asset)

/// Sound design of the orientation cues: short soft sine tones (10 ms attack, exponential release, peak ≈ −16 dBFS).
/// left / right: the same 440 Hz tone, accented on one channel (the other at 20 %); up / down: two pitches (587 Hz /
/// 392 Hz), equal on both channels, so they stay distinguishable on a mono output; phaseChange: a soft rising two-note tone.
public enum GazeStabCueSound {
    public static let accentGain: Float = 0.2

    /// Frequency of a single-tone cue (Hz); nil for the two-note phase change and the gong.
    public static func frequency(_ cue: GazeStabAudioCue) -> Double? {
        switch cue {
        case .left, .right: 440
        case .up: 587.3
        case .down: 392
        case .phaseChange, .completionGong: nil
        }
    }

    /// Left / right channel samples (−1…1); nil for the gong (it has its own player).
    public static func samples(_ cue: GazeStabAudioCue, sampleRate: Double = 44_100) -> (left: [Float], right: [Float])? {
        switch cue {
        case .left: let t = tone(440, ms: 110, sampleRate: sampleRate); return (t, t.map { $0 * accentGain })
        case .right: let t = tone(440, ms: 110, sampleRate: sampleRate); return (t.map { $0 * accentGain }, t)
        case .up: let t = tone(587.3, ms: 110, sampleRate: sampleRate); return (t, t)
        case .down: let t = tone(392, ms: 110, sampleRate: sampleRate); return (t, t)
        case .phaseChange:
            let t = tone(392, ms: 120, sampleRate: sampleRate) + [Float](repeating: 0, count: Int(sampleRate * 0.04))
                + tone(523.3, ms: 160, sampleRate: sampleRate)
            return (t, t)
        case .completionGong: return nil
        }
    }

    public static func tone(_ freq: Double, ms: Double, sampleRate: Double) -> [Float] {
        let n = Int(sampleRate * ms / 1000)
        return (0..<n).map { i in
            let t = Double(i) / sampleRate
            let attack = min(1, t / 0.010)
            let release = exp(-t / (ms / 1000 / 3))
            return Float(0.16 * attack * release * sin(2 * .pi * freq * t))
        }
    }
}
