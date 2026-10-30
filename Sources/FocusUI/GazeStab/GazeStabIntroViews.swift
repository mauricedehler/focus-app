#if canImport(UIKit)
import SwiftUI
import FocusCore

// Blickstabilisation – DISCOVER, mode selection, UNDERSTAND (instructions per mode) and the ready screens.

extension GazeStabMode {
    var displayName: String {
        switch self {
        case .display: GazeStabTexts.displayTitle
        case .realWorld: GazeStabTexts.realWorldTitle
        }
    }
}

enum GazeStabIntro {
    static var steps: [GazeStabMode: [InstructionStep]] {
        let d = GazeStabTexts.displaySteps
        let r = GazeStabTexts.realWorldSteps
        return [
            .display: [
                InstructionStep(id: 0, title: "Smartphone abstellen", paragraphs: [d[0], GazeStabTexts.displayHolderNote],
                                visual: .illustration(.gazeStab)),
                InstructionStep(id: 1, title: "Kopf zur Seite", paragraphs: [d[1], d[2], d[3]], visual: .illustration(.gazeStab)),
                InstructionStep(id: 2, title: "Dann nicken", paragraphs: [d[4], d[5], d[6]], visual: .illustration(.gazeStabNod)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: GazeStabTexts.safetyItems, visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Position", paragraphs: [r[0], r[1], GazeStabTexts.armNote, r[2]],
                                visual: .illustration(.gazeStabThumb)),
                InstructionStep(id: 1, title: "Kopf zur Seite", paragraphs: [r[3], r[4], r[5]], visual: .illustration(.gazeStabThumb)),
                InstructionStep(id: 2, title: "Dann nicken", paragraphs: [r[6], r[7], r[8]], visual: .illustration(.gazeStabNod)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: GazeStabTexts.safetyItems, visual: .safety),
            ],
        ]
    }

    static let displayPoints = [
        "Im Sitzen, Smartphone steht stabil auf Augenhöhe",
        "Blick auf den grünen Fixationspunkt in der Mitte",
        "15 Sekunden Kopf langsam nach links und rechts",
        "15 Sekunden langsam nicken – der Fixationspunkt bleibt klar",
    ]

    static let realWorldPoints = [
        "Im Sitzen, Daumen ruhig vor dem Gesicht",
        "Blick auf einen Punkt am Daumennagel",
        "15 Sekunden Kopf langsam nach links und rechts",
        "15 Sekunden langsam nicken – der Daumen bleibt ruhig",
    ]
}

struct GazeStabIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: GazeStabilization.drill.neuroNumber ?? "07", title: GazeStabilization.name,
            category: GazeStabilization.drill.category.shortDisplayName, visual: .gazeStab,
            tiles: [("Dauer", "\(GazeStabProtocol().phaseSeconds * 2) Sekunden"),
                    ("Trainingsziel", "Stabiler Blick bei Kopfbewegung"), ("Equipment", "iPhone oder Daumen")],
            description: GazeStabTexts.introDescription + " " + GazeStabTexts.introDifference,
            note: GazeStabTexts.introNote,
            onPrepare: { router.show(.gazeModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(GazeStabilization.drillId)) })
    }
}

struct GazeStabModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: GazeStabTexts.displayTitle, text: GazeStabTexts.displayDescription, button: "Display-Modus wählen",
                         visual: .gazeStab, flow: .gaze(.display))
                modeCard(title: GazeStabTexts.realWorldTitle, text: GazeStabTexts.realWorldDescription, button: "Realitätsmodus wählen",
                         visual: .gazeStabThumb, flow: .gaze(.realWorld))
                Text("Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(GazeStabilization.name)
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

struct GazeStabInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: GazeStabMode

    var body: some View {
        DrillInstructionsView(steps: GazeStabIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.gaze(mode)); router.show(.gazeReady(mode)) },
                              onSkip: { router.show(.gazeReady(mode)) })
            .navigationTitle(GazeStabilization.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ready screen of both modes: safety first, checklist, the audio choice (self-paced by default) and the time frame.
struct GazeStabReadyView: View {
    @Environment(AppRouter.self) private var router
    let mode: GazeStabMode
    @State private var audio: GazeStabAudioMode = .selfPaced

    private var configuration: GazeStabConfiguration { GazeStabConfiguration(mode: mode, audio: audio) }

    var body: some View {
        let p = configuration.protocolConfiguration
        DrillReadyLayout(
            navigationTitle: GazeStabilization.name,
            subtitle: mode == .display ? GazeStabTexts.displaySubtitle : GazeStabTexts.realWorldSubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.gaze(mode)),
            facts: [("Dauer", "\(p.phaseSeconds * 2) Sekunden"),
                    ("Ablauf", "\(p.phaseSeconds) s horizontal, dann \(p.phaseSeconds) s vertikal"),
                    ("Ton", GazeStabTexts.audioName(audio))],
            points: mode == .display ? GazeStabIntro.displayPoints : GazeStabIntro.realWorldPoints,
            safety: GazeStabTexts.safetyItems,
            flowNote: "Nach \(p.preparationSeconds) Sekunden Vorbereitung läuft die Trainingszeit. Nach \(p.phaseSeconds) Sekunden "
                + "erscheint der Hinweis zum Nicken. Am Ende ein sanfter Gong, danach eine optionale Entspannung "
                + "(\(p.relaxationSeconds) Sekunden). " + GazeStabTexts.noVoiceNote + " "
                + (mode == .display ? GazeStabTexts.displayNoMeasurement : GazeStabTexts.realWorldNoMeasurement)
        ) {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                FocusCard {
                    SectionLabel(text: GazeStabTexts.audioChoiceTitle)
                    FocusSegmentedChoice(options: GazeStabAudioMode.allCases.map { ($0, GazeStabTexts.audioName($0)) }, selection: $audio)
                        .padding(.top, FocusSpacing.s)
                        .accessibilityLabel(GazeStabTexts.audioChoiceTitle)
                    Text(audio == .selfPaced ? GazeStabTexts.selfPacedNote : GazeStabTexts.guidedNote)
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                    // Both audio modes: the gong (and the guided beat) follow the ring/silent switch.
                    Label {
                        Text(GazeStabTexts.silentSwitchNote).fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "bell.slash").accessibilityHidden(true)
                    }
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                    .padding(.top, FocusSpacing.s)
                }
                if mode == .realWorld {
                    FocusCard {
                        SectionLabel(text: "Demonstration")
                        InstructionVideoView(resourceName: "vor-stabilization-real-world-demo", fileExtension: "mp4")
                            .padding(.top, FocusSpacing.s)
                    }
                }
            }
        } onStart: {
            router.show(.gazeSession(configuration))
        }
    }
}
#endif
