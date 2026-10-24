import Foundation

// Neurodrill 03 — Peripheres Sehen & Peripheres Tippen. Two equal modes:
// - Display mode ("Peripheres Sehen"): landscape, a static orange fixation cross in the centre, one green target at a
//   time in the outer screen band; the user taps it while keeping the gaze on the cross. A target that is not tapped
//   within 3 s of active time times out and the next one appears. Hits and timeouts are task metrics only.
// - Real-world mode ("Peripheres Tippen"): screen-free, fully self-paced hand/finger movements in the peripheral visual
//   field while fixating a point on a wall. The app only provides the time frame.
//
// Scientific limit: without eye tracking the app cannot check whether the user really fixates centrally. No isolated
// activation of brain areas, no effect on general concentration, no immunity to distraction is claimed.

public enum PeripheralAttention {
    public static let drillId = "neuro-peripheral-attention"
    public static let version = 1
    public static let name = "Peripheres Sehen & Peripheres Tippen"

    public static let drill = DrillDefinition(
        id: drillId,
        version: version,
        name: name,
        category: .visualAttentionControl,
        primarySkill: .selectiveAttention,
        secondarySkills: [],
        phase: .stabilize,
        paradigm: .peripheralTargets,
        evidence: EvidenceMetadata(
            tier: .e1Mechanistic,
            neuroRoles: [.neuroCore],
            functionalTarget: "Central visual fixation with peripheral stimulus perception, spatial attention and visuo-motor "
                + "coordination (display); proprioceptively guided, coordinated hand and arm movements in the peripheral "
                + "visual field (real world).",
            rationale: "Neuro-athletic practice drill. Without eye tracking central fixation is not verified; hits and "
                + "timeouts are task metrics only. No isolated activation of brain areas, no effect on general "
                + "concentration and no resistance to distraction is claimed."
        ),
        safety: SafetyMetadata(loadedModalities: [.visual, .proprioceptive], stopCriteria: SafetyStopCriterion.allCases,
                               neverDuring: UnsafeContext.allCases),
        nominalDurationSeconds: 40,
        difficultyLevels: [],
        progression: ProgressionRules(allowedVariables: []),
        scoring: nil,
        transferTargets: []
    )
}

// MARK: Modes and configuration

public enum PeripheralMode: String, Codable, Sendable, CaseIterable {
    case display
    case realWorld = "real-world"
}

/// Display mode ("Peripheres Sehen"). All sizes in points; colours as hex.
public struct PeripheralDisplayConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int
    /// Active time a target stays without a valid touch before it times out.
    public var targetTimeoutSeconds: Double
    public var targetDiameterPoints: Double
    /// Invisible square touch area centred on the target.
    public var hitboxPoints: Double
    public var fixationCrossPoints: Double
    public var fixationColorHex: String
    public var targetColorHex: String
    /// Outer band in normalised coordinates: targets only where x < band, x > 1 − band, y < band or y > 1 − band.
    public var edgeBandFraction: Double
    /// Minimum distance (points, centre to centre) between two consecutive targets.
    public var minimumTargetDistancePoints: Double
    public var orientation: SaccadeOrientation

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10,
                targetTimeoutSeconds: Double = 3, targetDiameterPoints: Double = 20, hitboxPoints: Double = 48,
                fixationCrossPoints: Double = 24, fixationColorHex: String = "#FFB347", targetColorHex: String = "#77DD77",
                edgeBandFraction: Double = 0.15, minimumTargetDistancePoints: Double = 120,
                orientation: SaccadeOrientation = .landscape) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
        self.targetTimeoutSeconds = targetTimeoutSeconds
        self.targetDiameterPoints = targetDiameterPoints
        self.hitboxPoints = hitboxPoints
        self.fixationCrossPoints = fixationCrossPoints
        self.fixationColorHex = fixationColorHex
        self.targetColorHex = targetColorHex
        self.edgeBandFraction = edgeBandFraction
        self.minimumTargetDistancePoints = minimumTargetDistancePoints
        self.orientation = orientation
    }

    public var targetTimeoutMs: Double { targetTimeoutSeconds * 1000 }
}

/// Real-world mode ("Peripheres Tippen"): only the time frame. No BPM, no metronome, no signals.
public struct PeripheralRealWorldConfiguration: Codable, Sendable, Hashable {
    public var trainingDurationSeconds: Double
    public var preparationSeconds: Int
    public var relaxationSeconds: Int

    public init(trainingDurationSeconds: Double = 40, preparationSeconds: Int = 3, relaxationSeconds: Int = 10) {
        self.trainingDurationSeconds = trainingDurationSeconds
        self.preparationSeconds = preparationSeconds
        self.relaxationSeconds = relaxationSeconds
    }
}

public enum PeripheralModeConfiguration: Codable, Sendable, Hashable {
    case display(PeripheralDisplayConfiguration)
    case realWorld(PeripheralRealWorldConfiguration)

    public var mode: PeripheralMode {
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

    public var display: PeripheralDisplayConfiguration? {
        if case .display(let c) = self { return c }
        return nil
    }
}

/// Instruction texts (German UI copy), kept in the core so their completeness can be checked.
public enum PeripheralInstructions {
    public static let displayOptionText = "Fixiere einen Punkt in der Bildschirmmitte und erkenne periphere Ziele, ohne direkt zu ihnen zu schauen."
    public static let realWorldOptionText = "Trainiere die Wahrnehmung deiner Hände im peripheren Sichtfeld bei ruhiger zentraler Fixation."

    public static let displaySteps = [
        "Positioniere dein Smartphone möglichst stabil im Querformat.",
        "Wähle einen angenehmen Betrachtungsabstand, bei dem du die Ziele am Rand erkennen und erreichen kannst.",
        "Fixiere das orangefarbene Fadenkreuz in der Bildschirmmitte.",
        "Versuche, grüne Punkte in den äußeren Bildschirmbereichen wahrzunehmen, ohne direkt zu ihnen zu schauen.",
        "Tippe die Punkte an, während du deinen Blick möglichst auf dem Fadenkreuz hältst.",
        "Nach einer erfolgreichen Berührung erscheint ein neuer Punkt.",
        "Wird ein Punkt nicht getroffen, verschwindet er nach drei Sekunden automatisch.",
    ]
    public static let displayGaze = "Halte deinen Blick möglichst ruhig auf dem zentralen Fixationspunkt."
    public static let displaySafety = [
        "Erzwinge keine Blickhaltung.",
        "Vermeide schmerzhafte Augenbewegungen und hektische Armbewegungen.",
        "Beende das Training bei deutlichen Beschwerden.",
    ]

    public static let realWorldPositioning = [
        "Setze oder stelle dich aufrecht und entspannt hin.",
        "Wähle einen kleinen Fixationspunkt an einer Wand.",
        "Positioniere dich in angenehmem Abstand zur Wand, beispielsweise ungefähr zwei Meter.",
        "Halte deinen Blick möglichst ruhig auf dem Fixationspunkt.",
        "Richte beide Arme bequem seitlich aus.",
        "Positioniere deine Hände so, dass du Fingerbewegungen im Augenwinkel wahrnehmen kannst.",
    ]
    public static let realWorldTraining = """
        Fixiere deinen Punkt an der Wand.

        Bewege deine Finger leicht und nimm die Bewegung im Augenwinkel wahr.

        Führe anschließend deinen linken Zeigefinger kontrolliert zur Nase und wieder zurück.

        Wiederhole die Bewegung mit dem rechten Zeigefinger.

        Halte deinen Blick möglichst auf dem Wandpunkt.

        Wiederhole die Bewegungen abwechselnd in deinem eigenen Tempo.
        """
    public static let realWorldSafety = [
        "Kein Druck auf Augen oder Nase.",
        "Keine ruckartigen Bewegungen.",
        "Keine erzwungene Schulterhaltung – positioniere die Arme bei Bedarf tiefer.",
        "Beende das Training bei deutlichen Beschwerden.",
    ]

    /// P3 (approved V4): keep the gaze on the wall point while the finger is near the nose.
    public static let realWorldNoseGaze = "Halte deinen Blick auch dann auf dem Wandpunkt, wenn der Finger in Nasennähe unscharf wird."
    /// P3 safety (approved V4, precised wording as given): the fixated wall point is the reference, so a finger that looks
    /// double near the nose is not a stop signal by itself – without calling new double vision harmless.
    public static let realWorldSymptomStop = "Wenn der fixierte Wandpunkt doppelt erscheint oder während der Übung Schwindel "
        + "beziehungsweise deutliche Sehbeschwerden auftreten, beende die Übung. Halten die Beschwerden an oder treten sie "
        + "wiederholt auf, lass sie fachlich abklären."
    /// S4 (V4): task demand of the display mode is steady fixation with stimuli at the screen edge.
    public static let displayRiskGroups = "Wenn du nach einer Gehirnerschütterung noch Beschwerden hast oder Reize am Bildschirmrand "
        + "bei dir Schwindel auslösen, kläre die Übung vorher fachlich ab."
    /// S4 (V4): task demand of the real-world mode is steady fixation with hand and arm movements.
    public static let realWorldRiskGroups = "Wenn du nach einer Gehirnerschütterung noch Beschwerden hast oder eine Schwindelerkrankung "
        + "bekannt ist, kläre die Übung vorher fachlich ab."

    /// Complete safety notices: existing texts unchanged, then the V4 additions (instructions and ready screen).
    public static var displaySafetyItems: [String] {
        displaySafety + [displayRiskGroups, NeuroSafety.recurringDoubleVision, NeuroSafety.urgent]
    }
    /// `realWorldSymptomStop` already asks for clarification of recurring complaints, so no separate
    /// `NeuroSafety.recurringDoubleVision` here (no duplicate).
    public static var realWorldSafetyItems: [String] {
        realWorldSafety + [realWorldSymptomStop, realWorldRiskGroups, NeuroSafety.urgent]
    }

    public static let noMeasurement = "Ohne Eye-Tracking kann die App nicht prüfen, ob du zentral fixierst. "
        + "Treffer und Timeouts beschreiben nur die Aufgabe, nicht deine Aufmerksamkeitsfähigkeit."
    public static let realWorldNoMeasurement = "Die App misst weder Blick noch Fingerbewegungen. "
        + "Gespeichert werden nur die Trainingszeit und deine Rückmeldung."

    public static let relaxationTitle = "Entspanne deinen Blick"
    public static let relaxationText = """
        Lass deine Hände sinken.

        Schließe deine Augen oder richte deinen Blick entspannt in die Ferne.
        """
}

// MARK: Layout

public enum PeripheralRegion: String, Codable, Sendable, CaseIterable {
    /// x < band (full height, corners included).
    case left
    /// x > 1 − band (full height, corners included).
    case right
    /// y < band, between the left and right bands (corners excluded).
    case top
    /// y > 1 − band, between the left and right bands (corners excluded).
    case bottom
}

public struct PeripheralRect: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public func intersects(_ o: PeripheralRect) -> Bool { x < o.maxX && o.x < maxX && y < o.maxY && o.y < maxY }
    public func contains(x px: Double, y py: Double) -> Bool { px >= x && px <= maxX && py >= y && py <= maxY }
}

/// Target geometry inside the usable (safe-area) training rect, in points relative to its top-left corner.
/// Pure, so it can be checked for any screen size.
public struct PeripheralLayout: Codable, Sendable, Hashable {
    public let width: Double
    public let height: Double
    /// Screen areas used by controls (timer at the top centre, pause/end at the bottom centre). No hitbox may overlap.
    public let reservedRects: [PeripheralRect]
    public let configuration: PeripheralDisplayConfiguration
    /// Regions that can hold at least one valid target position on this screen.
    public private(set) var availableRegions: [PeripheralRegion]

    /// Size of the timer label area at the top centre and of the control bar at the bottom centre.
    public static let timerArea = (width: 110.0, height: 30.0)
    public static let controlArea = (width: 240.0, height: 44.0)

    /// Returns nil if the screen cannot hold a valid layout (fewer than two usable regions): the start is then
    /// prevented with a message instead of producing invalid coordinates.
    public init?(width: Double, height: Double, configuration: PeripheralDisplayConfiguration) {
        guard width > 0, height > 0 else { return nil }
        self.width = width
        self.height = height
        self.configuration = configuration
        reservedRects = [
            PeripheralRect(x: (width - Self.timerArea.width) / 2, y: 0, width: Self.timerArea.width, height: Self.timerArea.height),
            PeripheralRect(x: (width - Self.controlArea.width) / 2, y: height - Self.controlArea.height,
                           width: Self.controlArea.width, height: Self.controlArea.height),
        ]
        availableRegions = []
        let available = PeripheralRegion.allCases.filter { hasValidPosition(in: $0) }
        guard available.count >= 2 else { return nil }
        availableRegions = available
    }

    public var margin: Double { max(configuration.hitboxPoints, configuration.targetDiameterPoints) / 2 }
    public var centerX: Double { width / 2 }
    public var centerY: Double { height / 2 }

    /// Candidate range of target centres for a region (before the reserved-area check). nil if empty.
    public func range(of region: PeripheralRegion) -> (x: ClosedRange<Double>, y: ClosedRange<Double>)? {
        let b = configuration.edgeBandFraction, m = margin
        let epsilon = 0.001
        let x: ClosedRange<Double>?, y: ClosedRange<Double>?
        switch region {
        case .left:
            x = Self.range(m, min(width * b - epsilon, width - m)); y = Self.range(m, height - m)
        case .right:
            x = Self.range(max(width * (1 - b) + epsilon, m), width - m); y = Self.range(m, height - m)
        case .top:
            x = Self.range(max(width * b, m), min(width * (1 - b), width - m)); y = Self.range(m, min(height * b - epsilon, height - m))
        case .bottom:
            x = Self.range(max(width * b, m), min(width * (1 - b), width - m)); y = Self.range(max(height * (1 - b) + epsilon, m), height - m)
        }
        guard let x, let y else { return nil }
        return (x, y)
    }

    private static func range(_ lo: Double, _ hi: Double) -> ClosedRange<Double>? { lo <= hi ? lo...hi : nil }

    public func hitbox(x: Double, y: Double) -> PeripheralRect {
        let h = configuration.hitboxPoints
        return PeripheralRect(x: x - h / 2, y: y - h / 2, width: h, height: h)
    }

    /// The region a centre belongs to (nil = not in the outer band).
    public func region(x: Double, y: Double) -> PeripheralRegion? {
        let nx = x / width, ny = y / height, b = configuration.edgeBandFraction
        if nx < b { return .left }
        if nx > 1 - b { return .right }
        if ny < b { return .top }
        if ny > 1 - b { return .bottom }
        return nil
    }

    /// A valid target centre: in the region, visible dot and whole hitbox inside the usable rect, no control overlap.
    public func isValid(x: Double, y: Double, region r: PeripheralRegion) -> Bool {
        let m = margin
        guard x >= m, x <= width - m, y >= m, y <= height - m, region(x: x, y: y) == r else { return false }
        let box = hitbox(x: x, y: y)
        return !reservedRects.contains { $0.intersects(box) }
    }

    private func hasValidPosition(in r: PeripheralRegion) -> Bool { !gridPositions(in: r).isEmpty }

    /// Deterministic grid of valid positions (4 pt steps); used to check availability and as placement fallback.
    public func gridPositions(in r: PeripheralRegion) -> [(x: Double, y: Double)] {
        guard let (xr, yr) = range(of: r) else { return [] }
        var out: [(x: Double, y: Double)] = []
        var x = xr.lowerBound
        while x <= xr.upperBound {
            var y = yr.lowerBound
            while y <= yr.upperBound {
                if isValid(x: x, y: y, region: r) { out.append((x, y)) }
                y += 4
            }
            x += 4
        }
        return out
    }
}

// MARK: Target generator

/// One planned target position.
public struct PeripheralPlacement: Sendable, Hashable {
    public var region: PeripheralRegion
    public var x: Double
    public var y: Double
    public var normalizedX: Double
    public var normalizedY: Double
}

/// Reproducible, seed-based target positions (SplitMix64 `SeededGenerator`).
/// - Region: never the previous region; chosen at random with weights that favour regions shown less often so far, so
///   the four regions occur roughly equally often without a fixed, predictable cycle.
/// - Position: uniformly random inside the region; at least `minimumTargetDistancePoints` from the previous target.
public struct PeripheralTargetGenerator: Sendable {
    public let layout: PeripheralLayout
    public let seed: UInt64
    private var rng: SeededGenerator
    public private(set) var counts: [PeripheralRegion: Int] = [:]
    public private(set) var previous: PeripheralPlacement?

    public init(layout: PeripheralLayout, seed: UInt64) {
        self.layout = layout
        self.seed = seed
        rng = SeededGenerator(seed: seed)
    }

    public mutating func next() -> PeripheralPlacement {
        var candidates = layout.availableRegions.filter { $0 != previous?.region }
        if candidates.isEmpty { candidates = layout.availableRegions }
        // Try regions in weighted-random order until one yields a position far enough from the previous target.
        while !candidates.isEmpty {
            let region = pickWeighted(candidates)
            if let p = place(in: region) {
                counts[region, default: 0] += 1
                previous = p
                return p
            }
            candidates.removeAll { $0 == region }
        }
        // Fallback (tiny screens): farthest valid grid position from the previous target in any other region.
        let regions = layout.availableRegions.filter { $0 != previous?.region }
        let all = (regions.isEmpty ? layout.availableRegions : regions).flatMap { r in layout.gridPositions(in: r).map { (r, $0) } }
        let best = all.max { distance($0.1.x, $0.1.y) < distance($1.1.x, $1.1.y) }!
        let p = placement(best.0, best.1.x, best.1.y)
        counts[best.0, default: 0] += 1
        previous = p
        return p
    }

    private func distance(_ x: Double, _ y: Double) -> Double {
        guard let p = previous else { return .infinity }
        return ((x - p.x) * (x - p.x) + (y - p.y) * (y - p.y)).squareRoot()
    }

    private func placement(_ r: PeripheralRegion, _ x: Double, _ y: Double) -> PeripheralPlacement {
        PeripheralPlacement(region: r, x: x, y: y, normalizedX: x / layout.width, normalizedY: y / layout.height)
    }

    private mutating func pickWeighted(_ regions: [PeripheralRegion]) -> PeripheralRegion {
        let maxCount = layout.availableRegions.map { counts[$0, default: 0] }.max() ?? 0
        let weights = regions.map { 1 + 3 * Double(maxCount - counts[$0, default: 0]) }
        var u = Double.random(in: 0..<weights.reduce(0, +), using: &rng)
        for (r, w) in zip(regions, weights) {
            if u < w { return r }
            u -= w
        }
        return regions[regions.count - 1]
    }

    private mutating func place(in r: PeripheralRegion) -> PeripheralPlacement? {
        guard let (xr, yr) = layout.range(of: r) else { return nil }
        for _ in 0..<64 {
            let x = Double.random(in: xr, using: &rng), y = Double.random(in: yr, using: &rng)
            if layout.isValid(x: x, y: y, region: r), distance(x, y) >= layout.configuration.minimumTargetDistancePoints {
                return placement(r, x, y)
            }
        }
        return nil
    }
}

// MARK: Session data

public enum PeripheralTargetOutcome: String, Codable, Sendable {
    /// Valid touch inside the hitbox.
    case hit
    /// No valid touch within the timeout (active time). Not an attention error, only a task event.
    case timeout
    /// Still active when the training time ended.
    case sessionEnded
    /// Still active when the session was aborted.
    case aborted
}

public struct PeripheralTouch: Codable, Sendable, Hashable {
    /// `UITouch.timestamp` on the session clock (ms).
    public var timestampMs: Double
    /// Position in the usable training rect (points).
    public var x: Double
    public var y: Double
}

/// One target episode (raw data).
public struct PeripheralTargetRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var region: PeripheralRegion
    public var normalizedX: Double
    public var normalizedY: Double
    /// Centre in the usable training rect (points).
    public var x: Double
    public var y: Double
    public var diameterPoints: Double
    public var hitboxPoints: Double
    /// Active time (incl. preparation) and session time at which the target was due.
    public var plannedActiveMs: Double
    public var plannedSessionMs: Double
    /// Display-link timing of the frame that showed it (estimated, not a measured pixel onset).
    public var presentation: PresentationTiming?
    /// Active time at the estimated display time (start of the timeout).
    public var onsetActiveMs: Double?
    public var outcome: PeripheralTargetOutcome?
    public var resolvedAtSessionMs: Double?
    public var touch: PeripheralTouch?
    /// Valid touch time − estimated display time.
    public var reactionTimeMs: Double?
}

public enum PeripheralIgnoredReason: String, Codable, Sendable {
    /// Touch while a target was visible, but outside its hitbox (a miss). The target stays active.
    case outsideHitbox
    /// Preparation, pause, after the end or after an abort.
    case notInTraining
    /// No target visible yet (e.g. the next one is not on screen yet).
    case noVisibleTarget
    /// Touch happened before the current target was shown (belongs to an earlier one / duplicate event).
    case beforeTargetOnset
    /// Touch happened after the current target's timeout.
    case afterTargetDeadline
    /// Touch happened while the session was paused (event delivered after resuming).
    case duringPause
}

public struct PeripheralInvalidTouch: Codable, Sendable, Hashable {
    public var touch: PeripheralTouch
    public var reason: PeripheralIgnoredReason
    public var activeTargetId: Int?
}

public enum PeripheralTouchResult: Equatable, Sendable {
    case hit(targetId: Int, reactionTimeMs: Double)
    case ignored(PeripheralIgnoredReason)
}

public enum PeripheralEngineEvent: Equatable, Sendable {
    case preparationCountdown(Int)
    case trainingStarted
    /// A new target is due; the presentation layer shows it and reports the timing with `markPresented`.
    case targetActivated(Int)
    case targetTimedOut(Int)
    case finished
    case audio(ConvergenceAudioCue)
}

public struct PeripheralFrame: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case notStarted, preparation, training, paused, finished, aborted }
    public var phase: Phase
    public var countdown: Int?
    public var remainingSeconds: Int?
}

// MARK: Engine

/// Clock-free engine for both modes: preparation countdown, training timer, end and the single gong — plus, in the
/// display mode, the target episodes (one active target, hit, timeout, next target). The presentation layer passes
/// monotonic session ms; the engine never reads a clock. Times derive from the active time (`PausableTimeline`), so
/// pauses never count and late frames never drift.
public struct PeripheralSessionEngine: Sendable {
    public let configuration: PeripheralModeConfiguration
    public private(set) var timeline = PausableTimeline()
    public private(set) var isFinished = false
    public private(set) var isAborted = false
    public private(set) var lastCountdown: Int?
    public private(set) var trainingStarted = false
    public private(set) var audioCues: [ConvergenceAudioCue] = []
    public private(set) var targets: [PeripheralTargetRecord] = []
    public private(set) var invalidTouches: [PeripheralInvalidTouch] = []
    /// Session ms of the last resume; touches stamped before it happened during the pause.
    public private(set) var lastResumeAtMs: Double?
    private var generator: PeripheralTargetGenerator?

    /// `layout` and `seed` are required for the display mode and ignored for the real-world mode.
    public init(configuration: PeripheralModeConfiguration, layout: PeripheralLayout? = nil, seed: UInt64 = 0) {
        self.configuration = configuration
        if configuration.mode == .display, let layout { generator = PeripheralTargetGenerator(layout: layout, seed: seed) }
    }

    public var layout: PeripheralLayout? { generator?.layout }
    public var seed: UInt64? { generator?.seed }
    public var preparationMs: Double { configuration.preparationMs }
    public var trainingDurationMs: Double { configuration.trainingDurationMs }
    private var timeoutMs: Double { configuration.display?.targetTimeoutMs ?? .infinity }

    /// The unresolved target (shown or about to be shown). At most one exists at any time.
    public var activeTarget: PeripheralTargetRecord? { targets.last.flatMap { $0.outcome == nil ? $0 : nil } }
    /// Active target that is due but not yet on screen.
    public var pendingTarget: PeripheralTargetRecord? { activeTarget.flatMap { $0.presentation == nil ? $0 : nil } }
    public var hitCount: Int { targets.filter { $0.outcome == .hit }.count }
    public var timeoutCount: Int { targets.filter { $0.outcome == .timeout }.count }

    public mutating func start(atMs ms: Double) { timeline.start(atMs: ms) }
    public mutating func pause(atMs ms: Double) { if !isFinished && !isAborted { timeline.pause(atMs: ms) } }
    public mutating func resume(atMs ms: Double) {
        guard timeline.isPaused else { return }
        timeline.resume(atMs: ms)
        lastResumeAtMs = ms
    }
    public mutating func abort(atMs ms: Double) {
        guard !isFinished, !isAborted else { return }
        timeline.pause(atMs: ms)
        isAborted = true
        resolveActive(.aborted, atMs: ms)
    }

    public func trainingActiveMs(atMs ms: Double) -> Double {
        min(trainingDurationMs, max(0, timeline.activeMs(atMs: ms) - preparationMs))
    }

    private var isTraining: Bool { trainingStarted && !isFinished && !isAborted && !timeline.isPaused }

    /// Advances to `ms` and returns what changed. Late frames jump straight to the current state.
    public mutating func tick(atMs ms: Double) -> [PeripheralEngineEvent] {
        guard timeline.startedAtMs != nil, !isFinished, !isAborted, !timeline.isPaused else { return [] }
        var events: [PeripheralEngineEvent] = []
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
            resolveActive(.sessionEnded, atMs: ms)
            events.append(.finished)
            if !audioCues.contains(.completionGong) {
                audioCues.append(.completionGong)
                events.append(.audio(.completionGong))
            }
            return events
        }
        guard generator != nil else { return events }
        if let t = activeTarget, let onset = t.onsetActiveMs, active - onset >= timeoutMs {
            resolveActive(.timeout, atMs: ms)
            events.append(.targetTimedOut(t.id))
        }
        if activeTarget == nil, let id = activateNext(atMs: ms) { events.append(.targetActivated(id)) }
        return events
    }

    /// Reports that the pending target was drawn in the frame described by `timing`.
    public mutating func markPresented(targetId: Int, timing: PresentationTiming) {
        guard let i = targets.indices.last, targets[i].id == targetId, targets[i].outcome == nil, targets[i].presentation == nil
        else { return }
        targets[i].presentation = timing
        targets[i].onsetActiveMs = timeline.activeMs(atMs: timing.estimatedDisplayMs)
    }

    /// A touch-down at `t` (its own timestamp, session ms) at `x, y` in the usable rect, handled at `now`.
    /// Only a touch inside the visible active target's hitbox, stamped between its display and its timeout, is a hit.
    /// A hit resolves the target immediately and activates the next one (shown in the next frame).
    public mutating func touch(atMs t: Double, x: Double, y: Double, processedAtMs now: Double) -> PeripheralTouchResult {
        let touch = PeripheralTouch(timestampMs: t, x: x, y: y)
        func ignore(_ reason: PeripheralIgnoredReason) -> PeripheralTouchResult {
            if generator != nil { invalidTouches.append(PeripheralInvalidTouch(touch: touch, reason: reason, activeTargetId: activeTarget?.id)) }
            return .ignored(reason)
        }
        guard isTraining, generator != nil else { return ignore(.notInTraining) }
        if let r = lastResumeAtMs, t < r { return ignore(.duringPause) }
        guard let target = activeTarget, let presented = target.presentation, let onset = target.onsetActiveMs
        else { return ignore(.noVisibleTarget) }
        guard t >= presented.estimatedDisplayMs else { return ignore(.beforeTargetOnset) }
        guard timeline.activeMs(atMs: t) - onset < timeoutMs else { return ignore(.afterTargetDeadline) }
        guard let layout, layout.hitbox(x: target.x, y: target.y).contains(x: x, y: y) else { return ignore(.outsideHitbox) }
        let rt = t - presented.estimatedDisplayMs
        let i = targets.count - 1
        targets[i].touch = touch
        targets[i].reactionTimeMs = rt
        resolveActive(.hit, atMs: now)
        _ = activateNext(atMs: now)
        return .hit(targetId: target.id, reactionTimeMs: rt)
    }

    private mutating func resolveActive(_ outcome: PeripheralTargetOutcome, atMs ms: Double) {
        guard let i = targets.indices.last, targets[i].outcome == nil else { return }
        targets[i].outcome = outcome
        targets[i].resolvedAtSessionMs = ms
    }

    private mutating func activateNext(atMs ms: Double) -> Int? {
        guard var g = generator, let config = configuration.display else { return nil }
        let p = g.next()
        generator = g
        let id = targets.count
        targets.append(PeripheralTargetRecord(
            id: id, region: p.region, normalizedX: p.normalizedX, normalizedY: p.normalizedY, x: p.x, y: p.y,
            diameterPoints: config.targetDiameterPoints, hitboxPoints: config.hitboxPoints,
            plannedActiveMs: timeline.activeMs(atMs: ms), plannedSessionMs: ms))
        return id
    }

    /// Pure view of the state at `ms` (does not advance the engine).
    public func frame(atMs ms: Double) -> PeripheralFrame {
        if isAborted { return PeripheralFrame(phase: .aborted) }
        if isFinished { return PeripheralFrame(phase: .finished, remainingSeconds: 0) }
        guard timeline.startedAtMs != nil else { return PeripheralFrame(phase: .notStarted) }
        let active = timeline.activeMs(atMs: ms)
        let paused = timeline.isPaused
        if active < preparationMs {
            return PeripheralFrame(phase: paused ? .paused : .preparation, countdown: Int(((preparationMs - active) / 1000).rounded(.up)))
        }
        let training = min(trainingDurationMs, active - preparationMs)
        return PeripheralFrame(phase: paused ? .paused : .training,
                               remainingSeconds: Int(((trainingDurationMs - training) / 1000).rounded(.up)))
    }
}

// MARK: Records

public enum PeripheralFixationAnswer: String, Codable, Sendable, CaseIterable {
    case throughout
    case mostly
    case partly
    case notReliable
}

/// Subjective self-report after a session. Never an objective measure (no eye tracking).
public struct PeripheralFeedback: Codable, Sendable, Hashable {
    public var fixation: PeripheralFixationAnswer?
    /// Empty = "Keine" when `symptomsAnswered` is true.
    public var symptoms: [ConvergenceSymptom]
    public var symptomsAnswered: Bool
    public var recordedAt: Date

    public init(fixation: PeripheralFixationAnswer?, symptoms: [ConvergenceSymptom], symptomsAnswered: Bool, recordedAt: Date) {
        self.fixation = fixation
        self.symptoms = symptoms
        self.symptomsAnswered = symptomsAnswered
        self.recordedAt = recordedAt
    }

    public var reportedSymptoms: Bool { !symptoms.isEmpty }
    public var showsSafetyNotice: Bool { reportedSymptoms }
}

/// Display-mode raw data: seed, geometry, every target episode and every touch that was not a hit.
public struct PeripheralDisplayData: Codable, Sendable, Hashable {
    public var seed: UInt64
    public var layoutWidthPoints: Double
    public var layoutHeightPoints: Double
    public var reservedRects: [PeripheralRect]
    public var availableRegions: [PeripheralRegion]
    public var targets: [PeripheralTargetRecord]
    public var invalidTouches: [PeripheralInvalidTouch]

    public init(seed: UInt64, layout: PeripheralLayout) {
        self.seed = seed
        layoutWidthPoints = layout.width
        layoutHeightPoints = layout.height
        reservedRects = layout.reservedRects
        availableRegions = layout.availableRegions
        targets = []
        invalidTouches = []
    }

    public var hitCount: Int { targets.filter { $0.outcome == .hit }.count }
    public var timeoutCount: Int { targets.filter { $0.outcome == .timeout }.count }
}

/// Everything a Peripheres-Sehen-&-Tippen session stores (in `SessionRecord.peripheralAttention`). Pause and relaxation
/// records share their shape with Neurodrill 02. No gaze measurement, no finger tracking, no score.
public struct PeripheralAttentionRecord: Codable, Sendable, Hashable {
    public var modeId: PeripheralMode
    public var configuration: PeripheralModeConfiguration
    public var plannedDurationSeconds: Double
    /// Active training time (preparation, pauses and relaxation excluded).
    public var activeTrainingMs: Double
    public var pauses: [ConvergencePause]
    public var trainingStartedAtSessionMs: Double?
    public var trainingEndedAtSessionMs: Double?
    public var audioCues: [ConvergenceAudioCue]
    public var relaxation: ConvergenceRelaxation?
    public var feedback: PeripheralFeedback?
    /// Display mode only.
    public var display: PeripheralDisplayData?

    public init(configuration: PeripheralModeConfiguration) {
        modeId = configuration.mode
        self.configuration = configuration
        plannedDurationSeconds = configuration.trainingDurationMs / 1000
        activeTrainingMs = 0
        pauses = []
        audioCues = []
    }
}

/// History of the drill, separated by mode. Task metrics and descriptive lines only.
public enum PeripheralHistory {
    public struct Entry: Sendable, Hashable, Identifiable {
        public let id: UUID
        public let date: Date
        public let mode: PeripheralMode
        public let activeSeconds: Double
        public let hits: Int?
        public let timeouts: Int?
        public let completed: Bool
        public let feedback: PeripheralFeedback?
    }

    public static func entries(_ sessions: [SessionRecord], mode: PeripheralMode) -> [Entry] {
        sessions.compactMap { s -> Entry? in
            guard s.drill?.drillId == PeripheralAttention.drillId, let r = s.peripheralAttention, r.modeId == mode else { return nil }
            return Entry(id: s.id, date: s.createdAt, mode: r.modeId, activeSeconds: r.activeTrainingMs / 1000,
                         hits: r.display?.hitCount, timeouts: r.display?.timeoutCount, completed: s.phase == .completed,
                         feedback: r.feedback)
        }
        .sorted { $0.date > $1.date }
    }

    public static func title(_ mode: PeripheralMode) -> String { mode == .display ? "Peripheres Sehen" : "Peripheres Tippen" }

    /// "40 Sekunden · 18 Treffer · 3 Timeouts" (display) / "40 Sekunden · Selbstgesteuert" (real world).
    public static func summary(_ e: Entry) -> String {
        let duration = "\(Int(e.activeSeconds.rounded())) Sekunden"
        if e.mode == .display, let hits = e.hits, let timeouts = e.timeouts {
            return "\(duration) · \(hits) Treffer · \(timeouts) \(timeouts == 1 ? "Timeout" : "Timeouts")"
        }
        return "\(duration) · Selbstgesteuert"
    }
}
