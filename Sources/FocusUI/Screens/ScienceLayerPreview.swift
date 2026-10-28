#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// Science Layer – approved product concept, DEBUG preview only (entry: "Die Wissenschaft hinter der Übung" on the
// DISCOVER screen of a debug build, or QC path `science:<drillId>`). Optional, read-only, never part of the
// instructions, the fingerprint or EXECUTE, so the training flow is not longer. Productive release only after every
// statement is verified. Each statement shows its evidence level and the status of its source; the two textbook
// statements that are not yet checked against the chapter text are marked as such. No statements about brain
// activation or cognitive performance gains; the drawings show anatomy and gaze geometry only.

enum EvidenceLevel: CaseIterable {
    case established, plausible, open

    var title: String {
        switch self {
        case .established: "Wissenschaftlich etabliert"
        case .plausible: "Plausible Annahme"
        case .open: "Noch nicht ausreichend belegt"
        }
    }

    var short: String {
        switch self {
        case .established: "Etabliert"
        case .plausible: "Plausibel"
        case .open: "Offen"
        }
    }

    var definition: String {
        switch self {
        case .established: "Grundlagenwissen, durch Lehrbücher und Studien gesichert."
        case .plausible: "Fachlich begründbar, für diese Übung nicht direkt untersucht."
        case .open: "Bisher nicht belegt oder in Studien nicht gefunden."
        }
    }

    var icon: String {
        switch self {
        case .established: "checkmark.seal"
        case .plausible: "circle.dashed"
        case .open: "questionmark.circle"
        }
    }

    var tint: Color {
        switch self {
        case .established: FocusColor.sageGreen
        case .plausible: FocusColor.textSecondary
        case .open: FocusColor.textMuted
        }
    }
}

/// How far the source of a statement has been checked.
enum SourceStatus {
    /// Bibliography and abstract checked (PubMed/Crossref).
    case verified
    /// Textbook, bibliography checked, chapter text not yet read.
    case textbook
    /// Textbook knowledge, not yet checked against a source – must stay marked until verified.
    case unverified

    var label: String {
        switch self {
        case .verified: "Quelle geprüft"
        case .textbook: "Lehrbuch · bibliografisch geprüft"
        case .unverified: "Lehrbuchaussage · Quelle noch nicht geprüft"
        }
    }

    var tint: Color {
        switch self {
        case .verified: FocusColor.sageGreen
        case .textbook: FocusColor.textMuted
        case .unverified: FocusColor.warning
        }
    }
}

struct ScienceClaim: Identifiable {
    let id = UUID()
    let level: EvidenceLevel
    let statement: String
    let detail: String
    let source: String
    let status: SourceStatus
}

/// Key geometry of the drill: anatomical drawing plus two figures computed from the app's own layout.
/// Proposal (V4): physiological double vision at different fixation distances. Textbook knowledge, source not yet
/// checked against the chapter text – shown with that mark. The "when to get checked" part repeats the drills'
/// approved safety texts in short form and adds nothing new.
struct DiplopiaGuide {
    /// true: the near target is fixated (Neuro 02); false: the far wall point is fixated (Neuro 03 real world).
    let fixatesNear: Bool
    let fixated: String
    let notFixated: String

    var items: [(icon: String, title: String, text: String, tint: Color)] {
        [("scope", "Fixiertes Objekt",
          "\(fixated): Beide Augen richten sich darauf aus. Es erscheint einfach – und scharf, solange die Scharfstellung mitkommt.",
          FocusColor.sageGreen),
         ("circle.dotted", "Nicht fixiertes Objekt",
          "\(notFixated) liegt in einer anderen Entfernung als der Punkt, auf den beide Augen ausgerichtet sind.",
          FocusColor.textSecondary),
         ("circle.lefthalf.filled", "Physiologische Doppelbildwahrnehmung",
          "Solche nicht fixierten Objekte können doppelt erscheinen. Das ist beim beidäugigen Sehen zu erwarten und fällt im Alltag meist nicht auf. Schaust du das Objekt direkt an, erscheint es wieder einfach.",
          FocusColor.textSecondary),
         ("stethoscope", "Wann abklären?",
          "Erscheint das fixierte Objekt selbst doppelt, bleiben Doppelbilder nach dem Blick in die Ferne bestehen oder treten sie wiederholt auf: Übung beenden und augenärztlich oder orthoptisch abklären lassen. Bei plötzlich anhaltenden Doppelbildern oder neurologischen Begleitsymptomen sofort ärztliche Hilfe suchen.",
          FocusColor.warning)]
    }
}

struct ScienceFigure {
    let visual: NeuroVisual
    let caption: String
    let values: [(String, String)]
}

struct ScienceContent {
    let drillTitle: String
    let visual: NeuroVisual
    let figure: ScienceFigure
    let claims: [ScienceClaim]
    let notMeasured: [String]
    var diplopia: DiplopiaGuide? = nil
    /// The hero figure steps back at accessibility text sizes, where the larger title would reach it (BREATH-002's
    /// compact square); false for every other drill, whose hero stays as it is.
    var hidesHeroFigureAtLargeText = false
    /// Drill-specific names of the three levels (BREATH-002: studied / plausible / not sufficiently established);
    /// nil keeps the standard names of every other drill.
    var levelNames: [EvidenceLevel: (title: String, short: String, definition: String)]? = nil

    func title(_ level: EvidenceLevel) -> String { levelNames?[level]?.title ?? level.title }
    func short(_ level: EvidenceLevel) -> String { levelNames?[level]?.short ?? level.short }
    func definition(_ level: EvidenceLevel) -> String { levelNames?[level]?.definition ?? level.definition }

    static func forDrill(_ id: String) -> ScienceContent {
        switch id {
        case Convergence.drillId: convergence
        case PeripheralAttention.drillId: peripheral
        case PhysiologicalSigh.drillId: physiologicalSigh
        case BoxBreathing.drillId: boxBreathing
        default: saccades
        }
    }

    static let saccades = ScienceContent(
        drillTitle: "Präzise Sakkaden", visual: .saccades,
        figure: ScienceFigure(visual: .saccades, caption: "Sprungweite zwischen den Zielen (berechnet aus der App-Geometrie)",
                              values: [("Display", "≈ 11°"), ("Realität", "≈ 17–26°")]),
        claims: [
            ScienceClaim(level: .established, statement: "Sakkaden sind schnelle, sprunghafte Blickwechsel.",
                         detail: "Wie schnell ein Sprung abläuft, ergibt sich weitgehend aus seiner Weite. Steuerbar ist vor allem, wann du springst.",
                         source: "Leigh & Zee 2015 · The Neurology of Eye Movements", status: .textbook),
            ScienceClaim(level: .established, statement: "Ein kleines Nachkorrigieren ist normal.",
                         detail: "Das Auge landet häufig knapp vor dem Ziel und erreicht es mit einem zweiten, kleinen Sprung.",
                         source: "Harris 1995 · Vision Research · doi:10.1016/0042-6989(94)00163-g", status: .verified),
            ScienceClaim(level: .plausible, statement: "Üben kann die Ausführung dieser Aufgabe gleichmäßiger machen.",
                         detail: "Das Sakkadensystem passt sich im Labor an veränderte Zielpositionen an. Für diese Übung wurde das nicht untersucht.",
                         source: "Pélisson et al. 2010 · Neurosci Biobehav Rev · doi:10.1016/j.neubiorev.2009.12.010", status: .verified),
            ScienceClaim(level: .open, statement: "Übertragung auf Lesen, Sport oder Konzentration",
                         detail: "Trainings verbessern vor allem die geübte Aufgabe; Effekte auf entfernte Fähigkeiten oder den Alltag sind kaum belegt.",
                         source: "Simons et al. 2016 · Psychol Sci Public Interest · doi:10.1177/1529100616661983", status: .verified),
        ],
        notMeasured: ["Augenbewegungen", "Sprunggenauigkeit", "Sprunggeschwindigkeit"])

    static let convergence = ScienceContent(
        drillTitle: Convergence.name, visual: .convergence,
        figure: ScienceFigure(visual: .convergence, caption: "Zwei Grenzen beim Annähern – beide sind ein Stoppsignal",
                              values: [("Unschärfe", "Scharfstellung"), ("Doppelbild", "Augenausrichtung")]),
        claims: [
            ScienceClaim(level: .established, statement: "Beim Annähern arbeiten Konvergenz und Scharfstellung zusammen.",
                         detail: "Wird die Fingerkuppe unscharf, ist die Grenze der Scharfstellung erreicht; wird sie doppelt, die der Augenausrichtung.",
                         source: "Scheiman & Wick 2019 · Clinical Management of Binocular Vision", status: .textbook),
            ScienceClaim(level: .established, statement: "Der Hintergrund kann doppelt erscheinen, während du die Fingerkuppe fixierst.",
                         detail: "Gegenstände deutlich hinter dem fixierten Punkt werden beim beidäugigen Sehen nicht zu einem Bild verschmolzen. Maßgeblich ist nur die Fingerkuppe.",
                         source: "Lehrbuchwissen", status: .unverified),
            ScienceClaim(level: .plausible, statement: "Die Übung macht die eigene Nahgrenze wahrnehmbar.",
                         detail: "Sie entspricht den häuslichen „Pencil Push-ups“. Für gesunde Erwachsene und Sportler wurde sie nicht untersucht.",
                         source: "CITT Study Group 2008 · Arch Ophthalmol · doi:10.1001/archopht.126.10.1336", status: .verified),
            ScienceClaim(level: .open, statement: "Wirksamkeit als Behandlung",
                         detail: "Bei Kindern mit Konvergenzschwäche waren häusliche Push-ups nicht klar besser als Placebo; wirksam war eine betreute Praxistherapie.",
                         source: "Scheiman et al. 2020 · Cochrane · doi:10.1002/14651858.CD006768.pub3", status: .verified),
            ScienceClaim(level: .open, statement: "Übertragung auf Lesen oder Konzentration",
                         detail: "Selbst die wirksame Praxistherapie verbesserte in einer großen Studie die Leseleistung nicht.",
                         source: "CITT-ART 2019 · Optom Vis Sci · doi:10.1097/OPX.0000000000001442", status: .verified),
        ],
        notMeasured: ["Augenbewegungen", "Nahdistanz", "Konvergenznahpunkt"],
        diplopia: DiplopiaGuide(fixatesNear: true, fixated: "Die Fingerkuppe", notFixated: "Ein Gegenstand deutlich hinter der Fingerkuppe"))

    static let peripheral = ScienceContent(
        drillTitle: "Peripheres Sehen & Tippen", visual: .peripheral,
        figure: ScienceFigure(visual: .fixationField, caption: "Abstand der Display-Ziele von der Blickmitte (berechnet aus der App-Geometrie)",
                              values: [("Display", "≈ 3–12°"), ("Bereich", "naher Randbereich")]),
        claims: [
            ScienceClaim(level: .established, statement: "Aufmerksamkeit lässt sich verlagern, ohne den Blick zu bewegen.",
                         detail: "Diese verdeckte Ausrichtung verändert, wie gut Reize außerhalb der Blickmitte verarbeitet werden.",
                         source: "Posner 1980 · Q J Exp Psychol · doi:10.1080/00335558008248231", status: .verified),
            ScienceClaim(level: .established, statement: "Plötzlich erscheinende Ziele ziehen die Aufmerksamkeit an.",
                         detail: "Die Übung verlangt deshalb, den Impuls zum Hinschauen zurückzuhalten.",
                         source: "Yantis & Jonides 1984 · J Exp Psychol HPP · doi:10.1037/0096-1523.10.5.601", status: .verified),
            ScienceClaim(level: .established, statement: "Peripheres Sehen liefert weniger Details, ist aber für viele Alltagsaufgaben wichtig.",
                         detail: "Die Display-Ziele liegen im nahen Randbereich, nicht im weiten Gesichtsfeld.",
                         source: "Rosenholtz 2016 · Annu Rev Vis Sci · doi:10.1146/annurev-vision-082114-035733", status: .verified),
            ScienceClaim(level: .established, statement: "Ein Finger nahe der Nase wird nicht scharfgestellt, solange dein Blick auf der Wand bleibt.",
                         detail: "Er kann dabei unscharf und doppelt erscheinen. Bleiben Beschwerden bestehen, gilt der Sicherheitshinweis der Übung.",
                         source: "Lehrbuchwissen", status: .unverified),
            ScienceClaim(level: .plausible, statement: "Mit Übung wird die geübte Aufgabe vertrauter.",
                         detail: "Trainings verbessern die jeweils trainierte Fähigkeit; Testwiederholungen erzeugen auch reine Übungseffekte.",
                         source: "Ball et al. 2002 · JAMA · Schumacher et al. 2019 · IJERPH", status: .verified),
            ScienceClaim(level: .open, statement: "Übertragung auf Spielleistung oder Alltag",
                         detail: "Verschiedene Sehtrainings zeigen bei Sportlern Effekte in sportspezifischen Tests, die Studien sind aber uneinheitlich. Diese Übung selbst wurde nicht untersucht.",
                         source: "Guo et al. 2025 · Scand J Med Sci Sports · doi:10.1111/sms.70140", status: .verified),
        ],
        notMeasured: ["Zentrale Fixation", "Aufmerksamkeitsfähigkeit"],
        diplopia: DiplopiaGuide(fixatesNear: false, fixated: "Der Wandpunkt", notFixated: "Dein Finger nahe der Nase"))

    /// BREATH-001. Statements as approved for Phase B; sources checked (bibliography and abstract) in October 2026.
    /// No claims about the parasympathetic system, concentration or brain performance; the curve is a modelled guide.
    static let physiologicalSigh = ScienceContent(
        drillTitle: PhysiologicalSigh.name, visual: .breathCurve,
        figure: ScienceFigure(visual: .breathCurve, caption: "Ein Atemzyklus des Designmusters – modelliert, nicht gemessen. " + BreathTexts.designParameterNote(),
                              values: [("Einatmen + Nachatmen", BreathTexts.timing().components(separatedBy: " · ").prefix(2).joined(separator: " + ")),
                                       ("Ausatmen", BreathTexts.timing().components(separatedBy: " · ").last ?? "")]),
        claims: [
            ScienceClaim(level: .established, statement: "Bewusste Atmung kann kurzfristig körperliche Aktivierung und das subjektive Stressempfinden beeinflussen.",
                         detail: "In kontrollierten Studien berichteten Menschen nach Atemübungen im Mittel etwas weniger Stress. Viele dieser Studien hatten methodische Schwächen.",
                         source: "Fincham et al. 2023 · Sci Rep · doi:10.1038/s41598-022-27247-y", status: .verified),
            ScienceClaim(level: .established, statement: "Natürliche Seufzer können dazu beitragen, die Belüftung der Lunge aufrechtzuerhalten.",
                         detail: "Der Körper atmet etwa alle paar Minuten von selbst einmal tiefer ein. Solche Seufzer können wenig belüftete Lungenbläschen wieder öffnen.",
                         source: "Li et al. 2016 · Nature · doi:10.1038/nature16964", status: .verified),
            ScienceClaim(level: .established, statement: "Während der Ausatmung sinkt die Herzfrequenz häufig vorübergehend.",
                         detail: "Die Herzfrequenz schwankt mit dem Atem: beim Einatmen steigt sie leicht, beim Ausatmen sinkt sie. Dieser Zusammenhang steht unter anderem mit der autonomen Herz-Kreislauf-Regulation in Verbindung.",
                         source: "Yasuma & Hayano 2004 · Chest · doi:10.1378/chest.125.2.683", status: .verified),
            ScienceClaim(level: .plausible, statement: "Tägliches Cyclic Sighing kann Stimmung und Atemfrequenz positiv beeinflussen.",
                         detail: "Die Stanford-Studie von Balban et al. untersuchte fünf Minuten täglich über ungefähr einen Monat. Die Stimmung besserte sich stärker als mit Achtsamkeitsmeditation, die Atemfrequenz in Ruhe sank. Daily Regulation orientiert sich an diesem Protokoll; die App selbst wurde nicht untersucht.",
                         source: "Balban et al. 2023 · Cell Rep Med · doi:10.1016/j.xcrm.2022.100895", status: .verified),
            ScienceClaim(level: .open, statement: "Welche Rolle die doppelte Einatmung für die Stressreduktion spielt",
                         detail: "Ob der Mechanismus natürlicher Seufzer erklärt, warum bewusstes Cyclic Sighing Stress reduziert, ist noch nicht abschließend geklärt.",
                         source: "Li et al. 2016 · Balban et al. 2023", status: .verified),
            ScienceClaim(level: .open, statement: "Kurze Anwendung mit 1–3 Zyklen (Quick Reset)",
                         detail: "Die große Stanford-Studie hat diese kurze Anwendung nicht direkt untersucht.",
                         source: "Balban et al. 2023 · Cell Rep Med · doi:10.1016/j.xcrm.2022.100895", status: .verified),
            ScienceClaim(level: .open, statement: "Verbesserung der Konzentrationsleistung",
                         detail: "Die Studie belegt keine direkte Verbesserung der Konzentrationsleistung.",
                         source: "Balban et al. 2023 · Cell Rep Med · doi:10.1016/j.xcrm.2022.100895", status: .verified),
        ],
        notMeasured: ["Atemfrequenz", "Lungenvolumen", "Herzfrequenz und HRV"])
}

extension ScienceContent {
    /// BREATH-002 (B2): the UNDERSTAND statements of `BoxBreathingScience` (FocusCore, tested there), grouped into what was
    /// studied, what is physiologically plausible and what is not sufficiently established. E1; no claim about
    /// concentration, CO2 tolerance or brain areas; the square is a modelled guide.
    static let boxBreathing: ScienceContent = {
        let level: [BreathScienceItem.Level: EvidenceLevel] = [.studied: .established, .plausible: .plausible, .insufficient: .open]
        let short: [BreathScienceItem.Level: String] = [.studied: "Untersucht", .plausible: "Plausibel", .insufficient: "Offen"]
        var names: [EvidenceLevel: (title: String, short: String, definition: String)] = [:]
        for l in BreathScienceItem.Level.allCases {
            names[level[l]!] = (BoxBreathingScience.levelTitle(l), short[l]!, BoxBreathingScience.levelDefinition(l))
        }
        return ScienceContent(
            // Hero: the compact square in the top right, so it never runs into the title block (bottom left).
            drillTitle: BoxBreathing.name, visual: .boxSquareCompact,
            figure: ScienceFigure(visual: .boxSquare,
                                  caption: "Ein Zyklus des klassischen Musters – modelliert, nicht gemessen. " + BoxBreathingTexts.designParameterNote,
                                  values: BoxBreathingTexts.protocolRows(.classic).map { ($0.title, $0.value) }),
            claims: BoxBreathingScience.items.map { item in
                ScienceClaim(level: level[item.level]!, statement: item.statement, detail: "\(item.topic): \(item.detail)",
                             source: item.reference, status: item.source == .checked ? .verified : .textbook)
            },
            notMeasured: BoxBreathingScience.notMeasured,
            hidesHeroFigureAtLargeText: true,
            levelNames: names)
    }()
}

struct ScienceLayerPreview: View {
    let drillId: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var expanded: Set<UUID> = []
    private var content: ScienceContent { .forDrill(drillId) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.l) {
                hero
                overview
                figureCard
                if let guide = content.diplopia { diplopiaCard(guide) }
                ForEach(EvidenceLevel.allCases, id: \.self) { level in
                    let claims = content.claims.filter { $0.level == level }
                    if !claims.isEmpty { section(level, claims) }
                }
                notMeasured
                Text("Vorschau – noch nicht freigeschaltet. Quellen geprüft im Oktober 2026 über PubMed und Crossref. Ersetzt keine fachliche Beratung.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Wissenschaft")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Hero – lit anatomical drawing with the title on it

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            NeuroHero(visual: content.visual, height: 168)
                .opacity(content.hidesHeroFigureAtLargeText && dynamicTypeSize.isAccessibilitySize ? 0 : 1)
            LinearGradient(colors: [.clear, FocusColor.backgroundPrimary.opacity(0.85)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                SectionLabel(text: "Die Wissenschaft hinter der Übung", color: FocusColor.sageGreen)
                Text(content.drillTitle).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            }
            .padding(FocusSpacing.card)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous).strokeBorder(FocusColor.sageGreen.opacity(0.25), lineWidth: 1))
        .padding(.top, FocusSpacing.s)
    }

    // MARK: Overview – the three levels at a glance, with counts

    private var overview: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            Text("Was gut belegt ist, was plausibel ist – und was offen bleibt.")
                .focusFont(.body).foregroundStyle(FocusColor.textSecondary).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
            HStack(spacing: FocusSpacing.xs) {
                ForEach(EvidenceLevel.allCases, id: \.self) { level in
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: level.icon).font(.system(size: FocusIconSize.regular, weight: .regular)).foregroundStyle(level.tint)
                            .accessibilityHidden(true)
                        Text("\(content.claims.filter { $0.level == level }.count)").focusFont(.statValue).foregroundStyle(FocusColor.textPrimary)
                        Text(content.short(level)).focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(FocusSpacing.s)
                    .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous).strokeBorder(level.tint.opacity(0.25), lineWidth: 1))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(content.title(level)): \(content.claims.filter { $0.level == level }.count) Aussagen")
                }
            }
        }
    }

    // MARK: Figure – geometry of the drill

    private var figureCard: some View {
        FocusCard {
            HStack(alignment: .center, spacing: FocusSpacing.m) {
                NeuroIllustration(visual: content.figure.visual).frame(width: 110, height: 86)
                VStack(alignment: .leading, spacing: FocusSpacing.s) {
                    ForEach(content.figure.values, id: \.0) { value in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(value.0).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                            Text(value.1).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            Text(content.figure.caption).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Double vision explained (proposal)

    private func diplopiaCard(_ guide: DiplopiaGuide) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: "Doppelbilder verstehen").padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: FocusSpacing.m) {
                DiplopiaDiagram(fixatesNear: guide.fixatesNear).frame(height: 132).frame(maxWidth: .infinity)
                ForEach(Array(guide.items.enumerated()), id: \.offset) { i, item in
                    if i > 0 { Rectangle().fill(FocusColor.borderDefault).frame(height: 1) }
                    HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.s) {
                        Image(systemName: item.icon).font(.system(size: FocusIconSize.small)).foregroundStyle(item.tint).frame(width: 18)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                            Text(item.text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                                .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                statusBadge(.unverified)
            }
            .padding(FocusSpacing.card)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
                .strokeBorder(FocusColor.warning.opacity(0.3), lineWidth: 1))
        }
    }

    // MARK: Statements

    private func section(_ level: EvidenceLevel, _ claims: [ScienceClaim]) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            HStack(spacing: FocusSpacing.xs) {
                Image(systemName: level.icon).font(.system(size: 12, weight: .regular)).foregroundStyle(level.tint)
                    .accessibilityHidden(true)
                SectionLabel(text: content.title(level), color: level.tint)
            }
            .padding(.horizontal, 4)
            .accessibilityAddTraits(.isHeader)
            Text(content.definition(level)).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(claims) { claim in claimCard(claim) }
        }
    }

    /// Statement first; explanation and source open on tap, so the page stays short and scannable.
    private func claimCard(_ claim: ScienceClaim) -> some View {
        let open = expanded.contains(claim.id)
        return Button {
            withAnimation(FocusMotion.step) { if open { expanded.remove(claim.id) } else { expanded.insert(claim.id) } }
        } label: {
            HStack(alignment: .top, spacing: FocusSpacing.s) {
                Capsule().fill(claim.level.tint.opacity(claim.level == .established ? 0.85 : 0.45)).frame(width: 3)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(claim.statement).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: FocusSpacing.xs)
                        Image(systemName: "chevron.down").font(.system(size: FocusIconSize.caption, weight: .semibold)).foregroundStyle(FocusColor.textMuted)
                            .rotationEffect(.degrees(open ? 180 : 0)).accessibilityHidden(true)
                    }
                    statusBadge(claim.status)
                    if open {
                        Text(claim.detail).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                            .multilineTextAlignment(.leading).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Image(systemName: "book.closed").font(.system(size: 10)).accessibilityHidden(true)
                            Text(claim.source).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        }
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    }
                }
            }
            .padding(FocusSpacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FocusColor.surfacePrimary, in: RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: FocusRadius.row, style: .continuous)
                .strokeBorder(claim.status == .unverified ? FocusColor.warning.opacity(0.35) : FocusColor.borderDefault, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(open ? "Erklärung ausblenden" : "Erklärung und Quelle anzeigen")
    }

    private func statusBadge(_ status: SourceStatus) -> some View {
        HStack(spacing: 4) {
            Image(systemName: status == .unverified ? "exclamationmark.triangle" : "checkmark").font(.system(size: 9, weight: .semibold))
                .accessibilityHidden(true)
            Text(status.label).lineLimit(2)
        }
        .focusFont(.statLabel).foregroundStyle(status.tint)
    }

    private var notMeasured: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            SectionLabel(text: "Was die App nicht misst").padding(.horizontal, 4)
            ChipFlow(spacing: 6) {
                ForEach(content.notMeasured, id: \.self) { item in
                    HStack(spacing: 5) {
                        Image(systemName: "minus.circle").font(.system(size: FocusIconSize.caption)).accessibilityHidden(true)
                        Text(item)
                    }
                    .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .padding(.horizontal, 12).frame(minHeight: 32)
                    .background(FocusColor.surfacePrimary, in: Capsule())
                    .overlay(Capsule().strokeBorder(FocusColor.borderDefault, lineWidth: 1))
                }
            }
        }
    }
}
/// Top view: two eyes at the bottom, the fixated target (green, single) and the non-fixated object (shown twice,
/// faint) – near fixation with a far object, or far fixation with a near object. Geometry only, schematic.
private struct DiplopiaDiagram: View {
    let fixatesNear: Bool

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let eyeY = h - 14, eyeL = CGPoint(x: w / 2 - 22, y: eyeY), eyeR = CGPoint(x: w / 2 + 22, y: eyeY)
            let near = CGPoint(x: w / 2, y: h * 0.52), far = CGPoint(x: w / 2, y: 10)
            let fix = fixatesNear ? near : far, other = fixatesNear ? far : near
            let line = FocusColor.accentPrimary
            for eye in [eyeL, eyeR] {
                ctx.stroke(Path(ellipseIn: CGRect(x: eye.x - 9, y: eye.y - 9, width: 18, height: 18)), with: .color(line.opacity(0.8)), lineWidth: 1)
                var axis = Path(); axis.move(to: eye); axis.addLine(to: fix)
                ctx.stroke(axis, with: .color(line.opacity(0.55)), style: StrokeStyle(lineWidth: 1))
            }
            // Fixated target: single, green.
            ctx.fill(Path(ellipseIn: CGRect(x: fix.x - 5, y: fix.y - 5, width: 10, height: 10)), with: .color(FocusColor.accentBright))
            // Non-fixated object: seen double (the two images lie on either side), faint and dashed.
            let spread: CGFloat = fixatesNear ? 26 : 18
            for dx in [-spread, spread] {
                ctx.stroke(Path(ellipseIn: CGRect(x: other.x + dx - 5, y: other.y - 5, width: 10, height: 10)),
                           with: .color(FocusColor.textSecondary.opacity(0.6)), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            ctx.draw(Text(fixatesNear ? "fixiert: nah" : "fixiert: fern").font(.system(size: 10)).foregroundColor(FocusColor.accentText),
                     at: CGPoint(x: fix.x + 44, y: fix.y))
            ctx.draw(Text(fixatesNear ? "Hintergrund: doppelt" : "Finger: doppelt").font(.system(size: 10)).foregroundColor(FocusColor.textMuted),
                     at: CGPoint(x: other.x + spread + 66, y: other.y))
        }
        .accessibilityLabel(fixatesNear ? "Schema: nahes Ziel fixiert, Hintergrund erscheint doppelt"
                                        : "Schema: ferner Punkt fixiert, naher Finger erscheint doppelt")
    }
}
#endif

