import Foundation

/// German UI copy of Smooth Pursuit 2.0 (variants, UNDERSTAND science step, Real-World Pursuit, safety). "Spec" = wording
/// of the product briefing; "new" = added for the app (to be approved). Evidence wording separates established
/// physiology, possible task-specific effects and unproven general effects; no brain region is claimed to be trained in
/// isolation.
public extension PursuitTexts {
    static func variantName(_ v: PursuitVariant) -> String {
        switch v {
        case .infinity: "Infinity Tracking"
        case .variableSpeed: "Variable Speed Tracking"
        case .directional: "Directional Tracking"
        case .realWorld: "Real-World Pursuit"
        }
    }

    /// New: one line per card.
    static func variantDescription(_ v: PursuitVariant) -> String {
        switch v {
        case .infinity: "Folge dem grünen Punkt auf einer liegenden Acht – das bisherige Protokoll."
        case .variableSpeed: "Der grüne Punkt läuft auf einer ovalen Bahn und wird allmählich langsamer und wieder schneller – ohne Sprünge."
        case .directional: "Der grüne Punkt folgt einer fließenden Bahn mit sanften Richtungswechseln – ohne Sprünge zwischen Positionen."
        case .realWorld: "Folge einem langsam bewegten Daumen oder Gegenstand mit den Augen. Eigenes Tempo, Kopf ruhig."
        }
    }

    static func variantFocus(_ v: PursuitVariant) -> String {
        switch v {
        case .infinity: "Liegende Acht"
        case .variableSpeed: "Wechselndes Tempo"
        case .directional: "Sanfte Richtungswechsel"
        case .realWorld: "Realitätsmodus"
        }
    }

    /// "liegenden Achten" / "Runden" / "Bahndurchläufen" (completion and detail facts).
    static func cycleUnit(_ v: PursuitVariant, plural: Bool) -> String {
        switch v {
        case .variableSpeed: plural ? "Runden" : "Runde"
        case .directional: plural ? "Bahndurchläufen" : "Bahndurchlauf"
        case .infinity, .realWorld: plural ? "liegenden Achten" : "liegenden Acht"
        }
    }

    static let variantOverviewNote = "Jede Variante hat eigene Trainingsdaten und einen eigenen Verlauf. Die Varianten werden nicht miteinander verglichen."
    /// New: why the directional path has no hard turns.
    static let directionalNote = "Die Bahn wechselt die Richtung nur fließend. Harte Sprünge würden zusätzliche Korrektursakkaden auslösen – das wäre keine reine Blickfolgebewegung mehr."
    static let variableSpeedNote = "Das Tempo wechselt allmählich zwischen langsam und moderat, nie abrupt."

    // MARK: Real-World Pursuit (spec)

    static let realWorldPursuitSteps = [
        "Setze dich oder stehe aufrecht und entspannt.",
        "Halte deinen Daumen oder einen kleinen Gegenstand bequem vor dein Gesicht.",
        "Bewege ihn langsam und gleichmäßig – waagerecht, senkrecht oder in sanften Bögen.",
        "Folge ihm möglichst fließend mit den Augen.",
        "Halte deinen Kopf möglichst ruhig.",
        "Bleib in einem angenehmen Bewegungsumfang – keine maximalen Blickwinkel.",
        "Du bestimmst das Tempo.",
    ]

    // MARK: UNDERSTAND – science (spec structure, new wording)

    static let scienceTitle = "Was passiert in deinem Gehirn?"
    /// Established physiology, in the order of the briefing: motion processing, pursuit, motor control, prediction and
    /// correction. Training effects are kept apart (`whyText`, `scienceLimit`).
    static let scienceSteps = [
        "Bewegung erkennen: Bewegt sich der Punkt, wandert sein Bild über die Netzhaut. Visuelle Areale der Großhirnrinde, "
            + "darunter MT/V5 und MST, werten Richtung und Geschwindigkeit dieser Bewegung aus.",
        "Dem Ziel folgen: Dein Gehirn nutzt die Bewegungsinformationen, um die Augen dem Ziel möglichst gleichmäßig folgen "
            + "zu lassen. So bleibt das Ziel möglichst im Bereich des schärfsten Sehens.",
        "Augen steuern: Augenbewegungsfelder im Stirnhirn steuern die Folgebewegung mit. Motorische Signale erreichen über "
            + "Nervenbahnen die Augenmuskeln und setzen sie in Bewegung um.",
        "Vorhersagen und korrigieren: Das Kleinhirn hilft, den weiteren Weg des Ziels vorauszuberechnen und die Augenbewegung "
            + "anzupassen. Fällt der Blick zurück, holen kleine, schnelle Blicksprünge ihn wieder ans Ziel heran.",
        "Diese Abläufe sind physiologisch gut untersucht.",
    ]
    static let whyTitle = "Warum diese Übung?"
    static let whyText = "Die Übung beansprucht genau diese Abläufe: Du hältst ein bewegtes Ziel möglichst ruhig im Blick. "
        + "Möglicherweise gelingt dir die geübte Aufgabe mit der Zeit gleichmäßiger – für diese Übung ist das nicht untersucht."
    static let scienceLimit = "Nicht belegt ist, dass die Übung Sehschärfe, Konzentration oder Gehirnleistung verbessert. "
        + "Aus dieser Übung lässt sich nicht ableiten, dass eine bestimmte Hirnregion isoliert trainiert oder gestärkt wird. "
        + "Die App misst keine Augenbewegungen."

    // MARK: Safety (spec)

    static let pursuitSafety = [
        "Blinzle ganz normal.",
        "Keine erzwungenen maximalen Blickwinkel – nur so weit, wie es angenehm bleibt.",
        "Bei Schmerzen, Schwindel, Doppelbildern oder anhaltendem Unwohlsein brich die Übung ab.",
        "Bei bestehenden Augenproblemen hole vorher fachlichen Rat ein.",
    ]

    /// New: Reduce Motion does not change the task.
    static let reduceMotionNote = "Diese Übung besteht aus einer Bewegung, der du mit den Augen folgst. Mit „Bewegung reduzieren“ "
        + "bleibt die Bewegung erhalten – sie wird nicht durch eine andere Aufgabe ersetzt. Wenn dir Bewegung auf dem Bildschirm "
        + "unangenehm ist, wähle Real-World Pursuit."

    static var variantUserFacing: [String] {
        [variantOverviewNote, directionalNote, variableSpeedNote, scienceTitle, whyTitle, whyText, scienceLimit, reduceMotionNote]
            + realWorldPursuitSteps + scienceSteps + pursuitSafety
            + PursuitVariant.allCases.flatMap { [variantName($0), variantDescription($0), variantFocus($0)] }
    }
}
