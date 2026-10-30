#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

// V9 Stellisee breathwork (docs/design/V9_DESIGN_STUDY.md §11–12, docs/IMAGE_CREDITS.md): the photograph behind a
// session. A visual addition only – the exercise works the same without it ("Ohne Landschaft"), and nothing about it
// is stored with the session. The landscape is chosen once when the session screen starts (`BreathworkLandscapeSchedule`)
// and kept for the whole session, also across pause, resume and a change of the time of day.

/// The user's choice "Landschaft" on the ready screens: an app preference (UserDefaults), not session data.
enum BreathworkLandscapePreference {
    static let key = "breathworkLandscapeEnabled"

    static var isEnabled: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    /// The landscape for a session starting now, or nil when the user chose "Ohne Landschaft".
    static func landscapeForNewSession(at date: Date = .now) -> BreathworkLandscape? {
        isEnabled ? BreathworkLandscapeSchedule.landscape(at: date) : nil
    }

    static let title = "Landschaft"
    static let note = "Echtes Foto vom Stellisee im Hintergrund – morgens Sonnenaufgang, abends Sonnenuntergang. Aus: ruhiger dunkler Hintergrund."
}

/// Full-screen background of the session: the photo (decoded once per landscape, already at screen size) under a fixed
/// darkening – stronger at the top and bottom where the texts are, lighter in the middle, stronger again with Increased
/// Contrast – plus a soft static shade behind the figure. No real-time blur, no animation. Without a landscape: black.
struct BreathworkLandscapeBackground: View {
    let landscape: BreathworkLandscape?
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        ZStack {
            Color.black
            if let landscape, let image = Self.image(landscape) {
                GeometryReader { g in
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped()
                }
                let extra = contrast == .increased ? 0.15 : 0
                LinearGradient(stops: [.init(color: .black.opacity(0.55 + extra), location: 0),
                                       .init(color: .black.opacity(0.25 + extra), location: 0.3),
                                       .init(color: .black.opacity(0.4 + extra), location: 0.55),
                                       .init(color: .black.opacity(0.6 + extra), location: 0.75),
                                       .init(color: .black.opacity(0.72 + extra), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(stops: [.init(color: .black.opacity(0.35), location: 0), .init(color: .black.opacity(0.18), location: 0.55),
                                       .init(color: .clear, location: 1)],
                               center: UnitPoint(x: 0.5, y: 0.4), startRadius: 0, endRadius: 260)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// Decoded once per landscape (two images of 1320 × 2868 px, ~15 MB each when decoded); kept while the app runs.
    @MainActor private static var cache: [BreathworkLandscape: UIImage] = [:]

    @MainActor static func image(_ landscape: BreathworkLandscape) -> UIImage? {
        if let cached = cache[landscape] { return cached }
        let credit = BreathworkLandscapeCredit.credit(landscape)
        guard let url = Bundle.module.url(forResource: credit.assetName, withExtension: "jpg"),
              let image = UIImage(contentsOfFile: url.path)?.preparingForDisplay() else { return nil }
        cache[landscape] = image
        return image
    }
}

/// The short CC BY-SA credit on the photo (the full notice is under Über & Sicherheit › Bildnachweise).
struct BreathworkLandscapeCreditLine: View {
    let landscape: BreathworkLandscape

    var body: some View {
        let credit = BreathworkLandscapeCredit.credit(landscape)
        Text(credit.shortLine)
            .font(.system(size: 11)).foregroundStyle(.white.opacity(0.7))
            .shadow(color: .black.opacity(0.6), radius: 2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, FocusSpacing.l)
            .accessibilityLabel("Bildnachweis: Foto von \(credit.author), Wikimedia Commons, Lizenz CC BY-SA 4.0")
    }
}
#endif
