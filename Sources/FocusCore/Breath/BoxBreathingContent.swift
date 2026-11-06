import Foundation

// BREATH-002 Phase B2: DISCOVER, UNDERSTAND (science), mode and configuration texts and the mandatory instructions as
// data. Wording follows docs/BREATH_002_SCIENCE.md: functional, E1, no claim about concentration, cognitive
// performance, CO2 tolerance, the nervous system or brain areas. The UI (DEBUG only until the session flow exists) adds
// the visuals; screens: FocusUI/Breathwork/BoxBreathingViews.swift.

extension BoxBreathingTexts {
    // MARK: DISCOVER

    public static let subtitle = "Atmen im Quadrat"
    /// Primary goal (tile).
    public static let goal = "Bewusste Atemregulation"
    /// Possible secondary benefit (tile) – "possible", never promised.
    public static let possibleBenefit = "Kurzfristig weniger Stress"
    public static let equipment = "Nur deine Atmung"
    public static let durationTile = "3 Min oder 1–5 Min"
    /// Breathwork-tab card: modes and durations, written and spoken.
    public static let cardMeta = "Classic 3 Min · Custom 1–5 Min"
    public static let cardMetaSpoken = "Classic 3 Minuten oder Custom 1 bis 5 Minuten"

    /// The one sentence that explains the technique.
    public static let coreStatement = "Einatmen, halten, ausatmen, halten – vier ruhige Phasen in einem gleichmäßigen Takt."

    public static let introDescription = "Box Breathing ist eine Atemübung mit vier Phasen: Du atmest ein, hältst kurz inne, "
        + "atmest aus und hältst wieder kurz inne. Im klassischen Muster sind alle vier Phasen gleich lang – wie die vier "
        + "Seiten eines Quadrats."

    public static let whyFourPhasesTitle = "Warum vier Phasen?"
    public static let whyFourPhases = "Die beiden kurzen Pausen geben dem Atem einen festen, gut zählbaren Rhythmus. So atmest "
        + "du langsamer und gleichmäßiger als gewöhnlich, und deine Aufmerksamkeit bleibt beim Atem."

    public static let selfRegulationTitle = "Bewusst atmen"
    public static let selfRegulation = "Den Atem bewusst zu führen ist eine einfache Form der Selbstregulation: Du nimmst "
        + "wahr, wie du atmest, und gibst ihm einen ruhigen Takt. In kleinen Studien berichteten Teilnehmende danach "
        + "kurzfristig weniger Anspannung – im Vergleich mit anderen aktiven Übungen ohne klaren Vorteil."

    public static let holdsTitle = "Atempausen nie erzwingen"
    public static let holdsNote = "Halte den Atem nur so lange, wie es angenehm ist. Du kannst jede Pause verkürzen oder "
        + "auslassen. Ein zunehmender Atemdrang ist ein normales Signal – kein Ziel, das du überwinden musst."

    public static let evidenceNote = "Eine direkte Verbesserung der Konzentrationsleistung ist nicht nachgewiesen."

    public static let introNote = "Ohne Anstrengung atmen – kein Atemzug muss maximal sein. Vor dem ersten Üben führt dich "
        + "eine kurze Anleitung durch die Übung."

    // MARK: Modes and configuration

    public static let modeChoiceTitle = "Modus wählen"
    public static let noScoreNote = "Keine Bewertung und keine Rekorde: Längere Atempausen sind kein Ziel. Die App verlängert sie nie von selbst."
    public static let designParameterNote = "Die Zeiten sind Designparameter und keine wissenschaftlich validierte optimale Dosis."
    public static let modesNote = "Classic und Custom haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen."
    /// A hold of 0 s: not part of the chosen pattern.
    public static let skipped = "entfällt"
    public static let unequalNote = "Eigener Rhythmus: Die Phasen sind unterschiedlich lang. Das Quadrat bleibt gleich – nur "
        + "das Tempo entlang der Seiten ändert sich. Die Seitenlängen zeigen keine Dauer."

    /// "16 Sekunden" – one full cycle.
    public static func cycleDuration(_ p: BoxPattern) -> String { BreathTexts.duration(p.cycleMs / 1000) }

    /// The actual total: full cycles × cycle, e.g. "3:12 min".
    public static func actualDuration(_ c: BoxBreathingConfiguration) -> String {
        BreathTexts.duration(Double(c.plannedCycles) * c.pattern.cycleMs / 1000)
    }

    /// "3:00 min" – the chosen target.
    public static func targetDuration(_ c: BoxBreathingConfiguration) -> String { BreathTexts.duration(c.targetDurationSeconds) }

    /// "Nach 12 Atemzyklen endet die Übung: 3:12 min statt 3:00 min Trainingsziel. Der letzte Zyklus wird vollständig beendet."
    public static func endExplanation(_ c: BoxBreathingConfiguration) -> String {
        "Nach \(BreathTexts.cycles(c.plannedCycles)) endet die Übung: \(actualDuration(c)) bei \(targetDuration(c)) "
            + "Trainingsziel. Der letzte Zyklus wird vollständig beendet."
    }

    /// One phase in a list: "Halten nach dem Ausatmen · 4 Sekunden" or "… · entfällt" (0 s).
    public static func phaseValue(_ phase: BreathPhase, in p: BoxPattern) -> String {
        let ms = p.durationMs(phase)
        return ms > 0 ? BreathTexts.duration(ms / 1000) : skipped
    }

    /// The four phases with their values, always in cycle order (a 0-s hold shows "entfällt").
    public static func protocolRows(_ p: BoxPattern) -> [(phase: BreathPhase, title: String, value: String)] {
        BoxBreathing.allPhases.map { ($0, phaseTitle($0), phaseValue($0, in: p)) }
    }

    /// Title of a configuration: "Classic Box", "Custom Box" (equal phases) or "Eigener Rhythmus" (different phases).
    public static func configurationTitle(_ configuration: BreathModeConfiguration) -> String {
        switch configuration {
        case .customBox(let c) where !c.pattern.isEqualSided: customRhythmTitle
        default: modeTitle(configuration.mode)
        }
    }

    /// Spoken summary of a pattern, e.g. "Einatmen 4 Sekunden, Halten nach dem Einatmen entfällt, …".
    public static func spokenPattern(_ p: BoxPattern) -> String {
        protocolRows(p).map { "\($0.title) \($0.value)" }.joined(separator: ", ")
    }

    /// Ready-screen points of the classic pattern.
    public static var readyPoints: [String] { readyPoints(.classic) }

    /// Ready-screen points of a pattern: the phase line names only the phases that happen (a 0-s hold is skipped).
    public static func readyPoints(_ p: BoxPattern) -> [String] {
        let phases = ["Einatmen", p.holdFullMs > 0 ? "halten" : nil, "ausatmen", p.holdEmptyMs > 0 ? "halten" : nil]
        return [
            "Bequem sitzen oder liegen, Schultern locker",
            phases.compactMap { $0 }.joined(separator: ", ") + " – im ruhigen Takt",
            "Jede Atempause darf kürzer sein – nichts erzwingen",
        ]
    }

    /// Short safety notice before the start (the full list is the last instruction step).
    public static var readySafety: [String] { [safetyItems[2], safetyItems[3], safetyItems[4]] }

    public static let customTitle = "Dein Rhythmus"
    public static let durationTitle = "Trainingsdauer"
    public static let instructionsDone = "Anleitung für dieses Atemmuster durchgearbeitet."
    public static let instructionsOpen = "Vor der ersten Session mit diesem Atemmuster ist die Anleitung verpflichtend."

    /// Text on the ready screen while the session flow is not built yet (B2).
    public static let sessionPending = "Die geführte Atemsession folgt im nächsten Entwicklungsschritt."

    /// After the target time (BREATH-002 only; BREATH-001 keeps `BreathTexts.finishingNote`).
    public static let finishingNote = "Der letzte Zyklus läuft noch zu Ende."

    /// Quiet reminder shown during both holds, never forcing a hold.
    public static let holdHint = "Locker bleiben · Nicht pressen"
    /// The same reminder for VoiceOver (no "·").
    public static let holdHintSpoken = "Locker bleiben, nicht pressen"

    /// The hold reminder for a phase (nil outside the holds).
    public static func holdHint(_ phase: BreathPhase?) -> String? {
        phase == .holdFull || phase == .holdEmpty ? holdHint : nil
    }

    /// Detail view of a stored box session (the figure is a modelled guide).
    public static let figureNote = "Das Quadrat zeigt einen modellierten Atemtakt, kein gemessenes Atemvolumen."
}

extension BoxBreathing {
    /// The four phases of a box cycle in order (a 0-s hold is skipped by the sequence).
    public static let allPhases: [BreathPhase] = [.inhale, .holdFull, .exhale, .holdEmpty]
}

// MARK: Instructions (UNDERSTAND – mandatory before the first session)

/// BREATH-002 instructions as data. They follow the chosen pattern: a hold of 0 s is not part of it and gets no step.
/// Texts contain no seconds, so changing a duration keeps the instructions done; switching a hold on or off is a
/// different protocol (other steps, other fingerprint) and makes the instructions required again.
public enum BoxBreathingInstructions {
    public static let positionTitle = "Position"
    public static let position = "Setz dich bequem und aufrecht hin oder leg dich hin. Schultern, Kiefer und Bauch bleiben locker."
    public static let rhythmNote = "Das Quadrat gibt einen ruhigen Takt vor. Er soll sich angenehm anfühlen – du darfst jede Atempause verkürzen."
    public static let rhythmNoteWithoutHolds = "Das Quadrat gibt einen ruhigen Takt vor. Er soll sich angenehm anfühlen."

    public static let inhale = "Atme ruhig und ohne Anstrengung durch die Nase ein – nicht bis zum Maximum."
    public static let holdFull = "Halte den Atem nur so lange, wie es angenehm ist. Nicht pressen: Kehle und Schultern bleiben locker. Wird es unangenehm, atme früher aus."
    public static let exhale = "Atme ruhig und gleichmäßig aus, ohne Druck."
    public static let holdEmpty = "Auch diese Pause wird nicht erzwungen. Bleib locker; wird der Atemdrang unangenehm, atme früher wieder ein."
    public static let pauseRule = "Bei Unwohlsein kannst du jederzeit pausieren oder die Übung beenden."

    public static func steps(_ p: BoxPattern) -> [BreathInstructions.Step] {
        let hasHolds = p.holdFullMs > 0 || p.holdEmptyMs > 0
        var steps = [BreathInstructions.Step(title: positionTitle, paragraphs: [position, hasHolds ? rhythmNote : rhythmNoteWithoutHolds],
                                             isSafety: false),
                     BreathInstructions.Step(title: BoxBreathingTexts.phaseTitle(.inhale), paragraphs: [inhale], isSafety: false)]
        if p.holdFullMs > 0 {
            steps.append(.init(title: BoxBreathingTexts.phaseTitle(.holdFull), paragraphs: [holdFull], isSafety: false))
        }
        steps.append(.init(title: BoxBreathingTexts.phaseTitle(.exhale), paragraphs: [exhale], isSafety: false))
        if p.holdEmptyMs > 0 {
            steps.append(.init(title: BoxBreathingTexts.phaseTitle(.holdEmpty), paragraphs: [holdEmpty], isSafety: false))
        }
        steps.append(.init(title: BreathTexts.safetyTitle, paragraphs: BoxBreathingTexts.safetyItems + [pauseRule], isSafety: true))
        return steps
    }

    /// Phases shown in the steps (and the order of their illustrations).
    public static func phases(_ p: BoxPattern) -> [BreathPhase] { p.sequence.phases }

    /// Protocol identity of a configuration (drill, mode, version, fingerprint of exactly the shown texts).
    public static func instructionProtocol(_ configuration: BreathModeConfiguration) -> InstructionProtocol {
        let pattern: BoxPattern
        switch configuration {
        case .classicBox(let c), .customBox(let c): pattern = c.pattern
        case .quickReset, .dailyRegulation, .fourSevenEight: return BreathInstructions.instructionProtocol(configuration.mode)
        }
        return InstructionProtocol(drillId: BoxBreathing.drillId, mode: configuration.mode.rawValue, drillVersion: BoxBreathing.version,
                                   texts: steps(pattern).flatMap { [$0.title] + $0.paragraphs })
    }
}

// MARK: UNDERSTAND – science (Science Layer, DEBUG preview like BREATH-001)
// Debug builds only: the Science Layer is a debug preview, so its statements and references stay out of release binaries.
#if DEBUG

/// One scientific statement, sorted into what was studied, what is physiologically plausible and what is not
/// sufficiently established (docs/BREATH_002_SCIENCE.md §3–§5).
public struct BreathScienceItem: Sendable, Hashable {
    public enum Level: String, Sendable, CaseIterable {
        /// Studied: textbook physiology or results of studies (with their limits).
        case studied
        /// Physiologically plausible, not shown as the mechanism of this exercise.
        case plausible
        /// Not sufficiently established (or not found in studies).
        case insufficient
    }

    public enum Source: String, Sendable {
        /// Original or abstract checked for this text.
        case checked
        /// Textbook / review knowledge, bibliography checked.
        case textbook
    }

    public let topic: String
    public let level: Level
    public let statement: String
    public let detail: String
    public let reference: String
    public let source: Source
}

public enum BoxBreathingScience {
    public static let topics = ["Bewusste Atemsteuerung", "Atemrhythmus und Atempausen", "CO₂ und Atemregulation",
                                "Respiratorische Sinusarrhythmie", "Autonome Regulation", "Aufmerksamkeit auf den Atemrhythmus"]

    public static func levelTitle(_ level: BreathScienceItem.Level) -> String {
        switch level {
        case .studied: "Wissenschaftlich untersucht"
        case .plausible: "Physiologisch plausibel"
        case .insufficient: "Nicht ausreichend belegt"
        }
    }

    public static func levelDefinition(_ level: BreathScienceItem.Level) -> String {
        switch level {
        case .studied: "Lehrbuchwissen oder Studienergebnisse – mit ihren Grenzen."
        case .plausible: "Fachlich begründbar, als Wirkweg dieser Übung nicht direkt gezeigt."
        case .insufficient: "Bisher nicht belegt oder in Studien nicht gefunden."
        }
    }

    public static let items: [BreathScienceItem] = [
        // 1. Conscious control
        .init(topic: topics[0], level: .studied,
              statement: "Die Atmung läuft automatisch, lässt sich aber bewusst verlangsamen und im Takt führen.",
              detail: "Den Grundrhythmus erzeugen Atemzentren im Hirnstamm. Willkürlich können wir ihn überlagern – etwa langsamer atmen oder kurze Pausen einlegen.",
              reference: "Del Negro, Funk & Feldman 2018 · Nat Rev Neurosci · doi:10.1038/s41583-018-0003-6", source: .textbook),
        // 2. Rhythm and holds
        .init(topic: topics[1], level: .studied,
              statement: "Box Breathing wurde in kleinen Studien als kurze Übung untersucht.",
              detail: "Kurz vor einer Belastungssituation stiegen Herzfrequenz und Anspannung weniger an als mit normalem Atmen. Gegenüber anderen aktiven Übungen – verlängerter Ausatmung oder Achtsamkeit – zeigte sich kein klarer Vorteil.",
              reference: "McAllister et al. 2026 · Compr Psychoneuroendocrinol · doi:10.1016/j.cpnec.2026.100360 · Balban et al. 2023 · Cell Rep Med · doi:10.1016/j.xcrm.2022.100895",
              source: .checked),
        .init(topic: topics[1], level: .insufficient,
              statement: "Eine optimale Dauer der Atempausen",
              detail: "Vier Sekunden je Phase sind ein verbreiteter Standard. Belegt ist keine optimale Dauer; die Zeiten der App sind Designparameter.",
              reference: "Dujawara et al. 2026 · Appl Psychophysiol Biofeedback · doi:10.1007/s10484-026-09812-7", source: .checked),
        // 3. CO2
        .init(topic: topics[2], level: .studied,
              statement: "Der Atemantrieb wird vor allem über CO₂ und den pH-Wert im Blut gesteuert.",
              detail: "Während einer Atempause steigt CO₂ an, und der Atemdrang nimmt zu. Das ist ein normales Schutzsignal – kein Ziel, das man überwinden soll.",
              reference: "Guyenet & Bayliss 2015 · Neuron · doi:10.1016/j.neuron.2015.08.001", source: .textbook),
        .init(topic: topics[2], level: .insufficient,
              statement: "Eine verbesserte CO₂-Toleranz durch Box Breathing",
              detail: "Das ist nicht belegt. Der verbreitete Ausatemtest zur Einstufung ist nicht validiert und hat keine Normwerte – die App verwendet ihn deshalb nicht.",
              reference: "docs/BREATH_002_SCIENCE.md §6", source: .checked),
        // 4. RSA
        .init(topic: topics[3], level: .studied,
              statement: "Beim Einatmen steigt die Herzfrequenz leicht, beim Ausatmen sinkt sie.",
              detail: "Diese normale Schwankung heißt respiratorische Sinusarrhythmie.",
              reference: "Yasuma & Hayano 2004 · Chest · doi:10.1378/chest.125.2.683", source: .textbook),
        .init(topic: topics[3], level: .plausible,
              statement: "Gleich lange Ein- und Ausatmung ergibt ein ausgeglichenes Muster.",
              detail: "Anders als beim physiologischen Seufzer liegt der Schwerpunkt nicht auf einer langen Ausatmung. Welche Folgen das für die Wirkung hat, ist nicht untersucht.",
              reference: "Yasuma & Hayano 2004 · Balban et al. 2023", source: .textbook),
        // 5. Autonomic regulation
        .init(topic: topics[4], level: .studied,
              statement: "Langsames Atmen geht während der Übung mit einer höheren Herzfrequenzvariabilität einher.",
              detail: "Das zeigen Übersichtsarbeiten zu langsamem Atmen allgemein, nicht speziell zu Box Breathing.",
              reference: "Laborde et al. 2022 · Neurosci Biobehav Rev · doi:10.1016/j.neubiorev.2022.104711 · Zaccaro et al. 2018 · Front Hum Neurosci · doi:10.3389/fnhum.2018.00353",
              source: .checked),
        .init(topic: topics[4], level: .insufficient,
              statement: "Eine Wirkung von Box Breathing auf Herzfrequenzvariabilität und Stresshormone",
              detail: "In Studien speziell zu Box Breathing waren die Befunde uneinheitlich; Herzfrequenzvariabilität und Stresshormone änderten sich meist nicht.",
              reference: "Dujawara et al. 2026 · McAllister et al. 2026", source: .checked),
        // 6. Attention on the rhythm
        .init(topic: topics[5], level: .plausible,
              statement: "Ein fester Takt und das Mitzählen halten die Aufmerksamkeit beim Atem.",
              detail: "Das ist eine plausible Erklärung, warum geführtes Atmen beim Abschalten helfen kann. Als Wirkweg ist es nicht direkt nachgewiesen.",
              reference: "Zaccaro et al. 2018 · Front Hum Neurosci · doi:10.3389/fnhum.2018.00353", source: .checked),
        .init(topic: topics[5], level: .insufficient,
              statement: "Eine Verbesserung der Konzentrationsleistung",
              detail: "Nicht nachgewiesen. In einer Studie blieb die kognitive Leistung unverändert; in einer kleinen Pilotstudie waren die Reaktionszeiten danach sogar etwas länger.",
              reference: "McAllister et al. 2026 · Riedl et al. 2026 · Anxiety Stress Coping · doi:10.1080/10615806.2026.2659809", source: .checked),
    ]

    /// What the exercise does not measure.
    public static let notMeasured = ["Atemfrequenz", "Atemvolumen", "CO₂-Werte", "Herzfrequenz und HRV"]
}
#endif

extension BreathTexts {
    /// Detail-view note about the figure of the session's drill (BREATH-001 unchanged: `curveNote`).
    public static func figureNote(_ mode: BreathMode) -> String {
        mode.drillId == BoxBreathing.drillId ? BoxBreathingTexts.figureNote : curveNote
    }

    /// Detail-view stop rule of the session's drill (BREATH-001 unchanged: `safetyItems[3]`).
    public static func stopRule(_ mode: BreathMode) -> String {
        mode.drillId == BoxBreathing.drillId ? BoxBreathingTexts.safetyItems[3] : safetyItems[3]
    }
}
