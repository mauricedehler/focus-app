import Foundation

// Neurodrill 10 — Neuro Ball Control, training family visuomotor coordination, classification neuro support. Real world
// only: a light, soft ball is thrown low and caught again. Version 2 follows the neuro-athletic ball drill the user asked
// for: right / left hand, throwing between the hands, one eye covered (left, then right), one-leg stance (right, then left)
// and a guided complete session of all parts (240 s active time).
//
// The phone is guide, timer and session log only: no camera, no motion sensor, no catch, eye or balance measurement.
// Changing the eye patch or the standing leg is never done while a ball is in the air: the active time stops, the app
// shows the new setup and continues only after an explicit confirmation. Eye patch and one-leg stance are never combined.
//
// Classification (`BallControlClassification`): training area "Sensomotorische Kontrolle" (category
// `visuomotorCoordination`), primary training demand visuomotor coordination. The drill model requires exactly one of the
// seven attention skills in `primarySkill`; it holds `selectiveAttention` only because the field is mandatory – in substance
// a secondary, provisional assignment, not a statement about a proven training transfer. No effect on concentration,
// attention, depth perception, brain performance or specific brain regions is claimed.
//
// Version 1 (debug builds of 2026-11-02/03: Visual Tracking, Cross-Body, Cognitive-Motor Challenge with spoken cues) is
// no longer offered. Its variant ids, protocol and record fields stay decodable so stored sessions remain readable.

public enum NeuroBallControl {
    public static let drillId = "neuro-ball-control"
    /// 2: variants, sections and confirmed transitions of the V2 protocol (1: retired cue challenge).
    public static let version = 2
    public static let name = "Neuro Ball Control"
    public static let englishName = "Neuro Ball Control"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .visuomotorCoordination,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .transfer,
        paradigm: .ballControl,
        evidence: EvidenceMetadata(
            tier: .e0Experimental,
            neuroRoles: [.neuroSupport],
            functionalTarget: "Self-paced, low and controlled throwing and catching of a soft ball: with the right and the "
                + "left hand, between the hands, with one eye covered (left, then right) and in one-leg stance (right, then "
                + "left); a guided complete session of all parts.",
            rationale: "Neuro-support drill of the sensorimotor training area. Primary demand: visuomotor coordination; "
                + "further demands: hand-eye coordination, object tracking, sensorimotor adaptation, balance control "
                + "(depending on the variant) and attention control during the task. The model requires one attention skill: "
                + "selective attention is a secondary, provisional assignment, not a statement about a proven training "
                + "transfer. Nothing is measured – no catch rate, no eye movement, no balance value. No effect on "
                + "concentration, attention, depth perception, brain performance or specific brain regions is claimed."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual, .proprioceptive, .vestibular], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 60,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: [.sport]
    )
}

// MARK: Classification (documentation and tests only; never stored in sessions)

/// Professional classification of the drill and its variants – the same pattern as `StroopModuleVariant`. The drill model
/// itself only knows one mandatory attention skill (`DrillDefinition.primarySkill`); this type keeps the distinction the
/// model cannot express: the primary demand is visuomotor, the attention skill is secondary and provisional.
public enum BallControlClassification {
    public static let trainingArea = NeuroTrainingArea.sensorimotor
    public static let primaryDemand = "Visuell-motorische Koordination"
    /// Required by the drill model (`primarySkill`); secondary and provisional in substance, no transfer claim.
    public static let provisionalAttentionSkill = AttentionSkill.selectiveAttention
    public static let attentionSkillIsProvisional = true

    /// Further demands of a variant (named, never measured). Balance control only where a one-leg stance is planned.
    public static func demands(_ v: BallControlVariant) -> [String] {
        let base = ["Hand-Auge-Koordination", "Objektverfolgung", "Sensorimotorische Anpassung"]
        let balance = v.isLegacy ? false : BallControlProtocol(variant: v).usesOneLegStance
        return base + (balance ? ["Gleichgewichtskontrolle"] : []) + ["Aufmerksamkeitssteuerung während der Aufgabe"]
    }
}

// MARK: Variants

public enum BallControlVariant: String, Codable, Sendable, CaseIterable {
    case ballControl = "ball-control"
    case crossHand = "cross-hand"
    case monocularVision = "monocular-vision"
    case balanceControl = "balance-control"
    case monocularCrossHand = "monocular-cross-hand"
    case completeSession = "complete-session"
    /// Version 1, retired – never offered again; the ids are kept (not reused) so stored sessions stay readable.
    case legacyVisualTracking = "visual-tracking"
    case legacyCrossBody = "cross-body"
    case legacyCognitiveMotor = "cognitive-motor"

    /// The six variants of the training selection, in this order.
    public static let offered: [BallControlVariant] = [.ballControl, .crossHand, .monocularVision, .balanceControl,
                                                       .monocularCrossHand, .completeSession]
    public static let legacy: [BallControlVariant] = [.legacyVisualTracking, .legacyCrossBody, .legacyCognitiveMotor]

    public var isLegacy: Bool { Self.legacy.contains(self) }
}

// MARK: Sections

/// What the hands do in a section.
public enum BallHandTask: String, Codable, Sendable, CaseIterable {
    case rightHand
    case leftHand
    /// One hand of the user's choice throws and catches (eye-patch and one-leg sections).
    case eitherHand
    /// Throw right, catch left – throw left, catch right.
    case crossHand
}

public enum BallEye: String, Codable, Sendable, CaseIterable {
    case left, right

    public var other: BallEye { self == .left ? .right : .left }
}

public enum BallStance: String, Codable, Sendable, CaseIterable {
    case bothFeet, rightLeg, leftLeg

    public var isOneLeg: Bool { self != .bothFeet }
}

/// One part of a variant: a hand task, optionally one eye covered or a one-leg stance (never both), and its active time.
public struct BallSection: Codable, Sendable, Hashable {
    /// 1-based position in the variant.
    public var number: Int
    public var task: BallHandTask
    /// The covered eye (the other one stays open); nil = both eyes open.
    public var coveredEye: BallEye?
    public var stance: BallStance
    public var durationMs: Double
    /// The setup changes before this section (eye patch on / switched / off, standing leg): the active time stops and the
    /// user confirms the new setup. False = the section follows directly (only the hand changes, one soft tone).
    public var confirmBefore: Bool

    public var openEye: BallEye? { coveredEye?.other }
}

/// V2 product protocol of a variant: 5 s preparation before the first section and after every confirmation (outside the
/// active time), then the sections. Built in one place, so the setup changes and confirmations follow from the plan.
public struct BallControlProtocol: Codable, Sendable, Hashable {
    public var version: Int
    public var variant: BallControlVariant
    public var preparationSeconds: Int
    public var sections: [BallSection]
    /// Complete Session only: single sections may be skipped.
    public var allowsSkipping: Bool

    public static let currentVersion = 2

    public init(variant: BallControlVariant) {
        precondition(!variant.isLegacy, "version-1 variants are not offered any more")
        version = Self.currentVersion
        self.variant = variant
        preparationSeconds = 5
        allowsSkipping = variant == .completeSession
        typealias S = (BallHandTask, BallEye?, BallStance, Double)
        let plan: [S]
        switch variant {
        case .ballControl: plan = [(.rightHand, nil, .bothFeet, 30), (.leftHand, nil, .bothFeet, 30)]
        case .crossHand: plan = [(.crossHand, nil, .bothFeet, 60)]
        case .monocularVision: plan = [(.eitherHand, .left, .bothFeet, 30), (.eitherHand, .right, .bothFeet, 30)]
        case .balanceControl: plan = [(.eitherHand, nil, .rightLeg, 30), (.eitherHand, nil, .leftLeg, 30)]
        case .monocularCrossHand: plan = [(.crossHand, .left, .bothFeet, 30), (.crossHand, .right, .bothFeet, 30)]
        case .completeSession:
            plan = [(.rightHand, nil, .bothFeet, 30), (.leftHand, nil, .bothFeet, 30), (.crossHand, nil, .bothFeet, 60),
                    (.eitherHand, .left, .bothFeet, 30), (.eitherHand, .right, .bothFeet, 30),
                    (.eitherHand, nil, .rightLeg, 30), (.eitherHand, nil, .leftLeg, 30)]
        case .legacyVisualTracking, .legacyCrossBody, .legacyCognitiveMotor: plan = []
        }
        var previous: (eye: BallEye?, stance: BallStance) = (nil, .bothFeet)
        sections = plan.enumerated().map { i, s in
            defer { previous = (s.1, s.2) }
            return BallSection(number: i + 1, task: s.0, coveredEye: s.1, stance: s.2, durationMs: s.3 * 1000,
                               confirmBefore: s.1 != previous.eye || s.2 != previous.stance)
        }
    }

    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var trainingDurationMs: Double { sections.reduce(0) { $0 + $1.durationMs } }
    public var usesEyePatch: Bool { sections.contains { $0.coveredEye != nil } }
    public var usesOneLegStance: Bool { sections.contains { $0.stance.isOneLeg } }
    /// Safety invariant: no section combines an eye patch with a one-leg stance.
    public var combinesEyePatchAndOneLeg: Bool { sections.contains { $0.coveredEye != nil && $0.stance.isOneLeg } }
}

public struct BallControlConfiguration: Codable, Sendable, Hashable {
    public let variant: BallControlVariant
    /// V2 protocol (nil for a stored version-1 session).
    public let protocolConfiguration: BallControlProtocol?
    /// Version-1 protocol of a stored session (read only).
    public let legacyProtocol: BallLegacyProtocol?

    public init(variant: BallControlVariant) {
        self.variant = variant
        protocolConfiguration = BallControlProtocol(variant: variant)
        legacyProtocol = nil
    }

    /// The V2 protocol of a configuration that can be run (every configuration created by the app).
    public var plan: BallControlProtocol { protocolConfiguration! }

    // Same JSON shape as version 1 ("protocolConfiguration"): a V2 protocol has `sections`, a V1 protocol `phases`.
    private enum CodingKeys: String, CodingKey { case protocolConfiguration }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let v2 = try? c.decode(BallControlProtocol.self, forKey: .protocolConfiguration) {
            variant = v2.variant
            protocolConfiguration = v2
            legacyProtocol = nil
        } else {
            let v1 = try c.decode(BallLegacyProtocol.self, forKey: .protocolConfiguration)
            variant = v1.variant
            protocolConfiguration = nil
            legacyProtocol = v1
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        if let protocolConfiguration { try c.encode(protocolConfiguration, forKey: .protocolConfiguration) }
        else { try c.encode(legacyProtocol, forKey: .protocolConfiguration) }
    }

    public var plannedDurationMs: Double { protocolConfiguration?.trainingDurationMs ?? legacyProtocol?.trainingDurationMs ?? 0 }
}

// MARK: Version 1 (retired, read only)

/// Phase of a version-1 protocol (stored sessions only).
public enum BallPhaseKind: String, Codable, Sendable, CaseIterable {
    case rightHand, leftHand, crossBody, familiarization, cuedThrows, controlledFinish
}

public struct BallPhase: Codable, Sendable, Hashable {
    public var kind: BallPhaseKind
    public var startMs: Double
    public var endMs: Double
}

/// Version-1 protocol as stored (Visual Tracking 45 s, Cross-Body 60 s, Cognitive-Motor Challenge 60 s with cues).
public struct BallLegacyProtocol: Codable, Sendable, Hashable {
    public var version: Int
    public var variant: BallControlVariant
    public var preparationSeconds: Int
    public var phases: [BallPhase]
    public var cueIntervalMs: Double?
    public var maxSameHandRun: Int?

    public var trainingDurationMs: Double { phases.last?.endMs ?? 0 }
}

public enum BallHand: String, Codable, Sendable, CaseIterable {
    case left, right
}

/// Planned spoken hand cue of a version-1 challenge (stored sessions only).
public struct BallHandCue: Codable, Sendable, Hashable {
    public var index: Int
    public var hand: BallHand
    public var plannedMs: Double
}

/// Fired hand cue of a version-1 challenge (stored sessions only).
public struct BallCueLog: Codable, Sendable, Hashable {
    public var index: Int
    public var hand: BallHand
    public var plannedMs: Double
    public var firedAtTrainingMs: Double
    public var firedAtSessionMs: Double
    public var spoken: Bool
    public var late: Bool
    public var interruptedByPause: Bool
}

/// Phase change of a version-1 session (stored sessions only).
public struct BallPhaseChange: Codable, Sendable, Hashable {
    public var index: Int
    public var kind: BallPhaseKind
    public var atTrainingMs: Double
    public var atSessionMs: Double
}

/// How version-1 hand cues were output. V2 sessions have no voice output: always `.none`.
public enum BallCueOutput: String, Codable, Sendable {
    case none
    case speechSynthesis = "speech-synthesis"
    case legacyTextOnly = "text-only"
}

// MARK: Session engine

public enum BallAudioCue: String, Codable, Sendable {
    /// One soft two-note tone: the hand changes, or a confirmation is waiting.
    case phaseSignal
    case completionGong
}

/// Where a session is.
public enum BallStep: Equatable, Sendable {
    case notStarted
    /// The setup changes before section `index` (eye patch, standing leg): no active time, waiting for confirmation.
    case awaitingConfirmation(Int)
    /// Countdown before section `index` (outside the active time).
    case preparing(Int)
    case running(Int)
    case finished
    case aborted
}

public enum BallSectionOutcome: String, Codable, Sendable {
    case completed
    case skipped
    /// The session was ended during this section.
    case aborted
}

/// What happened in a section (only sections that were reached are logged).
public struct BallSectionLog: Codable, Sendable, Hashable {
    public var index: Int
    public var number: Int
    public var task: BallHandTask
    public var coveredEye: BallEye?
    /// The stance actually used (the user may choose both feet instead of a one-leg stance).
    public var stance: BallStance
    public var plannedMs: Double
    public var activeMs: Double
    public var outcome: BallSectionOutcome
    public var startedAtSessionMs: Double?
    public var endedAtSessionMs: Double
}

public enum BallTransitionOutcome: String, Codable, Sendable {
    case confirmed, skipped, aborted
}

/// A confirmed setup change before a section (eye patch, standing leg): its wall-clock duration lies outside the active time.
public struct BallTransitionLog: Codable, Sendable, Hashable {
    public var beforeSectionIndex: Int
    public var startedAtSessionMs: Double
    public var endedAtSessionMs: Double?
    public var outcome: BallTransitionOutcome?
    /// The user chose both feet instead of the planned one-leg stance.
    public var choseBothFeet: Bool

    public var durationMs: Double? { endedAtSessionMs.map { $0 - startedAtSessionMs } }
}

public enum BallEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case awaitingConfirmation(Int)
    case sectionStarted(Int)
    case sectionCompleted(Int)
    case sectionSkipped(Int)
    case finished
    case audio(BallAudioCue)
}

public struct BallFrame: Equatable, Sendable {
    public var step: BallStep
    public var isPaused: Bool
    public var countdown: Int?
    /// Remaining active seconds of the current section (running) / nil otherwise.
    public var sectionRemainingSeconds: Int?
    /// Active training time so far (all sections) – the progress and the stored duration.
    public var activeMs: Double
}

/// Clock-free engine of every V2 variant. Active time runs only while a section runs; preparation countdowns and
/// confirmations lie outside of it, and a pause stops the current timeline – so a variant always yields exactly its
/// planned active time (240 s for the Complete Session), however long the pauses and transitions are. A section boundary
/// is computed from the timeline, not from the frame time, so no millisecond is lost or added at a boundary. The gong is
/// played exactly once, at a regular end only.
public struct BallControlEngine: Sendable {
    public let plan: BallControlProtocol
    public static let lateCueToleranceMs = 500.0
    public private(set) var step: BallStep = .notStarted
    public private(set) var timeline = PausableTimeline()
    public private(set) var sections: [BallSectionLog] = []
    public private(set) var transitions: [BallTransitionLog] = []
    public private(set) var phaseSignals = 0
    public private(set) var skippedLateSignals = 0
    public private(set) var audioCues: [BallAudioCue] = []
    private var lastCountdown: Int?
    private var stanceOverride: BallStance?
    private var sectionStartedAtMs: Double?

    public init(configuration: BallControlConfiguration) { plan = configuration.plan }

    public var isFinished: Bool { step == .finished }
    public var isAborted: Bool { step == .aborted }
    public var isPaused: Bool { timeline.isPaused }
    public var plannedActiveMs: Double { plan.trainingDurationMs }

    public var currentIndex: Int? {
        switch step {
        case .awaitingConfirmation(let i), .preparing(let i), .running(let i): i
        default: nil
        }
    }

    /// Active training time of all sections so far.
    public func activeMs(atMs ms: Double) -> Double {
        let done = sections.reduce(0) { $0 + $1.activeMs }
        if case .running(let i) = step { return done + min(plan.sections[i].durationMs, timeline.activeMs(atMs: ms)) }
        return done
    }

    // MARK: Control

    public mutating func start(atMs ms: Double) -> [BallEngineEvent] {
        guard step == .notStarted else { return [] }
        return enter(0, atMs: ms, continuous: false, signal: false)
    }

    /// Confirms the new setup (eye patch, standing leg) and starts the countdown of the section. `bothFeet` = the user
    /// chose the safer two-leg stance instead of a planned one-leg stance.
    public mutating func confirm(atMs ms: Double, bothFeet: Bool = false) -> [BallEngineEvent] {
        guard case .awaitingConfirmation(let i) = step, let t = transitions.indices.last else { return [] }
        transitions[t].endedAtSessionMs = ms
        transitions[t].outcome = .confirmed
        transitions[t].choseBothFeet = bothFeet && plan.sections[i].stance.isOneLeg
        stanceOverride = transitions[t].choseBothFeet ? .bothFeet : nil
        return prepare(i, atMs: ms)
    }

    /// Complete Session: skips the section that is waiting, counting down or running (the time already trained counts).
    public mutating func skip(atMs ms: Double) -> [BallEngineEvent] {
        guard plan.allowsSkipping, let i = currentIndex else { return [] }
        let trained: Double
        if case .running = step { trained = min(plan.sections[i].durationMs, timeline.activeMs(atMs: ms)) } else { trained = 0 }
        if case .awaitingConfirmation = step, let t = transitions.indices.last {
            transitions[t].endedAtSessionMs = ms
            transitions[t].outcome = .skipped
        }
        log(i, activeMs: trained, outcome: .skipped, atMs: ms)
        return [.sectionSkipped(i)] + enter(i + 1, atMs: ms, continuous: false, signal: false)
    }

    /// Pauses the countdown or the section (a waiting confirmation has no time to pause).
    public mutating func pause(atMs ms: Double) {
        switch step {
        case .preparing, .running: timeline.pause(atMs: ms)
        default: break
        }
    }

    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }

    /// Ends early: no gong; the section that ran counts with the time actually trained.
    public mutating func abort(atMs ms: Double) {
        guard let i = currentIndex else { return }
        let trained: Double
        if case .running = step { trained = min(plan.sections[i].durationMs, timeline.activeMs(atMs: ms)) } else { trained = 0 }
        if case .running = step { log(i, activeMs: trained, outcome: .aborted, atMs: ms) }
        if case .awaitingConfirmation = step, let t = transitions.indices.last {
            transitions[t].endedAtSessionMs = ms
            transitions[t].outcome = .aborted
        }
        timeline.pause(atMs: ms)
        step = .aborted
    }

    /// Advances countdowns and sections to `ms` (several boundaries in one call after a frame stall).
    public mutating func tick(atMs ms: Double) -> [BallEngineEvent] {
        var events: [BallEngineEvent] = []
        while !timeline.isPaused {
            switch step {
            case .preparing(let i):
                let active = timeline.activeMs(atMs: ms)
                if active < plan.preparationMs {
                    let n = Int(((plan.preparationMs - active) / 1000).rounded(.up))
                    if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
                    return events
                }
                events += run(i, fromMs: ms - (active - plan.preparationMs))
            case .running(let i):
                let section = plan.sections[i]
                let active = timeline.activeMs(atMs: ms)
                guard active >= section.durationMs else { return events }
                let end = ms - (active - section.durationMs)                       // the exact boundary
                log(i, activeMs: section.durationMs, outcome: .completed, atMs: end)
                events.append(.sectionCompleted(i))
                events += enter(i + 1, atMs: end, continuous: true, signal: true, now: ms)
            default:
                return events
            }
        }
        return events
    }

    public func frame(atMs ms: Double) -> BallFrame {
        var f = BallFrame(step: step, isPaused: timeline.isPaused, countdown: nil, sectionRemainingSeconds: nil, activeMs: activeMs(atMs: ms))
        switch step {
        case .preparing:
            f.countdown = Int(((plan.preparationMs - timeline.activeMs(atMs: ms)) / 1000).rounded(.up))
        case .running(let i):
            f.sectionRemainingSeconds = Int(((plan.sections[i].durationMs - timeline.activeMs(atMs: ms)) / 1000).rounded(.up))
        default: break
        }
        return f
    }

    /// Stance actually used in section `i` (the two-leg alternative, if chosen at its confirmation).
    public func stance(of i: Int) -> BallStance { currentIndex == i ? (stanceOverride ?? plan.sections[i].stance) : plan.sections[i].stance }

    // MARK: Private

    private mutating func enter(_ i: Int, atMs ms: Double, continuous: Bool, signal: Bool, now: Double? = nil) -> [BallEngineEvent] {
        stanceOverride = nil
        guard i < plan.sections.count else { return finish() }
        var events: [BallEngineEvent] = []
        if signal {
            // The soft tone marks the boundary; a tone overdue by more than the tolerance (frame stall) is skipped.
            if (now ?? ms) - ms > Self.lateCueToleranceMs { skippedLateSignals += 1 } else {
                phaseSignals += 1
                events.append(.audio(.phaseSignal))
            }
        }
        if plan.sections[i].confirmBefore {
            step = .awaitingConfirmation(i)
            timeline = PausableTimeline()
            transitions.append(BallTransitionLog(beforeSectionIndex: i, startedAtSessionMs: ms, endedAtSessionMs: nil, outcome: nil,
                                                 choseBothFeet: false))
            return events + [.awaitingConfirmation(i)]
        }
        return events + (continuous ? run(i, fromMs: ms) : prepare(i, atMs: ms))
    }

    private mutating func prepare(_ i: Int, atMs ms: Double) -> [BallEngineEvent] {
        step = .preparing(i)
        timeline = PausableTimeline()
        timeline.start(atMs: ms)
        lastCountdown = plan.preparationSeconds
        return [.preparationCountdown(plan.preparationSeconds)]
    }

    private mutating func run(_ i: Int, fromMs ms: Double) -> [BallEngineEvent] {
        step = .running(i)
        timeline = PausableTimeline()
        timeline.start(atMs: ms)
        sectionStartedAtMs = ms
        return [.sectionStarted(i)]
    }

    private mutating func log(_ i: Int, activeMs: Double, outcome: BallSectionOutcome, atMs ms: Double) {
        let s = plan.sections[i]
        let running: Bool = { if case .running = step { true } else { false } }()
        sections.append(BallSectionLog(index: i, number: s.number, task: s.task, coveredEye: s.coveredEye,
                                       stance: stanceOverride ?? s.stance, plannedMs: s.durationMs, activeMs: activeMs,
                                       outcome: outcome, startedAtSessionMs: running ? sectionStartedAtMs : nil, endedAtSessionMs: ms))
        sectionStartedAtMs = nil
    }

    private mutating func finish() -> [BallEngineEvent] {
        step = .finished
        timeline = PausableTimeline()
        guard !audioCues.contains(.completionGong) else { return [.finished] }
        audioCues.append(.completionGong)
        return [.finished, .audio(.completionGong)]
    }
}

// MARK: Feedback

public enum BallCatchControl: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partlyDifficult, difficult
}

public enum BallDrops: String, Codable, Sendable, CaseIterable {
    case never, oneOrTwo, threeOrFour, fiveOrMore, notSure
}

/// Version-1 challenge question (stored sessions only).
public enum BallCueFollowing: String, Codable, Sendable, CaseIterable {
    case veryGood, good, partlyDifficult, oftenDifficult
}

/// Optional self-report. Unanswered questions stay nil – never stored as 0. No catch rate, no balance or eye value.
public struct BallControlFeedback: Codable, Sendable, Hashable {
    public var catchControl: BallCatchControl?
    /// Subjective demand 0–10.
    public var exertion: Int?
    public var drops: BallDrops?
    /// Version 1 only (spoken cues); nil in V2 sessions.
    public var cueFollowing: BallCueFollowing?
    public var recordedAt: Date
    public var isSelfReport: Bool

    public init(catchControl: BallCatchControl?, exertion: Int?, drops: BallDrops?, recordedAt: Date) {
        self.catchControl = catchControl
        self.exertion = exertion.map { min(10, max(0, $0)) }
        self.drops = drops
        cueFollowing = nil
        self.recordedAt = recordedAt
        isSelfReport = true
    }

    public var isEmpty: Bool { catchControl == nil && exertion == nil && drops == nil && cueFollowing == nil }
}

/// State of the optional feedback form (the completion screen binds its chips to it): tapping an option selects it,
/// tapping the selected option again clears it, one answer per question. `feedback` is nil when nothing is answered.
public struct BallFeedbackForm: Equatable, Sendable {
    public private(set) var catchControl: BallCatchControl?
    public private(set) var exertion: Int?
    public private(set) var drops: BallDrops?

    public init() {}

    public static let exertionRange = 0...10

    public mutating func toggle(_ a: BallCatchControl) { catchControl = catchControl == a ? nil : a }
    public mutating func toggle(exertion v: Int) {
        guard Self.exertionRange.contains(v) else { return }
        exertion = exertion == v ? nil : v
    }
    public mutating func toggle(_ d: BallDrops) { drops = drops == d ? nil : d }

    public func feedback(recordedAt: Date) -> BallControlFeedback? {
        let f = BallControlFeedback(catchControl: catchControl, exertion: exertion, drops: drops, recordedAt: recordedAt)
        return f.isEmpty ? nil : f
    }
}

// MARK: Records

/// Everything a Neuro Ball Control session stores (in `SessionRecord.ballControl`). V2: variant, protocol, the sections
/// reached (active time, stance used, completed / skipped / aborted), the confirmed transitions with their durations,
/// pauses, tones, gong and the self-report. No catch count, no eye or balance value, no score. The version-1 fields
/// (seed, cues, phase changes) stay for stored sessions and are empty in V2.
public struct BallControlRecord: Codable, Sendable, Hashable {
    public var variant: BallControlVariant
    public var configuration: BallControlConfiguration
    public var protocolVersion: Int
    public var plannedDurationSeconds: Double
    public var preparationSeconds: Int
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var lastPhaseIndex: Int
    public var phaseChanges: [BallPhaseChange]
    public var seed: UInt64?
    public var plannedCues: [BallHandCue]
    public var firedCues: [BallCueLog]
    public var cueOutput: BallCueOutput
    public var speechVoice: String?
    public var phaseSignals: Int
    public var skippedLateSignals: Int
    public var audioUnavailable: Bool
    /// Expected: exactly one completion gong for a regularly ended session, none otherwise.
    public var audioCues: [BallAudioCue]
    public var feedback: BallControlFeedback?
    /// V2: the sections reached (nil in version-1 sessions).
    public var sections: [BallSectionLog]?
    /// V2: the setup changes before sections (nil in version-1 sessions).
    public var transitions: [BallTransitionLog]?

    public init(configuration: BallControlConfiguration) {
        variant = configuration.variant
        self.configuration = configuration
        protocolVersion = configuration.plan.version
        plannedDurationSeconds = configuration.plan.trainingDurationMs / 1000
        preparationSeconds = configuration.plan.preparationSeconds
        activeTrainingMs = 0
        pauses = []
        lastPhaseIndex = 0
        phaseChanges = []
        seed = nil
        plannedCues = []
        firedCues = []
        cueOutput = .none
        speechVoice = nil
        phaseSignals = 0
        skippedLateSignals = 0
        audioUnavailable = false
        audioCues = []
        sections = []
        transitions = []
    }

    public var isLegacy: Bool { configuration.protocolConfiguration == nil }
    public var pauseDurationMs: Double { pauses.compactMap(\.durationMs).reduce(0, +) }
    public var completedSections: Int { sections?.filter { $0.outcome == .completed }.count ?? 0 }
    public var skippedSections: [Int] { sections?.filter { $0.outcome == .skipped }.map(\.number) ?? [] }
    public var plannedSections: Int { configuration.protocolConfiguration?.sections.count ?? 0 }
    public var transitionDurationMs: Double { transitions?.compactMap(\.durationMs).reduce(0, +) ?? 0 }

    /// Comparable only with the same key: drill, variant, protocol version and the configuration.
    public var comparabilityKey: String {
        var key = "\(NeuroBallControl.drillId)|\(variant.rawValue)|p\(protocolVersion)"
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

public enum BallControlHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let variant: BallControlVariant
        public let activeSeconds: Double
        public let completed: Bool
        public let completedSections: Int
        public let plannedSections: Int
        public let skippedSections: [Int]
        public let comparabilityKey: String
        public let feedback: BallControlFeedback?
    }

    /// Sessions of one variant (a version-1 variant lists its stored sessions).
    public static func entries(_ sessions: [SessionRecord], variant: BallControlVariant) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == NeuroBallControl.drillId, let r = s.ballControl, r.variant == variant else { return nil }
            return Entry(id: s.id, date: s.createdAt, variant: r.variant, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, completedSections: r.completedSections, plannedSections: r.plannedSections,
                         skippedSections: r.skippedSections, comparabilityKey: r.comparabilityKey, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    /// All stored version-1 sessions (shown in a separate "Frühere Version" section).
    public static func legacyEntries(_ sessions: [SessionRecord]) -> [Entry] {
        BallControlVariant.legacy.flatMap { entries(sessions, variant: $0) }.sorted { $0.date > $1.date }
    }

    public static func title(_ variant: BallControlVariant) -> String { BallControlTexts.variantName(variant) }

    /// "60 Sekunden · Selbstgesteuert" · Complete Session: "240 Sekunden · 7 von 7 Abschnitten" (+ skipped).
    public static func summary(_ e: Entry) -> String {
        let seconds = "\(Int(e.activeSeconds.rounded())) Sekunden"
        if e.variant.isLegacy { return "\(seconds) · \(BallControlTexts.variantName(e.variant)) (frühere Version)" }
        guard e.variant == .completeSession else { return "\(seconds) · Selbstgesteuert" }
        let skipped = e.skippedSections.isEmpty ? "" : " · übersprungen: " + e.skippedSections.map(String.init).joined(separator: ", ")
        return "\(seconds) · \(e.completedSections) von \(e.plannedSections) Abschnitten" + skipped
    }

    /// Self-report line of an entry (nil without feedback).
    public static func feedbackNote(_ e: Entry) -> String? {
        guard let f = e.feedback else { return nil }
        let parts = [f.catchControl.map { "Fangen: \(BallControlTexts.name($0))" },
                     f.exertion.map { "Anspruch \($0)/10" },
                     f.drops.map { "Ball gefallen: \(BallControlTexts.name($0))" }].compactMap { $0 }
        return parts.isEmpty ? nil : "Selbstauskunft – " + parts.joined(separator: " · ")
    }

    public static func differsFromLatest(_ e: Entry, in entries: [Entry]) -> Bool {
        guard let latest = entries.first(where: { $0.variant == e.variant }) else { return false }
        return latest.comparabilityKey != e.comparabilityKey
    }
}
