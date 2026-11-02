#if canImport(UIKit)
import SwiftUI
import FocusCore

// Anti-Sakkaden – DISCOVER, mode selection, UNDERSTAND (instructions per mode) and the ready screens.

extension AntiSaccadeMode {
    var displayName: String {
        switch self {
        case .display: AntiSaccadeTexts.displayTitle
        case .realWorld: AntiSaccadeTexts.realWorldTitle
        }
    }
}

enum AntiSaccadeIntro {
    static var steps: [AntiSaccadeMode: [InstructionStep]] {
        let d = AntiSaccadeTexts.displaySteps
        let r = AntiSaccadeTexts.realWorldSteps
        return [
            .display: [
                InstructionStep(id: 0, title: "Mitte fixieren", paragraphs: [d[0], AntiSaccadeTexts.displayNote],
                                visual: .illustration(.antiSaccade)),
                InstructionStep(id: 1, title: "Zur Gegenseite schauen", paragraphs: [d[1], d[2]], visual: .illustration(.antiSaccade)),
                InstructionStep(id: 2, title: "Zurück zur Mitte", paragraphs: [d[3], d[4]], visual: .illustration(.antiSaccade)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: AntiSaccadeTexts.safetyItems, visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Position", paragraphs: [r[0], r[1], r[2]], visual: .illustration(.antiSaccadeFingers)),
                InstructionStep(id: 1, title: "Mit Partner", paragraphs: [r[3], AntiSaccadeTexts.partnerNote, AntiSaccadeTexts.noPartnerNote],
                                visual: .illustration(.antiSaccadeFingers)),
                InstructionStep(id: 2, title: "Zur Gegenseite schauen", paragraphs: [r[4], r[5], AntiSaccadeTexts.realWorldNoRating],
                                visual: .illustration(.antiSaccadeFingers)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: AntiSaccadeTexts.safetyItems, visual: .safety),
            ],
        ]
    }

    static let displayPoints = [
        "Im Sitzen, Smartphone im Querformat in Lesedistanz",
        "Blick auf den grünen Punkt in der Mitte",
        "Dreht sich ein äußerer Punkt: zur Gegenseite schauen",
        "Danach zurück zur Mitte, Kopf locker und ruhig",
    ]

    static let realWorldPoints = [
        "Im Sitzen, Kopf locker und ruhig",
        "Partner hält zwei Finger links und rechts",
        "Bewegt sich ein Finger: zum anderen Finger schauen",
        "Danach zurück zur Mitte",
    ]
}

struct AntiSaccadeIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: AntiSaccades.drill.neuroNumber ?? "09", title: AntiSaccades.name,
            category: AntiSaccades.drill.category.shortDisplayName, visual: .antiSaccade,
            tiles: [("Dauer", "\(AntiSaccadeProtocol().trainingDurationSeconds) Sekunden"), ("Trainingsziel", "Blickimpuls hemmen"),
                    ("Equipment", "iPhone oder Partner")],
            description: AntiSaccadeTexts.introDescription + " " + AntiSaccadeTexts.introScience,
            note: AntiSaccadeTexts.introNote,
            onPrepare: { router.show(.antiSaccadeModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(AntiSaccades.drillId)) })
    }
}

struct AntiSaccadeModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: AntiSaccadeTexts.displayTitle, text: AntiSaccadeTexts.displayDescription, button: "Display-Modus wählen",
                         visual: .antiSaccade, flow: .antiSaccade(.display))
                modeCard(title: AntiSaccadeTexts.realWorldTitle, text: AntiSaccadeTexts.realWorldDescription + " "
                         + AntiSaccadeTexts.noPartnerNote, button: "Realitätsmodus wählen", visual: .antiSaccadeFingers,
                         flow: .antiSaccade(.realWorld))
                Text("Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(AntiSaccades.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(title: String, text: String, button: String, visual: NeuroVisual, flow: InstructionGate.Flow) -> some View {
        Button { router.show(InstructionGate.entryRoute(flow)) } label: {
            FocusCard {
                NeuroIllustration(visual: visual).frame(maxWidth: .infinity).frame(height: 96)
                Text(title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text(button).focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
    }
}

struct AntiSaccadeInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: AntiSaccadeMode

    var body: some View {
        DrillInstructionsView(steps: AntiSaccadeIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.antiSaccade(mode)); router.show(.antiSaccadeReady(mode)) },
                              onSkip: { router.show(.antiSaccadeReady(mode)) })
            .navigationTitle(AntiSaccades.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct AntiSaccadeReadyView: View {
    @Environment(AppRouter.self) private var router
    let mode: AntiSaccadeMode
    @State private var practice = true

    var body: some View {
        let p = AntiSaccadeProtocol()
        DrillReadyLayout(
            navigationTitle: AntiSaccades.name,
            subtitle: mode == .display ? AntiSaccadeTexts.displaySubtitle : AntiSaccadeTexts.realWorldSubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.antiSaccade(mode)),
            facts: mode == .display
                ? [("Dauer", "\(p.trainingDurationSeconds) Sekunden"), ("Reize", "etwa alle 2–3 Sekunden, Seite zufällig"),
                   ("Ton", "Am Ende ein sanfter Gong")]
                : [("Dauer", "\(p.trainingDurationSeconds) Sekunden"), ("Reize", "Durch deinen Partner"), ("Bewertung", "Keine")],
            points: mode == .display ? AntiSaccadeIntro.displayPoints : AntiSaccadeIntro.realWorldPoints,
            safety: AntiSaccadeTexts.safetyItems,
            flowNote: mode == .display
                ? "Das Training läuft im Querformat; die Vorbereitung beginnt erst, wenn das Gerät waagerecht ist. "
                    + "Nach \(p.preparationSeconds) Sekunden Vorbereitung folgen \(p.trainingDurationSeconds) Sekunden Training. "
                    + AntiSaccadeTexts.displayNoMeasurement
                : "Nach \(p.preparationSeconds) Sekunden Vorbereitung läuft die Trainingszeit; dein Partner gibt die Reize. "
                    + AntiSaccadeTexts.noPartnerNote
        ) {
            if mode == .display {
                FocusCard {
                    Toggle(isOn: $practice) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(AntiSaccadeTexts.practiceTitle).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                            Text(AntiSaccadeTexts.practiceIntro).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .tint(FocusColor.accentPrimary)
                    .frame(minHeight: 44)
                }
            }
        } onStart: {
            router.show(.antiSaccadeSession(AntiSaccadeConfiguration(mode: mode, practice: practice)))
        }
    }
}
#endif
