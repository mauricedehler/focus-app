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
    static func visual(_ v: PursuitVariant) -> NeuroVisual {
        switch v {
        case .infinity: .infinity
        case .variableSpeed: .pursuitOval
        case .directional: .pursuitDirectional
        case .realWorld: .pursuitRealWorld
        }
    }

    /// UNDERSTAND of every variant: what to do, then the science step, the why step and safety.
    static func steps(_ v: PursuitVariant) -> [InstructionStep] {
        let d = PursuitTexts.displaySteps
        let r = PursuitTexts.realWorldPursuitSteps
        let task: [InstructionStep]
        switch v {
        case .infinity:
            task = [InstructionStep(id: 0, title: "Gerät halten", paragraphs: [d[0], "Das Training läuft im Querformat."], visual: .illustration(.infinity)),
                    InstructionStep(id: 1, title: "Dem Punkt folgen", paragraphs: [d[1], d[2]], visual: .illustration(.infinity)),
                    InstructionStep(id: 2, title: "Locker bleiben", paragraphs: [d[3], d[4], d[5]], visual: .illustration(.infinity))]
        case .variableSpeed, .directional:
            let note = v == .variableSpeed ? PursuitTexts.variableSpeedNote : PursuitTexts.directionalNote
            task = [InstructionStep(id: 0, title: "Gerät halten", paragraphs: [d[0], "Das Training läuft im Querformat."], visual: .illustration(visual(v))),
                    InstructionStep(id: 1, title: "Dem Punkt folgen", paragraphs: [PursuitTexts.variantDescription(v), d[1], d[2], note],
                                    visual: .illustration(visual(v))),
                    InstructionStep(id: 2, title: "Locker bleiben", paragraphs: [d[3], d[4], d[5], PursuitTexts.reduceMotionNote],
                                    visual: .illustration(visual(v)))]
        case .realWorld:
            task = [InstructionStep(id: 0, title: "Position", paragraphs: [r[0], r[1], PursuitTexts.armNote], visual: .illustration(.pursuitRealWorld)),
                    InstructionStep(id: 1, title: "Langsam bewegen, fließend folgen", paragraphs: [r[2], r[3], r[4]], visual: .illustration(.pursuitRealWorld)),
                    InstructionStep(id: 2, title: "Eigenes Tempo", paragraphs: [r[5], r[6], PursuitTexts.silentNote], visual: .illustration(.pursuitRealWorld))]
        }
        let science = [
            InstructionStep(id: 3, title: PursuitTexts.scienceTitle, paragraphs: PursuitTexts.scienceSteps, visual: .illustration(visual(v))),
            InstructionStep(id: 4, title: PursuitTexts.whyTitle, paragraphs: [PursuitTexts.whyText, PursuitTexts.scienceLimit],
                            visual: .illustration(visual(v))),
            InstructionStep(id: 5, title: "Sicher trainieren", paragraphs: PursuitTexts.pursuitSafety + [NeuroSafety.urgent], visual: .safety),
        ]
        return task + science
    }

    static func points(_ v: PursuitVariant) -> [String] {
        switch v {
        case .infinity: ["Smartphone bequem vor dem Gesicht, Querformat", "Blick auf den grünen Punkt",
                         "Der Bewegung fließend mit den Augen folgen", "Kopf ruhig und entspannt, normal blinzeln"]
        case .variableSpeed: ["Smartphone bequem vor dem Gesicht, Querformat", "Ovale Bahn, das Tempo wechselt allmählich",
                              "Der Bewegung fließend mit den Augen folgen", "Kopf ruhig und entspannt, normal blinzeln"]
        case .directional: ["Smartphone bequem vor dem Gesicht, Querformat", "Fließende Bahn mit sanften Richtungswechseln",
                            "Der Bewegung fließend mit den Augen folgen", "Kopf ruhig und entspannt, normal blinzeln"]
        case .realWorld: ["Aufrecht sitzen oder stehen", "Daumen oder Gegenstand bequem vor dem Gesicht",
                          "Langsam bewegen, mit den Augen folgen", "Kopf ruhig, eigenes Tempo"]
        }
    }
}

struct PursuitIntroductionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        DrillDiscoverView(
            number: "06", title: SmoothPursuit.name, category: SmoothPursuit.drill.category.shortDisplayName, visual: .infinity,
            tiles: [("Dauer", "40–60 Sekunden"), ("Trainingsziel", "Fließende visuelle Zielverfolgung"), ("Equipment", "iPhone oder Daumen")],
            description: PursuitTexts.introDescription,
            note: PursuitTexts.introNote,
            onPrepare: { router.show(.pursuitModeSelection) },
            onHistory: { router.show(.neuroDrillHistory(SmoothPursuit.drillId)) })
    }
}

/// The four variants of Smooth Pursuit 2.0.
struct PursuitModeSelectionView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                SectionLabel(text: "Variante wählen").padding(.horizontal, 4).padding(.top, FocusSpacing.s)
                ForEach(PursuitVariant.allCases, id: \.self) { v in card(v) }
                Text(PursuitTexts.variantOverviewNote)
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

    private func card(_ v: PursuitVariant) -> some View {
        let seconds = Int(v.configuration.trainingDurationMs / 1000)
        return Button { router.show(InstructionGate.entryRoute(.pursuit(v))) } label: {
            FocusCard {
                NeuroIllustration(visual: PursuitIntro.visual(v)).frame(maxWidth: .infinity).frame(height: 96).accessibilityHidden(true)
                Text(String(format: "%02d ", v.number) + PursuitTexts.variantName(v)).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.m)
                Text("\(seconds) Sekunden · \(PursuitTexts.variantFocus(v))").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                Text(PursuitTexts.variantDescription(v)).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                HStack {
                    Text("\(PursuitTexts.variantName(v)) wählen").focusFont(.secondary).foregroundStyle(FocusColor.accentText)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(.top, FocusSpacing.m)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(PursuitTexts.variantName(v)), \(seconds) Sekunden, \(PursuitTexts.variantFocus(v))")
        .accessibilityHint(PursuitTexts.variantDescription(v))
    }
}

struct PursuitInstructionsView: View {
    @Environment(AppRouter.self) private var router
    let variant: PursuitVariant

    var body: some View {
        DrillInstructionsView(steps: PursuitIntro.steps(variant),
                              onFinish: { InstructionGate.markCompleted(.pursuit(variant)); router.show(.pursuitReady(variant)) },
                              onSkip: { router.show(.pursuitReady(variant)) })
            .navigationTitle(SmoothPursuit.name)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ready screen of a variant (display variants: landscape, plan of the path; Real-World Pursuit: self-paced).
struct PursuitReadyView: View {
    @Environment(AppRouter.self) private var router
    let variant: PursuitVariant

    var body: some View {
        let configuration = variant.configuration
        let seconds = Int(configuration.trainingDurationMs / 1000)
        DrillReadyLayout(
            navigationTitle: SmoothPursuit.name,
            subtitle: String(format: "%02d ", variant.number) + PursuitTexts.variantName(variant),
            instructionsRoute: InstructionGate.instructionsRoute(.pursuit(variant)),
            facts: facts(configuration, seconds: seconds),
            points: PursuitIntro.points(variant),
            safety: PursuitTexts.pursuitSafety + [NeuroSafety.recurringDoubleVision, NeuroSafety.urgent],
            flowNote: flowNote(configuration)
        ) {
            if variant == .realWorld {
                FocusCard {
                    SectionLabel(text: "Demonstration")
                    InstructionVideoView(resourceName: "infinity-thumb-real-world-demo", fileExtension: "mp4").padding(.top, FocusSpacing.s)
                }
                FocusCard {
                    SectionLabel(text: "Hinweis")
                    Text(PursuitTexts.realWorldPursuitSteps[2]).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                }
            } else if variant != .infinity {
                FocusCard {
                    SectionLabel(text: "Bewegung")
                    Text(PursuitTexts.reduceMotionNote).focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, FocusSpacing.s)
                }
            }
        } onStart: {
            router.show(.pursuitSession(configuration))
        }
    }

    private func facts(_ c: PursuitModeConfiguration, seconds: Int) -> [(String, String)] {
        guard let d = c.display else { return [("Rhythmus", "Selbstgesteuert"), ("Ton", "Ohne Ton"), ("Dauer", "\(seconds) Sekunden")] }
        return [("Dauer", "\(seconds) Sekunden"),
                ("Bahn", "\(d.plannedCycles) \(PursuitTexts.cycleUnit(variant, plural: d.plannedCycles != 1)), je \(PursuitTexts.seconds(d.cycleSeconds)) Sekunden"
                    + (variant == .variableSpeed ? " im Mittel" : ""))]
    }

    private func flowNote(_ c: PursuitModeConfiguration) -> String {
        if c.display != nil {
            return "Das Training läuft im Querformat. Drehe dein Gerät nach dem Start waagerecht – die 3 Sekunden Vorbereitung beginnen erst im Querformat. Kein Ton während des Trainings, am Ende ein sanfter Gong. "
                + PursuitTexts.displayNoMeasurement
        }
        return "Nach 3 Sekunden Vorbereitung läuft die Trainingszeit. " + PursuitTexts.silentNote
            + " Lass die App geöffnet; beim Sperren des iPhones pausiert die Übung. " + PursuitTexts.realWorldNoMeasurement
    }
}
#endif
