#if canImport(UIKit)
import SwiftUI
import FocusCore

// VOR-Unterdrückung – DISCOVER (introduction), mode selection, UNDERSTAND (instructions per mode) and the ready screens.
// All paragraphs come from `VORTexts`.

extension VORMode {
    var displayName: String {
        switch self {
        case .display: VORTexts.displayTitle
        case .realWorld: VORTexts.realWorldTitle
        }
    }
}

enum VORIntro {
    static var steps: [VORMode: [InstructionStep]] {
        let d = VORTexts.displaySteps
        let r = VORTexts.realWorldSteps
        return [
            .display: [
                InstructionStep(id: 0, title: "Stabil sitzen", paragraphs: [d[0], d[1]], visual: .illustration(.vor)),
                InstructionStep(id: 1, title: "Punkt fixieren", paragraphs: [d[2], d[4]], visual: .illustration(.vor)),
                InstructionStep(id: 2, title: "Gemeinsam bewegen", paragraphs: [d[3], VORTexts.notSwinging, d[5], d[6]],
                                visual: .illustration(.vor)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: VORTexts.safetyItems, visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Aufrecht sitzen", paragraphs: [r[0], r[1], r[2]], visual: .illustration(.vorThumb)),
                InstructionStep(id: 1, title: "Gemeinsam drehen", paragraphs: [r[3], r[4], r[5]], visual: .illustration(.vorThumb)),
                InstructionStep(id: 2, title: "Eigenes Tempo", paragraphs: [r[6], r[7]], visual: .illustration(.vorThumb)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: VORTexts.safetyItems, visual: .safety),
            ],
        ]
    }

    static let displayPoints = [
        "Sitzend, beide Füße auf dem Boden",
        "Smartphone mit beiden Händen vor dem Gesicht",
        "Blick auf den grünen Punkt",
        "Kopf, Oberkörper und Smartphone langsam gemeinsam drehen – nur so weit, wie es angenehm bleibt",
    ]

    static let realWorldPoints = [
        "Aufrecht sitzend, Hände bequem vor dem Gesicht",
        "Blick auf einen Daumennagel",
        "Kopf, Oberkörper und Hände langsam gemeinsam drehen",
        "Eigenes Tempo, bei Beschwerden sofort anhalten",
    ]
}

struct VORIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "05", title: VORCancellation.name, category: VORCancellation.drill.category.shortDisplayName, visual: .vor,
            tiles: [("Dauer", "\(Int(VORDisplayConfiguration().trainingDurationSeconds)) Sekunden"),
                    ("Trainingsziel", "Fixation bei gemeinsamer Kopf- und Zielbewegung"), ("Equipment", "iPhone oder Daumen")],
            description: VORTexts.introDescription,
            note: VORTexts.introNote,
            onPrepare: { router.show(.vorModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(VORCancellation.drillId)) })
    }
}

// MARK: Mode selection (two equal options, nothing preselected)

struct VORModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: VORTexts.displayTitle, text: VORTexts.displayDescription, button: "Display-Modus wählen",
                         visual: .vor, flow: .vor(.display))
                modeCard(title: VORTexts.realWorldTitle, text: VORTexts.realWorldDescription, button: "Realitätsmodus wählen",
                         visual: .vorThumb, flow: .vor(.realWorld))
                Text("Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(VORCancellation.name)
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

struct VORInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: VORMode

    var body: some View {
        DrillInstructionsView(steps: VORIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.vor(mode)); router.show(.vorReady(mode)) },
                              onSkip: { router.show(.vorReady(mode)) })
            .navigationTitle(VORCancellation.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Ready screens

struct VORDisplayReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = VORDisplayConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: VORCancellation.name,
            subtitle: VORTexts.displaySubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.vor(.display)),
            facts: [("Position", "Sitzend"), ("Rhythmus", "Selbstgesteuert"),
                    ("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden")],
            points: VORIntro.displayPoints,
            safety: VORTexts.safetyItems,
            flowNote: "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Kein Metronom, keine Ansagen – nur ein sanfter Gong am Ende, danach optional 10 Sekunden zur Ruhe kommen. "
                + VORTexts.motionOnly
        ) {
            EmptyView()
        } onStart: {
            router.show(.vorSession(.display(configuration)))
        }
    }
}

struct VORRealWorldReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = VORRealWorldConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: VORCancellation.name,
            subtitle: VORTexts.realWorldSubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.vor(.realWorld)),
            facts: [("Position", "Sitzend"), ("Rhythmus", "Selbstgesteuert"),
                    ("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden")],
            points: VORIntro.realWorldPoints,
            safety: VORTexts.safetyItems,
            flowNote: "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. Kein Metronom, keine Ansagen – nur ein sanfter Gong am Ende. Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. "
                + VORTexts.realWorldNoMeasurement
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "vor-cancellation-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.vorSession(.realWorld(configuration)))
        }
    }
}
#endif
