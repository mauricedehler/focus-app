#if canImport(UIKit)
import SwiftUI
import FocusCore

// Unendlicher Daumen-Kreis – DISCOVER, mode selection, UNDERSTAND (instructions per mode) and the ready screens.

extension PursuitMode {
    var displayName: String {
        switch self {
        case .display: PursuitTexts.displayTitle
        case .realWorld: PursuitTexts.realWorldTitle
        }
    }
}

enum PursuitIntro {
    static var steps: [PursuitMode: [InstructionStep]] {
        let d = PursuitTexts.displaySteps
        let r = PursuitTexts.realWorldSteps
        return [
            .display: [
                InstructionStep(id: 0, title: "Gerät halten", paragraphs: [d[0], "Das Training läuft im Querformat."], visual: .illustration(.infinity)),
                InstructionStep(id: 1, title: "Dem Punkt folgen", paragraphs: [d[1], d[2]], visual: .illustration(.infinity)),
                InstructionStep(id: 2, title: "Locker bleiben", paragraphs: [d[3], d[4], d[5]], visual: .illustration(.infinity)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: PursuitTexts.displaySafetyItems, visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Position", paragraphs: [r[0], r[1], PursuitTexts.armNote, r[2], r[3]],
                                visual: .illustration(.infinityThumb)),
                InstructionStep(id: 1, title: "Liegende Acht zeichnen", paragraphs: [r[4], r[5], r[6]], visual: .illustration(.infinityThumb)),
                InstructionStep(id: 2, title: "Eigenes Tempo", paragraphs: [r[7], PursuitTexts.silentNote], visual: .illustration(.infinityThumb)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: PursuitTexts.realWorldSafetyItems, visual: .safety),
            ],
        ]
    }

    static let displayPoints = [
        "Smartphone bequem vor dem Gesicht, Querformat",
        "Blick auf den grünen Punkt",
        "Der Bewegung fließend mit den Augen folgen",
        "Kopf ruhig und entspannt, normal blinzeln",
    ]

    static let realWorldPoints = [
        "Aufrecht sitzen, Arm bequem vor dem Gesicht",
        "Daumen nach oben, Punkt auf dem Daumennagel fixieren",
        "Langsam eine liegende Acht in die Luft zeichnen",
        "Dem Daumen mit den Augen folgen, Kopf ruhig",
    ]
}

struct PursuitIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "06", title: SmoothPursuit.name, category: SmoothPursuit.drill.category.shortDisplayName, visual: .infinity,
            tiles: [("Dauer", "\(Int(PursuitDisplayConfiguration().trainingDurationSeconds)) Sekunden"),
                    ("Trainingsziel", "Fließende visuelle Zielverfolgung"), ("Equipment", "iPhone oder Daumen")],
            description: PursuitTexts.introDescription,
            note: PursuitTexts.introNote,
            onPrepare: { router.show(.pursuitModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(SmoothPursuit.drillId)) })
    }
}

struct PursuitModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: PursuitTexts.displayTitle, text: PursuitTexts.displayDescription, button: "Display-Modus wählen",
                         visual: .infinity, flow: .pursuit(.display))
                modeCard(title: PursuitTexts.realWorldTitle, text: PursuitTexts.realWorldDescription, button: "Realitätsmodus wählen",
                         visual: .infinityThumb, flow: .pursuit(.realWorld))
                Text("Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Sie werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(SmoothPursuit.name)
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

struct PursuitInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: PursuitMode

    var body: some View {
        DrillInstructionsView(steps: PursuitIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.pursuit(mode)); router.show(.pursuitReady(mode)) },
                              onSkip: { router.show(.pursuitReady(mode)) })
            .navigationTitle(SmoothPursuit.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct PursuitDisplayReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PursuitDisplayConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: SmoothPursuit.name,
            subtitle: PursuitTexts.displaySubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.pursuit(.display)),
            facts: [("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden"),
                    ("Bahn", "\(configuration.plannedCycles) liegende Achten, je \(PursuitTexts.seconds(configuration.cycleSeconds)) Sekunden")],
            points: PursuitIntro.displayPoints,
            safety: PursuitTexts.displaySafetyItems,
            flowNote: "Das Training läuft im Querformat. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong. "
                + PursuitTexts.displayNoMeasurement
        ) {
            EmptyView()
        } onStart: {
            router.show(.pursuitSession(.display(configuration)))
        }
    }
}

struct PursuitRealWorldReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = PursuitRealWorldConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: SmoothPursuit.name,
            subtitle: PursuitTexts.realWorldSubtitle,
            instructionsRoute: InstructionGate.instructionsRoute(.pursuit(.realWorld)),
            facts: [("Rhythmus", "Selbstgesteuert"), ("Ton", "Ohne Ton"),
                    ("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden")],
            points: PursuitIntro.realWorldPoints,
            safety: PursuitTexts.realWorldSafetyItems,
            flowNote: "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. " + PursuitTexts.silentNote
                + " Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. " + PursuitTexts.realWorldNoMeasurement
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "infinity-thumb-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.pursuitSession(.realWorld(configuration)))
        }
    }
}
#endif
