#if canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Routinen (design approved 02.11.2026, reference DesignReferences/FOCUS_ROUTINEN_FINAL.jpeg): the Routinen page,
// reached from the routine card on Home (`AppRoute.routines`). Approved photographs: routinen-background.jpg,
// routinen-cover-morning.jpg, routinen-cover-evening.jpg. Labelled sample data only: no routine model, no persistence, no
// session control yet – play and menu are shown but not interactive (VoiceOver: "noch nicht verfügbar"), Discover is
// "Bald verfügbar". Measurements and deviations: docs/design/HOME_ROUTINEN_FINAL_SPEC.md §14.
// DEBUG: `FOCUS_QC_ROUTINES_DIR=<dir>` loads FOCUS_ROUTINEN_BACKGROUND.png / FOCUS_COVER_*.png from disk instead,
// `FOCUS_QC_ROUTINE=evening` shows the Evening cover; `FOCUS_QC_PATH=routines` opens the page.

struct RoutinesView: View {
    struct Step: Identifiable {
        let id: Int
        let icon: RoutineIcon.Kind
        let title: String
        let minutes: Int
    }

    /// The reference's ten example steps (sample data); the first two are done.
    static let steps: [Step] = [
        Step(id: 1, icon: .sun, title: "Tageslicht", minutes: 2),
        Step(id: 2, icon: .breath, title: "Physiologischer Seufzer", minutes: 5),
        Step(id: 3, icon: .eye, title: "Sakkaden", minutes: 3),
        Step(id: 4, icon: .runner, title: "Mobilisation", minutes: 5),
        Step(id: 5, icon: .target, title: "Fokus-Session", minutes: 10),
        Step(id: 6, icon: .document, title: "Journaling", minutes: 3),
        Step(id: 7, icon: .book, title: "Lesen", minutes: 15),
        Step(id: 8, icon: .snowflake, title: "Kälte-/Wärme-Reiz", minutes: 3),
        Step(id: 9, icon: .apple, title: "Ernährung", minutes: 5),
        Step(id: 10, icon: .calendar, title: "Tagesplanung", minutes: 5),
    ]
    static let done = 2

    @State private var tab = 0
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    #if DEBUG
    private static var dir: String? { ProcessInfo.processInfo.environment["FOCUS_QC_ROUTINES_DIR"] }
    private static var evening: Bool { ProcessInfo.processInfo.environment["FOCUS_QC_ROUTINE"] == "evening" }
    #else
    private static let dir: String? = nil
    private static let evening = false
    #endif

    private static let grading = LiquidGlassBackdrop.Grading(skyShade: 0.15, skyEnd: 0.12, textShade: 0.35, textShadeWidth: 0.55,
                                                             textShadeEnd: 0.16, saturation: 0.9, fadeStart: 0.45, fadeEnd: 1.0,
                                                             fadeStrength: 0.45)

    /// The Routinen sky: already dark – only a light fade into the page tone towards the bottom, the warm streak top
    /// right keeps its light.
    @MainActor static var backdrop: LiquidGlassBackdrop? {
        let path = dir.map { $0 + "/FOCUS_ROUTINEN_BACKGROUND.png" } ?? Bundle.module.path(forResource: "routinen-background", ofType: "jpg")
        return path.flatMap { LiquidGlassBackdrop.load(path: $0, zoom: 1, grading: grading) }
    }

    @MainActor static var cover: UIImage? {
        if let dir { return UIImage(contentsOfFile: dir + (evening ? "/FOCUS_COVER_EVENING.png" : "/FOCUS_COVER_MORNING.png")) }
        return Bundle.module.path(forResource: evening ? "routinen-cover-evening" : "routinen-cover-morning", ofType: "jpg")
            .flatMap { UIImage(contentsOfFile: $0) }
    }

    var body: some View {
        @Bindable var router = router
        return GeometryReader { page in
            let width = page.size.width
            let backdrop = Self.backdrop
            ZStack(alignment: .bottom) {
                if let backdrop { LiquidGlassPageBackground(backdrop: backdrop, width: width) } else { FocusColor.homePageTop.ignoresSafeArea() }
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                        // Reference gaps × 1.22 (the device is 874 pt high, the reference 714): title → switch 23,
                        // switch → heading 23, heading → cover 16, cover → timeline 17.
                        RoutinesSegment(selection: $tab).padding(.top, 3)
                        if tab == 0 {
                            Text("Aktive Routine").ref(17.5, .medium, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.leading, 5).padding(.top, 14)
                            RoutineCoverCard(evening: Self.evening, steps: Self.steps.count,
                                             minutes: Self.steps.map(\.minutes).reduce(0, +), cover: Self.cover)
                                .padding(.top, 10)
                            RoutineTimeline(steps: Self.steps, done: Self.done).padding(.top, 13)
                        } else {
                            discover.padding(.top, 18)
                        }
                        Text("Vorschau · Beispieldaten").ref(10, .regular, .caption2).foregroundStyle(Color.white.opacity(0.35))
                            .frame(maxWidth: .infinity).padding(.top, 14)
                    }
                    .padding(.horizontal, Ref.margin)
                    .padding(.top, max(page.safeAreaInsets.top - 12, 8))
                    .padding(.bottom, 110)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(edges: .top)
            }
            .coordinateSpace(name: LiquidGlassBackdrop.coordinateSpace)
            .environment(\.liquidGlassBackdrop, backdrop)
            .environment(\.liquidGlassPageWidth, width)
        }
        .overlay {
            // The floating bar of the app as its own layer over the page (reference): switching tabs works as everywhere.
            GeometryReader { g in
                HomeTabBar(selection: $router.selectedTab)
                    .padding(.horizontal, 6)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, max(g.safeAreaInsets.bottom - 26, 6))
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }

    /// Back chevron left, "Routinen" centred (the system back position, 44 pt target).
    private var header: some View {
        ZStack {
            Text("Routinen").ref(17.5, .medium, .headline, tracking: -0.2).foregroundStyle(Ref.text)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .regular)).foregroundStyle(Ref.text)
                        .frame(width: 44, height: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Zurück")
                Spacer()
            }
            .padding(.leading, 4)
        }
        .frame(height: 44)
    }

    private var discover: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Discover").ref(15, .semibold, .callout).foregroundStyle(Ref.text)
            Text("Bald verfügbar – hier findest du später ausgewählte Routinen.").ref(13, .regular, .subheadline)
                .foregroundStyle(Ref.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(.card, cornerRadius: Ref.heroRadius)
        .accessibilityElement(children: .combine)
    }
}

/// "Meine Routinen | Discover": a glass capsule; the active half a mint-tinted glass pill with a fine mint rim and a
/// faint mint glow (reference). 44 pt touch height, selected state as a trait.
private struct RoutinesSegment: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 4) {
            segment("Meine Routinen", 0)
            segment("Discover", 1)
        }
        .padding(3)
        // The reference track is lighter and more transparent than the controls: the tile glass.
        .liquidGlass(.tile, in: Capsule())
    }

    private func segment(_ title: String, _ index: Int) -> some View {
        let active = selection == index
        return Button { selection = index } label: {
            Text(title).ref(13.5, active ? .medium : .regular, .subheadline).foregroundStyle(Ref.text.opacity(active ? 1 : 0.85))
                .lineLimit(1).minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background {
                    if active {
                        // Reference: a deep, saturated green (#003B2A) lit from within towards the bottom, a bright mint
                        // rim and a soft outer glow – visible, never dominant.
                        // Dark inside (#003B2A), the mint light glowing inwards from the rim.
                        Capsule().fill(LinearGradient(colors: [Color(hex: 0x00321F).opacity(0.94), Color(hex: 0x003B2A).opacity(0.94)],
                                                      startPoint: .top, endPoint: .bottom))
                            .overlay(Capsule().strokeBorder(Ref.mint.opacity(0.55), lineWidth: 6).blur(radius: 5).clipShape(Capsule()))
                            .overlay(Capsule().strokeBorder(Ref.mint.opacity(0.85), lineWidth: 1))
                            .shadow(color: Ref.mint.opacity(0.28), radius: 6)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .accessibilityAddTraits(active ? [.isSelected, .isButton] : .isButton)
    }
}

/// The active routine: the cover photograph fills the card, darkened towards the text on the left; eyebrow, title and
/// meta on the left, the glass "•••" button and the mint play button on the right.
private struct RoutineCoverCard: View {
    let evening: Bool
    let steps: Int
    let minutes: Int
    let cover: UIImage?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let name = evening ? "Evening Routine" : "Morning Routine"
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(name.uppercased()).ref(10, .regular, .caption2, tracking: 2.4).foregroundStyle(Ref.mint.opacity(0.9))
                Text(name).ref(22, .medium, .title2, tracking: -0.4).foregroundStyle(Ref.text)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Image(systemName: "clock").font(.system(size: 12, weight: .light))
                    Text("\(steps) Schritte")
                    Text("·")
                    Text("≈ \(minutes) Min")
                }
                .ref(13, .regular, .subheadline).foregroundStyle(Ref.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Aktive Routine: \(name), \(steps) Schritte, etwa \(minutes) Minuten (Beispieldaten)")
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 12) {
                // Shown as in the approved design, but not interactive: no routine functions exist yet.
                Image(systemName: "ellipsis").font(.system(size: 14, weight: .semibold)).foregroundStyle(Ref.text)
                    .frame(width: 32, height: 32)
                    .liquidGlass(.control, in: Circle())
                    .frame(width: 44, height: 44)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Mehr Optionen, noch nicht verfügbar")
                RefPlayButton(diameter: 36, label: "\(name) starten", action: {})
                    .allowsHitTesting(false)
                    .accessibilityRemoveTraits(.isButton)
                    .accessibilityLabel("\(name) starten, noch nicht verfügbar")
                    .accessibilityHint("")
            }
            .padding(.trailing, -4)
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 102, alignment: .leading)
        .background {
            if let cover {
                GeometryReader { g in
                    // Filled edge to edge; the sun (≈ 82 % / 65 % of the photo) sits in the right half, the horizon below
                    // the title. Drawn 12 % wider and shifted left so the sun moves towards the reference position.
                    Image(uiImage: cover).resizable().scaledToFill()
                        .frame(width: g.size.width * 1.12, height: g.size.height)
                        .offset(x: -g.size.width * 0.10)
                        .frame(width: g.size.width, height: g.size.height, alignment: .leading)
                        .clipped()
                }
                // Text side darkened (reference: the left half is calm and dark), the photo fully lit on the right.
                LinearGradient(stops: [.init(color: Color(hex: 0x05181C).opacity(0.55), location: 0), .init(color: .clear, location: 0.55)],
                               startPoint: .leading, endPoint: .trailing)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Ref.heroRadius, style: .continuous))
        .liquidGlass(.hero, cornerRadius: Ref.heroRadius)
        .overlay(RoundedRectangle(cornerRadius: Ref.heroRadius, style: .continuous)
            .strokeBorder(LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.10), .white.opacity(0.22)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 0.6))
    }
}

/// The ten steps in one glass panel (Timeline & Icon refinement): a continuous vertical line through the status nodes
/// (done: mint with a check, mint link to the next done step; open: dark node, fine light rim, small number), the line
/// icon, title, duration right-aligned in one column, chevron; hairline separators from the icon column on.
///
/// Rows: the reference's 28.6 pt (here ≈ 33 pt with the type scale). The steps are not interactive yet (no step
/// details); VoiceOver reads every step as its own element. From `.xxLarge` on the rows grow to ≥ 44 pt and wrap, so
/// they are ready to become tappable later; the page scrolls.
private struct RoutineTimeline: View {
    let steps: [RoutinesView.Step]
    let done: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Visual row pitch at standard sizes (reference 28.6 pt × the type scale ≈ 1.15).
    static let compactRow: CGFloat = 33

    private var compact: Bool { dynamicTypeSize < .xxLarge }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                row(step, index: index)
            }
        }
        .padding(.vertical, 5)
        .liquidGlass(.panel, cornerRadius: Ref.heroRadius)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Schritte der Routine (Beispieldaten)")
    }

    private func row(_ step: RoutinesView.Step, index: Int) -> some View {
        let isDone = index < done
        let ax = dynamicTypeSize.isAccessibilitySize
        return HStack(spacing: 0) {
            node(index: index, isDone: isDone).frame(width: 44)
            RoutineIcon(kind: step.icon).frame(width: 21, height: 21).padding(.leading, 3).accessibilityHidden(true)
            HStack(spacing: 0) {
                (ax ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 8))) {
                    Text(step.title).ref(13.5, .regular, .callout, tracking: -0.1).foregroundStyle(Ref.text)
                        .lineLimit(ax ? nil : 1).minimumScaleFactor(ax ? 1 : 0.9)
                        .fixedSize(horizontal: false, vertical: ax)
                    if !ax { Spacer(minLength: 0) }
                    Text("\(step.minutes) Min").ref(12.5, .regular, .subheadline).foregroundStyle(Ref.text.opacity(0.85)).monospacedDigit()
                        .frame(minWidth: 44, alignment: ax ? .leading : .trailing)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .regular)).foregroundStyle(Ref.secondary)
                    .padding(.leading, 10).padding(.trailing, 14)
                    .accessibilityHidden(true)
            }
            .padding(.leading, 16)
            .frame(maxHeight: .infinity)
            // Hairline separator from the icon column on (not below the last step).
            .overlay(alignment: .bottom) {
                if index < steps.count - 1 { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5) }
            }
        }
        .padding(.vertical, compact ? 0 : 8)
        .frame(minHeight: compact ? Self.compactRow : 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Schritt \(index + 1) von \(steps.count): \(step.title), \(step.minutes) Minuten, \(isDone ? "erledigt" : "offen")")
    }

    /// The node sits on the continuous line: above it the link to the previous step, below it the link to the next.
    private func node(index: Int, isDone: Bool) -> some View {
        ZStack {
            VStack(spacing: 0) {
                Rectangle().fill(index == 0 ? .clear : lineColor(index - 1)).frame(width: 1)
                Rectangle().fill(index == steps.count - 1 ? .clear : lineColor(index)).frame(width: 1)
            }
            ZStack {
                if isDone {
                    Circle().fill(Ref.mint)
                    Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundStyle(Color(hex: 0x05261B))
                } else {
                    Circle().fill(Color(hex: 0x0B2226))
                    Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 0.9)
                    Text("\(index + 1)").font(.system(size: 9, weight: .regular)).monospacedDigit().foregroundStyle(Ref.text)
                }
            }
            .frame(width: 18, height: 18)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .frame(maxHeight: .infinity)
        .accessibilityHidden(true)
    }

    /// Link from node `index` to the next one: mint between two done steps, otherwise a faint white.
    private func lineColor(_ index: Int) -> Color {
        index + 1 < done ? Ref.mint.opacity(0.85) : Color.white.opacity(0.22)
    }
}

/// The routine line icons, drawn after the reference on one 24 × 24 grid with one thin stroke: no filled symbols, one
/// optical size, centred in the same box.
struct RoutineIcon: View {
    enum Kind { case sun, breath, eye, runner, target, document, book, snowflake, apple, calendar }
    let kind: Kind
    var lineWidth: CGFloat = 1.15

    var body: some View {
        Group {
            if kind == .apple {
                RefLineIcon(kind: .apple, lineWidth: lineWidth)
            } else {
                Glyph(kind: kind).stroke(Color.white.opacity(0.92), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private struct Glyph: Shape {
        let kind: Kind

        func path(in rect: CGRect) -> Path {
            let s = min(rect.width, rect.height) / 24
            let ox = rect.minX + (rect.width - 24 * s) / 2, oy = rect.minY + (rect.height - 24 * s) / 2
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
            func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: ox + (x - r) * s, y: oy + (y - r) * s, width: 2 * r * s, height: 2 * r * s))
            }
            var path = Path()
            switch kind {
            case .sun:
                path.addPath(circle(12, 12, 4))
                for i in 0..<8 {
                    let a = Double(i) * .pi / 4
                    path.move(to: p(12 + 6.6 * CGFloat(cos(a)), 12 + 6.6 * CGFloat(sin(a))))
                    path.addLine(to: p(12 + 9.2 * CGFloat(cos(a)), 12 + 9.2 * CGFloat(sin(a))))
                }
            case .breath:
                // Three air lines, the upper two ending in a curl (breath / wind).
                path.move(to: p(3, 9)); path.addLine(to: p(14, 9))
                path.addCurve(to: p(14.5, 4.6), control1: p(17.6, 9), control2: p(17.4, 4.6))
                path.addQuadCurve(to: p(12.6, 6.4), control: p(12.6, 4.6))
                path.move(to: p(3, 13)); path.addLine(to: p(18, 13))
                path.addCurve(to: p(18.4, 17.6), control1: p(21.4, 13), control2: p(21.4, 17.6))
                path.addQuadCurve(to: p(16.6, 15.8), control: p(16.6, 17.6))
                path.move(to: p(5, 17)); path.addLine(to: p(11, 17))
            case .eye:
                path.move(to: p(2.5, 12)); path.addQuadCurve(to: p(21.5, 12), control: p(12, 3.6))
                path.addQuadCurve(to: p(2.5, 12), control: p(12, 20.4))
                path.addPath(circle(12, 12, 3.4))
                path.addPath(circle(12, 12, 1.1))
            case .runner:
                path.addPath(circle(14.8, 4.2, 1.7))
                path.move(to: p(13.6, 7.6)); path.addLine(to: p(11.6, 13.2))                 // torso
                path.move(to: p(13.4, 8.4)); path.addLine(to: p(16.6, 10.6)); path.addLine(to: p(18.6, 9.6))   // front arm
                path.move(to: p(13.0, 8.6)); path.addLine(to: p(9.6, 9.8)); path.addLine(to: p(8.2, 12.2))      // back arm
                path.move(to: p(11.6, 13.2)); path.addLine(to: p(14.8, 15.8)); path.addLine(to: p(13.8, 20.6))  // front leg
                path.move(to: p(11.6, 13.2)); path.addLine(to: p(9.6, 17.0)); path.addLine(to: p(5.8, 18.0))    // back leg
            case .target:
                path.addPath(circle(12, 12, 8.6))
                path.addPath(circle(12, 12, 5.2))
                path.addPath(circle(12, 12, 1.8))
            case .document:
                path.move(to: p(6, 3)); path.addLine(to: p(14, 3)); path.addLine(to: p(18.5, 7.5)); path.addLine(to: p(18.5, 21))
                path.addLine(to: p(6, 21)); path.closeSubpath()
                path.move(to: p(14, 3)); path.addLine(to: p(14, 7.5)); path.addLine(to: p(18.5, 7.5))
                for (y, w) in [(11.5, 6.5), (14.5, 6.5), (17.5, 4.0)] as [(CGFloat, CGFloat)] {
                    path.move(to: p(9, y)); path.addLine(to: p(9 + w, y))
                }
            case .book:
                for side in [-1.0, 1.0] as [CGFloat] {
                    path.move(to: p(12, 6.6))
                    path.addQuadCurve(to: p(12 + side * 9, 5.6), control: p(12 + side * 4.4, 4.4))
                    path.addLine(to: p(12 + side * 9, 18.4))
                    path.addQuadCurve(to: p(12, 19.6), control: p(12 + side * 4.4, 17.2))
                }
                path.move(to: p(12, 6.6)); path.addLine(to: p(12, 19.6))
            case .snowflake:
                for i in 0..<6 {
                    let a = Double(i) * .pi / 3 - .pi / 2
                    let dx = CGFloat(cos(a)), dy = CGFloat(sin(a))
                    path.move(to: p(12, 12)); path.addLine(to: p(12 + 9 * dx, 12 + 9 * dy))
                    // A small branch pair on each arm.
                    let bx = 12 + 6 * dx, by = 12 + 6 * dy
                    for t in [-1.0, 1.0] {
                        let b = a + t * .pi / 4
                        path.move(to: p(bx, by)); path.addLine(to: p(bx + 2.3 * CGFloat(cos(b)), by + 2.3 * CGFloat(sin(b))))
                    }
                }
            case .calendar:
                path.addRoundedRect(in: CGRect(x: ox + 3.5 * s, y: oy + 5 * s, width: 17 * s, height: 16 * s),
                                    cornerSize: CGSize(width: 2.2 * s, height: 2.2 * s))
                path.move(to: p(3.5, 9.5)); path.addLine(to: p(20.5, 9.5))
                path.move(to: p(8, 3)); path.addLine(to: p(8, 6.6))
                path.move(to: p(16, 3)); path.addLine(to: p(16, 6.6))
                for y in [13.2, 17.0] as [CGFloat] { for x in [8.0, 12.0, 16.0] as [CGFloat] { path.addPath(circle(x, y, 0.55)) } }
            case .apple:
                break
            }
            return path
        }
    }
}
#endif
