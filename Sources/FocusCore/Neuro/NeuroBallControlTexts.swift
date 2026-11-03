import Foundation

/// German UI copy of Neurodrill 10 – Neuro Ball Control (V2). "Spec" = wording of the product briefing; "new" = wording
/// added for the app (to be approved).
public enum BallControlTexts {
    // MARK: Drill (spec)

    public static let subtitle = "Sehen. Koordinieren. Reagieren."
    public static let discover = "Beim Werfen und Fangen verarbeitet dein Nervensystem fortlaufend Informationen über "
        + "Bewegung, Position und Timing. Diese Übung verbindet visuelle Wahrnehmung mit kontrollierten Handbewegungen – "
        + "mit beiden Händen, mit einem abgedeckten Auge und im Einbeinstand."
    /// New: what the phone does and does not do.
    public static let introNote = "Training im Realitätsmodus mit einem weichen Ball. Das iPhone ist Anleitung und Timer – "
        + "es misst weder Würfe noch Fänge, Augenbewegungen oder Gleichgewicht. Gespeichert werden Variante, Abschnitte, "
        + "Übungszeit und deine Rückmeldung."
    /// New: scientific limit.
    public static let scienceLimit = "Eine Verbesserung von Tiefenwahrnehmung, Gehirnleistung oder Konzentration durch "
        + "diese Übung ist nicht belegt."

    public static func variantName(_ v: BallControlVariant) -> String {
        switch v {
        case .ballControl: "Ball Control"
        case .crossHand: "Cross-Hand Coordination"
        case .monocularVision: "Monocular Vision"
        case .balanceControl: "Balance Control"
        case .monocularCrossHand: "Monocular Cross-Hand"
        case .completeSession: "Kompletter Durchgang"
        case .legacyVisualTracking: "Visual Tracking"
        case .legacyCrossBody: "Cross-Body Coordination"
        case .legacyCognitiveMotor: "Cognitive-Motor Challenge"
        }
    }

    /// Card line after the duration: "60 Sekunden · Rechte und linke Hand".
    public static func variantFocus(_ v: BallControlVariant) -> String {
        switch v {
        case .ballControl: "Rechte und linke Hand"
        case .crossHand: "Überkreuz werfen und fangen"
        case .monocularVision: "Augenklappe links und rechts"
        case .balanceControl: "Einbeinstand rechts und links"
        case .monocularCrossHand: "Augenklappe und Überkreuz"
        case .completeSession: "Alle Teile · 7 Abschnitte"
        case .legacyVisualTracking, .legacyCrossBody, .legacyCognitiveMotor: "Frühere Version"
        }
    }

    /// Short explanation of each variant (spec, condensed for the cards).
    public static func variantSummary(_ v: BallControlVariant) -> String {
        switch v {
        case .ballControl: "30 Sekunden wirft und fängt die rechte Hand, dann 30 Sekunden die linke."
        case .crossHand: "Mit rechts werfen und mit links fangen – dann mit links werfen und mit rechts fangen."
        case .monocularVision: "30 Sekunden linkes Auge abgedeckt, dann 30 Sekunden rechtes. Vor dem Wechsel hält die Zeit an."
        case .balanceControl: "30 Sekunden auf dem rechten Bein, dann 30 Sekunden auf dem linken. Halt in Reichweite."
        case .monocularCrossHand: "Ball zwischen den Händen wechseln, erst mit linkem, dann mit rechtem Auge abgedeckt. Im sicheren Zweibeinstand."
        case .completeSession: "Der vollständige Durchgang: Hände, Überkreuz, Augenklappe und Einbeinstand – 240 Sekunden aktive Zeit."
        case .legacyVisualTracking, .legacyCrossBody, .legacyCognitiveMotor: "Variante einer früheren Version – nicht mehr verfügbar."
        }
    }

    public static let overviewNote = "Jede Variante hat eigene Trainingsdaten und einen eigenen Verlauf. Die Varianten werden nicht miteinander verglichen."

    // MARK: Sections (new)

    public static func taskName(_ t: BallHandTask) -> String {
        switch t {
        case .rightHand: "Rechte Hand"
        case .leftHand: "Linke Hand"
        case .eitherHand: "Eine Hand"
        case .crossHand: "Überkreuzkoordination"
        }
    }

    public static func taskInstruction(_ t: BallHandTask) -> String {
        switch t {
        case .rightHand: "Rechts niedrig werfen und rechts fangen."
        case .leftHand: "Links niedrig werfen und links fangen."
        case .eitherHand: "Mit einer Hand niedrig werfen und fangen."
        case .crossHand: "Rechts werfen, links fangen – links werfen, rechts fangen."
        }
    }

    public static func eyeName(_ e: BallEye) -> String { e == .left ? "linkes Auge" : "rechtes Auge" }
    public static func coveredLine(_ e: BallEye) -> String { "Abgedeckt: \(e == .left ? "LINKES" : "RECHTES") AUGE" }
    public static func openLine(_ e: BallEye) -> String { "Offen: \(eyeName(e))" }

    public static func stanceName(_ s: BallStance) -> String {
        switch s {
        case .bothFeet: "Zweibeinstand"
        case .rightLeg: "Rechter Einbeinstand"
        case .leftLeg: "Linker Einbeinstand"
        }
    }

    /// Title of a section during the training: what changes is named first.
    public static func sectionTitle(_ s: BallSection, stance: BallStance? = nil) -> String {
        let stance = stance ?? s.stance
        if let eye = s.coveredEye { return "\(eye == .left ? "Linkes" : "Rechtes") Auge abgedeckt" }
        if stance.isOneLeg || stance != s.stance { return stanceName(stance) }          // also the chosen two-leg alternative
        return taskName(s.task)
    }

    /// One short instruction line during the training (no reading needed while catching).
    public static func sectionInstruction(_ s: BallSection, stance: BallStance? = nil) -> String {
        let stance = stance ?? s.stance
        var parts: [String] = []
        if let open = s.openEye { parts.append("\(open == .left ? "Linkes" : "Rechtes") Auge offen") }
        if stance != s.stance { parts.append("Statt \(stanceName(s.stance))") }
        else if s.coveredEye != nil { parts.append(stanceName(stance)) }          // one-leg: already the title
        parts.append(taskInstruction(s.task))
        return parts.joined(separator: " · ")
    }

    /// "01 Rechte Hand – 30 s" (Complete Session plan, ready screen).
    public static func planLine(_ s: BallSection) -> String {
        var name = taskName(s.task)
        if let eye = s.coveredEye { name = "\(eye == .left ? "Linkes" : "Rechtes") Auge abdecken" }
        else if s.stance.isOneLeg { name = stanceName(s.stance) }
        return String(format: "%02d ", s.number) + "\(name) – \(Int(s.durationMs / 1000)) s"
    }

    public static func sectionCounter(_ number: Int, of total: Int) -> String { "Abschnitt \(number) von \(total)" }

    // MARK: Confirmation before a setup change (new)

    public static let transitionLabel = "Übungszeit angehalten"
    /// What to do before the section: eye patch on / switch / off, standing leg.
    public static func transitionTitle(from previous: BallSection?, to next: BallSection) -> String {
        switch (previous?.coveredEye, next.coveredEye) {
        case (nil, .some): return "Augenklappe anlegen"
        case (.some(let a), .some(let b)) where a != b: return "Augenklappe wechseln"
        case (.some, nil): return next.stance.isOneLeg ? "Augenklappe abnehmen · Einbeinstand" : "Augenklappe abnehmen"
        default: return next.stance.isOneLeg ? (previous?.stance.isOneLeg == true ? "Standbein wechseln" : "Einbeinstand einnehmen") : "Neue Position"
        }
    }
    public static let holdBall = "Ball sicher in der Hand halten – kein Wurf während des Wechsels."
    public static let eyesOpen = "Beide Augen offen."
    public static func stanceInstruction(_ s: BallStance) -> String {
        switch s {
        case .bothFeet: "Stabil auf beiden Füßen stehen."
        case .rightLeg: "Auf das rechte Bein stellen, das linke leicht anheben. Halt in Reichweite."
        case .leftLeg: "Auf das linke Bein stellen, das rechte leicht anheben. Halt in Reichweite."
        }
    }
    public static let confirm = "Bereit – weiter"
    public static let bothFeetAlternative = "Lieber im Zweibeinstand"
    public static let bothFeetNote = "Wenn du dich unsicher fühlst, trainiere mit beiden Füßen auf dem Boden. Das wird so gespeichert."
    public static let skipSection = "Abschnitt überspringen"

    // MARK: Safety (spec)

    public static let equipment = "Ein leichter, weicher Ball. Keine schweren oder harten Bälle."
    public static let environment = [
        "Freie, rutschfeste Trainingsfläche.",
        "Keine zerbrechlichen Gegenstände oder Hindernisse in der Nähe.",
        "Sicherer Stand.",
    ]
    public static let movement = [
        "Keine hohen oder kraftvollen Würfe – niedrig und kontrolliert.",
        "Kein hektisches Hinterherlaufen – lass einen verlorenen Ball liegen.",
        "Kein vorgegebenes Wurftempo. Du darfst jederzeit pausieren.",
    ]
    public static let stopNote = "Bei Unsicherheit, Schmerzen, Schwindel, Doppelbildern, Gleichgewichtsproblemen oder Unwohlsein brich die Übung sofort ab."
    public static let monocularSafety = [
        "Mit Augenklappe nur im sicheren Zweibeinstand.",
        "Mit einem abgedeckten Auge kann die Entfernungseinschätzung schwieriger sein. Nur sehr niedrige, langsame Würfe.",
        "Augenklappe nur wechseln, wenn der Ball sicher in der Hand ist – die App hält dafür die Zeit an.",
        "Bei eingeschränktem Sehen oder Unsicherheit keine riskanten Fangaufgaben.",
    ]
    public static let balanceSafety = [
        "Stabiler, sicherer Untergrund.",
        "Eine stabile Haltemöglichkeit (Wand, Stuhllehne, Tisch) in unmittelbarer Reichweite.",
        "Das freie Bein nur leicht anheben. Du kannst jederzeit beide Füße abstellen.",
        "Im Einbeinstand keine Augenklappe – diese Kombination bietet die App nicht an.",
    ]
    public static func safetyItems(_ p: BallControlProtocol) -> [String] {
        [equipment] + environment + movement + (p.usesEyePatch ? monocularSafety : []) + (p.usesOneLegStance ? balanceSafety : [])
            + [stopNote]
    }
    public static let eyePatchEquipment = "Augenklappe oder eine Hand zum Abdecken"

    // MARK: Training (new)

    public static let preparationTitle = "Gleich geht es los"
    public static let paceNote = "Du bestimmst dein Tempo. Die App zählt keine Würfe und misst keine Fänge."
    public static let noLookNote = "Du musst während der Übung nicht auf das iPhone schauen – ein leiser Ton zeigt den Handwechsel, vor jedem Wechsel von Auge oder Standbein hält die Zeit an."
    public static func next(_ s: BallSection?) -> String {
        guard let s else { return "Als Nächstes: Ende der Übung" }
        return "Als Nächstes: " + sectionTitle(s)
    }

    // MARK: Audio (new)

    public static let audioName = "Leiser Ton beim Wechsel, Abschlussgong"
    public static let audioNote = "Keine Sprachansagen. Ein kurzer, leiser Ton beim Handwechsel und vor jedem bestätigten Wechsel, am Ende ein sanfter Gong."
    public static let silentSwitchNote = "Bei eingeschaltetem Stummschalter sind Ton und Gong möglicherweise nicht zu hören."

    // MARK: Feedback (spec)

    public static let controlQuestion = "Wie kontrolliert konntest du den Ball fangen?"
    public static let exertionQuestion = "Wie anspruchsvoll war die Übung?"
    public static let dropsQuestion = "Wie häufig ist dir der Ball ungefähr heruntergefallen?"
    public static let selfReportNote = "Alle Fragen sind freiwillig. Deine Antworten sind eine Selbsteinschätzung – keine Fangquote, keine Messung."
    public static let noMeasurement = "Die App misst weder Würfe noch Fänge, Augenbewegungen oder Gleichgewicht. Gespeichert "
        + "werden Variante, Abschnitte, Übungszeit, Pausen und deine Rückmeldung."

    public static func name(_ a: BallCatchControl) -> String {
        switch a {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partlyDifficult: "Teilweise schwierig"
        case .difficult: "Schwierig"
        }
    }

    public static func name(_ d: BallDrops) -> String {
        switch d {
        case .never: "Keinmal"
        case .oneOrTwo: "1–2 Mal"
        case .threeOrFour: "3–4 Mal"
        case .fiveOrMore: "5 Mal oder häufiger"
        case .notSure: "Nicht sicher"
        }
    }

    /// Version-1 answers (stored sessions only).
    public static func name(_ c: BallCueFollowing) -> String {
        switch c {
        case .veryGood: "Sehr gut"
        case .good: "Gut"
        case .partlyDifficult: "Teilweise schwierig"
        case .oftenDifficult: "Häufig schwierig"
        }
    }

    public static var allUserFacing: [String] {
        let sections = BallControlVariant.offered.flatMap { BallControlProtocol(variant: $0).sections }
        return [subtitle, discover, introNote, scienceLimit, overviewNote, transitionLabel, holdBall, eyesOpen, confirm,
                bothFeetAlternative, bothFeetNote, skipSection, equipment, stopNote, eyePatchEquipment, preparationTitle, paceNote,
                noLookNote, audioName, audioNote, silentSwitchNote, controlQuestion, exertionQuestion, dropsQuestion,
                selfReportNote, noMeasurement]
            + environment + movement + monocularSafety + balanceSafety
            + BallControlVariant.allCases.flatMap { [variantName($0), variantFocus($0), variantSummary($0)] }
            + BallHandTask.allCases.flatMap { [taskName($0), taskInstruction($0)] }
            + BallStance.allCases.flatMap { [stanceName($0), stanceInstruction($0)] }
            + BallEye.allCases.flatMap { [coveredLine($0), openLine($0)] }
            + sections.flatMap { [sectionTitle($0), sectionInstruction($0), planLine($0)] }
            + BallCatchControl.allCases.map(name) + BallDrops.allCases.map(name)
    }
}
