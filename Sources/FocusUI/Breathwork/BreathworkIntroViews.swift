#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-001 Physiologischer Seufzer – DISCOVER, mode selection and UNDERSTAND (instructions per mode), built from the
// shared drill-intro components. The scientific background lives in the Science Layer (`ScienceContent`). Ready screen,
// session and result: BreathworkSessionViews.swift.

enum BreathIntro {
    /// Visual of each instruction step; titles and texts come from `BreathInstructions` (FocusCore).
    private static let visuals: [InstructionStep.Visual] = [
        .illustration(.breathCurve), .illustration(.breathInhale), .illustration(.breathTopUp), .illustration(.breathExhale), .safety,
    ]

    static func steps(_ mode: BreathMode) -> [InstructionStep] {
        BreathInstructions.steps(mode).enumerated().map { i, step in
            InstructionStep(id: i, title: step.title, paragraphs: step.paragraphs,
                            visual: step.isSafety ? .safety : visuals[min(i, visuals.count - 1)])
        }
    }
}

/// DISCOVER: the core statement, the three phases and when the technique can be used.
struct BreathIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "", title: PhysiologicalSigh.name, category: PhysiologicalSigh.drill.category.shortDisplayName, visual: .breathCurve,
            tiles: [("Dauer", BreathTexts.durationTile), ("Trainingsziel", BreathTexts.goal), ("Equipment", BreathTexts.equipment)],
            description: BreathTexts.coreStatement,
            note: BreathTexts.introNote,
            onPrepare: { router.show(.breathModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(PhysiologicalSigh.drillId)) },
            drillId: PhysiologicalSigh.drillId,
            details: AnyView(BreathPatternDetails()))
    }
}

/// The short explanation, the three phases (numbered) and when to use it.
private struct BreathPatternDetails: View {
    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.screen) {
            Text(BreathTexts.introDescription).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            FocusCard {
                SectionLabel(text: "Das Atemmuster")
                VStack(alignment: .leading, spacing: FocusSpacing.m) {
                    ForEach(Array(PhysiologicalSigh.phases.enumerated()), id: \.element) { index, phase in
                        PhaseRow(number: index + 1, title: BreathTexts.phaseName(phase), text: BreathTexts.phaseInstruction(phase))
                    }
                }
                .padding(.top, FocusSpacing.m)
            }
            FocusCard {
                SectionLabel(text: BreathTexts.whenTitle)
                VStack(alignment: .leading, spacing: FocusSpacing.s) {
                    ForEach(BreathTexts.whenToUse, id: \.self) { item in
                        HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.s) {
                            Circle().fill(FocusColor.sageGreen).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 1 }
                                .accessibilityHidden(true)
                            Text(item).focusFont(.secondary).foregroundStyle(FocusColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.top, FocusSpacing.m)
            }
        }
    }
}

/// A numbered phase of a breathing pattern (BREATH-001 DISCOVER; reused by BREATH-002).
struct PhaseRow: View {
    let number: Int
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: FocusSpacing.m) {
            Text("\(number)").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(FocusColor.sageGreen.opacity(0.5), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).focusFont(.body).fontWeight(.semibold).foregroundStyle(FocusColor.textPrimary)
                Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Phase \(number), \(title): \(text)")
    }
}

/// Mode selection: Quick Reset and Daily Regulation, each with what the evidence covers.
struct BreathModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Modus wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(BreathMode.modes(forDrill: PhysiologicalSigh.drillId), id: \.self) { mode in modeCard(mode) }
                Text(BreathTexts.designParameterNote()).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                Text(BreathTexts.modesNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(PhysiologicalSigh.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(_ mode: BreathMode) -> some View {
        // First time (or after a text change): the instructions; afterwards straight to the ready screen.
        Button { router.show(InstructionGate.entryRoute(.breath(mode))) } label: {
            FocusCard {
                NeuroIllustration(visual: mode == .quickReset ? .breathCurve : .breathExhale).frame(maxWidth: .infinity).frame(height: 96)
                Text(BreathTexts.modeTitle(mode)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(BreathTexts.modeDescription(mode)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Label(BreathTexts.modeEvidence(mode), systemImage: "info.circle")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                HStack {
                    Text(InstructionGate.isCompleted(.breath(mode)) ? "\(BreathTexts.modeTitle(mode)) wählen" : "Anleitung ansehen")
                        .focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityHint(InstructionGate.isCompleted(.breath(mode)) ? "Öffnet den Startbildschirm" : "Öffnet die Anleitung für \(BreathTexts.modeTitle(mode))")
    }
}

/// UNDERSTAND: the instructions of one mode, with the safety step last. Mandatory the first time (no "Überspringen"
/// until they were worked through once); finishing records completion and opens the ready screen.
struct BreathInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: BreathMode

    var body: some View {
        DrillInstructionsView(steps: BreathIntro.steps(mode),
                              onFinish: { InstructionGate.markCompleted(.breath(mode)); router.show(.breathReady(mode)) },
                              onSkip: { router.show(.breathReady(mode)) },
                              allowsSkip: InstructionGate.isCompleted(.breath(mode)))
            .navigationTitle(BreathTexts.modeTitle(mode))
            .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
