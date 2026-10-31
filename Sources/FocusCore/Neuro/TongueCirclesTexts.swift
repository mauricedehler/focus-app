import Foundation

/// German UI copy of Neurodrill 08 – Zungen-Kreis. "Spec" = wording of the product briefing; "new" = wording added for
/// the app (to be approved).
public enum TongueTexts {
    // MARK: Drill (spec)

    public static let subtitle = "Sensorische Kontrolle"

    public static func variantName(_ v: TongueVariant) -> String {
        switch v {
        case .quickReset: "Quick Reset"
        case .neuralWarmUp: "Neural Warm-up"
        case .cognitiveControl: "Cognitive Control"
        }
    }

    /// Context of each variant (spec).
    public static func variantContext(_ v: TongueVariant) -> String {
        switch v {
        case .quickReset: "Kurze sensorische Pause während monotoner Bildschirmarbeit."
        case .neuralWarmUp: "Kurzes koordinatives Warm-up."
        case .cognitiveControl: "Vor Lernen, Schreiben oder Deep Work."
        }
    }

    /// Content of each variant (spec, condensed for the cards).
    public static func variantContent(_ v: TongueVariant) -> String {
        switch v {
        case .quickReset: "5 langsame Kreise im Uhrzeigersinn, 5 gegen den Uhrzeigersinn. Danach Kiefer entspannen und ruhig weiteratmen."
        case .neuralWarmUp: "5 Kreise im Uhrzeigersinn, 5 gegen den Uhrzeigersinn. Dann einen ruhenden Punkt fixieren und je Richtung 3 weitere Kreise."
        case .cognitiveControl: "Einen Punkt auf Augenhöhe fixieren, je 4 langsame Kreise pro Richtung. Dann Zunge entspannen und die Aufmerksamkeit zum Punkt zurückführen."
        }
    }

    // MARK: DISCOVER / UNDERSTAND (spec)

    public static let discover = "Du führst eine kontrollierte Zungenbewegung aus und richtest deine Aufmerksamkeit auf die "
        + "Berührung im Mundraum."
    public static let understandMovement = "Deine Zunge bewegt sich langsam entlang der Innenflächen von Lippen und Wangen "
        + "sowie der Außenseiten der Zahnreihen."
    public static let understandFocus = "Du achtest auf eine gleichmäßige Bewegung und einen entspannten Kiefer."
    public static let scienceBackground = "Zungenbewegungen werden durch sensomotorische Netzwerke gesteuert, an denen auch "
        + "Hirnstammstrukturen beteiligt sind."
    public static let scienceLimit = "Ein direkter Effekt auf die allgemeine Wachheit oder Konzentrationsleistung ist nicht nachgewiesen."
    /// New: experimental classification and what is (not) measured.
    public static let introNote = "Experimentelle Übung (Neuro Support). Die App misst weder deine Zungenbewegung noch "
        + "die Zahl der Kreise. Gespeichert werden Variante, Übungszeit und deine Rückmeldung."

    // MARK: Basic instructions (spec)

    public static let steps = [
        "Setze dich aufrecht und entspannt hin.",
        "Schließe deine Lippen locker.",
        "Lass deine Zähne leicht auseinander.",
        "Bewege deine Zungenspitze langsam im Raum zwischen Zähnen und Lippen beziehungsweise Wangen.",
        "Beschreibe mit der Zungenspitze eine möglichst gleichmäßige Kreisbahn.",
        "Berühre die Oberflächen nur mit leichtem Druck.",
        "Halte deinen Kiefer und Nacken möglichst entspannt.",
        "Atme während der Bewegung normal weiter.",
        "Bewege dich nur in einem angenehmen Bewegungsumfang.",
        "Bei Schmerzen oder deutlichem Unwohlsein beende die Übung.",
    ]
    /// New (spec timing decision): the phase times are windows, quality before quantity.
    public static let paceNote = "Die Zeiten sind Trainingsfenster. Bewege die Zunge in deinem eigenen Tempo – die App "
        + "zählt keine Kreise. Wenn du die vorgeschlagene Zahl nicht angenehm schaffst, mach weniger, dafür langsam und "
        + "gleichmäßig."
    /// New (spec requirement for the fixation variants).
    public static let fixationNote = "Wähle dafür einen ruhenden Punkt in deiner Umgebung, zum Beispiel eine Ecke oder "
        + "einen Gegenstand auf Augenhöhe – nicht auf dem Bildschirm. Die App misst deinen Blick nicht."

    // MARK: Safety (spec)

    public static let safety = [
        "Führe die Bewegung langsam und mit leichtem Kontakt aus.",
        "Presse die Zähne nicht zusammen.",
        "Übe keinen starken Druck auf Zähne oder Zahnfleisch aus.",
        "Dein Kiefer bleibt möglichst locker.",
        "Atme normal weiter.",
        "Bei Schmerzen, Krämpfen oder anderen Beschwerden beende die Übung.",
    ]
    /// New: existing complaints – no training through pain, no treatment claim.
    public static let existingComplaintsNote = "Bei bestehenden Beschwerden im Mund-, Kiefer- oder Zungenbereich: nicht "
        + "durch Schmerzen hindurch trainieren und die Übung im Zweifel fachlich abklären lassen. Die Übung ist keine Behandlung."
    public static var safetyItems: [String] { safety + [existingComplaintsNote] }

    // MARK: Training (new)

    public static func phaseTitle(_ k: TonguePhaseKind) -> String {
        switch k {
        case .fixationSetup: "Punkt wählen"
        case .clockwise: "Im Uhrzeigersinn"
        case .counterClockwise: "Gegen den Uhrzeigersinn"
        case .fixationClockwise: "Fixation · im Uhrzeigersinn"
        case .fixationCounterClockwise: "Fixation · gegen den Uhrzeigersinn"
        case .relaxAndReturn: "Entspannen"
        }
    }

    public static func phaseInstruction(_ k: TonguePhaseKind) -> String {
        switch k {
        case .fixationSetup: "Wähle einen ruhenden Punkt auf Augenhöhe und halte den Blick dort."
        case .clockwise: "Langsame Kreise im Uhrzeigersinn, leichter Kontakt."
        case .counterClockwise: "Langsame Kreise gegen den Uhrzeigersinn, leichter Kontakt."
        case .fixationClockwise: "Blick auf dem ruhenden Punkt, Kreise im Uhrzeigersinn."
        case .fixationCounterClockwise: "Blick auf dem ruhenden Punkt, Kreise gegen den Uhrzeigersinn."
        case .relaxAndReturn: "Zunge entspannen, Blick ruhig – Aufmerksamkeit zum Punkt zurückführen."
        }
    }

    /// Suggested circles of a phase (guide only, never counted).
    public static func suggestion(_ phase: TonguePhase) -> String? {
        phase.suggestedCircles.map { "Vorschlag: etwa \($0) Kreise im eigenen Tempo" }
    }

    public static func next(_ phase: TonguePhase?) -> String {
        guard let phase else { return "Als Nächstes: Ende der Übung" }
        return "Als Nächstes: \(phaseTitle(phase.kind))"
    }

    // MARK: Audio (new)

    public static let audioChoiceTitle = "Ton"
    public static func audioName(_ a: TongueAudioMode) -> String { a == .silent ? "Still" : "Phasensignal" }
    public static let silentNote = "Kein Ton während der Übung, am Ende ein sanfter Gong."
    public static let phaseTonesNote = "Ein kurzer, leiser Ton bei jedem Phasenwechsel, am Ende ein sanfter Gong."
    public static let silentSwitchNote = "Bei eingeschaltetem Stummschalter sind Signal und Gong möglicherweise nicht zu hören."
    public static let noVoiceNote = "Es gibt keine Sprachansagen – die Phasen erscheinen als Text."

    // MARK: Cool-down (spec)

    public static let coolDownTitle = "Entspanne dich"
    public static func coolDownText(_ part: TongueCoolDownPart) -> String {
        switch part {
        case .releaseJaw: "Beende die Zungenbewegung und lass deinen Kiefer locker."
        case .breatheAndRelax: "Atme ruhig weiter und entspanne deine Gesichtsmuskulatur."
        }
    }

    // MARK: Feedback (spec)

    public static let controlQuestion = "Wie kontrolliert fühlte sich die Zungenbewegung an?"
    public static let relaxationQuestion = "Konntest du Kiefer und Gesicht entspannt halten?"
    public static let complaintsQuestion = "Gab es Beschwerden?"
    public static let attentionQuestion = "Wie aufmerksam fühlst du dich gerade?"
    public static let attentionNote = "Eine subjektive Momentaufnahme – keine Messung deiner Wachheit."
    public static let noComplaints = "Keine"

    public static func name(_ a: TongueControlAnswer) -> String {
        switch a {
        case .veryControlled: "Sehr kontrolliert"
        case .mostlyControlled: "Überwiegend kontrolliert"
        case .partlyUneven: "Teilweise ungleichmäßig"
        case .difficult: "Schwierig"
        }
    }

    public static func name(_ a: TongueRelaxationAnswer) -> String {
        switch a {
        case .yes: "Ja"
        case .mostly: "Überwiegend"
        case .partly: "Teilweise"
        case .no: "Nein"
        }
    }

    public static func name(_ c: TongueComplaint) -> String {
        switch c {
        case .jawTension: "Kieferspannung"
        case .tongueCramp: "Zungenkrampf"
        case .pain: "Schmerzen"
        case .otherComplaints: "Andere Beschwerden"
        }
    }

    public static let complaintNotice = "Mach eine Pause und steigere das Training nicht. Führe die Bewegung beim nächsten "
        + "Mal langsamer und mit weniger Druck aus. Trainiere nicht durch Schmerzen hindurch und lass wiederholt "
        + "auftretende oder anhaltende Beschwerden fachlich abklären."
    public static let noMeasurement = "Die App misst weder deine Zungenbewegung noch die Zahl der Kreise oder deine "
        + "Aufmerksamkeit. Gespeichert werden Variante, Übungszeit und deine Rückmeldung."
    public static let selfReportNote = "Alle Fragen sind freiwillig. Deine Antworten sind eine Selbstauskunft und werden als solche gespeichert."

    public static var allUserFacing: [String] {
        [subtitle, discover, understandMovement, understandFocus, scienceBackground, scienceLimit, introNote, paceNote,
         fixationNote, existingComplaintsNote, audioChoiceTitle, silentNote, phaseTonesNote, silentSwitchNote, noVoiceNote,
         coolDownTitle, controlQuestion, relaxationQuestion, complaintsQuestion, attentionQuestion, attentionNote, noComplaints,
         complaintNotice, noMeasurement, selfReportNote]
            + steps + safety
            + TongueVariant.allCases.flatMap { [variantName($0), variantContext($0), variantContent($0)] }
            + TonguePhaseKind.allCases.flatMap { [phaseTitle($0), phaseInstruction($0)] }
            + TongueAudioMode.allCases.map(audioName) + TongueCoolDownPart.allCases.map(coolDownText)
            + TongueControlAnswer.allCases.map(name) + TongueRelaxationAnswer.allCases.map(name) + TongueComplaint.allCases.map(name)
    }
}
