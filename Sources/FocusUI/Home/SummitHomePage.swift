#if canImport(UIKit)
import SwiftUI
import FocusCore

/// What the new Home shows (09.11.2026, approved direction): real data only.
struct SummitHomeData {
    struct Focus {
        let title: String
        let subtitle: String
        /// Full drill name for VoiceOver.
        let spokenName: String
        /// The drill's real nominal duration.
        var durationSeconds: Int = 0
    }

    /// One line, e.g. "Guten Tag, <Name>" – the existing greeting with the optional name from Profil.
    var greeting: String
    /// The same greeting as lines ("Guten Morgen," / name) for the large left-aligned greeting.
    var greetingLines: [String] = []
    /// The line below the greeting (`HomeSayings.homeLine`).
    var line: String
    var focus: Focus?
    var skills: FocusSkillProfile
    /// DEBUG preview only: marks the skill values as sample data on the page.
    var skillsAreSample = false
}

struct SummitHomeActions {
    var profile: () -> Void = {}
    var startFocus: () -> Void = {}
    var neuro: () -> Void = {}
    var breathwork: () -> Void = {}
    /// "Zur Analyse": the detailed view stays in Fortschritt.
    var progress: () -> Void = {}
    /// The Routinen page (its only entry, as before on the routine card) – where the reference shows "Plan ansehen".
    var routines: () -> Void = {}
}

/// The new Home: the approved mountain photograph fixed behind a vertically scrolling page; the content is the arrangement
/// of the original Home Final reference in transparent Liquid Glass (`MountainHomeContent`, 11.11.2026). The floating tab bar is RootView's bottom safe-area inset, so
/// the scroll range ends above it.
struct SummitHomePage<Notices: View>: View {
    let data: SummitHomeData
    let actions: SummitHomeActions
    @ViewBuilder var notices: Notices
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GeometryReader { page in
            let screen = NaturePhoto.screen(page)
            ScrollView {
                // The arrangement of the original Home Final reference on the mountain photograph (11.11.2026).
                MountainHomeContent(data: data, actions: actions) { notices }
                .padding(.top, page.safeAreaInsets.top - 12)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(Self.qcScrollAnchor)
            .ignoresSafeArea(edges: .top)
            // The photograph behind the scroll view (not beside it in a stack), so the page keeps the tab bar inset.
            .background(alignment: .top) {
                SummitHomeBackground(screen: screen, safeTop: page.safeAreaInsets.top, peakOffset: dynamicTypeSize.isAccessibilitySize ? 530 : 208).ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
    }

    /// QC only (`FOCUS_QC_HOME_SCROLL=0…1`): opens at that fraction of the scroll range; nil otherwise and in release.
    static var qcScrollAnchor: UnitPoint? {
        #if DEBUG
        if let v = ProcessInfo.processInfo.environment["FOCUS_QC_HOME_SCROLL"].flatMap(Double.init) { return UnitPoint(x: 0.5, y: v) }
        #endif
        return nil
    }
}

/// The approved mountain photograph, unchanged: fitted to the screen width, placed so the main peak stands just below the
/// wordmark (at 31 % of the picture's height), continued below in the photograph's own lower tone. Decorative.
struct SummitHomeBackground: View {
    let screen: CGSize
    let safeTop: CGFloat

    @MainActor static let image: UIImage? = UIImage(named: "FocusHomeMountain", in: .module, compatibleWith: nil)
    /// The main peak's height in the picture (measured on the approved file).
    static let peak: CGFloat = 0.311
    /// Where the peak stands below the safe-area top (unchanged picture, only its vertical placement).
    var peakOffset: CGFloat = 84
    /// The picture's top row (#154363) and a slightly deeper tone of the same sky for the screen top.
    static let skyEdge = Color(hex: 0x154363)
    static let skyTop = Color(hex: 0x113A57)

    var body: some View {
        ZStack(alignment: .top) {
            Summit.night
            if let image = Self.image {
                let height = screen.width * image.size.height / image.size.width
                let top = safeTop + peakOffset - height * Self.peak
                // Above the picture (behind the status bar) the sky continues in the picture's own top colour (#154363,
                // measured across its first rows), slightly deeper towards the screen edge – no dark band, no visible seam.
                if top > 0 {
                    LinearGradient(colors: [Self.skyTop, Self.skyEdge], startPoint: .top, endPoint: .bottom)
                        .frame(width: screen.width, height: top + 1)
                }
                Image(uiImage: image).resizable().interpolation(.high)
                    .frame(width: screen.width, height: height)
                    .offset(y: top)
            }
        }
        .frame(width: screen.width, height: screen.height, alignment: .top)
        .clipped()
        .accessibilityHidden(true)
    }
}

#endif
