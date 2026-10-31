import Foundation

// Neurodrill 08 — Zungen-Kreis (Tongue Circles), training family orofacial sensorimotor control, classification
// experimental / neuro support. One real-world mode with three variants (Quick Reset 40 s, Neural Warm-up 60 s,
// Cognitive Control 45 s): the tongue tip draws slow circles in the oral vestibule (between teeth and lips / cheeks),
// clockwise, then counter-clockwise; two variants add a fixation of a stationary point in the real surroundings.
//
// The app only provides the time frame and the phase hints. The phase times are orientation windows: the user moves at
// the own pace – no circle count, no movement quality, no speed, nothing is measured (no camera, no sensor, no haptics).
//
// Scientific limit: tongue movements are controlled by sensorimotor networks with brainstem involvement (hypoglossal
// nucleus / nerve XII, trigeminal somatosensory processing, premotor reticular, somatosensory and motor networks). That
// reticular networks take part in orofacial movement does not show a targeted activation of the ascending reticular
// activating system (ARAS). No effect on alertness, sustained attention, muscle tone, cranial nerves or any disorder is
// claimed.

public enum TongueCircles {
    public static let drillId = "neuro-tongue-circles"
    public static let version = 1
    public static let name = "Zungen-Kreis"
    public static let englishName = "Tongue Circles"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .orofacialSensorimotor,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .regulate,
        paradigm: .tongueCircles,
        evidence: EvidenceMetadata(
            tier: .e0Experimental,
            neuroRoles: [.neuroSupport],
            functionalTarget: "Slow, controlled tongue-tip circles in the oral vestibule with deliberate attention to the "
                + "touch in the mouth (orofacial sensorimotor control); in two variants combined with a fixation of a "
                + "stationary real-world point.",
            rationale: "Experimental neuro-support drill. Tongue movement involves sensorimotor networks with brainstem "
                + "structures (hypoglossal nucleus, nerve XII, trigeminal somatosensory processing, premotor reticular, "
                + "somatosensory and motor networks). This does not show a targeted activation of the ascending reticular "
                + "activating system. Nothing is measured; no effect on alertness, sustained attention, muscle tone, "
                + "cranial nerves or any disorder is claimed."
        ),
        safety: SafetyMetadata(loadedModalities: [.proprioceptive], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 40,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Variants, phases, protocol

public enum TongueVariant: String, Codable, Sendable, CaseIterable {
    case quickReset = "quick-reset"
    case neuralWarmUp = "neural-warm-up"
    case cognitiveControl = "cognitive-control"
}

/// What the user does in a phase. Directions are seen from the user (the tongue tip circles clockwise / counter-clockwise).
public enum TonguePhaseKind: String, Codable, Sendable, CaseIterable {
    /// Choose a stationary point in the real surroundings and keep the gaze on it (no movement yet).
    case fixationSetup
    case clockwise
    case counterClockwise
    case fixationClockwise
    case fixationCounterClockwise
    /// Tongue at rest, gaze on the point, attention back to it.
    case relaxAndReturn

    public var isCircling: Bool { [.clockwise, .counterClockwise, .fixationClockwise, .fixationCounterClockwise].contains(self) }
    public var usesFixation: Bool { [.fixationSetup, .fixationClockwise, .fixationCounterClockwise, .relaxAndReturn].contains(self) }
}

public struct TonguePhase: Codable, Sendable, Hashable {
    public var kind: TonguePhaseKind
    /// Active training time window [startMs, endMs).
    public var startMs: Double
    public var endMs: Double
    /// Suggested number of slow circles in this phase – a guide in the instructions only, never counted or confirmed.
    public var suggestedCircles: Int?

    public var durationMs: Double { endMs - startMs }
}

/// V1 product protocol of a variant (orientation windows, not a dose). Phases are contiguous and cover the training.
public struct TongueProtocol: Codable, Sendable, Hashable {
    public var version: Int
    public var variant: TongueVariant
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    public var phases: [TonguePhase]

    public static let currentVersion = 1

    public init(variant: TongueVariant, version: Int = TongueProtocol.currentVersion, preparationSeconds: Int = 3,
                relaxationSeconds: Int = 10) {
        self.version = version
        self.variant = variant
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        func p(_ k: TonguePhaseKind, _ a: Double, _ b: Double, _ n: Int?) -> TonguePhase {
            TonguePhase(kind: k, startMs: a * 1000, endMs: b * 1000, suggestedCircles: n)
        }
        switch variant {
        case .quickReset:
            phases = [p(.clockwise, 0, 20, 5), p(.counterClockwise, 20, 40, 5)]
        case .neuralWarmUp:
            phases = [p(.clockwise, 0, 20, 5), p(.counterClockwise, 20, 40, 5),
                      p(.fixationClockwise, 40, 50, 3), p(.fixationCounterClockwise, 50, 60, 3)]
        case .cognitiveControl:
            phases = [p(.fixationSetup, 0, 5, nil), p(.clockwise, 5, 20, 4), p(.counterClockwise, 20, 35, 4),
                      p(.relaxAndReturn, 35, 45, nil)]
        }
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { phases.last?.endMs ?? 0 }

    /// Index of the phase at active training time `t` (ms); the last phase from its start to the end (and beyond).
    public func phaseIndex(atTrainingMs t: Double) -> Int {
        let time = t.isFinite ? max(0, t) : 0
        return phases.lastIndex { time >= $0.startMs } ?? 0
    }

    public func phase(atTrainingMs t: Double) -> TonguePhase { phases[phaseIndex(atTrainingMs: t)] }

    /// Phase that follows `index` (nil for the last).
    public func nextPhase(after index: Int) -> TonguePhase? { index + 1 < phases.count ? phases[index + 1] : nil }

    public var usesFixation: Bool { phases.contains { $0.kind.usesFixation } }
}

public enum TongueAudioMode: String, Codable, Sendable, CaseIterable {
    /// Default: no sound during the training, one soft gong at the end.
    case silent
    /// One short soft tone at each phase change.
    case phaseTones = "phase-tones"
}

public struct TongueConfiguration: Codable, Sendable, Hashable {
    public var protocolConfiguration: TongueProtocol
    public var audio: TongueAudioMode

    public init(variant: TongueVariant, audio: TongueAudioMode = .silent) {
        protocolConfiguration = TongueProtocol(variant: variant)
        self.audio = audio
    }

    public var variant: TongueVariant { protocolConfiguration.variant }
}

// MARK: Session timing engine

public enum TongueAudioCue: String, Codable, Sendable {
    case phaseChange
    case completionGong
}

public enum TongueEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    /// A new phase begins (not issued for the first phase, which starts with the training).
    case phaseChanged(TonguePhaseKind)
    case finished
    case audio(TongueAudioCue)
}

public struct TongueFrame: Equatable, Sendable {
    public enum Stage: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var stage: Stage
    public var countdown: Int?
    public var remainingSeconds: Int?
    /// Active training time: the single source of the phase, progress, end and every cue.
    public var trainingMs: Double
    public var phaseIndex: Int
    public var phaseRemainingSeconds: Int?
}

/// Clock-free time frame of all variants: 3 s preparation, the variant's phases, end, one gong. Everything derives from
/// one active time (`PausableTimeline`) – pauses stop it, so nothing drifts and no cue falls into a pause. Each phase
/// change is announced at most once; a phase change that is overdue by more than `lateCueToleranceMs` (frame stall) is
/// still shown, but its tone is skipped instead of being played late.
public struct TongueSessionEngine: Sendable {
    public let configuration: TongueConfiguration
    public static let lateCueToleranceMs = 150.0
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var trainingStarted = false
    public private(set) var lastCountdown: Int?
    public private(set) var currentPhaseIndex = 0
    public private(set) var phaseTones = 0
    public private(set) var skippedLateTones = 0
    public private(set) var audioCues: [TongueAudioCue] = []

    public init(configuration: TongueConfiguration) { self.configuration = configuration }

    private var p: TongueProtocol { configuration.protocolConfiguration }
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

    public mutating func tick(atMs ms: Double) -> [TongueEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [TongueEngineEvent] = []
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
        if t < p.trainingDurationMs {
            let index = p.phaseIndex(atTrainingMs: t)
            if index > currentPhaseIndex {
                currentPhaseIndex = index
                let phase = p.phases[index]
                events.append(.phaseChanged(phase.kind))
                if configuration.audio == .phaseTones {
                    if t - phase.startMs > Self.lateCueToleranceMs { skippedLateTones += 1 } else {
                        phaseTones += 1
                        events.append(.audio(.phaseChange))
                    }
                }
            }
        }
        if active - p.preparationMs >= p.trainingDurationMs {
            isFinished = true
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> TongueFrame {
        let t = trainingActiveMs(atMs: ms)
        let index = p.phaseIndex(atTrainingMs: t)
        if isAborted { return TongueFrame(stage: .aborted, trainingMs: t, phaseIndex: index) }
        if isFinished { return TongueFrame(stage: .finished, remainingSeconds: 0, trainingMs: t, phaseIndex: index) }
        guard timeline.startedAtMs != nil else { return TongueFrame(stage: .notStarted, trainingMs: 0, phaseIndex: 0) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < p.preparationMs {
            return TongueFrame(stage: paused ? .paused : .preparation, countdown: Int(((p.preparationMs - active) / 1000).rounded(.up)),
                               trainingMs: 0, phaseIndex: 0)
        }
        let phase = p.phases[index]
        return TongueFrame(stage: paused ? .paused : .training,
                           remainingSeconds: Int(((p.trainingDurationMs - t) / 1000).rounded(.up)), trainingMs: t, phaseIndex: index,
                           phaseRemainingSeconds: Int(((phase.endMs - t) / 1000).rounded(.up)))
    }
}

// MARK: Cool-down (10 s, two parts, not part of the training time)

public enum TongueCoolDownPart: Int, Codable, Sendable, CaseIterable {
    case releaseJaw = 0, breatheAndRelax

    public static func at(elapsedMs: Double, durationMs: Double = 10_000) -> TongueCoolDownPart {
        elapsedMs < durationMs / 2 ? .releaseJaw : .breatheAndRelax
    }
}

// MARK: Feedback

public enum TongueControlAnswer: String, Codable, Sendable, CaseIterable {
    case veryControlled, mostlyControlled, partlyUneven, difficult
}

public enum TongueRelaxationAnswer: String, Codable, Sendable, CaseIterable {
    case yes, mostly, partly, no
}

public enum TongueComplaint: String, Codable, Sendable, CaseIterable {
    case jawTension, tongueCramp, pain, otherComplaints
}

/// Optional self-report. Unanswered questions stay nil – never stored as 0. `attentionNow` is a subjective snapshot
/// (0–10), never an alertness measurement.
public struct TongueFeedback: Codable, Sendable, Hashable {
    public var control: TongueControlAnswer?
    public var relaxation: TongueRelaxationAnswer?
    /// Empty with `complaintsAnswered` = "Keine".
    public var complaints: [TongueComplaint]
    public var complaintsAnswered: Bool
    public var attentionNow: Int?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(control: TongueControlAnswer?, relaxation: TongueRelaxationAnswer?, complaints: [TongueComplaint],
                complaintsAnswered: Bool, attentionNow: Int?, recordedAt: Date) {
        self.control = control
        self.relaxation = relaxation
        self.complaints = complaints
        self.complaintsAnswered = complaintsAnswered || !complaints.isEmpty
        self.attentionNow = attentionNow.map { min(10, max(0, $0)) }
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var reportedComplaints: Bool { !complaints.isEmpty }
}

// MARK: Records

/// Everything a Zungen-Kreis session stores (in `SessionRecord.tongueCircles`). No circle count, no movement quality,
/// no ARAS, brainstem or concentration value – only the time frame, the variant and the self-report.
public struct TongueRecord: Codable, Sendable, Hashable {
    public var variant: TongueVariant
    public var configuration: TongueConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Index of the last phase reached (presentation only – says nothing about the movements done).
    public var lastPhaseIndex: Int
    public var phaseTones: Int
    public var skippedLateTones: Int
    /// Audio output could not be used; the session ran silently.
    public var audioUnavailable: Bool
    /// Expected: exactly one completion gong for a completed session, none otherwise.
    public var audioCues: [TongueAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: TongueFeedback?

    public init(configuration: TongueConfiguration) {
        variant = configuration.variant
        self.configuration = configuration
        protocolVersion = configuration.protocolConfiguration.version
        plannedDurationSeconds = configuration.protocolConfiguration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        lastPhaseIndex = 0
        phaseTones = 0
        skippedLateTones = 0
        audioUnavailable = false
        audioCues = []
    }

    /// Comparable only with the same key: drill, version, variant, protocol version and the full configuration.
    public var comparabilityKey: String {
        var key = "\(TongueCircles.drillId)|v\(TongueCircles.version)|\(variant.rawValue)|p\(protocolVersion)"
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

public enum TongueHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let variant: TongueVariant
        public let activeSeconds: Double
        public let completed: Bool
        public let comparabilityKey: String
        public let feedback: TongueFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], variant: TongueVariant) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == TongueCircles.drillId, let r = s.tongueCircles, r.variant == variant else { return nil }
            return Entry(id: s.id, date: s.createdAt, variant: r.variant, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ variant: TongueVariant) -> String { "\(TongueCircles.name) – \(TongueTexts.variantName(variant))" }

    /// "40 Sekunden · Selbstgesteuert".
    public static func summary(_ e: Entry) -> String { "\(Int(e.activeSeconds.rounded())) Sekunden · Selbstgesteuert" }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.variant == e.variant }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
