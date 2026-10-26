#if canImport(UIKit)
import SwiftUI

// Training screen layouts (reference: middle screen). Presentation only: the controllers, engines, timing and stimuli
// of the drills are untouched. Nothing here moves or animates; values change at most once per second.
// EXECUTE chrome: uses only the frozen `TrainingChrome` values and styles below, never the evolving design tokens.

/// Screen-free drills (real-world modes, Konvergenz & Divergenz): header with close and "TRAINING", time progress,
/// title, one line of instruction, the countdown in the centre and the round pause button. No rings or fixation
/// target are drawn – the user looks at the real world, not at the screen. The background stays pure black (#000000)
/// as specified by the drills; the reference's near-black #070D0C is visually indistinguishable.
struct CountdownTrainingLayout: View {
    let title: String
    let instruction: String
    let timerText: String
    let isPreparation: Bool
    /// Elapsed share of the training time (0…1); nil during the preparation.
    let progress: Double?
    let showsControls: Bool
    let onClose: () -> Void
    let onPause: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("TRAINING").focusFont(.screenLabel).foregroundStyle(TrainingChrome.textSecondary)
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "xmark").font(.system(size: 19, weight: .light)).foregroundStyle(TrainingChrome.textPrimary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Training unterbrechen")
                    .opacity(showsControls ? 1 : 0)
                    Spacer()
                }
            }
            .padding(.horizontal, FocusSpacing.xs)
            ProgressTrack(value: progress ?? 0)
                .frame(width: 240)
                .padding(.top, FocusSpacing.l)
            VStack(spacing: FocusSpacing.xs) {
                Text(title).focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary).multilineTextAlignment(.center)
                Text(instruction).focusFont(.body).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
            }
            .padding(.horizontal, FocusSpacing.l)
            .padding(.top, FocusSpacing.xl + 12)
            Spacer()
            VStack(spacing: FocusSpacing.xs) {
                Label(isPreparation ? "Vorbereitung" : "Zeit", systemImage: "stopwatch")
                    .focusFont(.statLabel).foregroundStyle(TrainingChrome.textSecondary)
                Text(timerText)
                    .font(.system(size: 64, weight: .light).monospacedDigit())
                    .foregroundStyle(TrainingChrome.textPrimary.opacity(0.9))
            }
            Spacer()
            RoundPauseButton(action: onPause)
                .opacity(showsControls ? 1 : 0)
                .disabled(!showsControls)
                .padding(.bottom, FocusSpacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .transaction { $0.animation = nil }
    }
}

/// Pause overlay shared by all drills: same two actions as before (resume, end), restyled.
struct TrainingPausedOverlay: View {
    let backgrounded: Bool
    let onResume: () -> Void
    let onEnd: () -> Void

    var body: some View {
        VStack(spacing: FocusSpacing.m) {
            Text("Pausiert").focusFont(.trainingScreenTitle).foregroundStyle(TrainingChrome.textPrimary)
            if backgrounded {
                Text("Die App war im Hintergrund. Die Übungszeit ist angehalten.")
                    .focusFont(.secondary).foregroundStyle(TrainingChrome.textSecondary).multilineTextAlignment(.center)
            }
            Button("Fortsetzen", action: onResume).buttonStyle(TrainingPrimaryButtonStyle()).frame(maxWidth: 260)
                .padding(.top, FocusSpacing.xs)
            Button("Training beenden", action: onEnd).buttonStyle(TrainingSecondaryButtonStyle()).frame(maxWidth: 260)
        }
        .padding(FocusSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(FocusColor.backgroundPrimary.opacity(0.94).ignoresSafeArea())
    }
}

/// Pause overlay buttons with the frozen pre-V5 look (capsule, capitals, 44 pt).
struct TrainingPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.textCase(.uppercase)
            .focusFont(.trainingButton)
            .foregroundStyle(FocusColor.textOnAccent)
            .frame(maxWidth: .infinity, minHeight: TrainingChrome.buttonHeight)
            .background(FocusColor.primaryGradient, in: Capsule())
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct TrainingSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.textCase(.uppercase)
            .focusFont(.trainingButton)
            .foregroundStyle(TrainingChrome.textPrimary)
            .frame(maxWidth: .infinity, minHeight: TrainingChrome.buttonHeight)
            .background(FocusColor.surfacePrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(FocusColor.accentMuted.opacity(0.6), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Small, discreet control text for the landscape display trainings (kept inside the areas their layouts reserve).
struct TrainingControlLabelStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .focusFont(.statLabel)
            .foregroundStyle(TrainingChrome.textSecondary.opacity(configuration.isPressed ? 0.5 : 0.75))
    }
}
#endif
