#if canImport(UIKit)
import SwiftUI
import FocusCore

// Home on the mountain photograph in the arrangement of the original Home Final reference (11.11.2026,
// DesignReferences/FOCUS_HOME_FINAL_V2.png): FOCUS header left and profile right, a large left-aligned greeting, the wide
// Today's Focus card with the brain, three area tiles side by side, the routine card and a separate skills section with
// the radar. Material: the neutral Liquid Glass B (`focusLiquidGlass`); mint only for the start action and the marks.
// Real data only: no invented durations, progress bars or scores.

struct MountainHomeContent<Notices: View>: View {
    let data: SummitHomeData
    let actions: SummitHomeActions
    @ViewBuilder var notices: Notices
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private typealias Metrics = MountainHomeMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            greeting.padding(.top, Metrics.greetingTop)
            notices
            if let focus = data.focus {
                MountainFocusCard(focus: focus, start: actions.startFocus).padding(.top, Metrics.focusTop)
            }
            areas.padding(.top, Metrics.gap)
            Button(action: actions.routines) { MountainRoutineCard() }
                .buttonStyle(PressableCardStyle())
                .accessibilityHint("Öffnet die Routinen-Seite")
                .padding(.top, Metrics.gap)
            skillsSection.padding(.top, Metrics.sectionTop).id("skills")
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, Metrics.bottom)
    }

    // MARK: Header and greeting

    private var header: some View {
        HStack(alignment: .center) {
            HStack(spacing: 13) {
                Text("FOCUS").focusType(14, .regular, .footnote, tracking: 7.5).foregroundStyle(.white)
                Capsule().fill(LinearGradient(colors: [Ref.mint, Ref.mint.opacity(0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 74, height: 2)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("Focus").accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: actions.profile) {
                Image(systemName: "person").font(.system(size: 18, weight: .light)).foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .focusLiquidGlass(.standard, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profil")
        }
        .padding(.leading, 6)
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(data.greetingLines.enumerated()), id: \.offset) { _, line in
                    Text(line).focusType(32, .regular, .largeTitle, tracking: -0.3).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(data.greetingLines.joined(separator: " "))
            .accessibilityAddTraits(.isHeader)
            Text(data.line).italic().focusType(16, .regular, .callout).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Areas

    /// Three equal tiles side by side; one per row from xLarge text, so no title is cut.
    private var areas: some View {
        let oneColumn = dynamicTypeSize >= .xLarge
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: oneColumn ? 1 : 3)
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(MountainArea.all, id: \.title) { area in
                Button { area.symbol == "lungs" ? actions.breathwork() : actions.neuro() } label: {
                    MountainAreaTile(area: area)
                }
                .buttonStyle(PressableCardStyle())
                .disabled(!area.available)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(area.available ? "\(area.title), \(area.detail)" : "\(area.title), Vorschau, noch nicht verfügbar")
                .accessibilityHint(area.available ? "Öffnet den Bereich" : "")
                .accessibilityAddTraits(area.available ? .isButton : [])
            }
        }
    }

    // MARK: Skills

    /// The skills section: its title and "Zur Analyse" sit inside the glass card (12.11.2026) – over the photograph a heading
    /// would cross bright mist and snow while scrolling; on the glass it stays readable without any shade behind it.
    private var skillsSection: some View {
        let large = dynamicTypeSize.isAccessibilitySize
        return MountainSkillsCard(profile: data.skills, isSample: data.skillsAreSample) {
            (large ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "chart.bar").font(.system(size: 17, weight: .regular)).foregroundStyle(Ref.mint)
                        .accessibilityHidden(true)
                    Text("Deine Fokus-Fähigkeiten").focusType(19, .regular, .title3).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                if !large { Spacer(minLength: 6) }
                Button(action: actions.progress) {
                    HStack(spacing: 5) {
                        Text("Zur Analyse")
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }
                    .focusType(14, .regular, .subheadline)
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Öffnet den Fortschritt")
            }
        }
    }
}

/// Spacing of the reference (measured at 402 pt), with a little more room above the cards so the mountain shows.
enum MountainHomeMetrics {
    static let margin: CGFloat = 18
    static let greetingTop: CGFloat = 10
    static let focusTop: CGFloat = 196
    static let gap: CGFloat = 12
    static let sectionTop: CGFloat = 34
    static let bottom: CGFloat = 32
}

/// One area of the three tiles (the reference's wording; Performance Protocols is a preview, as in the tab bar).
struct MountainArea {
    let symbol: String
    /// Title and description as the reference sets them, line by line – a line never splits inside a word.
    let titleLines: [String]
    let detailLines: [String]
    let available: Bool
    var title: String { titleLines.joined(separator: " ") }
    var detail: String { detailLines.joined(separator: " ") }

    static let all = [
        MountainArea(symbol: "brain.head.profile", titleLines: ["Neuro", "Training"], detailLines: ["Fokus ·", "Konzentration"], available: true),
        MountainArea(symbol: "lungs", titleLines: ["Breathwork"], detailLines: ["Nervensystem", "Stress Control"], available: true),
        MountainArea(symbol: "square.3.layers.3d", titleLines: ["Performance", "Protocols"], detailLines: ["Schlaf · Energie", "Ernährung · mehr"], available: false),
    ]
}

// MARK: - Today's Focus

/// The wide Today's Focus card of the reference: the brain on the left, label, drill and its real duration in the middle,
/// the mint start action on the right (the drill's existing entry – instructions or ready screen).
struct MountainFocusCard: View {
    let focus: SummitHomeData.Focus
    let start: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 0))) {
            MountainBrain()
                .frame(width: 92, height: 78)
                .accessibilityHidden(true)
            if !stacked {
                Rectangle().fill(Color.white.opacity(0.18)).frame(width: 0.6, height: 70)
                    .padding(.leading, 12).padding(.trailing, 16)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("DEIN TAGESFOKUS").focusType(10, .semibold, .caption2, tracking: 2.4).foregroundStyle(.white.opacity(0.9))
                // 18 pt as in the original card: the longest names fit one line on the 17e (from xxLarge the system style hyphenates).
                Text(focus.title).focusType(18, .semibold, .title3, tracking: -0.3).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Image(systemName: "clock").font(.system(size: 13, weight: .light)).accessibilityHidden(true)
                    Text(FocusDurationLabel.short(seconds: focus.durationSeconds))
                    Text("·")
                    Text("Neuro Training")
                }
                .focusType(13, .regular, .subheadline).foregroundStyle(.white.opacity(0.97))
                // One line on the phone; at accessibility sizes it may wrap rather than be cut.
                .lineLimit(stacked ? nil : 1).minimumScaleFactor(stacked ? 1 : 0.85)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Dein Tagesfokus: \(focus.spokenName), \(FocusDurationLabel.spoken(seconds: focus.durationSeconds)), Neuro Training")
            Spacer(minLength: 8)
            RefPlayButton(diameter: 42, label: "\(focus.spokenName) starten", action: start)
        }
        .padding(.leading, 10).padding(.trailing, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusLiquidGlass(.prominent)
    }
}

/// The approved Brain A2 illustration (`focus-brain-a2`, unchanged), cropped to its visible pixels and fitted into its slot.
struct MountainBrain: View {
    @MainActor static let image: UIImage? = UIImage(named: "focus-brain-a2", in: .module, with: nil).flatMap(crop)

    nonisolated static func crop(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return image }
        let w = cg.width, h = cg.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = 0, maxY = 0
        for y in 0..<h { for x in 0..<w where pixels[(y * w + x) * 4 + 3] > 8 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        } }
        guard maxX > minX, maxY > minY,
              let c = cg.cropping(to: CGRect(x: minX, y: h - 1 - maxY, width: maxX - minX + 1, height: maxY - minY + 1)) else { return image }
        return UIImage(cgImage: c, scale: image.scale, orientation: .up)
    }

    var body: some View {
        if let image = Self.image {
            Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
        } else {
            Color.clear
        }
    }
}

// MARK: - Area tile

/// An area tile of the reference: line icon, title with chevron, two lines of description. No progress bar – no goals
/// exist, so a bar would suggest progress that is not there. The unavailable preview has no chevron and says "Vorschau".
struct MountainAreaTile: View {
    let area: MountainArea

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The chevron sits in the icon row, so the title keeps the tile's full width (no word is split).
            HStack(alignment: .top) {
                MountainAreaMark(area: area)
                Spacer(minLength: 0)
                if area.available {
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 12)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(area.titleLines, id: \.self) { line in
                    Text(line).focusType(15, .semibold, .subheadline).lineLimit(1).minimumScaleFactor(0.78)
                }
            }
            .foregroundStyle(.white.opacity(area.available ? 1 : 0.94))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(area.detailLines, id: \.self) { line in
                    Text(line).focusType(12, .regular, .caption1).lineLimit(1).minimumScaleFactor(0.78)
                }
            }
            .foregroundStyle(.white)
            .padding(.top, 4)
            if !area.available {
                Text("Vorschau").focusType(10, .medium, .caption2).foregroundStyle(.white.opacity(0.96))
                    .lineLimit(1).fixedSize()
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.75))
                    .padding(.top, 8)
            }
        }
        .modifier(SummitGlyphShadow())
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .focusLiquidGlass(.standard)
        .contentShape(Rectangle())
    }
}

/// The mark of an area tile (12.11.2026): the areas' own approved artwork instead of line symbols – Breathwork shows the
/// golden lungs of its page (the same cut of `bwk-header.jpg`, soft edge and warm light as there), Neuro Training the
/// glowing brain of the Neuro page (`ntr-brain.png`, cropped to the brain) with a faint mint light. The files are
/// unchanged. Performance Protocols has no artwork yet and keeps its quiet line symbol (preview).
struct MountainAreaMark: View {
    let area: MountainArea
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// The Neuro page's brain, cropped to the brain itself (source 1774 × 887 px; brain x 404–1403, y 72–803).
    @MainActor static let brain: UIImage? = Bundle.module.path(forResource: "ntr-brain", ofType: "png")
        .flatMap { UIImage(contentsOfFile: $0) }?.cgImage?
        .cropping(to: CGRect(x: 380, y: 50, width: 1048, height: 780)).map { UIImage(cgImage: $0) }

    static let height: CGFloat = 54

    var body: some View {
        Group {
            switch area.symbol {
            case "lungs": if let lungs = BreathworkHomeView.lungs { art(lungs, aspect: 350 / 316, glow: Ref.gold) } else { line }
            case "brain.head.profile": if let brain = Self.brain { art(brain, aspect: 1048 / 780, glow: Ref.mint) } else { line }
            default: line
            }
        }
        .frame(height: Self.height, alignment: .leading)
        .accessibilityHidden(true)
    }

    private func art(_ image: UIImage, aspect: CGFloat, glow: Color) -> some View {
        let size = CGSize(width: Self.height * aspect, height: Self.height)
        return Image(uiImage: image).resizable().interpolation(.high)
            .frame(width: size.width, height: size.height)
            // The same soft elliptical edge as the Breathwork logo: the dark surround fades into the glass.
            .mask(EllipticalGradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.5),
                                             .init(color: .clear, location: 1)]))
            .background {
                if !reduceTransparency {
                    Ellipse().fill(RadialGradient(colors: [glow.opacity(0.22), glow.opacity(0.06), glow.opacity(0)],
                                                  center: .center, startRadius: 0, endRadius: size.width * 0.62))
                        .frame(width: size.width * 1.5, height: size.height * 1.3)
                }
            }
    }

    private var line: some View {
        Image(systemName: area.symbol).font(.system(size: 26, weight: .light))
            .foregroundStyle(.white.opacity(area.available ? 0.95 : 0.6))
            .frame(height: 34, alignment: .leading)
    }
}

// MARK: - Routine

/// The routine card of the reference with the real state: there is no routine feature with progress yet, so the card
/// shows a quiet empty state and opens the Routinen page (its existing entry) – no invented steps or "2 von 4".
struct MountainRoutineCard: View {
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "checkmark").font(.system(size: 18, weight: .light)).foregroundStyle(.white.opacity(0.9))
                .frame(width: 46, height: 46)
                .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Deine Routine").focusType(17, .semibold, .headline).foregroundStyle(.white)
                Text("Eigene Routinen folgen in einer späteren Version.").focusType(13, .regular, .subheadline)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                .accessibilityHidden(true)
        }
        .modifier(SummitGlyphShadow())
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The slightly denser glass of the skills card: at the end of the page this card lies over the brightest snow.
        .focusLiquidGlass(.analysis)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Skills

/// The skills card of the reference: the seven-skill radar on the left, the skills with their value on the right ("–"
/// while not measured); stacked at large text sizes. Values only from `FocusSkillProfile` – never invented.
struct MountainSkillsCard<Header: View>: View {
    let profile: FocusSkillProfile
    let isSample: Bool
    @ViewBuilder let header: Header
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize >= .xLarge
        VStack(alignment: .leading, spacing: 14) {
            header
            (stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(alignment: .center, spacing: 14))) {
                SkillRadar(profile: profile, showsLabels: false)
                    .frame(maxWidth: stacked ? 220 : 130)
                    .frame(maxWidth: stacked ? .infinity : nil)
                if !stacked {
                    Rectangle().fill(Color.white.opacity(0.16)).frame(width: 0.6).padding(.vertical, 6).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(FocusSkillProfile.skills, id: \.self) { skill in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(skill.summitName).focusType(13, .regular, .footnote).foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            Text(profile.value(skill).map { "\(Int(($0 * 100).rounded()))" } ?? "–")
                                .focusType(13, .regular, .footnote).foregroundStyle(.white.opacity(0.97))
                        }
                    }
                }
                .accessibilityHidden(true)
            }
            if profile.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Noch nicht gemessen").focusType(15, .semibold, .subheadline).foregroundStyle(.white)
                    Text("Deine Werte erscheinen hier, sobald Assessments für die einzelnen Fähigkeiten ausgewertet sind.")
                        .focusType(13, .regular, .footnote).foregroundStyle(.white.opacity(0.97))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
            if isSample {
                Text("Vorschau · Beispieldaten").focusType(11, .regular, .caption2).foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusLiquidGlass(.analysis)
    }
}
#endif
