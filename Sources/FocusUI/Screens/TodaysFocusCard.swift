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

    /// Height of the visual area (right half of the card; a band above the text when stacked).
    static let stageHeight: CGFloat = 150

    private var status: TodaysFocusStatus { TodaysFocusStatus(drillId: drill.id, sessions: model.sessions) }

    var body: some View {
        // Stateless responsive layout (A1.4): `HeroContentLayout` receives the proposed width and decides text reserve
        // and stacking from it; the surface recomputes the same decision from its own width. No measured state, so no
        // layout feedback loop.
        HeroContentLayout(title: drill.name, dynamicTypeSize: dynamicTypeSize) {
            HStack(alignment: .center, spacing: FocusSpacing.xs) {
                SectionLabel(text: "Heute im Fokus", color: FocusColor.accentText)
                Spacer(minLength: FocusSpacing.xs)
                optionsMenu
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(drill.name).focusFont(.trainingTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                // Long single words ("Aufmerksamkeitskontrolle") shrink slightly at the largest sizes instead of being
                // split (D-001); the title itself is never scaled.
                Text(drill.category.shortDisplayName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .lineLimit(3).minimumScaleFactor(0.7).allowsTightening(true)
                    .fixedSize(horizontal: false, vertical: true)
                TodaysFocusMeta(drill: drill).padding(.top, 2)
                TodaysFocusStatusLine(status: status).padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Training starten") { router.show(.neuroDrill(drill.id)) }
                .buttonStyle(HeroPrimaryButtonStyle())
        }
        .padding(.horizontal, FocusSpacing.card).padding(.top, 12).padding(.bottom, FocusSpacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) {
            GeometryReader { g in
                TodaysFocusSurface(visual: drill.neuroVisual ?? .brain, stageHeight: Self.stageHeight,
                                   stacked: HeroSlot.isStacked(title: drill.name, cardWidth: g.size.width, dynamicTypeSize: dynamicTypeSize))
            }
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

    /// A1 composition (approved A1.3 asset: 720 × 720 px, true alpha, brain 75 % of the square). Side by side it fills
    /// the upper right of the card and bleeds slightly over the right edge (`HeroSlot`); stacked it sits centred in
    /// the band above the text.
    @ViewBuilder private func homeHero(_ image: UIImage, width w: CGFloat, height h: CGFloat) -> some View {
        let slot = HeroSlot(cardWidth: w)
        let side = stacked ? min(stageHeight * 1.05, w * 0.6) : slot.side
        let center = stacked ? CGPoint(x: w * 0.5, y: 40 + side * 0.48) : slot.center
        Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
            .frame(width: side, height: side)
            .position(center)
            .mask {
                if stacked {
                    RadialGradient(colors: [.white, .white, .clear], center: UnitPoint(x: 0.5, y: (40 + side * 0.48) / max(h, 1)),
                                   startRadius: 0, endRadius: side * 0.62)
                } else {
                    // Towards the text column (left), the top edge and the button (bottom).
                    LinearGradient(stops: [.init(color: .clear, location: 0.3), .init(color: .white, location: 0.7)],
                                   startPoint: .leading, endPoint: .trailing)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0),
                                                     .init(color: .white, location: 0.14),
                                                     .init(color: .white, location: 0.42),
                                                     .init(color: .clear, location: min(0.98, (8 + side) / max(h, 1)))],
                                             startPoint: .top, endPoint: .bottom))
                }
            }
            // Plain alpha compositing (A1.3): the rendering carries its own transparent background, so its shading
            // is shown exactly as rendered – no lighten blend, no frame, no glow.
    }
}

/// Card content: header, text block, start button. Side by side the text block keeps `HeroSlot.textReserve` free on
/// the right; stacked a band of `stageHeight · 0.75` above the text holds the brain. Decided from the proposed width.
private struct HeroContentLayout: Layout {
    let title: String
    let dynamicTypeSize: DynamicTypeSize

    private func arrangement(innerWidth: CGFloat) -> (stacked: Bool, textWidth: CGFloat, textTop: CGFloat) {
        let cardWidth = innerWidth + 2 * FocusSpacing.card
        let stacked = HeroSlot.isStacked(title: title, cardWidth: cardWidth, dynamicTypeSize: dynamicTypeSize)
        let textWidth = stacked ? innerWidth : max(1, innerWidth - HeroSlot(cardWidth: cardWidth).textReserve)
        return (stacked, textWidth, stacked ? TodaysFocusCard.stageHeight * 0.75 + FocusSpacing.xs : 10)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 334                                   // typical inner width when only ideal size is asked
        let a = arrangement(innerWidth: w)
        let header = subviews[0].sizeThatFits(ProposedViewSize(width: w, height: nil)).height
        let text = subviews[1].sizeThatFits(ProposedViewSize(width: a.textWidth, height: nil)).height
        let button = subviews[2].sizeThatFits(ProposedViewSize(width: w, height: nil)).height
        return CGSize(width: w, height: header + a.textTop + text + FocusSpacing.m + button)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let w = bounds.width
        let a = arrangement(innerWidth: w)
        var y = bounds.minY
        let header = subviews[0].sizeThatFits(ProposedViewSize(width: w, height: nil)).height
        subviews[0].place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: w, height: header))
        y += header + a.textTop
        let text = subviews[1].sizeThatFits(ProposedViewSize(width: a.textWidth, height: nil)).height
        subviews[1].place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: a.textWidth, height: text))
        y += text + FocusSpacing.m
        let button = subviews[2].sizeThatFits(ProposedViewSize(width: w, height: nil)).height
        subviews[2].place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: w, height: button))
    }
}

/// Geometry of the A1 Home-hero slot – one source for the surface and the text column (docs/design/A1_3_SIGNATURE.md
/// §9). The brain keeps its size; the text keeps `textGap` from the visible brain edge on every width.
struct HeroSlot: Equatable {
    /// Visible left edge of the brain in the approved 75 % asset (≥ 50 % opacity), as a share of the square.
    static let brainLeftShare: CGFloat = 0.179
    /// Minimum visible distance between the text column and the brain.
    static let textGap: CGFloat = 12
    /// Below this card width the brain bleeds slightly further over the right edge, so the title keeps its width.
    static let compactCardWidth: CGFloat = 360

    let side: CGFloat
    let center: CGPoint
    /// Trailing padding of the text column (inside the card padding).
    let textReserve: CGFloat

    init(cardWidth w: CGFloat) {
        side = min(max(w * 0.56, 190), 236)
        let offset: CGFloat = w < Self.compactCardWidth ? 0.36 : 0.42           // centre = w − offset · side
        center = CGPoint(x: w - side * offset, y: 8 + side * 0.5)
        let brainLeft = center.x - side / 2 + side * Self.brainLeftShare
        textReserve = max(0, w - FocusSpacing.card - (brainLeft - Self.textGap))
    }

    /// The title may use at most this many lines next to the brain; otherwise the card stacks.
    static let maxSideBySideTitleLines = 3

    /// Vertical arrangement (brain above the text) from `.xxLarge` on, or when the title would need more than three
    /// lines next to the brain or a part of it would not fit – the title is never scaled down. Pure function of the
    /// card width, so content and surface always agree.
    static func isStacked(title: String, cardWidth: CGFloat, dynamicTypeSize: DynamicTypeSize) -> Bool {
        if dynamicTypeSize >= .xxLarge { return true }
        guard cardWidth > 0 else { return false }
        let column = cardWidth - 2 * FocusSpacing.card - HeroSlot(cardWidth: cardWidth).textReserve
        return titleLines(title, width: column, dynamicTypeSize: dynamicTypeSize) > maxSideBySideTitleLines
    }

    /// Lines the title needs at `width` (greedy wrap with the title font at the current Dynamic Type size). Like the
    /// system text layout it may break after a hyphen ("Stroop-|Klatschen"); a part wider than the column counts as
    /// "does not fit" (words are never split elsewhere, D-001).
    static func titleLines(_ text: String, width: CGFloat, dynamicTypeSize: DynamicTypeSize) -> Int {
        guard width > 0 else { return .max }
        let font = UIFont.systemFont(ofSize: FocusFont.trainingTitle.pointSize(for: dynamicTypeSize), weight: .semibold)
        func measure(_ s: String) -> CGFloat { ceil((s as NSString).size(withAttributes: [.font: font]).width) }
        let space = measure(" ")
        var lines = 1, current: CGFloat = 0
        for word in text.split(whereSeparator: \.isWhitespace) {
            // Parts of a hyphenated word: "Stroop-", "Klatschen" (no space between them on the same line).
            var parts = word.split(separator: "-", omittingEmptySubsequences: false).map(String.init)
            for i in parts.indices.dropLast() { parts[i] += "-" }
            for (i, part) in parts.enumerated() where !part.isEmpty {
                let w = measure(part)
                if w > width { return .max }
                let gap = (i == 0 && current > 0) ? space : 0
                if current == 0 { current = w } else if current + gap + w <= width { current += gap + w } else { lines += 1; current = w }
            }
        }
        return lines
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
