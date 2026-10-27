#if canImport(UIKit)
import SwiftUI
import FocusCore

// Home V6 – Today's Focus (docs/design/V6_HOME_LAYOUT.md §4.3, reference Drafts/design-reference-v6-home.webp).
// Text column on the left (status line, compact title, one sentence, start capsule), the approved anatomical A1 brain on
// the right – large, cut by the right card edge, no frame, no glow, plain alpha compositing. One stateless layout
// places text and brain from the same geometry (`HeroSlot`), so they can never overlap. Only stored data; grows with
// Dynamic Type and stacks the brain above the text at large sizes.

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

/// Hero card: the most prominent element on Home.
struct TodaysFocusCard: View {
    @Environment(AppModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let drill: DrillDefinition

    private var status: TodaysFocusStatus { TodaysFocusStatus(drillId: drill.id, sessions: model.sessions) }

    var body: some View {
        // Subview order = drawing order: the brain first, so text and button always lie above it.
        HeroContentLayout(title: drill.homeTitle, dynamicTypeSize: dynamicTypeSize) {
            TodaysFocusVisual(visual: drill.neuroVisual ?? .brain)
            statusRow
            VStack(alignment: .leading, spacing: FocusSpacing.xs) {
                // Compact Home title (D3); the full name stays everywhere else. Never scaled down.
                Text(drill.homeTitle).focusFont(.heroTitle).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    .accessibilityLabel(drill.name)
                if let description = drill.homeDescription {
                    Text(description).focusFont(.heroDescription).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { router.show(.neuroDrill(drill.id)) } label: {
                Label("Starten", systemImage: "play.fill")
            }
            .buttonStyle(HeroPrimaryButtonStyle())
            .accessibilityLabel("\(drill.name) starten")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { TodaysFocusSurface() }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous))
        .overlay(TodaysFocusRim())
        .drillZoomSource(drill.id, cornerRadius: FocusRadius.hero)
        .accessibilityElement(children: .contain)
        #if DEBUG
        // QC: the rendered height, so it can be checked on every device (unified log only).
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { NSLog("QC hero final height %.1f", $0) }
        #endif
    }

    /// "Heute im Fokus" and the stored status on one line; below each other when the line does not fit.
    private var statusRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: FocusSpacing.xs) {
                eyebrow
                Spacer(minLength: FocusSpacing.xs)
                statusText
            }
            VStack(alignment: .leading, spacing: 2) {
                eyebrow
                statusText
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var eyebrow: some View {
        Text("Heute im Fokus").focusFont(.secondary).fontWeight(.semibold).foregroundStyle(FocusColor.accentText)
    }

    private var statusText: some View {
        Text(status.text).focusFont(.statLabel)
            .foregroundStyle(status == .new ? FocusColor.accentText : FocusColor.textMuted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Card surface: dark base with a soft key light from the top left. No glow behind the brain.
private struct TodaysFocusSurface: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [FocusColor.heroTop, FocusColor.heroMiddle, FocusColor.heroBase], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [FocusColor.accentPrimary.opacity(0.10), .clear], center: UnitPoint(x: 0.05, y: 0),
                           startRadius: 0, endRadius: 320)
        }
        .accessibilityHidden(true)
    }
}

/// The visual: the approved A1 rendering (true alpha, no blend mode, no mask – the card shape cuts it on the right).
/// Fallbacks for builds without the asset: a reviewed per-drill rendering, then the drill's line art.
private struct TodaysFocusVisual: View {
    let visual: NeuroVisual

    var body: some View {
        Group {
            if let hero = NeuroAsset.homeHero {
                Image(uiImage: hero).resizable().interpolation(.high).scaledToFit()
            } else if let asset = NeuroAsset.image(visual, "-hero") {
                Image(uiImage: asset).resizable().interpolation(.high).scaledToFit()
            } else {
                NeuroIllustration(visual: visual).padding(32)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Places brain, status row, text block and start button from `HeroSlot` (decided from the proposed width only – no
/// measured state, so no layout feedback loop). The card padding is applied here so the brain can reach the card edge.
private struct HeroContentLayout: Layout {
    let title: String
    let dynamicTypeSize: DynamicTypeSize

    private struct Frames { var height: CGFloat; var status, text, button, brain: CGRect }

    private func frames(width w: CGFloat, subviews: Subviews) -> Frames {
        let slot = HeroSlot(cardWidth: w, title: title, dynamicTypeSize: dynamicTypeSize)
        let b = slot.bounds
        let pad = HeroSlot.padding
        let inner = w - 2 * pad
        let statusHeight = subviews[1].sizeThatFits(ProposedViewSize(width: inner, height: nil)).height
        let textHeight = subviews[2].sizeThatFits(ProposedViewSize(width: slot.column, height: nil)).height
        let buttonWidth = slot.stacked ? inner : max(slot.column, HeroSlot.minButtonWidth)
        let buttonHeight = subviews[3].sizeThatFits(ProposedViewSize(width: buttonWidth, height: nil)).height
        let statusFrame = CGRect(x: pad, y: pad, width: inner, height: statusHeight)

        if slot.stacked {
            // Brain band below the status row, text and button over the full width below it.
            let bandTop = statusFrame.maxY + FocusSpacing.xs
            // Own band for the brain: the text starts 12 pt below the visible brain. A rendering that is itself cut
            // on the right bleeds over the card edge (the cut lies on the card edge, never inside the card).
            let x = b.maxX > 0.985 ? w - slot.side : w * 0.5 - b.midX * slot.side
            let brain = CGRect(x: x, y: bandTop - b.minY * slot.side, width: slot.side, height: slot.side)
            let textTop = bandTop + slot.brainHeight + FocusSpacing.s
            let text = CGRect(x: pad, y: textTop, width: inner, height: textHeight)
            let button = CGRect(x: pad, y: text.maxY + HeroSlot.buttonGap, width: inner, height: buttonHeight)
            return Frames(height: button.maxY + pad, status: statusFrame, text: text, button: button, brain: brain)
        }

        let textTop = statusFrame.maxY + 10
        let text = CGRect(x: pad, y: textTop, width: slot.column, height: textHeight)
        let height = max(HeroSlot.minHeight, text.maxY + HeroSlot.buttonGap + buttonHeight + pad)
        let button = CGRect(x: pad, y: height - pad - buttonHeight, width: buttonWidth, height: buttonHeight)
        // Vertically centred (+8 pt), but never above the status row.
        let brainTop = max(height * 0.5 + 8 - (b.midY - b.minY) * slot.side, statusFrame.maxY + 6)
        let brain = CGRect(x: slot.brainLeft - b.minX * slot.side, y: brainTop - b.minY * slot.side,
                           width: slot.side, height: slot.side)
        return Frames(height: height, status: statusFrame, text: text, button: button, brain: brain)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 358                                   // typical card width when only ideal size is asked
        return CGSize(width: w, height: frames(width: w, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let f = frames(width: bounds.width, subviews: subviews)
        for (index, frame) in [f.brain, f.status, f.text, f.button].enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                                  proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }
}

/// Geometry of the V6 hero – one source for the text column and the brain (V6_HOME_LAYOUT.md §4.3.1). The brain keeps
/// its size; for a long word the column widens and the brain moves right (more of it is cut by the card edge) instead
/// of the title being scaled down. The text always keeps `textGap` from the visible brain edge.
struct HeroSlot: Equatable {
    static let padding: CGFloat = 20
    /// Minimum visible distance between the text column and the brain.
    static let textGap: CGFloat = 12
    /// Visible brain (≥ 50 % opacity) of the V6 B5 asset "Final Signature Brain", as shares of the square
    /// (docs/design/V6_B5_FINAL_SIGNATURE.md). Left and top equal the A1 framing, so the 12 pt text gap is unchanged;
    /// the B5 zoom lets the brain reach the bottom and cuts it at the right edge of the image (→ card edge).
    static let brainLeftShare: CGFloat = 0.179
    static let brainTopShare: CGFloat = 0.186
    static let brainRightShare: CGFloat = 1.0
    static let brainBottomShare: CGFloat = 0.958
    /// Visible brain of the bundled asset (`neuro-home-hero.png`), as a share of the square – verified against the
    /// PNG's alpha channel by a test. A candidate previewed via `FOCUS_QC_HERO_IMAGE` (DEBUG) is measured instead.
    static let defaultBounds = CGRect(x: brainLeftShare, y: brainTopShare, width: brainRightShare - brainLeftShare,
                                      height: brainBottomShare - brainTopShare)
    /// Card height at standard text sizes (content may make it taller, never cut).
    static let minHeight: CGFloat = 268
    static let minButtonWidth: CGFloat = 140
    static let buttonGap: CGFloat = 18
    /// The title may use at most this many lines next to the brain; otherwise the card stacks.
    static let maxSideBySideTitleLines = 4

    let stacked: Bool
    /// Width of the text column (inside the card padding).
    let column: CGFloat
    /// Edge length of the asset square.
    let side: CGFloat
    /// x of the visible left brain edge in card coordinates (side by side).
    let brainLeft: CGFloat

    /// Visible brain of the image actually shown (shares of the square).
    let bounds: CGRect
    var brainHeight: CGFloat { bounds.height * side }

    init(cardWidth w: CGFloat, title: String, dynamicTypeSize: DynamicTypeSize, bounds: CGRect = HeroImageBounds.current) {
        self.bounds = bounds
        let inner = max(1, w - 2 * Self.padding)
        let longest = Self.longestPart(title, dynamicTypeSize: dynamicTypeSize)
        let maxColumn = 0.56 * w - Self.padding
        let column = min(max(0.44 * w - 8, longest), maxColumn)
        let stacked = dynamicTypeSize >= .xxLarge || longest > maxColumn
            || Self.titleLines(title, width: column, dynamicTypeSize: dynamicTypeSize) > Self.maxSideBySideTitleLines
        self.stacked = stacked
        self.column = stacked ? inner : column
        side = stacked ? min(0.62 * w, 250) : min(0.84 * w, 330)
        brainLeft = Self.padding + column + Self.textGap
    }

    /// The title's parts at line breaks (after spaces, hyphens and soft hyphens: "Stroop-|Klatschen",
    /// "VOR-Unter-|drückung"). A soft hyphen is measured with its visible hyphen.
    static func parts(_ text: String) -> [String] {
        text.split(whereSeparator: \.isWhitespace).flatMap { word -> [String] in
            var parts: [String] = [], current = ""
            for ch in word {
                if ch == "-" || ch == "\u{00AD}" { parts.append(current + "-"); current = "" } else { current.append(ch) }
            }
            if !current.isEmpty { parts.append(current) }
            return parts.filter { !$0.isEmpty && $0 != "-" }
        }
    }

    private static func font(_ dynamicTypeSize: DynamicTypeSize) -> UIFont {
        UIFont.systemFont(ofSize: FocusFont.heroTitle.pointSize(for: dynamicTypeSize), weight: .semibold)
    }

    /// Width as rendered: same font and the same tracking as `FocusFont.heroTitle` (without it a long word such as
    /// "Unterdrückung" was measured ≈ 5 pt too wide and the card stacked at the standard size).
    private static func measure(_ s: String, _ font: UIFont) -> CGFloat {
        ceil((s as NSString).size(withAttributes: [.font: font, .kern: FocusFont.heroTitle.spec.tracking]).width)
    }

    /// Width of the widest unbreakable part of the title in the hero title font.
    static func longestPart(_ text: String, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        let font = font(dynamicTypeSize)
        return parts(text).map { measure($0, font) }.max() ?? 0
    }

    /// Lines the title needs at `width` (greedy wrap like the system text layout; a part wider than the column counts
    /// as "does not fit" – words are never split elsewhere, D-001).
    static func titleLines(_ text: String, width: CGFloat, dynamicTypeSize: DynamicTypeSize) -> Int {
        guard width > 0 else { return .max }
        let font = font(dynamicTypeSize)
        let space = measure(" ", font)
        var lines = 1, current: CGFloat = 0
        for word in text.split(whereSeparator: \.isWhitespace) {
            for (i, part) in parts(String(word)).enumerated() {
                let w = measure(part, font)
                if w > width { return .max }
                let gap = (i == 0 && current > 0) ? space : 0
                if current == 0 { current = w } else if current + gap + w <= width { current += gap + w } else { lines += 1; current = w }
            }
        }
        return lines
    }
}

/// Visible brain area (alpha ≥ 50 %) of the hero image in use. Release builds and the normal app use the verified
/// constants of the bundled asset; only a DEBUG candidate preview (`FOCUS_QC_HERO_IMAGE`) is measured, once.
enum HeroImageBounds {
    static let current: CGRect = {
        #if DEBUG
        if let path = ProcessInfo.processInfo.environment["FOCUS_QC_HERO_IMAGE"], let image = UIImage(contentsOfFile: path)?.cgImage,
           let measured = measure(image) {
            return measured
        }
        #endif
        return HeroSlot.defaultBounds
    }()

    #if DEBUG
    private static func measure(_ image: CGImage) -> CGRect? {
        let w = image.width, h = image.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h { for x in 0..<w where pixels[(y * w + x) * 4 + 3] >= 128 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        } }
        guard maxX >= minX else { return nil }
        return CGRect(x: CGFloat(minX) / CGFloat(w), y: CGFloat(minY) / CGFloat(h),
                      width: CGFloat(maxX - minX + 1) / CGFloat(w), height: CGFloat(maxY - minY + 1) / CGFloat(h))
    }
    #endif
}

/// Hairline rim, brighter at the top edge like light catching the card.
private struct TodaysFocusRim: View {
    var body: some View {
        RoundedRectangle(cornerRadius: FocusRadius.hero, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.13), FocusColor.sageGreen.opacity(0.16), Color.white.opacity(0.05)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 1)
    }
}

/// Start capsule (V6): 48 pt, brand gradient, sentence case, a faint inner top highlight, 120 ms press.
struct HeroPrimaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(HeroButtonLabelStyle())
            .focusFont(.button)
            .foregroundStyle(FocusColor.textOnAccent)
            .padding(.horizontal, FocusSpacing.m)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(FocusColor.primaryGradient, in: Capsule())
            .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.32), .clear], startPoint: .top, endPoint: .center),
                                            lineWidth: 1))
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(FocusMotion.resolved(FocusMotion.press, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Play symbol and title, the symbol slightly smaller than the text.
private struct HeroButtonLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 9) {
            configuration.icon.font(.system(size: FocusIconSize.small, weight: .semibold)).accessibilityHidden(true)
            configuration.title
        }
    }
}
#endif
