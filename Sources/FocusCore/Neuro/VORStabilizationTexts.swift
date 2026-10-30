import Foundation

/// German UI copy of Neurodrill 07 – Blickstabilisation. "Spec" = wording of the product briefing; "new" = wording added
/// for the app (to be approved).
public enum GazeStabTexts {
    // MARK: Modes (new)

    public static let displayTitle = "Display-Modus"
    public static let realWorldTitle = "Realitätsmodus"
    public static let displaySubtitle = "Display-Training"
    public static let realWorldSubtitle = "Realitäts-Training"
    public static let displayDescription = "Das Smartphone steht still. Du fixierst den grünen Fixationspunkt in der Bildschirmmitte "
        + "und bewegst dabei langsam deinen Kopf."
    public static let realWorldDescription = "Dein Daumen bleibt ruhig vor deinem Gesicht. Du fixierst den Daumennagel und "
        + "bewegst dabei langsam deinen Kopf."

    // MARK: Introduction (new)

    public static let introDescription = "Bei dieser Übung bewegt sich nur dein Kopf – das Blickziel bleibt stehen. Du hältst "
        + "den Blick auf einem ruhenden Ziel, während du den Kopf langsam zur Seite bewegst und danach langsam nickst."
    public static let introDifference = "Anders als bei der VOR-Unterdrückung (Drill 05) bewegen sich Kopf und Ziel hier "
        + "nicht gemeinsam: Das Ziel bleibt ruhig, nur der Kopf bewegt sich."
    public static let introNote = "Die App misst weder deine Augen- noch deine Kopfbewegungen und keinen vestibulookulären "
        + "Reflex. Gespeichert werden die Übungszeit, der Audiomodus und deine Rückmeldung."

    // MARK: Safety (spec)

    public static let safety = [
        "Positioniere dich stabil.",
        "Halte deinen Blick auf einem ruhenden Ziel.",
        "Bewege deinen Kopf langsam und kontrolliert.",
        "Wähle einen angenehmen Bewegungsumfang.",
        "Beginne langsam.",
        "Halte das Ziel möglichst klar.",
        "Wenn das Ziel unscharf wird, reduziere die Bewegung oder halte an.",
        "Bei Schwindel, Doppelbildern, Übelkeit oder anderen Beschwerden beende die Übung.",
        "Bei bestehenden vestibulären Beschwerden oder relevanten Nackenproblemen vorher medizinischen beziehungsweise "
            + "therapeutischen Rat einholen.",
    ]
    /// New: the standard position and where the drill must never be done.
    public static let seatedNote = "Trainiere im Sitzen – nie beim Gehen oder Autofahren."
    /// Complete safety notice: spec texts, the seated rule and the shared notices of all neurodrills.
    public static var safetyItems: [String] { safety + [seatedNote, NeuroSafety.recurringDoubleVision, NeuroSafety.urgent] }

    // MARK: Display instructions (spec; the anchor is called "grüner Fixationspunkt" throughout – approved 30.10.2026)

    public static let displaySteps = [
        "Positioniere das Smartphone stabil auf Augenhöhe.",
        "Fixiere den grünen Fixationspunkt in der Bildschirmmitte.",
        "Bewege deinen Kopf langsam nach links und rechts.",
        "Halte deinen Blick auf dem grünen Fixationspunkt.",
        "Nach 15 Sekunden wechselt die Aufgabe zum langsamen Nicken.",
        "Bewege dich nur so schnell, wie das Ziel angenehm klar bleibt.",
        "Bei Beschwerden sofort beenden.",
    ]
    /// New: the phone stays where it is (spec requirement).
    public static let displayHolderNote = "Stelle das Smartphone auf eine stabile Halterung oder lehne es sicher an. Es bewegt "
        + "sich nicht mit – auch nicht in der Hand. Nur dein Kopf bewegt sich."

    // MARK: Real-world instructions (spec)

    public static let realWorldSteps = [
        "Setze dich stabil hin.",
        "Halte deinen Daumen bequem vor dein Gesicht.",
        "Fixiere einen Punkt auf deinem Daumennagel.",
        "Bewege deinen Kopf langsam nach links und rechts.",
        "Der Daumen bleibt möglichst ruhig.",
        "Deine Augen halten den Blick auf dem stationären Daumen.",
        "Nach 15 Sekunden wechselst du zum langsamen Nicken.",
        "Wähle ein angenehmes Tempo.",
        "Bei Beschwerden sofort beenden.",
    ]
    /// New (spec requirement): no full arm extension, no maximum rotation.
    public static let armNote = "Der Arm muss nicht durchgestreckt sein. Drehe den Kopf nicht bis zum Anschlag."

    // MARK: Training (spec + new)

    public static func phaseName(_ phase: GazeStabPhase) -> String {
        phase == .horizontal ? "Horizontal" : "Vertikal"
    }
    public static func phaseInstruction(_ phase: GazeStabPhase) -> String {
        phase == .horizontal ? "Kopf langsam nach links und rechts" : "Kopf langsam nach oben und unten"
    }
    public static let preAnnouncement = "Gleich vertikal."
    public static let phaseHint = "Jetzt langsam nicken."

    // MARK: Audio (new)

    public static func audioName(_ a: GazeStabAudioMode) -> String {
        a == .selfPaced ? "Selbstgesteuert" : "Geführt, 60 BPM"
    }
    public static let audioChoiceTitle = "Ton"
    public static let selfPacedNote = "Kein Takt. Ein kurzer, leiser Ton beim Wechsel zur vertikalen Phase, am Ende ein sanfter Gong."
    public static let guidedNote = "Ein ruhiger Takt mit 60 Schlägen pro Minute als Orientierung: horizontal abwechselnd "
        + "links und rechts betont, vertikal zwei Tonhöhen für oben und unten. Du musst dem Takt nicht folgen – bei Beschwerden "
        + "langsamer werden oder beenden. Links und rechts sind am deutlichsten mit Kopfhörern; über den Lautsprecher klingt "
        + "der Takt gleich, die Tonhöhen bleiben unterscheidbar."
    /// Approved 30.10.2026: the session audio uses the `.ambient` category, which follows the ring/silent switch.
    public static let silentSwitchNote = "Bei eingeschaltetem Stummschalter sind Takt und Gong möglicherweise nicht zu hören."
    public static let noVoiceNote = "Es gibt keine Sprachansagen – die Hinweise erscheinen als Text."
    public static let audioUnavailable = "Ton war nicht verfügbar – das Training lief ohne Ton."

    // MARK: Cool-down (approved 30.10.2026, per mode: in the display mode no arm is raised)

    public static let coolDownTitle = "Entspanne dich"
    public static func coolDownText(_ part: GazeStabCoolDownPart, mode: GazeStabMode) -> String {
        switch (part, mode) {
        case (.stopMovement, .display): "Beende die Kopfbewegung und halte deinen Kopf ruhig."
        case (.stopMovement, .realWorld): "Beende die Kopfbewegung und lass deinen Arm langsam sinken."
        case (.restingGaze, .display): "Richte deinen Blick entspannt auf einen festen Punkt im Raum."
        case (.restingGaze, .realWorld): "Richte deinen Blick entspannt geradeaus."
        case (.relaxShoulders, _): "Lass Schultern und Nacken locker."
        }
    }

    // MARK: Feedback (spec)

    public static let clarityQuestion = "Wie gut konntest du das Ziel während der Kopfbewegung erkennen?"
    public static let toleranceQuestion = "Wie hast du die Bewegung vertragen?"
    public static let exertionQuestion = "Wie anstrengend war die Übung?"
    public static let noComplaints = "Ohne Beschwerden"

    public static func name(_ c: GazeStabClarity) -> String {
        switch c {
        case .clearThroughout: "Durchgehend klar"
        case .mostlyClear: "Überwiegend klar"
        case .sometimesBlurred: "Zeitweise unscharf"
        case .oftenBlurred: "Häufig unscharf"
        }
    }

    public static func name(_ t: GazeStabTolerance) -> String {
        switch t {
        case .slightlyUnpleasant: "Leicht unangenehm"
        case .dizziness: "Schwindel"
        case .nausea: "Übelkeit"
        case .otherComplaints: "Andere Beschwerden"
        }
    }

    public static let complaintNotice = "Mach eine Pause und steigere das Training nicht. Bewege den Kopf beim nächsten Mal "
        + "langsamer und mit kleinerem Umfang. Lass wiederholt auftretende oder anhaltende Beschwerden fachlich abklären."
    public static let displayNoMeasurement = "Das Smartphone misst deine Kopfbewegung nicht – es steht still. Augenbewegungen "
        + "werden nicht gemessen. Gespeichert werden Übungszeit, Audiomodus und deine Rückmeldung."
    public static let realWorldNoMeasurement = "Die App misst weder Kopf- noch Augenbewegungen. Gespeichert werden Übungszeit, "
        + "Audiomodus und deine Rückmeldung."
    public static let selfReportNote = "Alle Fragen sind freiwillig. Deine Antworten sind eine Selbstauskunft und werden als solche gespeichert."

    public static var allUserFacing: [String] {
        [displayTitle, realWorldTitle, displaySubtitle, realWorldSubtitle, displayDescription, realWorldDescription,
         introDescription, introDifference, introNote, seatedNote, displayHolderNote, armNote, preAnnouncement, phaseHint,
         audioChoiceTitle, selfPacedNote, guidedNote, silentSwitchNote, noVoiceNote, audioUnavailable, coolDownTitle, clarityQuestion,
         toleranceQuestion, exertionQuestion, noComplaints, complaintNotice, displayNoMeasurement, realWorldNoMeasurement,
         selfReportNote]
            + safety + displaySteps + realWorldSteps
            + GazeStabPhase.allCases.flatMap { [phaseName($0), phaseInstruction($0)] }
            + GazeStabAudioMode.allCases.map(audioName)
            + GazeStabMode.allCases.flatMap { m in GazeStabCoolDownPart.allCases.map { coolDownText($0, mode: m) } }
            + GazeStabClarity.allCases.map(name) + GazeStabTolerance.allCases.map(name)
    }
}
