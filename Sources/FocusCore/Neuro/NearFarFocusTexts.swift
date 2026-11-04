import Foundation

/// German UI copy of Neurodrill 02 – variant Near-Far Focus (and the variant overview of the drill). "Spec" = wording of
/// the product briefing; "new" = added for the app (to be approved). Established physiology, possible task-specific
/// effects and unproven claims are kept apart.
public enum NearFarTexts {
    // MARK: Variants (spec + new)

    public static let name = "Near-Far Focus"
    public static let subtitle = "Nah-Fern-Fokussierung"
    public static func variantName(_ v: ConvergenceVariant) -> String {
        switch v {
        case .convergence: Convergence.name
        case .nearFar: name
        }
    }
    public static func variantDescription(_ v: ConvergenceVariant) -> String {
        switch v {
        case .convergence: "Fingerkuppe langsam zur Nase und zurück – das bisherige Protokoll."
        case .nearFar: "Wechsle sechsmal zwischen einem nahen und einem fernen Gegenstand – je 10 Sekunden."
        }
    }
    public static func variantFocus(_ v: ConvergenceVariant) -> String {
        switch v {
        case .convergence: "\(Int(ConvergenceConfiguration().trainingDurationSeconds)) Sekunden · Augenliegestütze"
        case .nearFar: "120 Sekunden · Realitätsmodus"
        }
    }
    public static let overviewNote = "Beide Varianten haben eigene Trainingsdaten und einen eigenen Verlauf. Sie werden nicht miteinander verglichen."

    // MARK: Preparation and execution (spec)

    public static let preparationItems = [
        "Bereite einen Stift oder einen anderen Gegenstand vor.",
        "Wähle ein kleines Detail darauf aus.",
        "Wähle ein gut sichtbares entferntes Ziel aus.",
        "Sitze oder stehe bequem und stabil.",
    ]
    public static let nearTargetNote = "Halte den nahen Gegenstand in angenehmer Entfernung, ungefähr in Armlänge oder etwas näher – nur so nah, dass du ihn mühelos scharf siehst."
    public static let farTargetNote = "Das ferne Ziel ist deutlich weiter entfernt, zum Beispiel ein Gegenstand am anderen Ende des Raums oder draußen."
    public static let nearTitle = "NAH"
    public static let farTitle = "FERN"
    public static let nearInstruction = "Den nahen Gegenstand möglichst entspannt scharf betrachten."
    public static let farInstruction = "Zum entfernten Gegenstand wechseln und dessen Details betrachten."
    public static let rhythmNote = "Sechs Wiederholungen: je 10 Sekunden nah, dann 10 Sekunden fern. Ein leiser Ton zeigt jeden Wechsel an – du musst nicht auf das iPhone schauen."
    public static let blinkNote = "Blinzle ganz normal."
    public static func cycleLine(_ cycle: Int, of total: Int) -> String { "Wechsel \(cycle) von \(total)" }

    // MARK: UNDERSTAND – science (spec structure)

    public static let scienceTitle = "Was passiert in deinen Augen?"
    public static let accommodation = "Akkommodation: Damit ein naher Gegenstand scharf erscheint, spannt sich der Ziliarmuskel an. Die Zonulafasern lassen nach, und die Augenlinse wölbt sich stärker. Beim Blick in die Ferne entspannt sich der Muskel, die Linse flacht wieder ab."
    public static let convergence = "Konvergenz: Beim Nahsehen drehen sich beide Augen leicht nach innen, damit sie auf denselben Punkt gerichtet sind. Beim Blick in die Ferne stellen sie sich wieder paralleler."
    public static let pupil = "Pupillenreaktion: Beim Nahsehen werden die Pupillen in der Regel enger. Das erhöht die Schärfentiefe."
    public static let nearResponse = "Diese drei Reaktionen laufen beim Nahsehen gemeinsam ab und heißen zusammen Nahreaktion. Sie sind physiologisch gut untersucht."
    public static let whyTitle = "Warum diese Übung?"
    public static let whyText = "Du wechselst kontrolliert zwischen nah und fern. Dabei arbeiten Scharfstellung und Augenkoordination so, wie sie es im Alltag ständig tun. Möglicherweise fallen dir die Wechsel mit der Zeit leichter – für diese Übung ist das nicht untersucht."
    public static let scienceLimit = "Nicht belegt ist, dass die Übung Kurz- oder Weitsichtigkeit heilt, eine Lesebrille überflüssig macht oder Sehschärfe und Konzentration verbessert. Sie ersetzt keine augenärztliche Untersuchung oder Behandlung."

    // MARK: Safety (spec)

    public static let safety = [
        "Führe den nahen Gegenstand nicht bis an die Nase – keine maximale Annäherung.",
        "Provoziere keine Doppelbilder und strenge dich nicht schmerzhaft an.",
        "Bei Schmerzen, Schwindel, Doppelbildern oder anhaltender Sehverschlechterung brich die Übung ab.",
        "Die Übung ist keine medizinische Therapie.",
    ]

    // MARK: Training (new)

    public static let preparationTitle = "Gleich geht es los"
    public static let preparationInstruction = "Nahen Gegenstand bereithalten und das ferne Ziel im Blick behalten. Es beginnt mit NAH."
    public static let noMeasurement = "Die App misst weder Scharfstellung noch Augenstellung, Pupille oder Sehschärfe. Gespeichert werden Übungszeit, Pausen und deine Rückmeldung."

    // MARK: Feedback (spec)

    public static let comfortQuestion = "Wie angenehm war der Wechsel zwischen Nah und Fern?"
    public static let complaintsQuestion = "Hast du Beschwerden bemerkt?"
    public static let noComplaints = "Keine"
    public static let selfReportNote = "Alle Fragen sind freiwillig. Deine Antworten sind eine Selbsteinschätzung – keine Messung."
    public static let complaintNotice = "Mach eine Pause und steigere das Training nicht. Lass wiederholt auftretende oder anhaltende Beschwerden augenärztlich abklären."

    public static func name(_ a: NearFarComfortAnswer) -> String {
        switch a {
        case .veryComfortable: "Sehr angenehm"
        case .comfortable: "Angenehm"
        case .partlyStrenuous: "Teilweise anstrengend"
        case .strenuous: "Anstrengend"
        }
    }

    public static var allUserFacing: [String] {
        [name, subtitle, overviewNote, nearTargetNote, farTargetNote, nearTitle, farTitle, nearInstruction, farInstruction,
         rhythmNote, blinkNote, scienceTitle, accommodation, convergence, pupil, nearResponse, whyTitle, whyText, scienceLimit,
         preparationTitle, preparationInstruction, noMeasurement, comfortQuestion, complaintsQuestion, noComplaints,
         selfReportNote, complaintNotice]
            + preparationItems + safety + NearFarComfortAnswer.allCases.map(name)
            + ConvergenceVariant.allCases.flatMap { [variantName($0), variantDescription($0), variantFocus($0)] }
    }
}
