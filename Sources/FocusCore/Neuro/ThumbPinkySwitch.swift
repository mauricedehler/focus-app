import Foundation

// Neurodrill 11 — Thumb–Pinky Switch (Daumen-Kleinfinger-Wechsel), drill family finger coordination, training area
// "Sensomotorische Kontrolle". Real world only: both fists side by side in front of the chest, palms towards the body;
// position A = left little finger and right thumb out, position B = left thumb and right little finger out; both hands
// switch at the same time, A → B → A → B. Three training levels (30 / 45 / 60 s) are variants, not validated difficulty
// grades, and are never unlocked automatically.
//
// The phone is guide and timer only: without sensors the finger coordination cannot be measured – no switch count, no
// precision value, no score. Stored are level, time frame, pauses and an optional self-report.
//
// Classification (`ThumbPinkyClassification`): primary content bimanual coordination. The drill model requires exactly
// one of the seven attention skills in `primarySkill`; it holds `selectiveAttention` only because the field is mandatory –
// a provisional assignment, not a statement about a training transfer. Mechanisms of bimanual coordination and motor
// learning are well studied; for an improvement of general concentration by exactly this drill there is no sufficient
// direct evidence. No claims on intelligence, memory, hemispheres, corpus callosum, concentration or executive functions.

public enum ThumbPinkySwitch {
    public static let drillId = "neuro_thumb_pinky_switch_001"
    public static let version = 1
    public static let name = "Thumb–Pinky Switch"
    public static let subtitle = "Bimanual Finger Coordination"
    public static let germanName = "Daumen-Kleinfinger-Wechsel"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .fingerCoordination,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .thumbPinkySwitch,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroSupport],
            functionalTarget: "Bimanual coordination: both fists side by side in front of the chest, palms towards the body; "
                + "alternating between left little finger + right thumb out and left thumb + right little finger out, both "
                + "hands switching at the same time (motor selection, motor inhibition of the other fingers, timing, fine "
                + "motor precision, sensorimotor learning).",
            rationale: "Sensorimotor coordination drill. The mechanisms of bimanual coordination and motor learning are well "
                + "studied; there is no sufficient direct evidence that exactly this drill improves general concentration. "
                + "The model requires one attention skill: selective attention is a provisional assignment, not a statement "
                + "about a training transfer. Nothing is measured – no switch count, no precision value. No claims on "
                + "intelligence, memory, hemispheres, the corpus callosum, concentration or executive functions."
        ),
        safety: SafetyMetadata(loadedModalities: [.proprioceptive], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 30,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

/// Professional classification (documentation and tests only; never stored in sessions).
public enum ThumbPinkyClassification {
    public static let trainingArea = NeuroTrainingArea.sensorimotor
    public static let drillFamily = "Finger Coordination"
    public static let scientificClass = "Sensorimotor Coordination Drill"
    public static let primaryContent = "Bimanuelle Koordination"
    public static let secondaryDemands = ["Motorische Bewegungsselektion", "Motorische Inhibition", "Zeitliche Synchronisation",
                                          "Feinmotorische Präzision", "Sensomotorisches Lernen"]
    /// Required by the drill model (`primarySkill`); provisional, no transfer claim.
    public static let provisionalAttentionSkill = AttentionSkill.selectiveAttention
    public static let attentionSkillIsProvisional = true
}

// MARK: Positions

public enum ThumbPinkyFinger: String, Codable, Sendable { case thumb, littleFinger }

/// One of the two finger positions. Index, middle and ring finger stay closed in both.
public enum ThumbPinkyPosition: String, Codable, Sendable, CaseIterable {
    /// Left little finger and right thumb out.
    case a
    /// Left thumb and right little finger out.
    case b

    public var leftExtended: ThumbPinkyFinger { self == .a ? .littleFinger : .thumb }
    public var rightExtended: ThumbPinkyFinger { self == .a ? .thumb : .littleFinger }
    public var other: ThumbPinkyPosition { self == .a ? .b : .a }
}

// MARK: Levels

/// Training variants – not clinically validated difficulty grades; all are always available.
public enum ThumbPinkyLevel: String, Codable, Sendable, CaseIterable {
    case control, coordination, precision

    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }
    public var durationSeconds: Int {
        switch self {
        case .control: 30
        case .coordination: 45
        case .precision: 60
        }
    }
}

public struct ThumbPinkyConfiguration: Codable, Sendable, Hashable {
    public var protocolVersion: Int
    public var level: ThumbPinkyLevel
    public var preparationSeconds: Int
    public var durationSeconds: Int

    public static let currentProtocolVersion = 1

    public init(level: ThumbPinkyLevel) {
        protocolVersion = Self.currentProtocolVersion
        self.level = level
        preparationSeconds = 3
        durationSeconds = level.durationSeconds
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { Double(durationSeconds) * 1000 }
}

// MARK: Session engine

public enum ThumbPinkyAudioCue: String, Codable, Sendable { case completionGong }

public enum ThumbPinkyEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case finished
    case audio(ThumbPinkyAudioCue)
}

public struct ThumbPinkyFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    public var remainingSeconds: Int?
    public var trainingMs: Double
}

/// Clock-free time frame: 3 s preparation, the level's training time, end, exactly one gong. Everything derives from one
/// active time (`PausableTimeline`); a pause stops it, so the training time is never shortened. No movement cue – the
/// user switches in the own rhythm.
public struct ThumbPinkyEngine: Sendable {
    public let configuration: ThumbPinkyConfiguration
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [ThumbPinkyAudioCue] = []
    private var lastCountdown: Int?

    public init(configuration: ThumbPinkyConfiguration) { self.configuration = configuration }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) { if !isFinished && !isAborted { timeline.resume(atMs: ms) } }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(configuration.trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - configuration.preparationMs))
    }

    public mutating func tick(atMs ms: Double) -> [ThumbPinkyEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        let active = timeline.activeMs(atMs: ms)
        if active < configuration.preparationMs {
            let n = Int(((configuration.preparationMs - active) / 1000).rounded(.up))
            guard n != lastCountdown else { return [] }
            lastCountdown = n
            return [.preparationCountdown(n)]
        }
        var events: [ThumbPinkyEngineEvent] = []
        if !trainingStarted {
            trainingStarted = true
            events.append(.trainingStarted)
        }
        if active - configuration.preparationMs >= configuration.trainingDurationMs {
            isFinished = true
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> ThumbPinkyFrame {
        let t = trainingActiveMs(atMs: ms)
        if isAborted { return ThumbPinkyFrame(stage: .aborted, trainingMs: t) }
        if isFinished { return ThumbPinkyFrame(stage: .finished, remainingSeconds: 0, trainingMs: t) }
        guard timeline.startedAtMs != nil else { return ThumbPinkyFrame(stage: .notStarted, trainingMs: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < configuration.preparationMs {
            return ThumbPinkyFrame(stage: paused ? .paused : .preparation,
                                   countdown: Int(((configuration.preparationMs - active) / 1000).rounded(.up)), trainingMs: 0)
        }
        return ThumbPinkyFrame(stage: paused ? .paused : .training,
                               remainingSeconds: Int(((configuration.trainingDurationMs - t) / 1000).rounded(.up)), trainingMs: t)
    }
}

// MARK: Feedback

public enum ThumbPinkyControlAnswer: String, Codable, Sendable, CaseIterable {
    case stillDifficult, increasinglySmooth, veryControlled
}

/// Optional subjective self-report – never a motor performance measurement.
public struct ThumbPinkyFeedback: Codable, Sendable, Hashable {
    public var control: ThumbPinkyControlAnswer
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(control: ThumbPinkyControlAnswer, recordedAt: Date) {
        self.control = control
        self.recordedAt = recordedAt
        isSelfReport = true
    }
}

// MARK: Records

/// Everything a Thumb–Pinky Switch session stores (in `SessionRecord.thumbPinkySwitch`). No switch count, no precision,
/// no score – only level, time frame, pauses, gong and the optional self-report.
public struct ThumbPinkyRecord: Codable, Sendable, Hashable {
    public var level: ThumbPinkyLevel
    public var configuration: ThumbPinkyConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Expected: exactly one completion gong for a completed session, none otherwise.
    public var audioCues: [ThumbPinkyAudioCue]
    public var audioUnavailable: Bool
    public var feedback: ThumbPinkyFeedback?

    public init(configuration: ThumbPinkyConfiguration) {
        level = configuration.level
        self.configuration = configuration
        protocolVersion = configuration.protocolVersion
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
        audioUnavailable = false
    }

    public var pauseDurationMs: Double { pauses.compactMap(\.durationMs).reduce(0, +) }

    /// Comparable only with the same key: drill, version, level, protocol version and the configuration.
    public var comparabilityKey: String {
        var key = "\(ThumbPinkySwitch.drillId)|v\(ThumbPinkySwitch.version)|\(level.rawValue)|p\(protocolVersion)"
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

public enum ThumbPinkyHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let level: ThumbPinkyLevel
        public let activeSeconds: Double
        public let completed: Bool
        public let comparabilityKey: String
        public let feedback: ThumbPinkyFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], level: ThumbPinkyLevel) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == ThumbPinkySwitch.drillId, let r = s.thumbPinkySwitch, r.level == level else { return nil }
            return Entry(id: s.id, date: s.createdAt, level: r.level, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ level: ThumbPinkyLevel) -> String { "Level \(String(format: "%02d", level.number)) – \(ThumbPinkyTexts.levelName(level))" }

    /// "30 Sekunden · Selbstgesteuert".
    public static func summary(_ e: Entry) -> String { "\(Int(e.activeSeconds.rounded())) Sekunden · Selbstgesteuert" }

    public static func feedbackNote(_ e: Entry) -> String? {
        e.feedback.map { "Selbsteinschätzung: \(ThumbPinkyTexts.name($0.control))" }
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.level == e.level }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
