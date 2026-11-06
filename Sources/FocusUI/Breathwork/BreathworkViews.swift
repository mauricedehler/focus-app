#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Breathwork tab: the breathwork drills (`DrillCatalog.breathwork`, registered like every drill, offered only here).
/// One source of truth: the card reads the `DrillDefinition`; the entry is the shared `.neuroDrill(id)` route.
struct BreathworkOverviewView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Breathwork")
                SectionLabel(text: "Atemübungen").padding(.horizontal, 4)
                ForEach(model.breathworkDrills) { drill in
                    BreathworkCard(drill: drill)
                }
                Text("Weitere Atemübungen folgen.")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted).padding(.horizontal, 4)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
    }
}

/// One breathwork drill in the library: icon, category, name, original name, modes. The whole card opens DISCOVER.
struct BreathworkCard: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let drill: DrillDefinition

    var body: some View {
        Button { router.show(.neuroDrill(drill.id)) } label: {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    // Large text: icon and chevron above, the text gets the full width – words are never split (D-001).
                    VStack(alignment: .leading, spacing: FocusSpacing.s) {
                        HStack {
                            BreathworkIcon(symbol: drill.breathworkSymbol, size: 48)
                            Spacer(minLength: 0)
                            chevron
                        }
                        texts
                    }
                } else {
                    HStack(alignment: .center, spacing: FocusSpacing.m) {
                        BreathworkIcon(symbol: drill.breathworkSymbol, size: 48)
                        texts
                        Spacer(minLength: 0)
                        chevron
                    }
                }
            }
            .padding(FocusSpacing.card)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(FocusColor.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous).strokeBorder(FocusColor.borderDefault, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([drill.name, drill.breathworkSubtitle, drill.category.shortDisplayName, drill.breathworkMetaSpoken]
            .compactMap { $0 }.joined(separator: ". "))
        .accessibilityHint("Öffnet die Einführung")
        .accessibilityAddTraits(.isButton)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionLabel(text: drill.category.shortDisplayName, color: FocusColor.sageGreen)
            Text(drill.name).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle = drill.breathworkSubtitle {
                Text(subtitle).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let meta = drill.breathworkMeta {
                Label(meta, systemImage: "clock")
                    .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
    }
}

/// Icon in a dark disc with a Sage Green hairline.
struct BreathworkIcon: View {
    let symbol: String
    var size: CGFloat

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.4, weight: .light))
            .foregroundStyle(FocusColor.sageGreen)
            .frame(width: size, height: size)
            .background(FocusColor.backgroundSecondary, in: Circle())
            .overlay(Circle().strokeBorder(FocusColor.sageGreen.opacity(0.25), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

extension DrillDefinition {
    /// Breathwork library metadata (nil for other drills).
    var breathworkSubtitle: String? {
        switch id {
        case PhysiologicalSigh.drillId: PhysiologicalSigh.englishName
        case BoxBreathing.drillId: BoxBreathingTexts.subtitle
        case FourSevenEight.drillId: FourSevenEightTexts.subtitle
        default: nil
        }
    }

    var breathworkMeta: String? {
        switch id {
        case PhysiologicalSigh.drillId: BreathTexts.cardMeta
        case BoxBreathing.drillId: BoxBreathingTexts.cardMeta
        case FourSevenEight.drillId: FourSevenEightTexts.durationText
        default: nil
        }
    }

    var breathworkMetaSpoken: String? {
        switch id {
        case PhysiologicalSigh.drillId: BreathTexts.cardMetaSpoken
        case BoxBreathing.drillId: BoxBreathingTexts.cardMetaSpoken
        case FourSevenEight.drillId: "4 Zyklen, etwa 1 Minute"
        default: nil
        }
    }

    /// Card and history symbol: the wind for BREATH-001, a square for BREATH-002, the moon for BREATH-004 (Sleep &
    /// Recovery) – Sage Green like every breathwork icon.
    var breathworkSymbol: String {
        switch id {
        case BoxBreathing.drillId: "square"
        case FourSevenEight.drillId: "moon"
        default: "wind"
        }
    }
}
#endif
