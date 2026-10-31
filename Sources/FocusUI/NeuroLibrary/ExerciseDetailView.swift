#if canImport(UIKit)
import SwiftUI
import FocusCore

// Neuro Library 2.0, Step D: the premium exercise detail page (reference screen 2). Generic: the content is the drill's
// `ExerciseProfile`, the motif comes from `NeuroLibraryArt`, the actions from `ExerciseActions`. Start, instructions and
// history open the drill's existing, unchanged flows; the adaptive LEARN · REMEMBER · TRAIN entry replaces the start
// route in Step E.

/// Where the actions of a detail page lead (existing routes only).
enum ExerciseActions {
    /// "Training starten": with a known last mode straight through the adaptive entry of that mode (LEARN →
    /// instructions, REMEMBER → reminder, TRAIN → ready screen); without one the mode selection (whose cards use the
    /// same entry).
    static func startRoute(drillId: String, sessions: [SessionRecord]) -> AppRoute {
        switch drillId {
        case PreciseSaccades.drillId:
            guard let mode = LastUsedMode.saccadeMode(sessions: sessions) else { return .saccadeModeSelection }
            return InstructionGate.entryRoute(.saccades(mode), sessions: sessions)
        default:
            return .neuroDrill(drillId)
        }
    }

    /// "Anleitung": the complete instructions of the last used mode (display mode if none), voluntarily.
    static func instructionsRoute(drillId: String, sessions: [SessionRecord]) -> AppRoute {
        switch drillId {
        case PreciseSaccades.drillId:
            return InstructionGate.instructionsRoute(.saccades(LastUsedMode.saccadeMode(sessions: sessions) ?? .display))
        default:
            return .neuroDrill(drillId)
        }
    }
}

struct ExerciseDetailView: View {
    let profile: ExerciseProfile
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let motif = NeuroLibraryArt.detailMotif(for: profile.drillId)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero(motif)
                VStack(alignment: .leading, spacing: FocusSpacing.l) {
                    ExerciseFactRow(facts: profile.facts)
                    ExerciseWhyCard(text: profile.why)
                    Text(profile.measurementNote).focusFont(.rowDetail).foregroundStyle(FocusColor.textMuted)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                    if dynamicTypeSize.isAccessibilitySize { secondaryActions }
                }
                .padding(.horizontal, FocusSpacing.screen)
                .padding(.bottom, FocusSpacing.l)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The motif fills the top of the screen (behind the status bar and back button) and fades into the page; title and
    /// subtitle sit on its lower, darkened part.
    private func hero(_ motif: NeuroLibraryArt.Motif) -> some View {
        VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            Text(profile.title).focusFont(.libraryTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(profile.subtitle).focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, FocusSpacing.screen + 4)
        .padding(.top, dynamicTypeSize.isAccessibilitySize ? 220 : 300)
        .padding(.bottom, FocusSpacing.l)
        .frame(maxWidth: .infinity, alignment: .bottomLeading)
        .background(alignment: .bottom) {
            ZStack {
                // zoom 0.78: the whole profile with both gaze targets, not only the eye (reference proportion).
                NeuroArtworkView(artwork: motif.artwork, focus: motif.focus, zoom: 0.78, fade: [.bottom], fadeLength: 0.3,
                                 verticalAnchor: 0.2)
                LinearGradient(stops: [.init(color: FocusColor.backgroundPrimary.opacity(0.4), location: 0),
                                       .init(color: .clear, location: 0.25), .init(color: .clear, location: 0.55),
                                       .init(color: FocusColor.backgroundPrimary.opacity(0.6), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
        }
    }

    /// Start always visible above the home indicator, instructions and history beside it. At AX sizes only the start stays
    /// fixed; instructions and history move to the end of the page (stacked), so the content keeps room to scroll.
    private var actions: some View {
        StickyActionBar {
            Button("Training starten") { router.show(ExerciseActions.startRoute(drillId: profile.drillId, sessions: model.sessions)) }
                .buttonStyle(PrimaryButtonStyle())
            if !dynamicTypeSize.isAccessibilitySize { secondaryActions }
        }
    }

    private var secondaryActions: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: FocusSpacing.s)) : AnyLayout(HStackLayout(spacing: FocusSpacing.s))
        return layout {
                Button {
                    router.show(ExerciseActions.instructionsRoute(drillId: profile.drillId, sessions: model.sessions))
                } label: { Label("Anleitung", systemImage: "book") }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityHint("Öffnet die vollständige Anleitung")
                Button { router.show(.neuroDrillHistory(profile.drillId)) } label: { Label("Verlauf", systemImage: "chart.bar") }
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityHint("Zeigt deine bisherigen Trainings dieser Übung")
        }
    }
}

/// Goal, system and duration: three columns, each with a small icon; stacked rows at large text sizes.
struct ExerciseFactRow: View {
    let facts: [ExerciseProfile.Fact]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize >= .xxLarge
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.m))
                             : AnyLayout(HStackLayout(alignment: .top, spacing: FocusSpacing.s))
        layout {
            ForEach(facts, id: \.label) { fact in
                VStack(alignment: stacked ? .leading : .center, spacing: 6) {
                    Image(systemName: fact.symbol).font(.system(size: 20, weight: .light)).foregroundStyle(FocusColor.accentText)
                        .frame(width: 40, height: 40)
                        .background(FocusColor.iconDisc, in: Circle())
                        .overlay(Circle().strokeBorder(FocusColor.hairline, lineWidth: 1))
                        .accessibilityHidden(true)
                    Text(fact.label).focusFont(.eyebrow).foregroundStyle(FocusColor.textPrimary)
                    Text(fact.value).focusFont(.rowDetail).foregroundStyle(FocusColor.textSecondary)
                        .multilineTextAlignment(stacked ? .leading : .center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: stacked ? .leading : .center)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, FocusSpacing.xs)
    }
}

/// "Warum ist das wichtig?": a small crop of the library's neuro motif beside the explanation.
struct ExerciseWhyCard: View {
    let text: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NeuroGlassCard {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.m))
                : AnyLayout(HStackLayout(alignment: .top, spacing: FocusSpacing.m))
            layout {
                NeuroArtworkView(artwork: .libraryHero, focus: UnitPoint(x: 0.79, y: 0.32), zoom: 1.7)
                    .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: FocusSpacing.xs) {
                    Text("Warum ist das wichtig?").focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(text).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(FocusSpacing.card)
        }
    }
}
#endif
