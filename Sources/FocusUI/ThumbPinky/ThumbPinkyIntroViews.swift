#if canImport(UIKit)
import SwiftUI
import FocusCore

// Thumb–Pinky Switch – DISCOVER, level selection, UNDERSTAND (four steps, shown before the first run of every level) and
// the ready screen. The movement is shown as two static positions (A / B) – no finger animation, so nothing has to be
// reduced for Reduce Motion and no unrealistic finger deformation can appear.

enum ThumbPinkyIntro {
    static func steps(_ level: ThumbPinkyLevel) -> [InstructionStep] {
        let t = ThumbPinkyTexts.self
        return [
            InstructionStep(id: 0, title: t.stepTitles[0], paragraphs: [t.preparation] + t.details.prefix(1) + [t.viewNote],
                            visual: .illustration(.thumbPinkySwitch)),
            InstructionStep(id: 1, title: t.stepTitles[1], paragraphs: [t.positionA, t.details[2]], visual: .illustration(.thumbPinkyA)),
            InstructionStep(id: 2, title: t.stepTitles[2], paragraphs: [t.positionB, t.details[1]], visual: .illustration(.thumbPinkyB)),
            InstructionStep(id: 3, title: t.stepTitles[3],
                            paragraphs: [t.continuous, t.precisionFirst, "\(t.levelLabel(level)): \(t.levelInstruction(level))"] + t.safety,
                            visual: .illustration(.thumbPinkySwitch)),
        ]
    }
}

struct ThumbPinkyIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: ThumbPinkySwitch.drill.neuroNumber ?? "11", title: ThumbPinkySwitch.name,
            category: NeuroTrainingArea.sensorimotor.title, visual: .thumbPinkyA,
            tiles: [("Dauer", ThumbPinkyTexts.duration), ("Trainingsziel", ThumbPinkyTexts.trainingGoal),
                    ("Equipment", ThumbPinkyTexts.equipment)],
            description: [ThumbPinkySwitch.subtitle + ".", ThumbPinkyTexts.description, ThumbPinkyTexts.scienceNote].joined(separator: " "),
            note: ThumbPinkyTexts.introNote,
            onPrepare: { router.show(.thumbPinkyLevelSelection) },
            onHistory: { router.show(.neuroDrillHistory(ThumbPinkySwitch.drillId)) })
    }
}

struct ThumbPinkyLevelSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: ThumbPinkyTexts.levelChoiceTitle).padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(ThumbPinkyLevel.allCases, id: \.self) { level in card(level) }
                Text(ThumbPinkyTexts.levelNote)
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(ThumbPinkySwitch.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ level: ThumbPinkyLevel) -> some View {
        Button { router.show(InstructionGate.entryRoute(.thumbPinky(level))) } label: {
            FocusCard {
                HStack(alignment: .firstTextBaseline) {
                    Text(ThumbPinkyTexts.levelLabel(level)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text("\(level.durationSeconds) s").focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                Text(ThumbPinkyTexts.levelInstruction(level)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Text("Ziel: " + ThumbPinkyTexts.levelGoal(level)).focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(ThumbPinkyTexts.levelName(level)) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(ThumbPinkyTexts.levelLabel(level)), \(level.durationSeconds) Sekunden")
        .accessibilityHint(ThumbPinkyTexts.levelInstruction(level))
    }
}

struct ThumbPinkyInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let level: ThumbPinkyLevel

    var body: some View {
        DrillInstructionsView(steps: ThumbPinkyIntro.steps(level),
                              onFinish: { InstructionGate.markCompleted(.thumbPinky(level)); router.show(.thumbPinkyReady(level)) },
                              onSkip: { router.show(.thumbPinkyReady(level)) })
            .navigationTitle(ThumbPinkySwitch.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct ThumbPinkyReadyView: View {
    @Environment(AppRouter.self) private var router
    let level: ThumbPinkyLevel

    var body: some View {
        let c = ThumbPinkyConfiguration(level: level)
        DrillReadyLayout(
            navigationTitle: ThumbPinkySwitch.name,
            subtitle: "\(ThumbPinkyTexts.levelLabel(level)) · \(ThumbPinkySwitch.subtitle)",
            instructionsRoute: InstructionGate.instructionsRoute(.thumbPinky(level)),
            facts: [("Dauer", "\(c.durationSeconds) Sekunden"), ("Rhythmus", "Selbstgesteuert"), ("Equipment", ThumbPinkyTexts.equipment)],
            points: [ThumbPinkyTexts.preparation, ThumbPinkyTexts.extendedLine(.a) + " (A)", ThumbPinkyTexts.extendedLine(.b) + " (B)",
                     ThumbPinkyTexts.levelInstruction(level)],
            safety: ThumbPinkyTexts.safety,
            flowNote: "Nach \(c.preparationSeconds) Sekunden Vorbereitung läuft die Trainingszeit. " + ThumbPinkyTexts.precisionFirst + " "
                + ThumbPinkyTexts.noLookNote
        ) {
            EmptyView()
        } onStart: {
            router.show(.thumbPinkySession(c))
        }
    }
}
#endif
