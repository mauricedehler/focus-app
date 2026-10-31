#if canImport(UIKit)
import SwiftUI
import FocusCore

// Neuro Library 2.0, Step E4: REMEMBER – the short reminder between the entry and the ready screen, shown while the
// required instructions are done and fewer than two valid sessions of this drill × mode exist (AdaptiveEntry).
// Generic: content = the profile's approved reminder points of the mode. It only ever continues to the ready screen
// (whose complete safety notice stays unchanged) or opens the full instructions – it never starts a training.

struct ExerciseRememberView: View {
    let profile: ExerciseProfile
    let flow: InstructionGate.Flow
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let points = profile.reminder(mode: InstructionGate.modeKey(flow)) ?? []
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                        RememberPointCard(number: index + 1, point: point)
                    }
                    if dynamicTypeSize.isAccessibilitySize { instructionsButton.padding(.top, FocusSpacing.s) }
                }
                .padding(.horizontal, FocusSpacing.screen)
                .padding(.bottom, FocusSpacing.l)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        // The bar is a safe-area inset: the content (and the safety card) scrolls fully above it, never beneath it.
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The approved saccade motif behind title and subtitle, fading into the page.
    private var hero: some View {
        let motif = NeuroLibraryArt.detailMotif(for: profile.drillId)
        return VStack(alignment: .leading, spacing: FocusSpacing.xs) {
            Text(modeName).focusFont(.eyebrow).foregroundStyle(FocusColor.sageGreen)
            Text(profile.title).focusFont(.libraryTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Das Wichtigste – kurz erinnert.").focusFont(.body).foregroundStyle(FocusColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, FocusSpacing.screen + 4)
        // Compact hero (E4 polish): the three cards incl. the full safety card fit on an iPhone 18 Pro at the default
        // text size; larger text scrolls.
        .padding(.top, dynamicTypeSize.isAccessibilitySize ? 150 : 128)
        .padding(.bottom, FocusSpacing.m)
        .frame(maxWidth: .infinity, alignment: .bottomLeading)
        .background(alignment: .bottom) {
            ZStack {
                NeuroArtworkView(artwork: motif.artwork, focus: motif.focus, zoom: 0.78, fade: [.bottom], fadeLength: 0.35,
                                 verticalAnchor: 0.15)
                LinearGradient(stops: [.init(color: FocusColor.backgroundPrimary.opacity(0.4), location: 0),
                                       .init(color: .clear, location: 0.25), .init(color: .clear, location: 0.5),
                                       .init(color: FocusColor.backgroundPrimary.opacity(0.65), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                // Large text runs across the artwork: a stronger shade keeps it readable.
                FocusColor.backgroundPrimary.opacity(dynamicTypeSize.isAccessibilitySize ? 0.55 : 0)
            }
            .accessibilityHidden(true)
        }
    }

    private var modeName: String {
        if case .saccades(let mode) = flow { return mode.displayName }
        return ""
    }

    private var actions: some View {
        StickyActionBar {
            // Replaces the reminder: back from the ready screen leads to where the user came from, not to REMEMBER again.
            Button("Weiter zu READY") { AdaptiveNavigation.replaceTop(with: InstructionGate.readyRoute(flow), router: router) }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityHint("Öffnet den Startbildschirm mit allen Sicherheitshinweisen")
            if !dynamicTypeSize.isAccessibilitySize { instructionsButton }
        }
    }

    /// The complete instructions of this mode, voluntarily (skippable there, since they were completed before).
    private var instructionsButton: some View {
        Button { router.show(InstructionGate.instructionsRoute(flow)) } label: {
            Label("Vollständige Anleitung ansehen", systemImage: "book")
        }
        .buttonStyle(SecondaryButtonStyle())
        .accessibilityHint("Öffnet alle Schritte der Anleitung")
    }
}

/// One numbered point: a glass card with the number in a ring, the label and the approved text. The safety point
/// carries the warm safety tone of the ready screen's safety card (`FocusColor.warning`; Warm Gold stays reserved for
/// milestones) on ring, label and hairline, plus the shield symbol – so it reads apart without colour alone.
struct RememberPointCard: View {
    let number: Int
    let point: ExerciseProfile.ReminderPoint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Display only: "50–60 cm" never breaks at the dash (word joiners around a dash between digits); the approved
    /// text itself stays unchanged.
    static func keepingRangesTogether(_ text: String) -> String {
        text.replacingOccurrences(of: #"(\d)–(\d)"#, with: "$1\u{2060}–\u{2060}$2", options: .regularExpression)
    }

    private var accent: Color { point.isSafety ? FocusColor.warning : FocusColor.accentText }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FocusSpacing.s))
            : AnyLayout(HStackLayout(alignment: .top, spacing: FocusSpacing.m))
        layout {
            Text(String(format: "%02d", number)).font(.system(size: 15, weight: .semibold).monospacedDigit())
                .foregroundStyle(accent)
                .frame(width: 44, height: 44)
                .background(FocusColor.iconDisc, in: Circle())
                .overlay(Circle().strokeBorder(accent.opacity(0.55), lineWidth: 1))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    if point.isSafety {
                        Image(systemName: "exclamationmark.shield").font(.system(size: 14, weight: .medium)).accessibilityHidden(true)
                    }
                    Text(point.label.uppercased()).focusFont(.cardLabel)
                }
                .foregroundStyle(accent)
                Text(Self.keepingRangesTogether(point.text)).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, FocusSpacing.card)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [FocusColor.surfaceTop, FocusColor.surfacePrimary], startPoint: .top, endPoint: .bottom))
        .clipShape(shape)
        .overlay(shape.strokeBorder(point.isSafety ? FocusColor.warning.opacity(0.4) : FocusColor.hairline, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(number). \(point.label): \(point.text)")
    }
}
#endif
