#if canImport(UIKit)
import SwiftUI
import FocusCore

// Home V5 – Today's Focus. Composition of the V5 reference hero: text column on the left, the neuro visual on the
// right bleeding into the card and fading out towards the text, the start button across the full width. Material:
// dark surface with a soft green light from the top left, hairline rim; no drop shadow, no glow. Uses the drill's line
// art until the reviewed 3D asset exists (slot: `NeuroAsset.image(visual, "-hero")`, docs/design/FOCUS_V5_ASSETS.md),
// and only stored data. Grows with Dynamic Type; at accessibility sizes the visual moves above the text.

/// Status of the suggested drill, from stored sessions only: "Neu für dich" strictly when the drill was never
/// completed, otherwise when it was last completed. No other personalised statement.
enum TodaysFocusStatus: Equatable {
    case new
    case lastCompleted(Date)

    init(drillId: String, sessions: [SessionRecord]) {
        let last = sessions.filter { $0.phase == .completed && $0.drill?.drillId == drillId }.map(\.createdAt).max()
        self = last.map { .lastCompleted($0) } ?? .new
    }

    var text: String {
        switch self {
        case .new: "Neu für dich"
        case .lastCompleted(let date): "Zuletzt " + date.formatted(.relative(presentation: .named))
        }
    }
}

/// Hero card: the most prominent element on Home without dominating it.
struct TodaysFocusCard: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let drill: DrillDefinition

    /// Height of the visual area (right half of the card; a band above the text at accessibility sizes).
    static let stageHeight: CGFloat = 150
    /// Width the text column leaves to the visual on the right (the visual fades out underneath the text).
    static let visualReserve: CGFloat = 128

    private var status: TodaysFocusStatus { TodaysFocusStatus(drillId: drill.id, sessions: model.sessions) }
    private var stacked: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: FocusSpacing.xs) {
                SectionLabel(text: "Heute im Fokus", color: FocusColor.accentText)
                Spacer(minLength: FocusSpacing.xs)
                optionsMenu
            }
            if stacked { Color.clear.frame(height: Self.stageHeight * 0.75) }
            VStack(alignment: .leading, spacing: 6) {
                Text(drill.name).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text(drill.category.shortDisplayName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                TodaysFocusMeta(drill: drill).padding(.top, 2)
                TodaysFocusStatusLine(status: status).padding(.top, 2)
            }
            .padding(.top, stacked ? FocusSpacing.xs : 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, stacked ? 0 : Self.visualReserve)
            Button("Training starten") { router.show(.neuroDrill(drill.id)) }
                .buttonStyle(HeroPrimaryButtonStyle())
                .padding(.top, FocusSpacing.m)
        }
        .padding(.horizontal, FocusSpacing.card).padding(.top, 12).padding(.bottom, FocusSpacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) {
            TodaysFocusSurface(visual: drill.neuroVisual ?? .brain, stageHeight: Self.stageHeight, stacked: stacked)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous))
        .overlay(TodaysFocusRim())
        .drillZoomSource(drill.id, cornerRadius: FocusRadius.hero)
        .accessibilityElement(children: .contain)
        #if DEBUG
        // QC: the rendered height, so it can be checked on every device (unified log only).
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { NSLog("QC hero final height %.1f", $0) }
        #endif
    }

    private var optionsMenu: some View {
        Menu {
            Button("Verlauf dieses Drills") { router.show(.neuroDrillHistory(drill.id)) }
            Button("Alle Trainings") { router.selectedTab = .training }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: FocusIconSize.small, weight: .semibold))
                .foregroundStyle(FocusColor.textSecondary)
                .frame(width: 30, height: 30)
                .background(FocusColor.backgroundPrimary.opacity(0.45), in: Circle())
                .overlay(Circle().strokeBorder(FocusColor.hairline, lineWidth: 1))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel("Optionen")
        .padding(.trailing, -10)
    }
}

/// One continuous surface: dark base, a soft key light from the top left, the visual on the right (rendered asset or
/// the drill's line art with a faint echo for depth), faded out towards the text and towards the button. Nothing is
/// highlighted as "active", no glow.
private struct TodaysFocusSurface: View {
    let visual: NeuroVisual
    let stageHeight: CGFloat
    let stacked: Bool

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            // Centre of the visual: right part of the card (side by side) or the band below the label (stacked).
            let center = stacked ? CGPoint(x: w * 0.5, y: 44 + stageHeight * 0.38)
                                 : CGPoint(x: w * 0.8, y: 14 + stageHeight * 0.5)
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [FocusColor.heroTop, FocusColor.heroMiddle, FocusColor.heroBase],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.10), .clear], center: UnitPoint(x: 0.05, y: 0),
                               startRadius: 0, endRadius: w * 0.8)
                RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.13), .clear],
                               center: UnitPoint(x: center.x / max(w, 1), y: center.y / max(g.size.height, 1)),
                               startRadius: 0, endRadius: stageHeight * 0.95)
                if let hero = NeuroAsset.homeHero {
                    // A1: the anatomical rendering sits right-aligned, slightly cut by the card edge, and fades into
                    // the surface towards the text and the button – no frame, no separate stage.
                    homeHero(hero, width: w, height: g.size.height)
                } else {
                Group {
                    if let asset = NeuroAsset.image(visual, "-hero") {
                        // Asset slot (docs/design/FOCUS_V5_ASSETS.md, A1/A3): a reviewed rendering replaces the line art.
                        Image(uiImage: asset).resizable().interpolation(.high).scaledToFit()
                            .frame(height: stageHeight * 1.15)
                            .position(center)
                    } else {
                        NeuroIllustration(visual: visual, tint: FocusColor.accentPrimary.opacity(0.09))
                            .frame(height: stageHeight * 1.2)
                            .position(x: center.x + 18, y: center.y + 6)
                        NeuroIllustration(visual: visual)
                            .frame(height: stageHeight * 0.8)
                            .position(center)
                    }
                }
                // Fade towards the text column (left) and towards the button (bottom); stacked: only towards the text.
                .mask {
                    if stacked {
                        LinearGradient(stops: [.init(color: .white, location: 0.55), .init(color: .clear, location: 0.95)],
                                       startPoint: .top, endPoint: UnitPoint(x: 0.5, y: (44 + stageHeight) / max(g.size.height, 1)))
                    } else {
                        LinearGradient(stops: [.init(color: .clear, location: 0.5), .init(color: .white, location: 0.74)],
                                       startPoint: .leading, endPoint: .trailing)
                            .mask(LinearGradient(stops: [.init(color: .white, location: 0.5),
                                                         .init(color: .clear, location: min(0.95, (24 + stageHeight) / max(g.size.height, 1)))],
                                                 startPoint: .top, endPoint: .bottom))
                    }
                }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// A1 composition: square rendering (600 × 600 px @3x), object right-aligned with ~8 % bleed over the card edge.
    /// Side by side it fills the upper right of the card; stacked (accessibility sizes) it sits centred in the band.
    @ViewBuilder private func homeHero(_ image: UIImage, width w: CGFloat, height h: CGFloat) -> some View {
        let side = stacked ? min(stageHeight * 1.05, w * 0.6) : min(max(w * 0.56, 190), 236)
        let center = stacked ? CGPoint(x: w * 0.5, y: 40 + side * 0.48)
                             : CGPoint(x: w - side * 0.42, y: 8 + side * 0.5)
        Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
            .frame(width: side, height: side)
            .position(center)
            .mask {
                if stacked {
                    RadialGradient(colors: [.white, .white, .clear], center: UnitPoint(x: 0.5, y: (40 + side * 0.48) / max(h, 1)),
                                   startRadius: 0, endRadius: side * 0.62)
                } else {
                    // Towards the text column (left), the top edge and the button (bottom): even a rendering
                    // without a perfect alpha edge never shows a rectangle.
                    LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: .white, location: 0.7)],
                                   startPoint: .leading, endPoint: .trailing)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0),
                                                     .init(color: .white, location: 0.14),
                                                     .init(color: .white, location: 0.42),
                                                     .init(color: .clear, location: min(0.98, (8 + side) / max(h, 1)))],
                                             startPoint: .top, endPoint: .bottom))
                }
            }
            // Outside the mask, so it blends with the card itself: dark background pixels of the rendering never
            // darken the surface – no visible image box even without a perfect alpha edge.
            .blendMode(.lighten)
    }
}

/// Hairline rim, brighter at the top edge like light catching the card.
private struct TodaysFocusRim: View {
    var body: some View {
        RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.13), FocusColor.sageGreen.opacity(0.16), Color.white.opacity(0.05)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 1)
    }
}

/// Quiet status line: the fixation mark and when the drill was last completed (or "Neu für dich" in green).
private struct TodaysFocusStatusLine: View {
    let status: TodaysFocusStatus
    var body: some View {
        let isNew = status == .new
        HStack(spacing: 6) {
            FixationMark(size: .small, color: isNew ? FocusColor.accentPrimary : FocusColor.textMuted)
            Text(status.text).focusFont(.statLabel).foregroundStyle(isNew ? FocusColor.accentText : FocusColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Duration, modes and equipment as one quiet line of facts; on one line when it fits, otherwise wrapping.
struct TodaysFocusMeta: View {
    let drill: DrillDefinition

    private var facts: String {
        var items = ["\(Int(drill.nominalDurationSeconds)) s"]
        if let modes = drill.modeCount { items.append(modes == 1 ? "1 Modus" : "\(modes) Modi") }
        if let equipment = drill.equipment { items.append(equipment) }
        return items.joined(separator: " · ")
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(facts).fixedSize()
            Text(facts).fixedSize(horizontal: false, vertical: true)
        }
        .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
    }
}

/// Prominent start (V5): 52 pt, brand gradient, sentence case, a faint inner top highlight, 120 ms press.
struct HeroPrimaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: FocusSpacing.xs) {
            configuration.label
            Image(systemName: "arrow.right").font(.system(size: FocusIconSize.regular, weight: .semibold))
        }
        .focusFont(.button)
        .foregroundStyle(FocusColor.textOnAccent)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(FocusColor.primaryGradient, in: Capsule())
        .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.32), .clear], startPoint: .top, endPoint: .center),
                                        lineWidth: 1))
        .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
        .opacity(configuration.isPressed ? 0.9 : 1)
        .animation(FocusMotion.resolved(FocusMotion.press, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}
#endif
