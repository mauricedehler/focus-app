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
    }

    /// One line, e.g. "Guten Tag, <Name>" – the existing greeting with the optional name from Profil.
    var greeting: String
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

/// The new Home: the approved mountain photograph fixed behind a vertically scrolling page; the content is the transparent
/// Liquid Glass layout (`FocusHomeGlassContent`, 09.11.2026). The floating tab bar is RootView's bottom safe-area inset, so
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
                FocusHomeGlassContent(
                    greeting: data.greeting,
                    quote: data.line,
                    // The mountain keeps the space between wordmark and greeting (≈ 17 % of the screen).
                    greetingTop: max(48, screen.height * 0.17),
                    focus: data.focus.map { ($0.title, $0.subtitle, $0.spokenName) },
                    // No duration exists per area – nothing is shown rather than an invented value.
                    neuroDetail: nil,
                    breathworkDetail: nil,
                    protocolsAvailable: false,
                    openFocus: actions.startFocus,
                    openNeuro: actions.neuro,
                    openBreathwork: actions.breathwork,
                    openProtocols: {},
                    // No training plan exists: the link opens the Routinen page (its only entry, as before).
                    plan: ("Routinen", "Öffnet die Routinen-Seite", actions.routines),
                    openAnalysis: actions.progress,
                    header: { header },
                    notices: { notices },
                    radar: { skills }
                )
                .padding(.top, page.safeAreaInsets.top + 2)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(Self.qcScrollAnchor)
            .ignoresSafeArea(edges: .top)
            // The photograph behind the scroll view (not beside it in a stack), so the page keeps the tab bar inset.
            .background(alignment: .top) {
                SummitHomeBackground(screen: screen, safeTop: page.safeAreaInsets.top).ignoresSafeArea()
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

    // MARK: Header

    private var header: some View {
        ZStack {
            SummitWordmark()
            HStack {
                Button(action: actions.profile) {
                    Image(systemName: "person").font(.system(size: 18, weight: .light)).foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .focusLiquidGlass(.standard, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Profil")
                Spacer()
            }
        }
    }

    // MARK: Deine Fokus-Fähigkeiten

    /// The seven-skill radar and its honest empty state (inside `FocusSkillsGlassCard`).
    private var skills: some View {
        let large = dynamicTypeSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 14) {
            SkillRadar(profile: data.skills, showsLabels: !large)
                .frame(maxWidth: large ? 220 : 330)
                .frame(maxWidth: .infinity)
            if data.skills.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Noch nicht gemessen").focusType(17, .semibold, .headline).foregroundStyle(.white)
                    Text("Deine Werte erscheinen hier, sobald Assessments für die einzelnen Fähigkeiten ausgewertet sind.")
                        .focusType(15, .regular, .subheadline).foregroundStyle(.white.opacity(0.85))
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
            if large {
                // The names the radar leaves out at these sizes, with their state.
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(FocusSkillProfile.skills, id: \.self) { skill in
                        HStack(alignment: .firstTextBaseline) {
                            Text(skill.summitName).focusType(15, .regular, .subheadline).foregroundStyle(.white)
                            Spacer(minLength: 6)
                            Text(data.skills.value(skill).map { "\(Int(($0 * 100).rounded()))" } ?? "–")
                                .focusType(15, .regular, .subheadline).foregroundStyle(.white.opacity(0.85))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityHidden(true)
            }
            if data.skillsAreSample {
                Text("Vorschau · Beispieldaten").focusType(11, .regular, .caption2).foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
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

    var body: some View {
        ZStack(alignment: .top) {
            Summit.night
            if let image = Self.image {
                let height = screen.width * image.size.height / image.size.width
                Image(uiImage: image).resizable().interpolation(.high)
                    .frame(width: screen.width, height: height)
                    .offset(y: safeTop + 84 - height * Self.peak)
            }
        }
        .frame(width: screen.width, height: screen.height, alignment: .top)
        .clipped()
        .accessibilityHidden(true)
    }
}

#endif
