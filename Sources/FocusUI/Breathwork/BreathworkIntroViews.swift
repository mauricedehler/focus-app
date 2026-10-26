#if canImport(UIKit)
import SwiftUI
import FocusCore

// BREATH-001 Physiologischer Seufzer – DISCOVER, mode selection and UNDERSTAND (instructions per mode), built from the
// shared drill-intro components. The scientific background lives in the Science Layer (`ScienceContent`). No session:
// the guided breathing session, the animated curve and the ready screen follow in Phase C.

enum BreathIntro {
    static func steps(_ mode: BreathMode) -> [InstructionStep] {
        [
            InstructionStep(id: 0, title: BreathTexts.positionTitle, paragraphs: [BreathTexts.position, BreathTexts.modeInstruction(mode)],
                            visual: .illustration(.breathCurve)),
            InstructionStep(id: 1, title: BreathTexts.phaseName(.inhale),
                            paragraphs: [BreathTexts.phaseInstruction(.inhale), BreathTexts.inhaleNote], visual: .illustration(.breathInhale)),
            InstructionStep(id: 2, title: BreathTexts.phaseName(.topUp),
                            paragraphs: [BreathTexts.phaseInstruction(.topUp), BreathTexts.topUpNote], visual: .illustration(.breathTopUp)),
            InstructionStep(id: 3, title: BreathTexts.phaseName(.exhale),
                            paragraphs: [BreathTexts.phaseInstruction(.exhale), BreathTexts.exhaleNote, BreathTexts.ownPace],
                            visual: .illustration(.breathExhale)),
            InstructionStep(id: 4, title: BreathTexts.safetyTitle, paragraphs: BreathTexts.safetyItems, visual: .safety),
        ]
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
                    ForEach(Array(BreathPhase.allCases.enumerated()), id: \.element) { index, phase in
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

private struct PhaseRow: View {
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
                ForEach(BreathMode.allCases, id: \.self) { mode in modeCard(mode) }
                Text(BreathTexts.designParameterNote()).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                Text(BreathTexts.modesNote).focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                // Phase B: the instructions exist, the guided session does not yet.
                FocusCard {
                    HStack(alignment: .top, spacing: FocusSpacing.s) {
                        Image(systemName: "hourglass").font(.system(size: 15, weight: .light))
                            .foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                        Text("Die geführte Atemübung mit animierter Kurve folgt in Kürze. Die Anleitung kannst du schon jetzt ansehen.")
                            .focusFont(.secondary).foregroundStyle(FocusColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle(PhysiologicalSigh.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard(_ mode: BreathMode) -> some View {
        Button { router.show(.breathInstructions(mode)) } label: {
            FocusCard {
                NeuroIllustration(visual: mode == .quickReset ? .breathCurve : .breathExhale).frame(maxWidth: .infinity).frame(height: 96)
                Text(BreathTexts.modeTitle(mode)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary).padding(.top, FocusSpacing.m)
                Text(BreathTexts.modeDescription(mode)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Label(BreathTexts.modeEvidence(mode), systemImage: "info.circle")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                HStack {
                    Text("Anleitung ansehen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityHint("Öffnet die Anleitung für \(BreathTexts.modeTitle(mode))")
    }
}

/// UNDERSTAND: the instructions of one mode, with the safety step last. Phase B: finishing or skipping returns to the
/// mode selection (no ready screen yet); completion is not recorded until the guided session exists.
struct BreathInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let mode: BreathMode

    var body: some View {
        DrillInstructionsView(steps: BreathIntro.steps(mode),
                              onFinish: { router.path.removeLast() },
                              onSkip: { router.path.removeLast() })
            .navigationTitle(BreathTexts.modeTitle(mode))
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Verlauf of BREATH-001. Phase B: there are no breathwork sessions yet – the list per mode follows with the session.
struct BreathHistoryView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ForEach(BreathMode.allCases, id: \.self) { mode in
                    FocusCard {
                        SectionLabel(text: BreathTexts.modeTitle(mode))
                        Text("Noch keine Sessions.").focusFont(.body).foregroundStyle(FocusColor.textMuted).padding(.top, FocusSpacing.xs)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Deine Atem-Sessions erscheinen hier, sobald die geführte Atemübung verfügbar ist.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.vertical, FocusSpacing.s)
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
