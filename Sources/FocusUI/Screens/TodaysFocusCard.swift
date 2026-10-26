#if canImport(UIKit)
import SwiftUI
import FocusCore

// Home V4 – Today's Focus (approved: variant "Balanced Neuro" as the base, with the lighting, spatial composition and
// surface treatment of "Immersive Performance"). About 305 pt at the default text size; grows with Dynamic Type and
// never clips. Uses the anatomical line art (no rendered assets yet), brand tokens and only stored data.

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
    let drill: DrillDefinition

    /// Height of the lit stage at the top; the light continues into the text area (one continuous surface).
    static let stageHeight: CGFloat = 121

    private var status: TodaysFocusStatus { TodaysFocusStatus(drillId: drill.id, sessions: model.sessions) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                Color.clear.frame(height: Self.stageHeight)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        SectionLabel(text: "Heute im Fokus", color: FocusColor.sageGreen)
                        TodaysFocusStatusChip(status: status)
                    }
                    Spacer(minLength: FocusSpacing.s)
                    optionsMenu
                }
                .padding(.leading, FocusSpacing.card).padding(.top, 14)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(drill.name).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text(drill.category.shortDisplayName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                TodaysFocusMeta(drill: drill).padding(.top, 4)
                Button("Training starten") { router.show(.neuroDrill(drill.id)) }
                    .buttonStyle(HeroPrimaryButtonStyle())
                    .padding(.top, 10)
            }
            .padding(.horizontal, FocusSpacing.card).padding(.top, 10).padding(.bottom, FocusSpacing.card)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) {
            TodaysFocusSurface(visual: drill.neuroVisual ?? .brain, stageHeight: Self.stageHeight)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous))
        .overlay(TodaysFocusRim())
        .drillZoomSource(drill.id, cornerRadius: FocusRadius.hero)
        .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
        .accessibilityElement(children: .contain)
        #if DEBUG
        // QC: the rendered height, so the target (≈ 305 pt) can be checked on every device (unified log only).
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
                .frame(width: 32, height: 32)
                .background(.ultraThinMaterial.opacity(0.6), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel("Optionen")
        .padding(.trailing, 6)
    }
}

/// One continuous surface: deep green base, key light from the top left, a second soft light on the drawing, the
/// drawing in three depth layers (faint echo, fading measurement grid with a horizon, crisp line art with a contact
/// shadow) and a vignette towards the text. No glow on the drawing itself, nothing highlighted as "active".
private struct TodaysFocusSurface: View {
    let visual: NeuroVisual
    let stageHeight: CGFloat
    private let focus = UnitPoint(x: 0.72, y: 0.5)

    var body: some View {
        GeometryReader { g in
            let center = CGPoint(x: g.size.width * focus.x, y: stageHeight * focus.y + 6)
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [FocusColor.heroTop, FocusColor.heroMiddle, FocusColor.heroBase],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.11), .clear], center: UnitPoint(x: 0.12, y: 0),
                               startRadius: 0, endRadius: g.size.width * 0.85)
                RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.17), .clear],
                               center: UnitPoint(x: focus.x, y: center.y / max(g.size.height, 1)),
                               startRadius: 0, endRadius: stageHeight * 1.15)
                if let asset = NeuroAsset.image(visual, "-hero") {
                    // Asset slot (docs/neuro-hero-assets.md): a reviewed rendering replaces the line-art composition.
                    Image(uiImage: asset).resizable().interpolation(.high).scaledToFill()
                        .frame(width: g.size.width, height: stageHeight * 1.25).clipped()
                } else {
                    lineArtComposition(center: center, width: g.size.width)
                }
                // Vignette: the text area stays calm and readable.
                LinearGradient(stops: [.init(color: .clear, location: 0),
                                       .init(color: .clear, location: stageHeight / max(g.size.height, 1) * 0.75),
                                       .init(color: FocusColor.heroBase.opacity(0.85), location: min(1, stageHeight / max(g.size.height, 1) * 1.25)),
                                       .init(color: FocusColor.heroBase, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func lineArtComposition(center: CGPoint, width: CGFloat) -> some View {
                // Depth 1: a faint, larger echo of the drawing behind it.
                NeuroIllustration(visual: visual, tint: FocusColor.accentPrimary.opacity(0.10))
                    .frame(height: stageHeight * 1.5)
                    .position(x: center.x + 24, y: center.y + 10)
                // Depth 2: measurement grid with a horizon line, fading out from the drawing.
                TodaysFocusGrid(horizon: center.y + stageHeight * 0.36)
                    .mask(RadialGradient(colors: [.white.opacity(0.85), .clear], center: .topLeading,
                                         startRadius: 0, endRadius: stageHeight * 1.2)
                        .offset(x: center.x, y: center.y))
                // Depth 3: contact shadow and the crisp drawing.
                Ellipse().fill(Color.black.opacity(0.35)).frame(width: stageHeight * 0.95, height: 10).blur(radius: 6)
                    .position(x: center.x, y: center.y + stageHeight * 0.38)
                NeuroIllustration(visual: visual)
                    .frame(height: stageHeight * 0.84)
                    .position(x: center.x, y: center.y)
    }
}

private struct TodaysFocusGrid: View {
    let horizon: CGFloat
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 18
            var path = Path()
            var x: CGFloat = 0
            while x <= size.width { path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: size.height)); x += step }
            var y: CGFloat = 0
            while y <= size.height { path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y)); y += step }
            ctx.stroke(path, with: .color(FocusColor.accentPrimary.opacity(0.07)), lineWidth: 0.5)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: horizon)); line.addLine(to: CGPoint(x: size.width, y: horizon))
            ctx.stroke(line, with: .color(FocusColor.accentPrimary.opacity(0.18)), lineWidth: 0.5)
        }
    }
}

/// Hairline rim, brighter at the top edge like light catching the card.
private struct TodaysFocusRim: View {
    var body: some View {
        RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.14), FocusColor.sageGreen.opacity(0.22), FocusColor.sageGreen.opacity(0.08)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 1)
    }
}

/// Quiet status: small text on a translucent capsule; only "Neu für dich" gets a faint green outline.
private struct TodaysFocusStatusChip: View {
    let status: TodaysFocusStatus
    var body: some View {
        let isNew = status == .new
        HStack(spacing: 5) {
            FixationMark(size: .small, color: isNew ? FocusColor.accentPrimary : FocusColor.textMuted)
            Text(status.text).focusFont(.statLabel).foregroundStyle(isNew ? FocusColor.accentText.opacity(0.9) : FocusColor.textMuted)
                .lineLimit(1)
        }
        .padding(.horizontal, 9).frame(minHeight: 22)
        .background(FocusColor.heroChip.opacity(0.55), in: Capsule())
        .overlay(Capsule().strokeBorder(isNew ? FocusColor.sageGreen.opacity(0.3) : Color.white.opacity(0.05), lineWidth: 1))
    }
}

/// Duration, modes and equipment as quiet pills; one row when it fits, otherwise one pill per line.
struct TodaysFocusMeta: View {
    let drill: DrillDefinition

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { pills }
            VStack(alignment: .leading, spacing: 6) { pills }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var pills: some View {
        pill("clock", "\(Int(drill.nominalDurationSeconds)) s")
        if let modes = drill.modeCount { pill("square.split.2x1", modes == 1 ? "1 Modus" : "\(modes) Modi") }
        if let equipment = drill.equipment { pill("hand.raised", equipment) }
    }

    private func pill(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: FocusIconSize.caption, weight: .light)).accessibilityHidden(true)
            Text(text).lineLimit(1).fixedSize()
        }
        .focusFont(.statLabel).foregroundStyle(FocusColor.textSecondary)
        .padding(.horizontal, 9).frame(minHeight: 24)
        .background(Color.white.opacity(0.045), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
    }
}

/// Prominent start: 52 pt, brand gradient, a faint inner top highlight.
struct HeroPrimaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: FocusSpacing.s) {
            configuration.label.textCase(.uppercase)
            Image(systemName: "arrow.right").font(.system(size: FocusIconSize.regular, weight: .semibold))
        }
        .focusFont(.button)
        .foregroundStyle(FocusColor.textOnAccent)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(FocusColor.primaryGradient, in: Capsule())
        .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center),
                                        lineWidth: 1))
        .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
        .opacity(configuration.isPressed ? 0.9 : 1)
        .animation(FocusMotion.resolved(FocusMotion.press, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}
#endif
