#if canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Home Final, Stage 2 (approved 01.11.2026): the structure of the new Home and its first two components – header
// and Today's Focus – rebuilt from the binding reference (DesignReferences/FOCUS_HOME_FINAL.jpeg,
// docs/design/HOME_ROUTINEN_FINAL_SPEC.md §1). Widths, margins, radii and positions follow the reference 1 : 1 (402 pt);
// type and heights use the common Calm Glass factor ≈ 1.2, absorbed by the taller device (spec §0).
// Isolated: the production Home does not use these views yet; the DEBUG preview shows them (`FOCUS_QC_PATH=glass:stage2`).

/// Layout values of the new Home, measured in the reference (px / 2.341 = pt) and scaled where noted.
enum HomeFinalMetrics {
    /// Side margin of every card (reference 40 px).
    static let margin: CGFloat = 17
    /// The 44 pt wordmark row starts this far above the safe-area top, so its centre sits ≈ 3 pt below it (reference: the
    /// wordmark 34 pt under the clock).
    static let headerLift: CGFloat = 16
    /// Wordmark row → greeting (reference: cap height 20 pt under the wordmark centre).
    static let greetingGap: CGFloat = 0
    /// Greeting → Today's Focus (the landscape shows between them; reference 52 pt incl. descenders).
    static let focusGap: CGFloat = 36
    /// Today's Focus → area cards (the reference's carousel dots are dropped).
    static let areasGap: CGFloat = 14
    /// Area cards → routine card.
    static let routineGap: CGFloat = 12
    /// Routine card → "Deine Woche".
    static let weekGap: CGFloat = 24
    /// Share of the screen height covered by the landscape photo before it has faded into the page tone.
    static let backdropShare: CGFloat = 0.52
    /// Readability layer over the photo (page tone): strongest under status bar and header, gone at mid-photo. The final
    /// asset is tuned against it; Increase Contrast doubles it.
    static let scrimTop: Double = 0.45
    static let scrimHeader: Double = 0.22
}

// MARK: Backdrop

/// The Home landscape (asset 1, spec §3) over the Home page tone. The photo is a slot: until the approved file is bundled
/// as `home-landscape`, DEBUG builds show a clearly labelled placeholder – never a substitute image or a designed gradient.
struct HomeFinalBackdrop: View {
    static let assetName = "home-landscape"
    @Environment(\.colorSchemeContrast) private var contrast

    /// The bundled photo; DEBUG only: `FOCUS_QC_HOME_IMAGE=<file path>` previews a candidate from disk without bundling it.
    static var image: UIImage? {
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["FOCUS_QC_HOME_IMAGE"], let candidate = UIImage(contentsOfFile: path) {
            return candidate
        }
        #endif
        return UIImage(named: assetName, in: .module, with: nil)
    }

    var body: some View {
        GeometryReader { proxy in
            let photoHeight = proxy.size.height * HomeFinalMetrics.backdropShare
            ZStack(alignment: .top) {
                LinearGradient(colors: [FocusColor.homePageTop, FocusColor.homePageBottom], startPoint: .top, endPoint: .bottom)
                if let image = Self.image {
                    // Filled from the top, centred horizontally (peak ≈ 57 %, sun ≈ 80 % of the width); the lower part
                    // fades into the page tone.
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: proxy.size.width, height: photoHeight, alignment: .top)
                        .clipped()
                        .mask(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.6),
                                                     .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    // Readability: status bar, wordmark and greeting stay legible over a bright sky.
                    let k = contrast == .increased ? 2.0 : 1.0
                    LinearGradient(stops: [.init(color: FocusColor.homePageTop.opacity(min(HomeFinalMetrics.scrimTop * k, 0.9)), location: 0),
                                           .init(color: FocusColor.homePageTop.opacity(min(HomeFinalMetrics.scrimHeader * k, 0.6)), location: 0.32),
                                           .init(color: .clear, location: 0.6)], startPoint: .top, endPoint: .bottom)
                        .frame(height: photoHeight)
                } else {
                    #if DEBUG
                    MissingAssetPlaceholder().frame(height: photoHeight)
                    #endif
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#if DEBUG
/// Marks the place of a missing photo with a faint hatch – visibly not a design (the preview names the missing asset).
struct MissingAssetPlaceholder: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            for x in stride(from: -size.height, through: size.width, by: 22) {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
            }
            context.stroke(path, with: .color(.white.opacity(0.05)), lineWidth: 1)
        }
    }
}
#endif

// MARK: Scaffold

/// The page of the new Home: the backdrop behind a scrolling column with the reference margins; the first row starts
/// just under the status bar (spec §1 Header).
struct HomeFinalScaffold<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { content }
                    .padding(.horizontal, HomeFinalMetrics.margin)
                    .padding(.top, max(proxy.safeAreaInsets.top - HomeFinalMetrics.headerLift, FocusSpacing.xs))
                    .padding(.bottom, FocusSpacing.l)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
        }
        .background { HomeFinalBackdrop() }
    }
}

// MARK: Header

/// Wordmark "F O C U S" with the fine mint line, the glass profile button on the right, the greeting below in one or two
/// lines (`HomeGreeting.lines`: with an optional name, A2).
struct HomeFinalHeader: View {
    let greeting: [String]
    let onProfile: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: HomeFinalMetrics.greetingGap) {
            HStack(alignment: .center, spacing: FocusSpacing.s) {
                HStack(spacing: 14) {
                    Text("FOCUS").focusFont(.glassWordmark).foregroundStyle(FocusColor.textPrimary)
                    Capsule().fill(LinearGradient(colors: [FocusColor.accentBright, FocusColor.accentBright.opacity(0)],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: 73, height: 2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Focus")
                Spacer(minLength: 0)
                CalmGlassIconButton(systemImage: "person", accessibilityLabel: "Profil", diameter: 42, action: onProfile)
            }
            .frame(minHeight: 44)
            .padding(.leading, 9)                                 // wordmark at x 26 pt like the reference
            // Tight leading like the reference (line pitch ≈ 0.94 × the font size instead of the system's ≈ 1.19 ×).
            VStack(alignment: .leading, spacing: -0.25 * FocusFont.glassGreeting.pointSize(for: dynamicTypeSize)) {
                ForEach(Array(greeting.enumerated()), id: \.offset) { _, line in
                    Text(line).focusFont(.glassGreeting).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, 9)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(greeting.joined(separator: " "))
            .accessibilityAddTraits(.isHeader)
        }
    }
}

// MARK: Today's Focus

/// The Today's Focus glass card (spec §1): the brain on the left, a fine divider, eyebrow, the real drill title and the
/// real duration with its section, the mint play button on the right. The start action is the caller's – in production
/// the adaptive entry of the drill (LEARN / REMEMBER / TRAIN via `ExerciseActions.startRoute`), never a direct session.
/// When the title's longest word would not fit its column, or at accessibility sizes, the brain moves above the text.
struct TodaysFocusGlassCard: View {
    let title: String
    /// Full drill name for VoiceOver.
    let spokenName: String
    let durationSeconds: Int
    /// "Neuro Training".
    let section: String
    let onStart: () -> Void
    @State private var cardWidth: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Fixed parts of the row: leading inset 12, brain 84, divider 0.75 + 2 × 14, gap ≥ 8, play 44, trailing inset 16.
    static let fixedRowWidth: CGFloat = 12 + 84 + 28.75 + 8 + 44 + 16

    var body: some View {
        let column = cardWidth - Self.fixedRowWidth
        let fits = cardWidth == 0 || FocusFont.glassHeroTitle.longestWordWidth(title, dynamicTypeSize: dynamicTypeSize) <= column
        let stacked = dynamicTypeSize.isAccessibilitySize || !fits
        CalmGlassCard(level: .hero, padding: 0) {
            if stacked {
                VStack(alignment: .leading, spacing: FocusSpacing.s) {
                    brain(size: 72)
                    text
                    play
                }
                .padding(FocusSpacing.m)
            } else {
                HStack(spacing: 0) {
                    brain(size: 84)
                    Rectangle().fill(Color.white.opacity(0.14)).frame(width: 0.75, height: 70)
                        .padding(.horizontal, 14).accessibilityHidden(true)
                    text
                    Spacer(minLength: 8)
                    play
                }
                .padding(.leading, 12).padding(.trailing, 16).padding(.vertical, 14)
            }
        }
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { cardWidth = $0 }
    }

    /// The approved A1 rendering (asset 5: the reference shows a network-style brain – style decision pending).
    private func brain(size: CGFloat) -> some View {
        Group {
            if let image = NeuroAsset.homeHero { Image(uiImage: image).resizable().scaledToFit() } else { Color.clear }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("DEIN TAGESFOKUS").focusFont(.glassEyebrow).foregroundStyle(FocusColor.accentText.opacity(0.9))
            Text(title).focusFont(.glassHeroTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "clock").font(.system(size: 13, weight: .regular)).accessibilityHidden(true)
                Text("\(FocusDurationLabel.short(seconds: durationSeconds))  ·  \(section)")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .focusFont(.glassMeta).foregroundStyle(FocusColor.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dein Tagesfokus: \(spokenName), \(FocusDurationLabel.spoken(seconds: durationSeconds)), \(section)")
    }

    private var play: some View {
        CalmGlassPlayButton(accessibilityLabel: "\(spokenName) starten", diameter: 42,
                            accessibilityHint: "Öffnet die Anleitung oder den Startbildschirm der Übung", action: onStart)
    }
}
#endif
