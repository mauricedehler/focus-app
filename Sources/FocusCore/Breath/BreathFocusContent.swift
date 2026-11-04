import Foundation

// BREATH-003 Interoceptive Focus – user-facing texts (B3.3). Functional and calm: what is practised and how, never what
// it does to the brain. Wandering is no error; noticing and returning is the practice. The breath is never paced, held
// or counted. No score, no promise, no therapy. Source check: docs/BREATH_003_ARCHITECTURE.md §11.

public enum BreathFocusTexts {
    // MARK: Introduction

    public static let subtitle = BreathFocusFamily.subtitle
    public static let goal = "Aufmerksamkeit bewusst lenken"
    public static let goalDetail = "Beim Atem bleiben, Abschweifen bemerken, ruhig zurückkehren."
    public static let coreStatement = "Du beobachtest deine natürliche Atmung. Schweifen die Gedanken ab, bemerkst du es und kehrst ruhig zurück."
    public static let whatTitle = "Was du übst"
    public static let what = "Du richtest deine Aufmerksamkeit auf die Empfindungen deiner Atmung – etwa an der Nase, im Brustkorb oder "
        + "am Bauch. Das ist eine Form körperbezogener (interozeptiver) Aufmerksamkeit."
    public static let whyBreathTitle = "Warum die Atmung?"
    public static let whyBreath = "Die Atmung ist immer da und läuft von selbst. Sie eignet sich deshalb als ruhiger Anker, zu dem du "
        + "zurückkehren kannst. Du musst sie dafür nicht verändern."
    public static let wanderingTitle = "Wenn Gedanken abschweifen"
    public static let wandering = "Abschweifen ist kein Fehler. Das Zurückkehren ist Teil des Trainings. Jedes Mal, wenn du es bemerkst "
        + "und ruhig zur Atmung zurückkehrst, übst du genau das, worum es geht."
    public static let evidenceTitle = "Was bekannt ist"
    public static let evidence = "Atembezogene Achtsamkeit wurde vor allem als regelmäßige Übung über mehrere Wochen untersucht; die "
        + "Effekte auf Aufmerksamkeit waren dort meist klein. Dass eine einzelne Sitzung die Konzentration verbessert, ist nicht "
        + "nachgewiesen."
    public static let durationNote = "17 Minuten sind eine an Andrew Huberman angelehnte Standardlänge – keine wissenschaftlich "
        + "belegte optimale Dauer. Du kannst 5 bis 20 Minuten wählen."
    public static let noScoreNote = "Es gibt keine Bewertung und keinen Fokuswert. Die App misst deine Aufmerksamkeit nicht."
    public static let durationTile = "5–20 Min"
    public static let equipment = "Nur du und deine Atmung"
    public static let prepareButton = "Training vorbereiten"
    public static let instructionsAgain = "Anleitung ansehen"
    public static let history = "Verlauf"

    // MARK: Instructions (mandatory before the first session, repeatable)

    public struct Step: Sendable, Hashable {
        public let title: String
        public let paragraphs: [String]
        public let isSafety: Bool
    }

    public static let keyMessage = "Abschweifen ist kein Fehler. Das Zurückkehren ist Teil des Trainings."

    public static let steps: [Step] = [
        Step(title: "Position", paragraphs: ["Nimm eine bequeme Position ein.", "Sitzend oder liegend, an einem ruhigen, sicheren Ort."],
             isSafety: false),
        Step(title: "Augen", paragraphs: ["Schließe deine Augen, wenn es angenehm ist.", "Du kannst sie jederzeit öffnen."], isSafety: false),
        Step(title: "Natürlich atmen", paragraphs: ["Atme natürlich weiter.",
                                                    "Du musst deine Atmung nicht verändern: kein Rhythmus, keine Atempausen, kein tiefes Atmen."],
             isSafety: false),
        Step(title: "Aufmerksamkeit", paragraphs: ["Richte deine Aufmerksamkeit auf die Empfindungen deiner Atmung.",
                                                   "Zum Beispiel das Strömen an der Nase oder das Heben und Senken von Brust oder Bauch."],
             isSafety: false),
        Step(title: "Abschweifen bemerken", paragraphs: ["Wenn Gedanken abschweifen, erkenne es.",
                                                         "Du musst nichts bewerten – es reicht, es zu bemerken."], isSafety: false),
        Step(title: "Zurückkehren", paragraphs: ["Führe deine Aufmerksamkeit ruhig zur Atmung zurück.", keyMessage], isSafety: false),
        Step(title: "Sicher üben", paragraphs: safetyItems, isSafety: true),
    ]

    // MARK: Safety

    public static let safetyItems = [
        "Keine bewusste Atemsteuerung nötig – keine Atempausen, kein tiefes oder schnelles Atmen.",
        "Nicht beim Autofahren oder bei anderen Tätigkeiten üben, die deine volle Aufmerksamkeit brauchen.",
        "Bei Schwindel, Angst, Unwohlsein oder unangenehmen Wahrnehmungen: Augen öffnen, normal weiteratmen und die Übung "
            + "unterbrechen oder beenden.",
        "Du darfst die Augen jederzeit öffnen.",
        "Die Übung ist ein Training, keine Behandlung.",
    ]

    // MARK: Ready screen

    public static let readyPoints = [
        "Bequem sitzen oder liegen",
        "Natürlich atmen – nichts steuern",
        "Abschweifen bemerken, ruhig zurückkehren",
    ]
    /// Shown before every start (E5).
    public static let lockNotice = "Lass dein iPhone während der Übung entsperrt. Beim Sperren oder Verlassen der App pausiert das "
        + "Training automatisch."
    public static let endSignalNote = "Am Ende hörst du einen leisen Gong und spürst eine kurze Vibration – sofern Ton und Haptik "
        + "auf deinem iPhone eingeschaltet sind. Bei aktivem Stummschalter bleibt der Gong still."
    public static let durationTitle = "Dauer"
    public static let soundTitle = "Gong am Ende"
    public static let soundNote = "Folgt dem Stummschalter und der Lautstärke."
    public static let hapticTitle = "Vibration am Ende"
    public static let hapticNote = "Eine kurze, dezente Haptik. Nicht auf jedem Gerät und mit jeder Einstellung spürbar."
    public static let flowNote = "Nach 10 Sekunden Vorbereitung beginnt die Übungszeit. Pausieren und Beenden ist jederzeit möglich."

    public static func durationLabel(_ minutes: Int) -> String {
        minutes == BreathFocusConfiguration.defaultDurationMinutes ? "\(minutes) Min · Standard" : "\(minutes) Min"
    }

    public static func spokenDuration(_ minutes: Int) -> String {
        minutes == BreathFocusConfiguration.defaultDurationMinutes ? "\(minutes) Minuten, Standard" : "\(minutes) Minuten"
    }

    // MARK: Session

    public static let preparationTitle = "Ankommen"
    public static let preparationInstruction = "Mach es dir bequem. Schließe die Augen, wenn es angenehm ist."
    public static let sessionHint = "Bei der Atmung bleiben. Abschweifen bemerken, ruhig zurückkehren."
    public static let announcementStart = "Übungszeit beginnt."
    public static let announcementEnd = "Übung abgeschlossen."

    /// Timer for VoiceOver: whole minutes only, so a focused timer is not re-read every second.
    public static func spokenRemaining(seconds: Int) -> String {
        let minutes = Int((Double(seconds) / 60).rounded(.up))
        return minutes <= 1 ? "Noch weniger als eine Minute" : "Noch etwa \(minutes) Minuten"
    }

    /// "16:59" – the visible timer.
    public static func clock(seconds: Int) -> String {
        let s = max(0, seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    // MARK: Completion and reflection (E4)

    public static let completedTitle = "Übung abgeschlossen"
    public static let cancelledTitle = "Übung beendet"
    public static let activeTimeLabel = "Übungszeit"
    public static let completedNote = "Schön, dass du dir die Zeit genommen hast."
    public static let reflectionTitle = "Kurze Reflexion (freiwillig)"
    public static let reflectionNote = "Deine Antworten werden nur für dich gespeichert und nicht bewertet."
    public static let returnQuestion = "Wie leicht fiel es dir, deine Aufmerksamkeit zurückzuführen?"
    public static let feelingQuestion = "Wie hast du dich während der Übung gefühlt?"
    public static let unpleasantNotice = "Danke für deine ehrliche Rückmeldung. Unangenehme Empfindungen können vorkommen. Wenn sie "
        + "wieder auftreten, öffne die Augen, atme normal weiter und beende die Übung. Wenn du dir Sorgen machst, sprich mit einer "
        + "Ärztin, einem Arzt oder einer Psychotherapeutin."
    public static let done = "Fertig"

    public static func label(_ e: BreathFocusReflection.ReturnEase) -> String {
        switch e {
        case .easy: "Leicht"
        case .medium: "Mittel"
        case .hard: "Schwer"
        }
    }

    public static func label(_ f: BreathFocusReflection.Feeling) -> String {
        switch f {
        case .pleasant: "Angenehm"
        case .neutral: "Neutral"
        case .unpleasant: "Unangenehm"
        }
    }

    /// "17:00 min" / "45 Sekunden" – the real training time.
    public static func activeTime(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s < 60 ? "\(s) Sekunden" : String(format: "%d:%02d min", s / 60, s % 60)
    }

    // MARK: Instruction protocol

    /// Completion of the mandatory instructions is stored per protocol (texts fingerprint): changed texts require them again.
    public static var instructionProtocol: InstructionProtocol {
        InstructionProtocol(drillId: InteroceptiveFocus.drillId, mode: "single", drillVersion: InteroceptiveFocus.version,
                            texts: steps.flatMap { [$0.title] + $0.paragraphs })
    }

    /// Every user-facing text (for the wording tests).
    public static var allUserFacing: [String] {
        [subtitle, goal, goalDetail, coreStatement, whatTitle, what, whyBreathTitle, whyBreath, wanderingTitle, wandering, evidenceTitle,
         evidence, durationNote, noScoreNote, durationTile, equipment, prepareButton, instructionsAgain, history, keyMessage, lockNotice,
         endSignalNote, durationTitle, soundTitle, soundNote, hapticTitle, hapticNote, flowNote, preparationTitle, preparationInstruction,
         sessionHint, announcementStart, announcementEnd, completedTitle, cancelledTitle, activeTimeLabel, completedNote, reflectionTitle,
         reflectionNote, returnQuestion, feelingQuestion, unpleasantNotice, done]
            + steps.flatMap { [$0.title] + $0.paragraphs } + safetyItems + readyPoints
            + BreathFocusConfiguration.durationMinutes.flatMap { [durationLabel($0), spokenDuration($0)] }
            + BreathFocusReflection.ReturnEase.allCases.map(label) + BreathFocusReflection.Feeling.allCases.map(label)
    }
}

// MARK: Science (debug-only Science Layer data, like BREATH-002)

#if DEBUG
/// The checked sources (B3.3) with what they support and their limits. Debug builds only – not in release binaries.
public struct BreathFocusSource: Sendable, Hashable {
    public enum Status: String, Sendable { case checkedAbstract, retracted }
    public let topic: String
    public let reference: String
    public let design: String
    public let supports: String
    public let limits: String
    public let status: Status
}

public enum BreathFocusScience {
    public static let sources: [BreathFocusSource] = [
        .init(topic: "Focused Attention / Open Monitoring",
              reference: "Lutz A, Slagter HA, Dunne JD, Davidson RJ. Attention regulation and monitoring in meditation. Trends Cogn Sci. "
                + "2008;12(4):163–169. doi:10.1016/j.tics.2008.01.005",
              design: "Theoretische Übersicht",
              supports: "Unterscheidung FA (Aufmerksamkeit auf ein Objekt halten, Ablenkung bemerken, lösen, zurücklenken) und OM.",
              limits: "Rahmenmodell, kein Wirksamkeitsnachweis.", status: .checkedAbstract),
        .init(topic: "Mind-Wandering und Zurückkehren",
              reference: "Hasenkamp W, Wilson-Mendenhall CD, Duncan E, Barsalou LW. Mind wandering and attention during focused "
                + "meditation. NeuroImage. 2012;59(1):750–760. doi:10.1016/j.neuroimage.2011.07.008",
              design: "fMRI, 14 erfahrene Meditierende, Atemfokus mit Tastendruck beim Bemerken",
              supports: "Zyklus Abschweifen → Bemerken → Zurücklenken → Halten als Struktur der Übung.",
              limits: "Kleine Stichprobe erfahrener Praktizierender; keine Aussage über Trainingseffekte bei Anfängern.",
              status: .checkedAbstract),
        .init(topic: "Wiederholtes kurzes Training",
              reference: "Basso JC, McHale A, Ende V, Oberlin DJ, Suzuki WA. Brief, daily meditation enhances attention, memory, mood, "
                + "and emotional regulation in non-experienced meditators. Behav Brain Res. 2019;356:208–220. doi:10.1016/j.bbr.2018.08.023",
              design: "RCT, Nicht-Meditierende, 13 min täglich geführte Meditation vs. Podcast, 8 Wochen",
              supports: "Nach 8 (nicht 4) Wochen Verbesserungen u. a. bei Aufmerksamkeit gegenüber aktiver Kontrolle.",
              limits: "13 statt 17 min; Effekte erst nach 8 Wochen; Einzelstudie. Keine Aussage zu einer Einzelsitzung.",
              status: .checkedAbstract),
        .init(topic: "Einmalige kurze Sitzung",
              reference: "Quek FYX, Majeed NM, Kothari M, Lua VYQ, Ong HS, Hartanto A. Brief mindfulness breathing exercises and working "
                + "memory capacity: findings from two experimental approaches. Brain Sci. 2021;11(2):175.",
              design: "Zwei präregistrierte Experimente, je 15 min achtsames Atmen vs. Mind-Wandering-Aufnahme",
              supports: "Eine einzelne Sitzung verbesserte die Arbeitsgedächtniskapazität nicht.",
              limits: "Outcome Arbeitsgedächtnis, nicht Aufmerksamkeit allgemein.", status: .checkedAbstract),
        .init(topic: "Wiederholtes Training – Meta-Analyse",
              reference: "Zainal NH, Newman MG. Mindfulness enhances cognitive functioning: a meta-analysis of 111 randomized controlled "
                + "trials. Health Psychol Rev. 2024;18(2):369–395.",
              design: "Meta-Analyse, 111 RCTs, meditationsunerfahrene Teilnehmende",
              supports: "Kleine bis mittlere Effekte u. a. auf exekutive und anhaltende Aufmerksamkeit (Genauigkeit) gegenüber "
                + "Wartelisten; gegenüber aktiven Kontrollen kleiner (g ≈ 0,19–0,39).",
              limits: "Programme über Wochen (MBIs), nicht Einzelsitzungen; keine Effekte auf Orientierung und Verarbeitungsgeschwindigkeit.",
              status: .checkedAbstract),
        .init(topic: "Attentional Blink nach Intensivtraining",
              reference: "Slagter HA, Lutz A, Greischar LL, et al. Mental training affects distribution of limited brain resources. "
                + "PLoS Biol. 2007;5(6):e138.",
              design: "17 Praktizierende, 3-monatiges Retreat mit 10–12 h Meditation täglich, vs. Novizen",
              supports: "Kleinerer Attentional Blink nach intensivem Training.",
              limits: "Nicht auf 17 Minuten oder eine Sitzung übertragbar; wird in der App nicht als Wirkung genannt.",
              status: .checkedAbstract),
        .init(topic: "Einmalige Meditation und Attentional Blink",
              reference: "Colzato LS, Sellaro R, Samara I, Baas M, Hommel B. Meditation-induced states predict attentional control over "
                + "time. Conscious Cogn. 2015;37:57–62. ZURÜCKGEZOGEN (Retraction notice doi:10.1016/j.concog.2022.103371).",
              design: "–",
              supports: "Nichts: zurückgezogen, wird nicht als Beleg verwendet.",
              limits: "Retraction (Crossref / Retraction Watch geprüft).", status: .retracted),
    ]

    /// What the exercise does not measure.
    public static let notMeasured = ["Aufmerksamkeit", "Atmung", "Herzfrequenz und HRV", "Hirnaktivität"]
}
#endif
