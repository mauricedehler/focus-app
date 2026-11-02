#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Home Final, Stage 2 (DEBUG only, `FOCUS_QC_PATH=glass:stage2`): the new Home structure at the reference
// positions. Header and Today's Focus are the real Stage 2 components (a real catalog drill with its real duration); the
// later sections and the tab bar are empty, labelled slots of their planned size. Preview name "Maurice" (A2: no name is
// stored yet). Nothing is read from or written to user data.
// `FOCUS_QC_NAME=<name>|-` (preview name, "-" = none), `FOCUS_QC_FOCUS_DRILL=<drill id>`, `FOCUS_QC_HOME_IMAGE=<file path>`
// (a candidate landscape from disk, see HomeFinalBackdrop).

struct HomeFinalStage2Preview: View {
    var body: some View {
        let env = ProcessInfo.processInfo.environment
        let name: String? = env["FOCUS_QC_NAME"].map { $0 == "-" ? nil : $0 } ?? "Maurice"
        let drill = DrillCatalog.all.first { $0.id == env["FOCUS_QC_FOCUS_DRILL"] } ?? PreciseSaccades.drill
        HomeFinalScaffold {
            HomeFinalHeader(greeting: HomeGreeting.lines(.morning, name: name), onProfile: {})
            TodaysFocusGlassCard(title: drill.homeTitle, spokenName: drill.name, durationSeconds: drill.nominalDurationSeconds,
                                 section: "Neuro Training", onStart: {})
                .padding(.top, HomeFinalMetrics.focusGap)
            StageSlot(label: "Etappe 3 · Bereichskarten", height: 112).padding(.top, HomeFinalMetrics.areasGap)
            StageSlot(label: "Etappe 3 · Deine Routine", height: 60).padding(.top, HomeFinalMetrics.routineGap)
            StageSlot(label: "Etappe 3 · Deine Woche", height: 152).padding(.top, HomeFinalMetrics.weekGap)
        }
        // The floating bar is an inset: content scrolls fully above it, never beneath it (like the production tab bar).
        .safeAreaInset(edge: .bottom, spacing: 8) {
            VStack(spacing: 6) {
                Text(HomeFinalBackdrop.image == nil ? "Preview-Daten (Name) · Hintergrund-Asset fehlt"
                                                     : "Preview-Daten (Name) · Hintergrund: Kandidat, nicht freigegeben")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(Color.white.opacity(0.5))
                StageSlot(label: "Etappe 6 · Tab-Bar", height: 64, radius: 32, glass: true).padding(.horizontal, 5)
            }
        }
    }
}

/// Dashed outline of a later section at its planned size.
private struct StageSlot: View {
    let label: String
    let height: CGFloat
    var radius: CGFloat = 12
    /// The floating bar slot gets its planned glass surface (content scrolls beneath it, as under the tab bar).
    var glass = false

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .strokeBorder(Color.white.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            .overlay(Text(label).font(.system(size: 11, weight: .medium)).foregroundStyle(Color.white.opacity(0.4)))
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background { if glass { Color.clear.calmGlass(.bar, in: RoundedRectangle(cornerRadius: radius, style: .continuous)) } }
            .accessibilityHidden(true)
    }
}
#endif
