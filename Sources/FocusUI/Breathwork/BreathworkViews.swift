#if canImport(UIKit)
import SwiftUI
import FocusCore

/// Breathwork tab: the library of breathing exercises (v1: Physiologischer Seufzer). Overview and detail only – the
/// breathing guide and the explanations follow in a separate step.
struct BreathworkOverviewView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                ScreenHeader(title: "Breathwork")
                SectionLabel(text: "Atemübungen").padding(.horizontal, 4)
                ForEach(BreathworkCatalog.all) { exercise in
                    BreathworkCard(exercise: exercise)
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

/// One breathing exercise in the library: icon, category, name, original name, duration. The whole card opens the
/// detail page.
struct BreathworkCard: View {
    @Environment(AppRouter.self) private var router
    let exercise: BreathworkExercise

    var body: some View {
        Button { router.show(.breathworkExercise(exercise.id)) } label: {
            HStack(alignment: .center, spacing: FocusSpacing.m) {
                BreathworkIcon(symbol: exercise.symbol, size: 48)
                VStack(alignment: .leading, spacing: 4) {
                    SectionLabel(text: exercise.category.displayName, color: FocusColor.sageGreen)
                    Text(exercise.name).focusFont(.cardTitle).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(exercise.originalName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Label(exercise.durationText, systemImage: "clock")
                        .focusFont(.statLabel).foregroundStyle(FocusColor.textMuted)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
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
        .accessibilityLabel("\(exercise.name), \(exercise.originalName). \(exercise.category.displayName), \(exercise.format), \(exercise.durationMinutes) Minuten")
        .accessibilityHint("Öffnet die Übung")
        .accessibilityAddTraits(.isButton)
    }
}

/// Detail page of one exercise. No start yet: the guided session is a separate step.
struct BreathworkDetailView: View {
    let exerciseId: String

    var body: some View {
        Group {
            if let exercise = BreathworkCatalog.exercise(id: exerciseId) {
                content(exercise)
            } else {
                Text("Übung nicht gefunden.").focusFont(.body).foregroundStyle(FocusColor.textMuted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(FocusColor.backgroundPrimary.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ exercise: BreathworkExercise) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FocusSpacing.screen) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionLabel(text: exercise.category.displayName, color: FocusColor.sageGreen)
                    Text(exercise.name).focusFont(.greeting).foregroundStyle(FocusColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(exercise.originalName).focusFont(.secondary).foregroundStyle(FocusColor.textSecondary)
                }
                .padding(.horizontal, 4)
                .padding(.top, FocusSpacing.xs)
                BreathworkStage(symbol: exercise.symbol)
                // Side by side while it fits, otherwise stacked – words are never split (D-001).
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: FocusSpacing.xs) { facts(exercise) }.fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: FocusSpacing.xs) { facts(exercise) }
                }
                Text(exercise.summary).focusFont(.body).foregroundStyle(FocusColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                FocusCard {
                    HStack(alignment: .top, spacing: FocusSpacing.s) {
                        Image(systemName: "hourglass").font(.system(size: 15, weight: .light))
                            .foregroundStyle(FocusColor.textMuted).accessibilityHidden(true)
                        Text("Die geführte Atemübung und die Erklärungen folgen in Kürze.")
                            .focusFont(.secondary).foregroundStyle(FocusColor.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.horizontal, FocusSpacing.screen)
            .padding(.bottom, FocusSpacing.l)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private func facts(_ exercise: BreathworkExercise) -> some View {
        InfoTile(label: "Kategorie", value: exercise.category.displayName)
        InfoTile(label: "Format", value: exercise.format)
        InfoTile(label: "Dauer", value: "\(exercise.durationMinutes) Min")
    }
}

/// Icon in a dark disc with a Sage Green hairline (card and stage).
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

/// Static hero of the detail page: concentric hairline rings around the icon. No motion – the breathing animation is
/// a separate step.
private struct BreathworkStage: View {
    let symbol: String

    var body: some View {
        ZStack {
            ForEach(Array([150.0, 116, 84].enumerated()), id: \.offset) { i, d in
                Circle().strokeBorder(FocusColor.sageGreen.opacity(0.10 + Double(i) * 0.06), lineWidth: 0.5)
                    .frame(width: d, height: d)
            }
            BreathworkIcon(symbol: symbol, size: 60)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 190)
        .background(LinearGradient(colors: [FocusColor.surfacePrimary, FocusColor.backgroundSecondary], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: FocusSpacing.cardRadius, style: .continuous)
            .strokeBorder(FocusColor.sageGreen.opacity(0.25), lineWidth: 1))
        .accessibilityHidden(true)
    }
}
#endif
