#if canImport(UIKit)
import SwiftUI

// Neuro Library 2.0: the approved raster artworks (docs/NEURO_LIBRARY_ASSETS.md). They are rendered images on a dark
// background, not cut-out vectors – so they are always shown cropped (focus point + zoom) and blend into the card or
// the screen through soft edge fades instead of a visible image border. Illustrative only: the luminous points are art,
// not a depiction of measured or selectively activated brain regions.

/// Asset names use their own prefix "nl2-": the line-art lookup `NeuroAsset` loads "neuro-<visual>" renderings, so a
/// "neuro-saccades" artwork would silently replace the saccade line art of the instructions.
enum NeuroArtwork: String, CaseIterable, Sendable {
    case libraryHero = "nl2-library-hero"
    case saccades = "nl2-saccades"
    case visualControl = "nl2-area-visual"
    case vestibularControl = "nl2-area-vestibular"
    case cognitiveControl = "nl2-area-cognitive"
    case sensorimotorControl = "nl2-area-sensorimotor"

    var image: Image { Image(rawValue, bundle: .module) }

    /// Width ÷ height of the bundled file (all motifs are 16:9 renderings).
    var aspectRatio: CGFloat { self == .libraryHero ? 1672 / 941 : 1320 / 743 }

    /// What the picture shows, for VoiceOver where an artwork stands on its own. Descriptive, no effect claims.
    var accessibilityDescription: String {
        switch self {
        case .libraryHero: "Illustration: leuchtende Neuro-Grafik über einer Berglandschaft"
        case .saccades: "Illustration: Gesicht im Profil, der Blick springt zwischen zwei Lichtpunkten"
        case .visualControl: "Illustration: Kopf im Profil mit Auge, Sehbahn und Blickfeld"
        case .vestibularControl: "Illustration: Kopf im Profil mit Gleichgewichtsorgan im Innenohr"
        case .cognitiveControl: "Illustration: Kopf im Profil, der Stirnbereich ist hervorgehoben"
        case .sensorimotorControl: "Illustration: Kopf im Profil mit Sinneseindrücken von Auge, Ohr, Hand und Gleichgewicht"
        }
    }
}

/// One artwork, cropped to its frame: scaled to fill (× `zoom`), positioned so that `focus` (a point of the image in
/// unit coordinates) sits as close to the centre as the image edges allow, with optional soft fades on the given edges.
/// A `zoom` below 1 shows the motif smaller, placed by `verticalAnchor` (combine with top and bottom fades).
/// Decorative by default (the surrounding text carries the meaning).
struct NeuroArtworkView: View {
    let artwork: NeuroArtwork
    var focus: UnitPoint = .center
    var zoom: CGFloat = 1
    var fade: Edge.Set = []
    /// Length of an edge fade as a fraction of the frame's width (leading/trailing) or height (top/bottom).
    var fadeLength: CGFloat = 0.35
    var decorative = true
    /// zoom < 1 only: vertical position of the smaller image in its frame (1 = bottom, 0 = top).
    var verticalAnchor: CGFloat = 1

    var body: some View {
        GeometryReader { g in
            // zoom ≥ 1: fill the frame (crop tighter); zoom < 1: the image gets smaller than the frame's height (never
            // narrower than its width) and sits at the bottom – the area above is the screen's own dark background.
            let fill = max(g.size.width, g.size.height * artwork.aspectRatio)
            let w = zoom >= 1 ? fill * zoom : max(g.size.width, g.size.height * artwork.aspectRatio * zoom)
            let h = w / artwork.aspectRatio
            let x = min(0, max(g.size.width - w, g.size.width / 2 - focus.x * w))
            let y = h < g.size.height ? (g.size.height - h) * verticalAnchor
                                      : min(0, max(g.size.height - h, g.size.height / 2 - focus.y * h))
            artwork.image
                .resizable()
                .interpolation(.high)
                .frame(width: w, height: h)
                .offset(x: x, y: y)
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                .clipped()
                .mask(fadeMask)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(decorative)
        .accessibilityLabel(decorative ? "" : artwork.accessibilityDescription)
        .accessibilityAddTraits(decorative ? [] : .isImage)
    }

    /// Product of one linear fade per requested edge (opaque inside, transparent at that edge).
    private var fadeMask: some View {
        Rectangle()
            .mask(edgeFade(.leading, from: .trailing, to: .leading))
            .mask(edgeFade(.trailing, from: .leading, to: .trailing))
            .mask(edgeFade(.top, from: .bottom, to: .top))
            .mask(edgeFade(.bottom, from: .top, to: .bottom))
    }

    @ViewBuilder
    private func edgeFade(_ edge: Edge.Set, from start: UnitPoint, to end: UnitPoint) -> some View {
        if fade.contains(edge) {
            LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 1 - fadeLength),
                                   .init(color: .clear, location: 1)],
                           startPoint: start, endPoint: end)
        } else {
            Rectangle()
        }
    }
}
#endif
