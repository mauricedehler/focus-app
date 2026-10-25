import Foundation

/// German UI copy of VOR-Unterdrückung, kept in the core so it can be checked. Texts marked "spec" are taken verbatim
/// from the drill specification; all others are new wording that needs approval.
public enum VORTexts {
    // MARK: Mode selection (spec)

    public static let displayTitle = "Display-Modus"
    public static let displayDescription = "Fixiere einen Punkt auf dem Smartphone, während du Kopf, Oberkörper und Gerät langsam gemeinsam bewegst."
    public static let realWorldTitle = "Realitätsmodus"
    public static let realWorldDescription = "Fixiere deinen Daumen und bewege Kopf, Oberkörper und Hände langsam gemeinsam."
    public static let displaySubtitle = "Display-Training"
    public static let realWorldSubtitle = "Realitäts-Training"

    // MARK: Introduction (new)

    public static let introDescription = "Bei dieser Übung bewegen sich Kopf und Blickziel gemeinsam: Du fixierst einen Punkt, "
        + "der sich mit dir mitbewegt – im Display-Modus den Punkt auf dem Smartphone, im Realitätsmodus deinen Daumennagel."
    public static let introNote = "Die App misst weder deine Augenbewegungen noch den vestibulookulären Reflex. Im Display-Modus "
        + "erfasst sie nur die Bewegung des Smartphones, im Realitätsmodus nur die Übungszeit."

    // MARK: Safety (spec, verbatim)

    public static let safety = [
        "Setze dich stabil hin.",
        "Bewege Kopf und Oberkörper langsam gemeinsam.",
        "Wähle einen angenehmen Bewegungsumfang.",
        "Vermeide ruckartige Bewegungen.",
        "Halte sofort an, wenn Schwindel, Übelkeit oder andere Beschwerden auftreten.",
        "Bei bestehenden vestibulären Beschwerden, relevanten Nackenproblemen oder wiederkehrendem Schwindel sollte die Übung "
            + "vorab medizinisch beziehungsweise therapeutisch abgeklärt werden.",
    ]
    /// Complete safety notice: spec texts plus the shared urgent notice of all neurodrills.
    public static var safetyItems: [String] { safety + [NeuroSafety.urgent] }

    // MARK: Display preparation (spec)

    public static let displaySteps = [
        "Setze dich stabil hin und stelle beide Füße auf den Boden.",
        "Halte dein Smartphone mit beiden Händen bequem vor dein Gesicht.",
        "Fixiere den grünen Punkt in der Bildschirmmitte.",
        "Bewege Kopf, Oberkörper und Smartphone langsam gemeinsam nach links und nach rechts.",
        "Der Punkt soll möglichst ruhig vor deinen Augen bleiben.",
        "Bewege dich nur so weit, wie es angenehm bleibt.",
        "Bei Schwindel oder Übelkeit sofort anhalten.",
    ]
    /// Explicit clarification (spec).
    public static let notSwinging = "Das Ziel ist nicht, das Smartphone unabhängig vom Kopf hin- und herzuschwenken."

    // MARK: Real-world preparation (spec)

    public static let realWorldSteps = [
        "Setze dich aufrecht hin.",
        "Halte deine Hände bequem vor dein Gesicht.",
        "Fixiere einen Daumennagel.",
        "Bewege Kopf, Oberkörper und Hände langsam gemeinsam nach links.",
        "Drehe anschließend kontrolliert nach rechts.",
        "Halte den Blick möglichst ruhig auf dem Daumen.",
        "Wähle dein eigenes Tempo.",
        "Bei Beschwerden sofort anhalten.",
    ]

    // MARK: Cool-down (spec)

    public static let coolDownTitle = "Zur Ruhe kommen"
    public static let coolDownText = """
        Beende die Bewegung und lass deine Arme sinken.

        Halte deinen Kopf ruhig.

        Richte deinen Blick auf einen festen Punkt im Raum.

        Atme ruhig weiter.
        """

    // MARK: Feedback (spec)

    public static let resultTitle = "Training abgeschlossen"
    public static let gazeQuestion = "Wie gut konntest du den Blick auf dem Ziel halten?"
    public static let toleranceQuestion = "Wie hast du die Bewegung vertragen?"
    public static let noComplaints = "Ohne Beschwerden"

    public static func name(_ a: VORGazeAnswer) -> String {
        switch a {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partly: "Teilweise"
        case .difficult: "Schwierig"
        }
    }

    public static func name(_ t: VORTolerance) -> String {
        switch t {
        case .slightlyUncomfortable: "Leicht unangenehm"
        case .dizziness: "Schwindel"
        case .nausea: "Übelkeit"
        case .otherComplaints: "Andere Beschwerden"
        }
    }

    /// Shown after reported complaints (new wording around the spec's clarification sentence).
    public static let complaintNotice = "Mach eine Pause und steigere das Training nicht. " + safety[5]

    // MARK: Results (spec + new)

    public static let motionTitle = "Deine Gerätebewegung"
    /// Spec, verbatim.
    public static let motionOnly = "Diese Werte beschreiben nur die Bewegung deines Smartphones. Augenbewegungen und die "
        + "tatsächliche VOR-Unterdrückung werden nicht gemessen."
    /// Spec, verbatim.
    public static let insufficientData = "Für diese Session liegen nicht genügend verlässliche Bewegungsdaten vor."
    public static let sensorUnavailable = "Auf diesem Gerät stehen keine Bewegungssensoren zur Verfügung. Die Übung lief als angeleitete Übung ohne Bewegungsdaten."
    public static let metricExplanations = [
        "Durchschnittliche Drehgeschwindigkeit: wie schnell sich das Smartphone im Mittel um die senkrechte Achse gedreht hat.",
        "Maximale Drehgeschwindigkeit: der höchste geglättete Wert. Höher ist nicht besser.",
        "Richtungswechsel: wie oft die Drehrichtung zwischen links und rechts gewechselt hat.",
        "Auffällige Bewegungsänderungen: kurze, ruckartige Beschleunigungen der Drehung.",
        "Datenqualität: ob genügend Sensordaten ohne längere Unterbrechung vorliegen.",
    ]
    public static let realWorldNoMeasurement = "Im Realitätsmodus misst die App keine Bewegung. Gespeichert werden die Übungszeit und deine Rückmeldung."

    /// Every user-facing text (for wording checks).
    public static var allUserFacing: [String] {
        [displayTitle, displayDescription, realWorldTitle, realWorldDescription, displaySubtitle, realWorldSubtitle,
         introDescription, introNote, notSwinging, coolDownTitle, coolDownText, resultTitle, gazeQuestion, toleranceQuestion,
         noComplaints, complaintNotice, motionTitle, motionOnly, insufficientData, sensorUnavailable, realWorldNoMeasurement]
            + safety + displaySteps + realWorldSteps + metricExplanations
    }
}
