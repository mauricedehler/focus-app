#if canImport(UIKit)
import SwiftUI
import FocusCore

// Stroop-Klatschen – DISCOVER (introduction), mode selection, UNDERSTAND (instructions per mode) and the ready screens.
// All paragraphs come from `StroopTexts`.

extension StroopMode {
    var displayName: String {
        switch self {
        case .display: StroopTexts.displayTitle
        case .realWorld: StroopTexts.realWorldTitle
        }
    }
}

enum StroopIntro {
    static var steps: [StroopMode: [InstructionStep]] {
        let d = StroopTexts.displayInstruction
        let r = StroopTexts.realWorldParagraphs
        return [
            .display: [
                InstructionStep(id: 0, title: "Wort und Schriftfarbe", paragraphs: [d[0], d[1], d[2]], visual: .illustration(.stroop)),
                InstructionStep(id: 1, title: "MATCH oder KONFLIKT", paragraphs: [d[3], d[4], StroopTexts.exampleMatch, StroopTexts.exampleConflict],
                                visual: .illustration(.stroopExamples)),
                InstructionStep(id: 2, title: "Zügig und genau", paragraphs: [d[5], StroopTexts.displayPracticeNote],
                                visual: .illustration(.stroop)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: StroopTexts.displaySafety, visual: .safety),
            ],
            .realWorld: [
                InstructionStep(id: 0, title: "Gerät aufstellen", paragraphs: [r[0], r[1], r[2]], visual: .illustration(.stroopClap)),
                InstructionStep(id: 1, title: "Klatschen oder ruhig bleiben", paragraphs: [r[3], r[4]], visual: .illustration(.stroopClap)),
                InstructionStep(id: 2, title: "Präzise reagieren", paragraphs: [r[5], r[6], StroopTexts.realWorldPracticeNote],
                                visual: .illustration(.stroop)),
                InstructionStep(id: 3, title: "Sicher trainieren", paragraphs: StroopTexts.realWorldSafety, visual: .safety),
            ],
        ]
    }

    static var displayPoints: [String] {
        let c = StroopDisplayConfiguration()
        return ["Hochformat, Gerät ruhig in der Hand oder abgelegt",
                "Wort = Schriftfarbe → MATCH, sonst → KONFLIKT",
                "Zügig, aber auf die richtige Entscheidung achten",
                "Erst Farbprüfung und \(c.practiceMatchTrials + c.practiceConflictTrials) Übungswörter, dann \(Int(c.trainingDurationSeconds)) Sekunden Training"]
    }

    static var realWorldPoints: [String] {
        let c = StroopRealWorldConfiguration()
        return ["Gerät stabil vor dir aufstellen, beide Hände frei",
                "Konflikt → einmal kontrolliert klatschen",
                "Match → Hände ruhig lassen, nicht laut vorlesen",
                "Erst Farbprüfung und \(c.practiceMatchTrials + c.practiceConflictTrials) langsame Übungswörter, dann \(c.trialCount) Wörter in \(Int(c.trainingDurationSeconds)) Sekunden"]
    }
}

struct StroopIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "04", title: StroopClap.name, category: StroopClap.drill.category.shortDisplayName, visual: .stroop,
            tiles: [("Dauer", "\(Int(StroopDisplayConfiguration().trainingDurationSeconds)) / \(Int(StroopRealWorldConfiguration().trainingDurationSeconds)) Sekunden"),
                    ("Trainingsziel", "Fokussierte Aufmerksamkeit bei Wort-Farb-Konflikten"), ("Equipment", "iPhone, Hände")],
            description: StroopTexts.introDescription,
            note: StroopTexts.introNote,
            onPrepare: { router.show(.stroopModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(StroopClap.drillId)) })
    }
}

// MARK: Mode selection (two equal options, nothing preselected; after the introduction)

struct StroopModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                modeCard(title: StroopTexts.displayTitle, subtitle: StroopTexts.displaySubtitle, text: StroopTexts.displayDescription,
                         button: StroopTexts.displayButton, visual: .stroopExamples, flow: .stroop(.display))
                modeCard(title: StroopTexts.realWorldTitle, subtitle: StroopTexts.realWorldSubtitle, text: StroopTexts.realWorldDescription,
                         button: StroopTexts.realWorldButton, visual: .stroopClap, flow: .stroop(.realWorld))
                Text("Beide Modi haben getrennte Trainingsdaten und einen getrennten Verlauf. Ihre Ergebnisse werden nicht miteinander verglichen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(StroopClap.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(title: String, subtitle: String, text: String, button: String, visual: NeuroVisual,
                          flow: InstructionGate.Flow) -> some View {
        Button { router.show(InstructionGate.entryRoute(flow)) } label: {
            FocusCard {
                NeuroIllustration(visual: visual).frame(maxWidth: .infinity).frame(height: 96)
                Text(title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.sageGreen)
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

struct StroopInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: StroopMode

    var body: some View {
        DrillInstructionsView(steps: StroopIntro.steps[mode] ?? [],
                              onFinish: { InstructionGate.markCompleted(.stroop(mode)); router.show(.stroopReady(mode)) },
                              onSkip: { router.show(.stroopReady(mode)) })
            .navigationTitle(mode == .display ? StroopTexts.displaySubtitle : StroopTexts.realWorldSubtitle)
            .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Ready screens (before EXECUTE)

struct StroopDisplayReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = StroopDisplayConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: StroopTexts.displaySubtitle,
            subtitle: "Display-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.stroop(.display)),
            facts: [("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden"),
                    ("Pause zwischen Wörtern", "\(Int(configuration.interTrialIntervalMs)) ms"),
                    ("Übung", "\(configuration.practiceMatchTrials + configuration.practiceConflictTrials) Wörter mit Rückmeldung")],
            points: StroopIntro.displayPoints,
            safety: StroopTexts.displaySafety,
            flowNote: "Ablauf: kurze Farbprüfung, Übung, dann startest du das Training ausdrücklich. Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. "
                + "Kein Ton während des Trainings, am Ende ein sanfter Gong und eine optionale Entspannungsphase. " + StroopTexts.taskOnly
        ) {
            EmptyView()
        } onStart: {
            router.show(.stroopSession(.display(configuration)))
        }
    }
}

struct StroopRealWorldReadyView: View {
    @Environment(AppRouter.self) private var router
    private let configuration = StroopRealWorldConfiguration()

    var body: some View {
        DrillReadyLayout(
            navigationTitle: StroopTexts.realWorldSubtitle,
            subtitle: "Realitäts-Training",
            instructionsRoute: InstructionGate.instructionsRoute(.stroop(.realWorld)),
            facts: [("Dauer", "\(Int(configuration.trainingDurationSeconds)) Sekunden"),
                    ("Wörter", "\(configuration.trialCount), alle \(String(format: "%.1f", configuration.stimulusIntervalMs / 1000).replacingOccurrences(of: ".", with: ",")) Sekunden"),
                    ("Übung", "\(configuration.practiceMatchTrials + configuration.practiceConflictTrials) langsame Wörter")],
            points: StroopIntro.realWorldPoints,
            safety: StroopTexts.realWorldSafety,
            flowNote: "Ablauf: kurze Farbprüfung, Übung, dann startest du das Training ausdrücklich. Kein Metronom und keine Ansagen – nur ein sanfter Gong am Ende. "
                + "Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. " + StroopTexts.realWorldNoMeasurement
        ) {
            FocusCard {
                SectionLabel(text: "Demonstration")
                InstructionVideoView(resourceName: "stroop-clap-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
            }
        } onStart: {
            router.show(.stroopSession(.realWorld(configuration)))
        }
    }
}
#endif
