import Foundation

// BREATH-004 4-7-8 Breathing – B4.3: everything the functional screens show and decide, clock-free and testable here
// (the SwiftUI / UIKit views in FocusUI only render it): the user texts, the mandatory instructions with their explicit
// version, the screen flow (introduction → instructions → ready → session → completion), the per-frame session
// presentation (phase, countdown, cycle, remaining time, figure fill, VoiceOver text) and the completion summary built
// from the stored record. No score, no progression, no claim about sleep or physiology.
//
// Evidence status of the texts (B4.3 check, docs/BREATH_004_ARCHITECTURE.md §14.6): Vierra 2022 and Zaccaro 2018 read in
// full text, Aktaş 2023 and Marchant 2025 as abstracts only. The texts therefore say only what all of them carry: few
// small studies, short-term changes right after practice, no shown effect on falling asleep or sleep quality, other
// slow rhythms at least as suitable.

// MARK: Texts

extension FourSevenEightTexts {
    public static let subtitle = "Ruhig einatmen · locker halten · lang ausatmen"
    public static let category = "Sleep & Recovery"
    public static let goal = "Zur Ruhe kommen, Schlaf vorbereiten"
    public static let equipment = "Sitzen oder Liegen"
    public static let coreStatement = "Eine ruhige, strukturierte Atemübung zum Herunterfahren: vier Zyklen aus Einatmen, "
        + "lockerem Halten und langem Ausatmen im Verhältnis 4 : 7 : 8."

    public static let whatTitle = "So geht die Übung"
    public static let what = "Du atmest ruhig ein, hältst die Luft locker an und atmest langsam und verlängert aus. Nach vier "
        + "vollständigen Zyklen endet die Übung, und du atmest normal weiter."
    public static let ratioTitle = "Das Verhältnis zählt"
    // Source status (B4.4): the counting and "ratio before seconds" come from widely used handouts of the classic
    // instruction; the original wording was not available – hence "verbreiteten", not "ursprünglichen".
    public static let ratio = "In der verbreiteten Anleitung zählt man. Entscheidend ist das Verhältnis 4 : 7 : 8, nicht die "
        + "genaue Sekunde. „Klassisch“ zählt eine Sekunde pro Zählzeit, „Ruhiger Einstieg“ etwas schneller."
    public static let optionalTitle = "Kann, muss nicht"
    public static let optional = "Manche legen die Zungenspitze hinter die oberen Schneidezähne und atmen hörbar durch den Mund "
        + "aus. Das ist freiwillig – atme so, wie es für dich angenehm ist."
    public static let expectationTitle = "Was du erwarten kannst"
    public static let expectation = "Die Übung kann ein ruhiger Teil deiner Abendroutine sein. Sie garantiert kein schnelleres "
        + "Einschlafen."
    public static let evidenceTitle = "Was bekannt ist"
    // "kurzfristig": Vierra 2022 measured right after practice (full text); Aktaş 2023 reports a post-test after the
    // intervention (abstract) – neither looked at long-term effects.
    public static let evidence = "4-7-8 wurde bisher nur in wenigen kleinen Studien untersucht, die kurzfristige Veränderungen "
        + "gemessen haben. Eine Wirkung auf das Einschlafen oder die Schlafqualität ist für 4-7-8 nicht nachgewiesen. In einem Vergleich "
        + "schnitt ruhiges Atmen mit etwa sechs Atemzügen pro Minute mindestens ebenso gut ab."
    public static let noScoreNote = "Es wird nichts gemessen und nichts bewertet. Du siehst nur, wie viele Zyklen du vollständig "
        + "geatmet hast."

    /// Safety card (introduction, ready screen and the last instruction step use the same sentences).
    public static let safetyItems = [
        "Übe nur im Sitzen oder Liegen – nie beim Autofahren, im oder am Wasser oder bei Tätigkeiten, die Aufmerksamkeit brauchen.",
        "Bei unangenehmem Atemdrang, Schwindel, Unruhe oder Unwohlsein: normal weiteratmen und die Übung beenden.",
        "Bei Atemwegs- oder Herz-Kreislauf-Erkrankungen, in der Schwangerschaft oder wenn du unsicher bist, hol dir vorher "
            + "ärztlichen Rat.",
    ]

    /// The one sentence the instructions highlight: the rhythm is an offer, not a task.
    public static let coreRule = "Du musst den Rhythmus nicht schaffen. Ist das Halten zu lang, verkürze es oder atme normal – "
        + "das ist in Ordnung."

    // Ready
    public static let readyTitle = "Bereit für 4-7-8"
    public static let variantChoiceTitle = "Tempo"
    public static let readyPoints = [
        "Setz oder leg dich bequem hin.",
        "Atme ruhig ein – nie bis zum Maximum.",
        "Halte locker, ohne zu pressen. Du kannst jederzeit normal weiteratmen.",
    ]
    public static let hapticsTitle = "Haptik bei jedem Phasenwechsel"
    public static let hapticsNote = "Ein leichtes Signal, wenn Einatmen, Halten oder Ausatmen beginnt. Standardmäßig aus."
    public static let soundTitle = "Endton"
    public static let soundNote = "Ein leiser Gong nach dem letzten Ausatmen. Folgt dem Stummschalter. Standardmäßig aus."
    public static let eyesClosedNote = "Mit geschlossenen Augen nimmst du die Phasen nur über die Haptik oder VoiceOver wahr."
    public static let startButton = "4-7-8 starten"
    public static let flowNote = "3 Sekunden Vorbereitung, dann vier Zyklen. Pausieren oder Beenden geht jederzeit; nach einer "
        + "Pause beginnt ein neuer, vollständiger Zyklus."

    public static func durationFact(_ v: FourSevenEightVariant) -> String {
        let seconds = v.cycleMs * Double(FourSevenEight.cycles) / 1000
        return "4 Zyklen · " + BreathTexts.duration(seconds)
    }

    public static func cycleFact(_ v: FourSevenEightVariant) -> String {
        let s = v.cycleMs / 1000
        return (s == s.rounded() ? String(Int(s)) : String(format: "%.2f", s).replacingOccurrences(of: ".", with: ",")) + " s"
    }

    /// VoiceOver form of a timing, e.g. "Einatmen 3 Sekunden, Halten 5,25 Sekunden, Ausatmen 6 Sekunden".
    public static func spokenTiming(_ v: FourSevenEightVariant) -> String {
        zip(["Einatmen", "Halten", "Ausatmen"], [v.inhaleMs, v.holdMs, v.exhaleMs]).map { word, ms in
            let s = ms / 1000
            let n = s == s.rounded() ? String(Int(s)) : String(format: "%.2f", s).replacingOccurrences(of: ".", with: ",")
            return "\(word) \(n) Sekunden"
        }.joined(separator: ", ")
    }

    // Session
    public static let preparationTitle = "Gleich geht es los"
    public static let preparationHint = "Atme noch einmal ganz normal."

    /// Short calm hint under the phase word – never a call to breathe deeply or to hold on.
    public static func phaseHint(_ phase: BreathPhase) -> String {
        switch phase {
        case .inhale: "Ruhig, nicht bis zum Maximum"
        case .holdFull, .holdEmpty: "Locker halten · Nicht pressen"
        case .exhale: "Sanft und lang ausströmen lassen"
        case .topUp: ""
        }
    }

    public static let pauseTitle = "Pausiert"
    public static let pauseBackgrounded = "Die App war im Hintergrund. Die Übung ist angehalten."
    public static let resumeButton = "Neuen Zyklus beginnen"
    public static let endButton = "Übung beenden"
    public static let figureNote = "Die Figur zeigt den Rhythmus. Deine Atmung wird nicht gemessen."

    // Completion
    public static let completedTitle = "Atemübung abgeschlossen"
    public static let abortedTitle = "Atemübung beendet"
    public static let completedNote = "Atme jetzt einfach normal weiter."
    /// Under the history list: both tempos are shown, never compared or ranked.
    public static let historyNote = "Jede Session zeigt ihr Tempo. „Klassisch“ und „Ruhiger Einstieg“ werden nicht miteinander "
        + "verglichen und nicht bewertet."
    public static let abortedNote = "Auch ein kürzerer Teil ist in Ordnung. Atme jetzt einfach normal weiter."

    public static func remaining(seconds: Int) -> String { String(format: "Restzeit %d:%02d", seconds / 60, seconds % 60) }

    public static func spokenRemaining(seconds: Int) -> String {
        if seconds < 60 { return seconds == 1 ? "noch 1 Sekunde" : "noch \(seconds) Sekunden" }
        let m = seconds / 60, s = seconds % 60
        let minutes = m == 1 ? "1 Minute" : "\(m) Minuten"
        return s == 0 ? "noch \(minutes)" : "noch \(minutes) \(s) Sekunden"
    }

    /// Every user-facing BREATH-004 text (for wording tests).
    public static var allUserFacing: [String] {
        [subtitle, goal, equipment, coreStatement, what, ratio, optional, expectation, evidence, noScoreNote, coreRule, readyTitle,
         hapticsNote, soundNote, eyesClosedNote, flowNote, preparationTitle, preparationHint, pauseNote, pauseBackgrounded,
         figureNote, completedNote, abortedNote, modeDescription, modeEvidence, endNote, durationText]
            + safetyItems + readyPoints + FourSevenEightVariant.allCases.map(variantDescription)
            + [BreathPhase.inhale, .holdFull, .exhale].map(phaseHint)
            + FourSevenEightInstructions.steps.flatMap { [$0.title] + $0.paragraphs }
    }
}

// MARK: Mandatory instructions (explicit version)

/// The mandatory instructions before the first session (both tempos: the technique is the same). Their completion is
/// stored as an explicit version (`InstructionStatusStore`, drill × mode), so editorial changes do not reset it – but a
/// **safety-relevant change raises `version`** and makes the instructions mandatory again. The pinned fingerprint makes
/// every text change visible in the tests: either raise the version (safety-relevant) or re-pin it (purely editorial).
public enum FourSevenEightInstructions {
    public struct Step: Sendable, Equatable {
        public let title: String
        public let paragraphs: [String]
        public let isSafety: Bool
        /// The phase this step explains (the figure highlights it); nil for the other steps.
        public let phase: BreathPhase?
    }

    public static let version = 1
    public static let mode = BreathMode.fourSevenEight.rawValue
    /// Fingerprint of the texts approved as `version` (FNV-1a over titles and paragraphs, `InstructionProtocol`).
    public static let approvedFingerprint = "3fb587b8672b5dd"

    public static var requirement: InstructionRequirement {
        InstructionRequirement(drillId: FourSevenEight.drillId, mode: mode, version: version)
    }

    public static let steps: [Step] = [
        Step(title: "Bequem sitzen oder liegen",
             paragraphs: ["Setz oder leg dich so hin, dass du nichts halten musst. Schultern und Kiefer dürfen weich werden.",
                          "Vier Zyklen dauern etwa eine Minute."],
             isSafety: false, phase: nil),
        Step(title: "Ruhig einatmen",
             paragraphs: ["Atme ruhig durch die Nase ein – 4 Zählzeiten lang.",
                          "Nicht bis zum Maximum: Ein angenehmer, ruhiger Atemzug reicht."],
             isSafety: false, phase: .inhale),
        Step(title: "Locker halten",
             paragraphs: ["Halte die Luft 7 Zählzeiten locker an – ohne Druck in Brust oder Hals.",
                          "Nicht pressen. Wird der Atemdrang unangenehm, atme einfach aus und normal weiter."],
             isSafety: false, phase: .holdFull),
        Step(title: "Sanft ausatmen",
             paragraphs: ["Atme 8 Zählzeiten langsam und verlängert aus.",
                          "Sanft, ohne zu pressen – die Luft darf einfach ausströmen."],
             isSafety: false, phase: .exhale),
        Step(title: "Pausieren ist jederzeit in Ordnung",
             paragraphs: [FourSevenEightTexts.coreRule,
                          "Du kannst jederzeit pausieren oder beenden. Nach einer Pause beginnt ein neuer, vollständiger Zyklus – "
                              + "du holst kein Halten nach."],
             isSafety: false, phase: nil),
        Step(title: "Sicherheit", paragraphs: FourSevenEightTexts.safetyItems, isSafety: true, phase: nil),
    ]

    /// Fingerprint of the current texts.
    public static var fingerprint: String {
        InstructionProtocol(drillId: FourSevenEight.drillId, mode: mode, drillVersion: FourSevenEight.version,
                            texts: steps.flatMap { [$0.title] + $0.paragraphs }).fingerprint
    }

    /// Completed when the stored version is at least the current one (a skipped instruction is never stored).
    public static func isCompleted(completedVersion: Int?) -> Bool { (completedVersion ?? 0) >= version }
}

// MARK: Screen flow

/// The functional flow of BREATH-004 as a value type: which screen is shown and what each action leads to. The views
/// hold one of these and only render it; the instruction store is read and written by the view (UserDefaults).
public struct FourSevenEightFlow: Sendable, Equatable {
    public enum Step: Sendable, Equatable { case introduction, instructions, ready, session, completion }

    public private(set) var step: Step = .introduction
    public private(set) var variant: FourSevenEightVariant = .classic
    /// Both off by default (B4.1 D5), switchable on their own.
    public private(set) var hapticCues = false
    public private(set) var completionSound = false
    public private(set) var completedInstructionVersion: Int?
    /// Counts the sessions started from this flow (a new session view per start; nothing is restarted automatically).
    public private(set) var sessionNumber = 0
    /// Where the instructions return to ("Zurück" / finish).
    private var instructionsReturn: Step = .introduction

    public init(completedInstructionVersion: Int?) {
        self.completedInstructionVersion = completedInstructionVersion
    }

    public var instructionsCompleted: Bool { FourSevenEightInstructions.isCompleted(completedVersion: completedInstructionVersion) }
    /// Only instructions worked through before (current version) may be skipped.
    public var canSkipInstructions: Bool { instructionsCompleted }

    public var configuration: FourSevenEightConfiguration {
        FourSevenEightConfiguration(variant: variant, hapticCues: hapticCues, completionSound: completionSound)
    }

    /// "Training vorbereiten": the instructions the first time (or after a version change), otherwise the ready screen.
    public mutating func prepare() {
        guard step == .introduction else { return }
        if instructionsCompleted { step = .ready } else { openInstructions() }
    }

    /// "Anleitung ansehen" – repeatable from the introduction and the ready screen; the chosen options stay.
    public mutating func openInstructions() {
        guard step == .introduction || step == .ready else { return }
        instructionsReturn = step == .ready ? .ready : .introduction
        step = .instructions
    }

    /// Reached the end of the last step: returns the requirement to store, and continues to the ready screen.
    public mutating func finishInstructions() -> InstructionRequirement? {
        guard step == .instructions else { return nil }
        completedInstructionVersion = max(completedInstructionVersion ?? 0, FourSevenEightInstructions.version)
        step = .ready
        return FourSevenEightInstructions.requirement
    }

    /// "Überspringen" – only when they were completed before; never recorded.
    public mutating func skipInstructions() {
        guard step == .instructions, canSkipInstructions else { return }
        step = .ready
    }

    public mutating func back() {
        switch step {
        case .instructions: step = instructionsReturn == .ready && instructionsCompleted ? .ready : .introduction
        case .ready: step = .introduction
        case .introduction, .session, .completion: break
        }
    }

    public mutating func select(_ v: FourSevenEightVariant) { if step == .ready { variant = v } }
    public mutating func setHapticCues(_ on: Bool) { if step == .ready { hapticCues = on } }
    public mutating func setCompletionSound(_ on: Bool) { if step == .ready { completionSound = on } }

    /// "4-7-8 starten": the session only with completed instructions (otherwise they open first). True = started.
    @discardableResult
    public mutating func start() -> Bool {
        guard step == .ready else { return false }
        guard instructionsCompleted else {
            openInstructions()
            return false
        }
        sessionNumber += 1
        step = .session
        return true
    }

    /// The session ended (completed or aborted) – the completion screen shows the stored data.
    public mutating func sessionEnded() { if step == .session { step = .completion } }

    /// "Fertig": back to the introduction; no automatic next session, no progression.
    public mutating func done() { if step == .completion { step = .introduction } }
}

// MARK: Session presentation (per display frame)

/// What the session screen and the figure show for one engine frame (design handoff §4). Derived only from the frame
/// and the configuration – no clock, no own animation.
public struct FourSevenEightPresentation: Sendable, Equatable {
    public enum Style: Sendable, Equatable {
        case animated
        /// iOS Reduce Motion: static figure, only the current phase highlighted.
        case reducedMotion
        /// Paused: the figure stays exactly where it stopped, dimmed; no phase prompt.
        case paused
    }

    /// Highest fill of the figure: it never fills to the edge, so it never suggests a maximal inhale.
    public static let maxFill = 0.8
    /// Fill at the empty end of the exhale (the figure never disappears).
    public static let minFill = 0.3
    /// Constant fill with Reduce Motion (no growing or shrinking element).
    public static let staticFill = 0.55

    public var phase: BreathPhase?
    public var phaseProgress: Double
    public var level: Double
    public var phaseSecondsLeft: Int?
    public var cycle: Int?
    public var plannedCycles: Int
    public var countdown: Int?
    /// Remaining planned breathing time from the current program position (grows again when a cycle restarts).
    public var remainingSeconds: Int?
    public var style: Style

    public init(frame f: BreathFrame, configuration c: FourSevenEightConfiguration, reduceMotion: Bool) {
        let paused = f.stage == .paused
        let training = f.stage == .training || (paused && f.countdown == nil && f.sample != nil)
        phase = training ? f.sample?.phase : nil
        phaseProgress = training ? (f.sample?.phaseProgress ?? 0) : 0
        level = training ? (f.sample?.level ?? 0) : 0
        phaseSecondsLeft = training ? f.sample.map {
            FourSevenEightTexts.secondsLeft(phase: $0.phase, progress: $0.phaseProgress, variant: c.variant)
        } : nil
        cycle = training ? f.cycle : nil
        plannedCycles = c.cycles
        countdown = f.countdown
        remainingSeconds = training || f.countdown != nil
            ? max(0, Int(((c.plannedTrainingMs - f.trainingMs) / 1000 - 1e-9).rounded(.up))) : nil
        style = paused ? .paused : (reduceMotion ? .reducedMotion : .animated)
    }

    /// Fill of the figure, 0.3 … 0.8 (Reduce Motion: constant).
    public var fill: Double {
        if style == .reducedMotion { return Self.staticFill }
        return Self.minFill + min(1, max(0, level)) * (Self.maxFill - Self.minFill)
    }

    /// Phase word – nil while paused (no further prompt to hold) and outside the training.
    public var phaseWord: String? {
        guard style != .paused, let phase else { return nil }
        return FourSevenEightTexts.spokenCue(phase)
    }

    public var phaseHint: String? {
        guard style != .paused, let phase else { return nil }
        return FourSevenEightTexts.phaseHint(phase)
    }

    public var cycleText: String? { cycle.map { BreathTexts.cycleProgress($0, of: plannedCycles) } }
    public var remainingText: String? { remainingSeconds.map(FourSevenEightTexts.remaining(seconds:)) }

    /// One VoiceOver element for phase and countdown, e.g. "Halten, noch 5 Sekunden". Read when focused, never announced
    /// (the only announcements are the phase words at each phase start).
    public var accessibilityLabel: String {
        if let countdown { return "Vorbereitung, noch \(countdown) " + (countdown == 1 ? "Sekunde" : "Sekunden") }
        if style == .paused { return "Pausiert" }
        guard let word = phaseWord else { return "" }
        let s = phaseSecondsLeft.map { $0 == 1 ? ", noch 1 Sekunde" : ", noch \($0) Sekunden" } ?? ""
        return word + s
    }

    /// Cycle and remaining time for VoiceOver, e.g. "Zyklus 2 von 4, noch 52 Sekunden".
    public var accessibilityProgress: String {
        [cycleText, remainingSeconds.map(FourSevenEightTexts.spokenRemaining(seconds:))].compactMap { $0 }.joined(separator: ", ")
    }

    /// The text part only – changes at most a few times per second (phase start, whole seconds), never per frame, so
    /// the screen text is not rebuilt for every display frame.
    public struct Labels: Sendable, Equatable {
        public var countdown: Int?
        public var phaseWord: String?
        public var phaseHint: String?
        public var phaseSecondsLeft: Int?
        public var cycleText: String?
        public var remainingText: String?
        public var isPaused: Bool
        /// Paused in the 3-s preparation: continuing resumes it (no cycle to restart yet).
        public var pausedInPreparation: Bool
        public var accessibilityLabel: String
        public var accessibilityProgress: String

        public static let initial = Labels(countdown: nil, phaseWord: nil, phaseHint: nil, phaseSecondsLeft: nil, cycleText: nil,
                                           remainingText: nil, isPaused: false, pausedInPreparation: false, accessibilityLabel: "",
                                           accessibilityProgress: "")
    }

    public var labels: Labels {
        Labels(countdown: countdown, phaseWord: phaseWord, phaseHint: phaseHint, phaseSecondsLeft: style == .paused ? nil : phaseSecondsLeft,
               cycleText: cycleText, remainingText: remainingText, isPaused: style == .paused,
               pausedInPreparation: style == .paused && countdown != nil, accessibilityLabel: accessibilityLabel,
               accessibilityProgress: accessibilityProgress)
    }

    /// Start angle (radians, 0 = 12 o'clock, clockwise) and length of the three phase segments of the figure ring – the
    /// lengths are the ratio 4 : 7 : 8 (the same for both tempos).
    public static func segments(gap: Double = 0.07) -> [(phase: BreathPhase, start: Double, length: Double)] {
        let counts = FourSevenEightVariant.counts
        let total = counts.inhale + counts.hold + counts.exhale
        var start = 0.0
        return [(BreathPhase.inhale, counts.inhale), (.holdFull, counts.hold), (.exhale, counts.exhale)].map { phase, count in
            let full = 2 * Double.pi * count / total
            defer { start += full }
            return (phase, start + gap / 2, full - gap)
        }
    }
}

// MARK: Completion summary

/// The completion screen, from the stored record only: completed vs. interrupted cycles, planned vs. actually guided
/// time, pauses, end status. Identity: guided = completed cycles + interrupted cycles + the unfinished part at an abort.
public struct FourSevenEightSummary: Sendable, Equatable {
    public struct Fact: Sendable, Equatable {
        public let title: String
        public let value: String
    }

    public let variant: FourSevenEightVariant
    public let completed: Bool
    public let completedCycles: Int
    public let plannedCycles: Int
    public let plannedTrainingMs: Double
    public let guidedTrainingMs: Double
    public let interruptedCycles: Int
    public let interruptedGuidedMs: Double
    /// Guided part of the cycle that was running when the session was ended early (0 when completed).
    public let unfinishedCycleMs: Double
    public let pauseCount: Int
    public let pausedMs: Double

    public init?(session: SessionRecord) {
        guard let r = session.breathwork, case .fourSevenEight(let c) = r.configuration else { return nil }
        variant = c.variant
        completed = session.phase == .completed
        completedCycles = r.completedCycles
        plannedCycles = r.plannedCycles
        plannedTrainingMs = r.plannedTrainingMs
        guidedTrainingMs = r.activeTrainingMs
        interruptedCycles = r.interruptedCycles?.count ?? 0
        interruptedGuidedMs = r.interruptedGuidedMs
        unfinishedCycleMs = max(0, r.activeTrainingMs - Double(r.completedCycles) * c.variant.cycleMs - r.interruptedGuidedMs)
        pauseCount = r.pauses.count
        pausedMs = r.pauses.reduce(0) { $0 + ($1.durationMs ?? 0) }
    }

    public var title: String { completed ? FourSevenEightTexts.completedTitle : FourSevenEightTexts.abortedTitle }
    public var note: String { completed ? FourSevenEightTexts.completedNote : FourSevenEightTexts.abortedNote }

    public var facts: [Fact] {
        var f = [Fact(title: "Tempo", value: FourSevenEightTexts.variantTitle(variant) + " · " + FourSevenEightTexts.timing(variant)),
                 Fact(title: "Vollständige Zyklen", value: "\(completedCycles) von \(plannedCycles)"),
                 Fact(title: "Geplante Atemzeit", value: BreathTexts.duration(plannedTrainingMs / 1000)),
                 Fact(title: "Angeleitete Atemzeit", value: BreathTexts.duration(guidedTrainingMs / 1000))]
        if interruptedCycles > 0 {
            f.append(Fact(title: "Unterbrochene Zyklen", value: interruptedCycles == 1 ? "1 · neu begonnen" : "\(interruptedCycles) · neu begonnen"))
        }
        if pauseCount > 0 {
            f.append(Fact(title: "Pausen", value: "\(pauseCount) · " + BreathTexts.duration(pausedMs / 1000)))
        }
        return f
    }

    /// The facts of a stored record for the session detail (the same wording as the completion screen).
    public static func recordFacts(_ r: BreathRecord, completed: Bool) -> [Fact] {
        guard case .fourSevenEight(let c) = r.configuration else { return [] }
        let interrupted = r.interruptedCycles?.count ?? 0
        let paused = r.pauses.reduce(0) { $0 + ($1.durationMs ?? 0) }
        var f = [Fact(title: "Tempo", value: FourSevenEightTexts.variantTitle(c.variant) + " · " + FourSevenEightTexts.timing(c.variant)),
                 Fact(title: "Vollständige Zyklen", value: "\(r.completedCycles) von \(r.plannedCycles)"),
                 Fact(title: "Geplante Atemzeit", value: BreathTexts.duration(r.plannedTrainingMs / 1000)),
                 Fact(title: "Angeleitete Atemzeit", value: BreathTexts.duration(r.activeTrainingMs / 1000))]
        if interrupted > 0 { f.append(Fact(title: "Unterbrochene Zyklen", value: "\(interrupted) · neu begonnen")) }
        if !r.pauses.isEmpty { f.append(Fact(title: "Pausen", value: "\(r.pauses.count) · " + BreathTexts.duration(paused / 1000))) }
        return f
    }

    /// Why guided and planned time differ (nil when they are equal).
    public var timeNote: String? {
        guard abs(guidedTrainingMs - plannedTrainingMs) >= 500 else { return nil }
        if interruptedCycles > 0 && guidedTrainingMs > plannedTrainingMs {
            return "Die angeleitete Atemzeit ist länger als geplant, weil unterbrochene Zyklen neu begonnen wurden."
        }
        return completed ? nil : "Die Übung wurde vor dem Ende beendet."
    }
}
