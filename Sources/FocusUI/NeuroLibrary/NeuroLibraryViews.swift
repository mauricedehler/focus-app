#if canImport(UIKit)
import SwiftUI
import FocusCore

// Neuro Library 2.0 – Step C (docs/design/NEURO_LIBRARY_AUDIT.md, reference
// docs/design/reference/neuro-library-2.0-ui-referenz.png): the Training tab. Hero with the approved artwork,
// "Weitertrainieren" from the last completed session (or a first-use entry), the four training areas, and per area its
// drills. Reads the drill catalog and the stored sessions only; opens the existing drill flows unchanged (the premium
// detail page and the adaptive LEARN · REMEMBER · TRAIN entry follow in later steps).

/// Artwork and crop of each training area (the approved motifs, docs/NEURO_LIBRARY_ASSETS.md).
extension NeuroTrainingArea {
    var artwork: NeuroArtwork {
        switch self {
        case .visual: .visualControl
        case .vestibular: .vestibularControl
        case .cognitive: .cognitiveControl
        case .sensorimotor: .sensorimotorControl
        }
    }

    /// Point of the artwork kept in view in the cards.
    var cardFocus: UnitPoint {
        switch self {
        case .visual: UnitPoint(x: 0.5, y: 0.45)
        case .vestibular: UnitPoint(x: 0.3, y: 0.42)
        case .cognitive: UnitPoint(x: 0.5, y: 0.35)
        case .sensorimotor: UnitPoint(x: 0.45, y: 0.4)
        }
    }

    /// Point of the artwork kept in view in the area header (wider frame: the profile and its motif).
    var headerFocus: UnitPoint {
        switch self {
        case .visual: UnitPoint(x: 0.55, y: 0.45)
        case .vestibular: UnitPoint(x: 0.45, y: 0.45)
        case .cognitive: UnitPoint(x: 0.45, y: 0.4)
        case .sensorimotor: UnitPoint(x: 0.55, y: 0.45)
        }
    }
}

/// Artwork shown for one drill: its own approved motif where one exists, otherwise its training area's. A new drill
/// motif is added as a `NeuroArtwork` case plus one entry in `dedicated` – every card that shows a drill picks it up.
enum NeuroLibraryArt {
    struct Motif { let artwork: NeuroArtwork; let focus: UnitPoint; var zoom: CGFloat = 1 }

    /// Drill id → its own motif (approved so far: Präzise Sakkaden).
    static let dedicated: [String: Motif] = [
        PreciseSaccades.drillId: Motif(artwork: .saccades, focus: UnitPoint(x: 0.62, y: 0.4), zoom: 1.1),
    ]

    /// Detail page hero (wide, tall frame): the drill's own motif, cropped for the full width.
    static func detailMotif(for drillId: String) -> Motif {
        if drillId == PreciseSaccades.drillId { return Motif(artwork: .saccades, focus: UnitPoint(x: 0.56, y: 0.42)) }
        if let drill = DrillCatalog.all.first(where: { $0.id == drillId }) { return motif(for: drill) }
        return Motif(artwork: .libraryHero, focus: .center)
    }

    static func motif(for drill: DrillDefinition) -> Motif {
        if let own = dedicated[drill.id] { return own }
        let area = NeuroTrainingArea.area(for: drill.category)
        return Motif(artwork: area?.artwork ?? .libraryHero, focus: area?.cardFocus ?? .center)
    }
}

/// "Weitertrainieren": where the last completed session leads now – the instructions of its mode if they were never
/// worked through, otherwise straight to the ready screen of that mode (existing `InstructionGate`). A drill without a
/// stored mode opens its introduction.
enum NeuroQuickStart {
    static func route(for session: SessionRecord, sessions: [SessionRecord]) -> AppRoute {
        let id = session.drill?.drillId ?? ""
        switch id {
        case PreciseSaccades.drillId:
            // Last used mode (may be newer than the last completed session); stage of exactly that mode.
            if let m = LastUsedMode.saccadeMode(sessions: sessions) ?? session.preciseSaccades?.modeId {
                return InstructionGate.entryRoute(.saccades(m), sessions: sessions)
            }
        case Convergence.drillId:
            return InstructionGate.entryRoute(session.nearFarFocus != nil ? .nearFar : .convergence)
        case PeripheralAttention.drillId:
            if let m = session.peripheralAttention?.modeId { return InstructionGate.entryRoute(.peripheral(m)) }
        case StroopClap.drillId:
            if let m = session.stroopClap?.modeId { return InstructionGate.entryRoute(.stroop(m)) }
            if let r = session.stroopNaming {
                return InstructionGate.entryRoute(.stroopNaming(StroopNamingSelection(variant: r.variant, movement: r.movement)))
            }
        case VORCancellation.drillId:
            if let m = session.vorCancellation?.modeId { return InstructionGate.entryRoute(.vor(m)) }
        case SmoothPursuit.drillId:
            if let v = session.smoothPursuit?.configuration.variant { return InstructionGate.entryRoute(.pursuit(v)) }
        case GazeStabilization.drillId:
            if let m = session.gazeStabilization?.modeId { return InstructionGate.entryRoute(.gaze(m)) }
        case TongueCircles.drillId:
            if let v = session.tongueCircles?.variant { return InstructionGate.entryRoute(.tongue(v)) }
        case AntiSaccades.drillId:
            if let m = session.antiSaccades?.modeId { return InstructionGate.entryRoute(.antiSaccade(m)) }
        case NeuroBallControl.drillId:
            // A version-1 variant is not offered any more: back to the variant selection.
            if let v = session.ballControl?.variant { return v.isLegacy ? .ballVariantSelection : InstructionGate.entryRoute(.ball(v)) }
        case ThumbPinkySwitch.drillId:
            if let l = session.thumbPinkySwitch?.level { return InstructionGate.entryRoute(.thumbPinky(l)) }
        default: break
        }
        return .neuroDrill(id)
    }
}

// MARK: - Library

struct NeuroLibraryView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var now = Date()

    var body: some View {
        let drills = model.drills
        let last = NeuroLibraryActivity.lastCompleted(drillIds: Set(drills.map(\.id)), sessions: model.sessions)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                NeuroLibraryHero()
                VStack(alignment: .leading, spacing: FocusSpacing.m) {
                    if let last, let drill = drills.first(where: { $0.id == last.drill?.drillId }) {
                        NeuroSectionTitle(text: "Weitertrainieren")
                        ContinueTrainingCard(drill: drill, detail: "Zuletzt: \(NeuroLibraryActivity.dayLabel(last.createdAt, now: now))",
                                             hint: "Öffnet die Vorbereitung im zuletzt trainierten Modus") {
                            router.show(NeuroQuickStart.route(for: last, sessions: model.sessions))
                        }
                    } else if let first = drills.first {
                        // First use: no completed neuro session yet – the first drill of the library, through its introduction.
                        NeuroSectionTitle(text: "Dein Einstieg")
                        ContinueTrainingCard(drill: first, detail: "Noch nicht trainiert · mit Einführung",
                                             hint: "Öffnet die Einführung") {
                            router.show(.neuroDrill(first.id))
                        }
                    }
                    NeuroSectionTitle(text: "Trainingsbereiche").padding(.top, FocusSpacing.s)
                    ForEach(NeuroTrainingArea.allCases) { area in
                        let count = area.drills(in: drills).count
                        if count > 0 {
                            NeuroAreaCard(area: area, count: count) { router.show(.neuroArea(area.rawValue)) }
                        }
                    }
                }
                .padding(.horizontal, FocusSpacing.screen)
                .padding(.bottom, FocusSpacing.xl)
            }
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .overlay(alignment: .top) { StatusBarScrollFade() }
        .referenceTimeRefresh($now)
    }
}

/// Title, subtitle and the hero artwork (brain over the mountains) reaching up behind the status bar and fading into the
/// screen at the bottom; a soft shade on the left keeps the title readable over the sky.
struct NeuroLibraryHero: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: FocusSpacing.s) {
            Text("Neuro\nLibrary").focusFont(.libraryTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Neuro Library")
                .accessibilityAddTraits(.isHeader)
            Text("Gezieltes Training für Wahrnehmung, Kontrolle und Fokus.")
                .focusFont(.heroDescription).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 196, alignment: .leading)
        }
        .padding(.horizontal, FocusSpacing.screen + 4)
        .padding(.top, FocusSpacing.l)
        .padding(.bottom, 64)
        .frame(maxWidth: .infinity, minHeight: 236, alignment: .topLeading)
        .background(alignment: .bottom) {
            ZStack {
                // Smaller than the frame (zoom 0.8) so the brain keeps the reference proportion beside the title; raised
                // (anchor 0.35) so it sits beside the title and the subtitle stays clear on narrow screens.
                NeuroArtworkView(artwork: .libraryHero, focus: UnitPoint(x: 0.82, y: 0.42), zoom: 0.8, fade: [.top, .bottom],
                                 fadeLength: 0.28, verticalAnchor: 0.35)
                LinearGradient(stops: [.init(color: FocusColor.backgroundPrimary.opacity(0.7), location: 0),
                                       .init(color: FocusColor.backgroundPrimary.opacity(0.35), location: 0.45),
                                       .init(color: .clear, location: 0.7)],
                               startPoint: .leading, endPoint: .trailing)
                // Large text runs across the artwork: a stronger shade keeps it readable.
                FocusColor.backgroundPrimary.opacity(dynamicTypeSize.isAccessibilitySize ? 0.5 : 0)
            }
            .ignoresSafeArea(edges: .top)
            .accessibilityHidden(true)
        }
    }
}

struct NeuroSectionTitle: View {
    let text: String
    var body: some View {
        Text(text).focusFont(.sectionTitle).foregroundStyle(FocusColor.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 4)
    }
}

/// Dark glass card of the library: deep surface, faint top light, hairline border.
struct NeuroGlassCard<Content: View>: View {
    var minHeight: CGFloat? = nil
    var highlighted = false
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
        content
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .background(LinearGradient(colors: [FocusColor.surfaceTop, FocusColor.surfacePrimary], startPoint: .top, endPoint: .bottom))
            .clipShape(shape)
            .overlay(shape.strokeBorder(highlighted ? FocusColor.accentPrimary.opacity(0.55) : FocusColor.hairline, lineWidth: 1))
    }
}

/// Artwork beside the text in a library card; above it at accessibility text sizes (nothing squeezed).
private struct ArtworkCardLayout<Trailing: View>: View {
    let artwork: NeuroArtwork
    let focus: UnitPoint
    var zoom: CGFloat = 1
    let artWidth: CGFloat
    @ViewBuilder var text: () -> AnyView
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                NeuroArtworkView(artwork: artwork, focus: focus, zoom: zoom, fade: [.bottom], fadeLength: 0.3)
                    .frame(height: 130)
                HStack(spacing: FocusSpacing.s) {
                    text()
                    Spacer(minLength: 0)
                    trailing
                }
                .padding(FocusSpacing.card)
            }
        } else {
            HStack(spacing: 0) {
                NeuroArtworkView(artwork: artwork, focus: focus, zoom: zoom, fade: [.trailing], fadeLength: 0.3)
                    .frame(width: artWidth)
                text().padding(.vertical, FocusSpacing.m)
                Spacer(minLength: FocusSpacing.s)
                trailing.padding(.trailing, FocusSpacing.card)
            }
        }
    }
}

/// "Weitertrainieren" / "Dein Einstieg": the drill's motif, its name, one real status line and the mint start button.
struct ContinueTrainingCard: View {
    let drill: DrillDefinition
    let detail: String
    let hint: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            NeuroGlassCard(minHeight: 100, highlighted: true) {
                let motif = NeuroLibraryArt.motif(for: drill)
                ArtworkCardLayout(artwork: motif.artwork, focus: motif.focus, zoom: motif.zoom, artWidth: 152) {
                    AnyView(VStack(alignment: .leading, spacing: 4) {
                        Text(drill.name).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(detail).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    })
                } trailing: {
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold)).foregroundStyle(FocusColor.ctaText)
                        .frame(width: 44, height: 44)
                        .background(LinearGradient(colors: [FocusColor.ctaTop, FocusColor.ctaBottom], startPoint: .top, endPoint: .bottom),
                                    in: Circle())
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(drill.name), \(detail)")
        .accessibilityHint(hint)
        .accessibilityAddTraits(.isButton)
    }
}

/// One training area: its artwork, name, what it is about and how many drills it holds.
struct NeuroAreaCard: View {
    let area: NeuroTrainingArea
    let count: Int
    let action: () -> Void

    private var countText: String { count == 1 ? "1 Übung" : "\(count) Übungen" }

    var body: some View {
        Button(action: action) {
            NeuroGlassCard(minHeight: 104) {
                ArtworkCardLayout(artwork: area.artwork, focus: area.cardFocus, artWidth: 144) {
                    AnyView(VStack(alignment: .leading, spacing: 4) {
                        Text(area.title).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(area.subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(countText).focusFont(.rowDetail).foregroundStyle(FocusColor.accentText)
                    })
                } trailing: {
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(area.title), \(area.subtitle), \(countText)")
        .accessibilityHint("Öffnet die Übungen dieses Bereichs")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Area

/// One training area: header artwork, title, and its drills in catalog order with their real last training day.
struct NeuroAreaView: View {
    let areaId: String
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var now = Date()

    var body: some View {
        if let area = NeuroTrainingArea(rawValue: areaId) {
            let drills = area.drills(in: model.drills)
            let last = NeuroLibraryActivity.lastCompletedDates(sessions: model.sessions)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(area, count: drills.count)
                    VStack(spacing: FocusSpacing.s) {
                        ForEach(drills) { drill in
                            NeuroExerciseRow(drill: drill, status: last[drill.id].map { "Zuletzt: \(NeuroLibraryActivity.dayLabel($0, now: now))" }) {
                                router.show(.neuroDrill(drill.id))
                            }
                        }
                    }
                    .padding(.horizontal, FocusSpacing.screen)
                    .padding(.bottom, FocusSpacing.xl)
                }
            }
            .scrollIndicators(.hidden)
            // The header artwork reaches up behind the status and navigation bar (back button over the image).
            .ignoresSafeArea(edges: .top)
            .background(FocusColor.backgroundPrimary.ignoresSafeArea())
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
            .referenceTimeRefresh($now)
        } else {
            UnavailableDrillView(drillId: areaId)
        }
    }

    private func header(_ area: NeuroTrainingArea, count: Int) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            Text(area.title).focusFont(.libraryTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(area.subtitle).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(count == 1 ? "1 Übung" : "\(count) Übungen").focusFont(.rowDetail).foregroundStyle(FocusColor.accentText)
        }
        .padding(.horizontal, FocusSpacing.screen + 4)
        .padding(.top, 230)
        .padding(.bottom, FocusSpacing.l)
        .frame(maxWidth: .infinity, alignment: .bottomLeading)
        .background(alignment: .bottom) {
            ZStack {
                NeuroArtworkView(artwork: area.artwork, focus: area.headerFocus, fade: [.bottom], fadeLength: 0.4)
                // Top: calm behind the back button; bottom: the title stays readable over the artwork.
                LinearGradient(stops: [.init(color: FocusColor.backgroundPrimary.opacity(0.45), location: 0),
                                       .init(color: .clear, location: 0.3), .init(color: .clear, location: 0.55),
                                       .init(color: FocusColor.backgroundPrimary.opacity(0.55), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
        }
    }
}

/// One drill of an area: its FOCUS symbol, category, name, time frame, modes and equipment, and the real last training
/// day (or "Noch nicht trainiert").
struct NeuroExerciseRow: View {
    let drill: DrillDefinition
    let status: String?
    let action: () -> Void

    /// Time frame, modes and equipment in one line that wraps instead of being cut off.
    private var meta: String {
        var parts = ["\(Int(drill.nominalDurationSeconds)) s"]
        if let modes = drill.modeCount { parts.append(modes == 1 ? "1 Modus" : "\(modes) Modi") }
        if let equipment = drill.equipment { parts.append(equipment) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        Button(action: action) {
            NeuroGlassCard(minHeight: 84) {
                HStack(spacing: FocusSpacing.m) {
                    DrillTile(symbol: "scope", custom: FocusSymbol.forDrill(drill.id))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(drill.category.shortDisplayName).focusFont(.rowDetail).foregroundStyle(FocusColor.sageGreen)
                        Text(drill.name).focusFont(.rowTitle).foregroundStyle(FocusColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(meta).focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(status ?? "Noch nicht trainiert").focusFont(.rowDetail)
                            .foregroundStyle(status == nil ? FocusColor.textMuted : FocusColor.accentText)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                }
                .padding(FocusSpacing.card)
            }
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Öffnet die Einführung")
    }
}
#endif
