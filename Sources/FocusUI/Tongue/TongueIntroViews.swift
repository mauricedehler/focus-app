#if canImport(UIKit)
import SwiftUI
import FocusCore

// Zungen-Kreis – DISCOVER, variant selection, UNDERSTAND (instructions per variant) and the ready screen.

enum TongueIntro {
    /// Visual of a phase kind (pictogram of the oral vestibule; direction of the circle).
    static func visual(_ kind: TonguePhaseKind) -> NeuroVisual {
        switch kind {
        case .clockwise: .tongueCircle
        case .counterClockwise: .tongueCircleReverse
        case .fixationSetup, .fixationClockwise, .fixationCounterClockwise, .relaxAndReturn: .tongueFixation
        }
    }

    static func steps(_ variant: TongueVariant) -> [InstructionStep] {
        let s = TongueTexts.steps
        var steps = [
            InstructionStep(id: 0, title: "Ausgangsposition", paragraphs: [s[0], s[1], s[2]], visual: .illustration(.tongueCircle)),
            InstructionStep(id: 1, title: "Kreise im Mundvorhof", paragraphs: [s[3], s[4], s[5], TongueTexts.paceNote],
                            visual: .illustration(.tongueCircle)),
            InstructionStep(id: 2, title: "Richtung wechseln", paragraphs: [TongueTexts.variantContent(variant), s[6], s[7], s[8]],
                            visual: .illustration(.tongueCircleReverse)),
        ]
        if TongueProtocol(variant: variant).usesFixation {
            steps.append(InstructionStep(id: 3, title: "Ruhender Punkt", paragraphs: [TongueTexts.fixationNote],
                                         visual: .illustration(.tongueFixation)))
        }
        steps.append(InstructionStep(id: steps.count, title: "Sicher trainieren", paragraphs: TongueTexts.safetyItems + [s[9]],
                                     visual: .safety))
        return steps
    }

    static func points(_ variant: TongueVariant) -> [String] {
        let p = TongueProtocol(variant: variant)
        return ["Aufrecht sitzen, Lippen locker geschlossen, Zähne leicht auseinander"]
            + p.phases.map { phase in
                let window = "\(Int(phase.startMs / 1000))–\(Int(phase.endMs / 1000)) s"
                return "\(window): \(TongueTexts.phaseTitle(phase.kind))" + (phase.suggestedCircles.map { " (etwa \($0) Kreise)" } ?? "")
            }
    }
}

struct TongueIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: TongueCircles.drill.neuroNumber ?? "08", title: TongueCircles.name,
            category: TongueCircles.drill.category.shortDisplayName, visual: .tongueCircle,
            tiles: [("Dauer", "40–60 Sekunden"), ("Trainingsziel", "Kontrollierte Zungenbewegung"), ("Equipment", "Keins")],
            description: [TongueTexts.discover, TongueTexts.understandMovement, TongueTexts.understandFocus,
                          TongueTexts.scienceBackground, TongueTexts.scienceLimit].joined(separator: " "),
            note: TongueTexts.introNote,
            onPrepare: { router.show(.tongueVariantSelection) },
            onHistory: { router.show(.neuroDrillHistory(TongueCircles.drillId)) })
    }
}

struct TongueVariantSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Variante wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(TongueVariant.allCases, id: \.self) { variant in card(variant) }
                Text("Die drei Varianten haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(TongueCircles.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ variant: TongueVariant) -> some View {
        let p = TongueProtocol(variant: variant)
        return Button { router.show(InstructionGate.entryRoute(.tongue(variant))) } label: {
            FocusCard {
                NeuroIllustration(visual: p.usesFixation ? .tongueFixation : .tongueCircle).frame(maxWidth: .infinity).frame(height: 84)
                HStack(alignment: .firstTextBaseline) {
                    Text(TongueTexts.variantName(variant)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    Spacer()
                    Text("\(Int(p.trainingDurationMs / 1000)) s").focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                .padding(.top, FocusSpacing.m)
                Text(TongueTexts.variantContext(variant)).focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Text(TongueTexts.variantContent(variant)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(TongueTexts.variantName(variant)) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
    }
}

struct TongueInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let variant: TongueVariant

    var body: some View {
        DrillInstructionsView(steps: TongueIntro.steps(variant),
                              onFinish: { InstructionGate.markCompleted(.tongue(variant)); router.show(.tongueReady(variant)) },
                              onSkip: { router.show(.tongueReady(variant)) })
            .navigationTitle(TongueCircles.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ready screen of a variant: safety first, the phase plan, the audio choice (silent by default) and the time frame.
struct TongueReadyView: View {
    @Environment(AppRouter.self) private var router
    let variant: TongueVariant
    @State private var audio: TongueAudioMode = .silent

    private var configuration: TongueConfiguration { TongueConfiguration(variant: variant, audio: audio) }

    var body: some View {
        let p = configuration.protocolConfiguration
        DrillReadyLayout(
            navigationTitle: TongueCircles.name,
            subtitle: "\(TongueTexts.variantName(variant)) · \(TongueTexts.subtitle)",
            instructionsRoute: InstructionGate.instructionsRoute(.tongue(variant)),
            facts: [("Dauer", "\(Int(p.trainingDurationMs / 1000)) Sekunden"), ("Rhythmus", "Selbstgesteuert"),
                    ("Ton", TongueTexts.audioName(audio))],
            points: TongueIntro.points(variant),
            safety: TongueTexts.safetyItems,
            flowNote: "Nach \(p.preparationSeconds) Sekunden Vorbereitung läuft die Trainingszeit. " + TongueTexts.paceNote + " "
                + (p.usesFixation ? TongueTexts.fixationNote + " " : "")
                + "Danach eine optionale Entspannung (\(p.relaxationSeconds) Sekunden). " + TongueTexts.noVoiceNote
        ) {
            FocusCard {
                SectionLabel(text: TongueTexts.audioChoiceTitle)
                FocusSegmentedChoice(options: TongueAudioMode.allCases.map { ($0, TongueTexts.audioName($0)) }, selection: $audio)
                    .padding(.top, FocusSpacing.s)
                    .accessibilityLabel(TongueTexts.audioChoiceTitle)
                Text(audio == .silent ? TongueTexts.silentNote : TongueTexts.phaseTonesNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                Label {
                    Text(TongueTexts.silentSwitchNote).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "bell.slash").accessibilityHidden(true)
                }
                .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                .padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.tongueSession(configuration))
        }
    }
}
#endif
