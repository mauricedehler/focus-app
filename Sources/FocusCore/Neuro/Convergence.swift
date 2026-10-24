import Foundation

// Neurodrill 02 — Konvergenz & Divergenz ("Augenliegestütze"). Screen-free, fully self-paced real-world drill: the user
// moves the own index fingertip (or a pen) slowly towards the nose while keeping both eyes on it, stops as soon as it
// starts to blur or double, moves back until it is single and clear again, and returns to the start position.
//
// Scientific limit: the drill loads the oculomotor near system. The app has no sensors for it — it measures neither
// eye movements, the number of movements, the near distance, a near point of convergence nor vergence speed. A session
// only records the time frame (planned/active duration, pauses), the optional relaxation and the user's self-report.
// No effect on general attention or concentration is claimed.

public enum Convergence {
    public static let drillId = "neuro-convergence"
    public static let version = 1
    public static let name = "Konvergenz & Divergenz"
    /// Alternative descriptive title.
    public static let alternativeTitle = "Augenliegestütze"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .visualControl,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .vergence,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Binocular near fixation with a deliberately changing vergence demand (fingertip moved towards "
                + "the nose and back); visual target binding and deliberate fixation.",
            rationale: "Oculomotor near-system practice drill. Without sensors neither eye movements, near distance, near point "
                + "of convergence nor vergence speed are measured; no effect on general attention or concentration is "
                + "claimed, and no isolated activation of brain areas."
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

// MARK: Mode, fixation target and configuration

/// The drill has exactly one mode. There is no digital variant and no mode selection.
public enum ConvergenceMode: String, Codable, Sendable, CaseIterable {
    case realWorld = "real-world"
}

/// What the user fixates. Instruction only: the app cannot know which one was used, so it is never stored per session.
public enum ConvergenceFixationTarget: String, Codable, Sendable, CaseIterable {
    /// Standard: the tip of the own index finger (no extra marking required).
    case indexFingertip
    /// Alternative: a pen or similar object with one clearly visible fixation point.
    case pen

    public static let standard = ConvergenceFixationTarget.indexFingertip
}

/// Time frame of one session. Everything else (approach speed, individual near limit, way back, pauses between
/// repetitions) is up to the user — there is no tempo, no repetition count and no distance.
public struct ConvergenceConfiguration: Codable, Sendable, Hashable {
    public var mode: ConvergenceMode
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    /// Optional relaxation after a completed session; not part of the training time.
    public var relaxationSeconds: Int

    public init(trainingDurationSeconds: Double = 30, preparationSeconds: Int = 3, relaxationSeconds: Int = 10) {
        mode = .realWorld
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
    }

    public var trainingDurationMs: Double { trainingDurationSeconds * 1000 }
    public var preparationMs: Double { Double(preparationSeconds) * 1000 }
    public var relaxationMs: Double { Double(relaxationSeconds) * 1000 }

    public var isValid: Bool { trainingDurationSeconds > 0 && preparationSeconds >= 0 && relaxationSeconds >= 0 }
}

/// Instruction texts (German UI copy), kept in the core so their completeness can be checked.
public enum ConvergenceInstructions {
    public static let subtitle = "Trainiere die kontrollierte Nahfixation deiner Augen."

    public static let positioning = """
        Setze oder stelle dich aufrecht hin.
        Halte deinen Kopf entspannt und möglichst ruhig.

        Strecke einen Arm bequem nach vorne aus und richte deinen Zeigefinger ungefähr auf Augenhöhe aus.

        Fixiere die Fingerkuppe mit beiden Augen.

        Alternativ kannst du einen Stift verwenden.
        """

    public static let execution = """
        Führe deinen Zeigefinger langsam zur Nase und halte deinen Blick auf der Fingerkuppe.

        Sobald die Fingerkuppe beginnt, unscharf oder doppelt zu erscheinen, stoppe.

        Bewege sie etwas zurück, bis du sie wieder klar und einfach wahrnehmen kannst.

        Führe den Finger anschließend langsam in die Ausgangsposition zurück.

        Wiederhole die Bewegung in deinem eigenen Tempo.
        """

    public static let trainingHint = "Präzision vor Geschwindigkeit."

    public static let safety = """
        Erzwinge keine Annäherung.

        Beende die Übung bei Schmerzen, deutlichem Schwindel, Kopfschmerzen oder anhaltenden Doppelbildern.
        """

    public static let penSafety = "Wenn du einen Stift verwendest: Führe nie die spitze Seite in Richtung Auge."
    public static let recurringComplaints = "Lass wiederholt auftretende oder anhaltende Sehbeschwerden fachlich abklären."

    /// K2 (approved V4): only the fixated fingertip is the stop signal, not the background.
    public static let fixationTargetHint = "Achte dabei nur auf die Fingerkuppe. Gegenstände dahinter können doppelt erscheinen, "
        + "während du die Fingerkuppe fixierst – sie sind nicht das Stoppsignal."
    /// K2 safety (approved V4, wording as given).
    public static let persistentDoubleVision = "Bleiben Doppelbilder bestehen, nachdem du wieder in die Ferne schaust, "
        + "beende die Übung und lass die Beschwerden fachlich abklären."
    /// S4 (V4): task demand of this drill is near vision and convergence.
    public static let riskGroups = "Wenn Nahsehen bei dir regelmäßig Kopfschmerzen, Doppelbilder oder Augenbeschwerden auslöst "
        + "oder du nach einer Gehirnerschütterung noch Beschwerden hast, kläre die Übung vorher augenärztlich oder orthoptisch ab."

    /// Complete safety notice: existing texts unchanged, then the V4 additions. Same list in the instructions and on the
    /// ready screen. No separate `NeuroSafety.recurringDoubleVision` here – `recurringComplaints` and `riskGroups`
    /// already cover recurring double vision (no duplicate).
    public static var safetyItems: [String] {
        safety.components(separatedBy: "\n\n") + [penSafety, persistentDoubleVision, recurringComplaints, riskGroups, NeuroSafety.urgent]
    }

    public static let noMeasurement = "Die App misst weder Augenbewegungen noch Nahdistanz oder Konvergenznahpunkt. "
        + "Gespeichert werden nur die Trainingszeit und deine Rückmeldung."

    public static let relaxationTitle = "Entspanne deinen Blick"
    public static let relaxationText = """
        Lass deinen Arm sinken.

        Schließe deine Augen oder richte deinen Blick entspannt in die Ferne.
        """
}

// MARK: Engine

public enum ConvergenceAudioCue: String, Codable, Sendable {
    /// The only audio signal of a session: one soft gong when the active training time is over.
    case completionGong
}

public enum ConvergenceEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    case finished
    case audio(ConvergenceAudioCue)
}

/// What the training screen shows at a given moment.
public struct ConvergenceFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    /// Preparation: 3 → 2 → 1. nil otherwise.
    public var countdown: Int?
    /// Training: remaining whole seconds (30 → 0), rounded up.
    public var remainingSeconds: Int?
}

/// Clock-free session engine: preparation countdown, training timer, end and the single gong. The presentation layer
/// passes monotonic session ms; the engine never reads a clock. State is always derived from the current active time
/// (`PausableTimeline`), so pauses never count and late frames never drift.
public struct ConvergenceSessionEngine: Sendable {
    public let configuration: ConvergenceConfiguration
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var lastCountdown: Int?
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [ConvergenceAudioCue] = []

    public init(configuration: ConvergenceConfiguration) { self.configuration = configuration }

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
    public mutating func tick(atMs ms: Double) -> [ConvergenceEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [ConvergenceEngineEvent] = []
        let active = timeline.activeMs(atMs: ms)
        if active < preparationMs {
            let n = Int(((preparationMs - active) / 1000).rounded(.up))
            if n != lastCountdown { lastCountdown = n; events.append(.preparationCountdown(n)) }
            return events
        }
        if !trainingStarted { trainingStarted = true; events.append(.trainingStarted) }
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

    /// Pure view of the state at `ms` (does not advance the engine).
    public func frame(atMs ms: Double) -> ConvergenceFrame {
        if isAborted { return ConvergenceFrame(phase: .aborted) }
        if isFinished { return ConvergenceFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return ConvergenceFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return ConvergenceFrame(phase: paused ? .paused : .preparation,
                                    countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        return ConvergenceFrame(phase: paused ? .paused : .training,
                                remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)))
    }
}

/// Optional relaxation after a completed session ("Entspanne deinen Blick"). Separate timeline: it never adds to the
/// training time and has no audio.
public struct ConvergenceRelaxationTimer: Sendable {
    public let durationMs: Double
    public private(set) var timeline = PausableTimeline()

    public init(durationMs: Double) { self.durationMs = durationMs }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { timeline.pause(atMs: ms) }
    public mutating func resume(atMs ms: Double) { timeline.resume(atMs: ms) }

    public func elapsedMs(atMs ms: Double) -> Double { min(durationMs, timeline.activeMs(atMs: ms)) }
    public func isElapsed(atMs ms: Double) -> Bool { timeline.startedAtMs != nil && timeline.activeMs(atMs: ms) >= durationMs }
    /// Remaining whole seconds (10 → 0), rounded up.
    public func remainingSeconds(atMs ms: Double) -> Int { Int(((durationMs - elapsedMs(atMs: ms)) / 1000).rounded(.up)) }
}

// MARK: Session data

public enum ConvergenceFixationAnswer: String, Codable, Sendable, CaseIterable {
    case clearThroughout
    case mostlyClear
    case partlyDifficult
    case notReliable
}

public enum ConvergenceSymptom: String, Codable, Sendable, CaseIterable {
    case eyeStrain
    case headache
    case dizziness
    case doubleVisionOrVisualDisturbance
}

/// Subjective self-report after a session. Never an objective measure.
public struct ConvergenceFeedback: Codable, Sendable, Hashable {
    public var fixation: ConvergenceFixationAnswer?
    /// Empty = "Keine" (no symptoms) when `symptomsAnswered` is true.
    public var symptoms: [ConvergenceSymptom]
    public var symptomsAnswered: Bool
    public var recordedAt: Date

    public init(fixation: ConvergenceFixationAnswer?, symptoms: [ConvergenceSymptom], symptomsAnswered: Bool, recordedAt: Date) {
        self.fixation = fixation
        self.symptoms = symptoms
        self.symptomsAnswered = symptomsAnswered
        self.recordedAt = recordedAt
    }

    public var reportedSymptoms: Bool { !symptoms.isEmpty }
    /// With any reported symptom a safety notice is shown; the app never recommends a progression on its own.
    public var showsSafetyNotice: Bool { reportedSymptoms }
}

public struct ConvergencePause: Codable, Sendable, Hashable {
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

/// How the optional relaxation ended. Its duration is stored separately from the training time.
public struct ConvergenceRelaxation: Codable, Sendable, Hashable {
    public enum Outcome: String, Codable, Sendable { case completed, skipped }
    public var plannedSeconds: Int
    public var outcome: Outcome
    public var elapsedMs: Double

    public init(plannedSeconds: Int, outcome: Outcome, elapsedMs: Double) {
        self.plannedSeconds = plannedSeconds
        self.outcome = outcome
        self.elapsedMs = elapsedMs
    }
}

/// Everything a Konvergenz-&-Divergenz session stores (in `SessionRecord.convergence`): time frame, pauses, the optional
/// relaxation and the self-report. No movement count, no distance, no near point, no speed, no score.
public struct ConvergenceRecord: Codable, Sendable, Hashable {
    public var modeId: ConvergenceMode
    public var configuration: ConvergenceConfiguration
    public var plannedDurationSeconds: Double
    /// Active training time (preparation, pauses and relaxation excluded).
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    /// Audio cues issued (expected: exactly one completion gong for a completed session, none otherwise).
    public var audioCues: [ConvergenceAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: ConvergenceFeedback?

    public init(configuration: ConvergenceConfiguration) {
        modeId = configuration.mode
        self.configuration = configuration
        plannedDurationSeconds = configuration.trainingDurationSeconds
        activeTrainingMs = 0
        pauses = []
        audioCues = []
    }
}

/// History of the drill, separate from all other drills. Descriptive lines only (no scores, no rankings, no claims of
/// objective improvement).
public enum ConvergenceHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let activeSeconds: Double
        public let completed: Bool
        public let feedback: ConvergenceFeedback?
    }

    public static func entries(_ sessions: [SessionRecord]) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == Convergence.drillId, let r = s.convergence else { return nil }
            return Entry(id: s.id, date: s.createdAt, activeSeconds: r.activeTrainingMs / 1000,
                         completed: s.phase == .completed, feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    /// e.g. "30 Sekunden · Selbstgesteuert".
    public static func summary(activeSeconds: Double) -> String {
        "\(Int(activeSeconds.rounded())) Sekunden · Selbstgesteuert"
    }
}
