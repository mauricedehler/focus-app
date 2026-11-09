#if canImport(UIKit)
import SwiftUI

// FOCUS "Summit" design system (09.11.2026, new Home direction): tokens and components meant to carry over to every main
// page. The palette comes from the approved mountain photograph – deep anthracite night, cool slate blue, warm white and a
// quiet grey – plus the existing mint as the only accent, for active states. No further colours.
// Type: the system font (SF Pro) with Dynamic Type – calm weights, no wide tracking except the FOCUS wordmark.

enum Summit {
    // MARK: Colour tokens

    /// The photograph's own lower edge (#02111E) – the page tone below and around the picture.
    static let night = Color(hex: 0x02111E)
    /// Dark anthracite of glass and raised surfaces.
    static let anthracite = Color(hex: 0x141B22)
    /// Opaque raised surface (Reduce Transparency).
    static let anthraciteRaised = Color(hex: 0x1C2630)
    /// The sky's cool slate blue.
    static let slate = Color(hex: 0x3B6A8F)
    /// Warm white for primary type.
    static let warmWhite = Color(hex: 0xF5F2EB)
    /// Quiet grey for secondary type (≥ 7 : 1 on the dark glass).
    static let gray = Color(hex: 0xB4BCC3)
    /// The existing mint – active states and the section markers only.
    static let mint = Ref.mint

    // MARK: Shape and spacing tokens

    static let margin: CGFloat = 20
    static let cardRadius: CGFloat = 20
    static let tileRadius: CGFloat = 18
    static let gap: CGFloat = 10
    static let sectionGap: CGFloat = 30
}

/// The FOCUS wordmark: a plain line mountain above the letters.
struct SummitWordmark: View {
    var body: some View {
        VStack(spacing: 6) {
            SummitMountainMark().stroke(Summit.warmWhite, style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                .frame(width: 46, height: 16)
            Text("FOCUS").font(.system(size: 22, weight: .light)).tracking(5).foregroundStyle(Summit.warmWhite)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus")
        .accessibilityAddTraits(.isHeader)
    }
}

/// Two peaks in one line: a smaller one left, the main peak right of centre.
struct SummitMountainMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.3, y: r.minY + r.height * 0.38))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.42, y: r.minY + r.height * 0.6))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.62, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        return p
    }
}
/// A fine shadow that follows the letters (headings, links, greeting over the photograph) – no shape of its own.
struct SummitGlyphShadow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(0.75), radius: 1.5, y: 0.5)
            .shadow(color: .black.opacity(0.4), radius: 5, y: 1)
    }
}

/// A soft full-width band behind the greeting: it fades out above and below, so no edge or shape can be seen, and keeps
/// the text readable over the mist. It scrolls with the text; stronger with Reduce Transparency / Increase Contrast.
struct SummitTextBand: View {
    /// Section rows: a slow rise towards the link on the right (75 % → 100 %) – one gradient, no spot.
    var risesToTheRight = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let o = contrast == .increased || reduceTransparency ? 0.7 : 0.55
        LinearGradient(stops: [.init(color: .black.opacity(0), location: 0), .init(color: .black.opacity(o * 0.6), location: 0.2),
                               .init(color: .black.opacity(o), location: 0.4), .init(color: .black.opacity(o), location: 0.65),
                               .init(color: .black.opacity(o * 0.5), location: 0.85), .init(color: .black.opacity(0), location: 1)],
                       startPoint: .top, endPoint: .bottom)
            .mask { LinearGradient(stops: [.init(color: .white.opacity(risesToTheRight ? 0.75 : 1), location: 0), .init(color: .white, location: 0.6)],
                                   startPoint: .leading, endPoint: .trailing) }
            .padding(.vertical, -36)
            .padding(.horizontal, -Summit.margin)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
#endif
