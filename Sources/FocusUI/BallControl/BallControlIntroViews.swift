#if canImport(UIKit)
import SwiftUI
import FocusCore

// Neuro Ball Control – DISCOVER, the six variants, UNDERSTAND (instructions per variant, safety first) and the ready
// screen.

enum BallControlIntro {
    static func visual(_ v: BallControlVariant) -> NeuroVisual {
        switch v {
        case .ballControl, .legacyVisualTracking: .ballTracking
        case .crossHand, .legacyCrossBody, .legacyCognitiveMotor: .ballCrossBody
        case .monocularVision: .ballEyePatchLeft
        case .balanceControl: .ballOneLeg
        case .monocularCrossHand: .ballEyePatchCross
        case .completeSession: .ballCompleteSession
        }
    }

    /// Safety is the first step: the instructions are shown before the first run of every variant (`InstructionGate`).
    static func steps(_ variant: BallControlVariant) -> [InstructionStep] {
        let t = BallControlTexts.self
        let p = BallControlProtocol(variant: variant)
        var steps = [
            InstructionStep(id: 0, title: "Sicher trainieren", paragraphs: [t.equipment] + t.environment + t.movement + [t.stopNote],
                            visual: .safety),
        ]
        if p.usesEyePatch {
            steps.append(InstructionStep(id: steps.count, title: "Ein Auge abgedeckt", paragraphs: t.monocularSafety + [t.stopNote],
                                         visual: .illustration(.ballEyePatchLeft)))
        }
        if p.usesOneLegStance {
            steps.append(InstructionStep(id: steps.count, title: "Einbeinstand", paragraphs: t.balanceSafety + [t.bothFeetNote, t.stopNote],
                                         visual: .illustration(.ballOneLeg)))
        }
        steps.append(InstructionStep(id: steps.count, title: t.variantName(variant),
                                     paragraphs: [t.variantSummary(variant)] + p.sections.map(t.planLine) + [t.paceNote],
                                     visual: .illustration(visual(variant))))
        if p.sections.contains(where: \.confirmBefore) {
            steps.append(InstructionStep(id: steps.count, title: "Sicher wechseln",
                                         paragraphs: ["Vor jedem Wechsel von Augenklappe oder Standbein hält die Übungszeit an.",
                                                      t.holdBall, "Erst wenn du „\(t.confirm)“ tippst, geht es nach 5 Sekunden weiter."]
                                            + (p.allowsSkipping ? ["Einzelne Abschnitte kannst du überspringen."] : []),
                                         visual: .illustration(visual(variant))))
        }
        return steps
    }

    static func points(_ variant: BallControlVariant) -> [String] {
        let p = BallControlProtocol(variant: variant)
        return ["\(p.preparationSeconds) s Vorbereitung – außerhalb der Trainingszeit"] + p.sections.map(BallControlTexts.planLine)
            + (p.sections.contains(where: \.confirmBefore) ? ["Vor jedem Wechsel von Auge oder Standbein: Zeit angehalten, Bestätigung"] : [])
    }
}

struct BallControlIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: NeuroBallControl.drill.neuroNumber ?? "10", title: NeuroBallControl.name,
            category: NeuroBallControl.drill.category.shortDisplayName, visual: .ballCompleteSession,
            tiles: [("Dauer", "60–240 Sekunden"), ("Trainingsziel", "Visuelle Kontrolle & Koordination"),
                    ("Equipment", "Weicher Ball, Augenklappe")],
            description: [BallControlTexts.subtitle, BallControlTexts.discover, BallControlTexts.scienceLimit].joined(separator: " "),
            note: BallControlTexts.introNote,
            onPrepare: { router.show(.ballVariantSelection) },
            onHistory: { router.show(.neuroDrillHistory(NeuroBallControl.drillId)) })
    }
}

struct BallControlVariantSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Variante wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(BallControlVariant.offered, id: \.self) { variant in card(variant) }
                Text(BallControlTexts.overviewNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(NeuroBallControl.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ variant: BallControlVariant) -> some View {
        let seconds = Int(BallControlProtocol(variant: variant).trainingDurationMs / 1000)
        return Button { router.show(InstructionGate.entryRoute(.ball(variant))) } label: {
            FocusCard {
                NeuroIllustration(visual: BallControlIntro.visual(variant)).frame(maxWidth: .infinity).frame(height: 96)
                    .accessibilityHidden(true)
                Text(BallControlTexts.variantName(variant)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, FocusSpacing.m)
                Text("\(seconds) Sekunden · \(BallControlTexts.variantFocus(variant))")
                    .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Text(BallControlTexts.variantSummary(variant)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(BallControlTexts.variantName(variant)) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(BallControlTexts.variantName(variant)), \(seconds) Sekunden, \(BallControlTexts.variantFocus(variant))")
        .accessibilityHint(BallControlTexts.variantSummary(variant))
    }
}

struct BallControlInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let variant: BallControlVariant

    var body: some View {
        DrillInstructionsView(steps: BallControlIntro.steps(variant),
                              onFinish: { InstructionGate.markCompleted(.ball(variant)); router.show(.ballReady(variant)) },
                              onSkip: { router.show(.ballReady(variant)) })
            .navigationTitle(NeuroBallControl.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ready screen of a variant: safety first, the section plan, the audio and the time frame.
struct BallControlReadyView: View {
    @Environment(AppRouter.self) private var router
    let variant: BallControlVariant

    private var configuration: BallControlConfiguration { BallControlConfiguration(variant: variant) }

    var body: some View {
        let p = configuration.plan
        DrillReadyLayout(
            navigationTitle: NeuroBallControl.name,
            subtitle: "\(BallControlTexts.variantName(variant)) · \(BallControlTexts.variantFocus(variant))",
            instructionsRoute: InstructionGate.instructionsRoute(.ball(variant)),
            facts: [("Aktive Zeit", "\(Int(p.trainingDurationMs / 1000)) Sekunden"), ("Rhythmus", "Selbstgesteuert"),
                    ("Equipment", p.usesEyePatch ? "Weicher Ball, Augenklappe" : "Weicher Ball")],
            points: BallControlIntro.points(variant),
            safety: BallControlTexts.safetyItems(p),
            flowNote: "Nach \(p.preparationSeconds) Sekunden Vorbereitung läuft die Trainingszeit. " + BallControlTexts.paceNote + " "
                + BallControlTexts.noLookNote + (p.usesOneLegStance ? " " + BallControlTexts.bothFeetNote : "")
        ) {
            FocusCard {
                SectionLabel(text: "Ton")
                Text(BallControlTexts.audioNote)
                    .focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                Label {
                    Text(BallControlTexts.silentSwitchNote).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "bell.slash").accessibilityHidden(true)
                }
                .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                .padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.ballSession(configuration))
        }
    }
}
#endif
