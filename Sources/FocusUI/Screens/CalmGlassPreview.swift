#if DEBUG && canImport(UIKit)
import SwiftUI
import FocusCore

// FOCUS Home Final – DEBUG review pages (`FOCUS_QC_PATH=glass:<page>`); nothing is read from or written to user data:
// - `glass:final`   the approved Home page with labelled sample data (HomeFinalPage.swift);
// - `glass:stage2`  the isolated Stage 2 header and Today's Focus (HomeFinalPreview.swift);
// - `glass:stage3`  the Stage 3 concept (not approved, kept for reference; HomeFinalStage3Concept.swift);
// - `glass:routinen` the Routinen page (RoutinesView.swift; also `FOCUS_QC_PATH=routines`);
// - `glass:neuro`    the Neuro Training page with its own tab bar (NeuroTrainingView.swift; in the app: the Neuro tab).
// `FOCUS_QC_GLASS=reduce-transparency|increase-contrast|reduce-motion` forces an accessibility fallback.

enum CalmGlassPreviewPage: String {
    case final, stage2, stage3, routinen, neuro
}

enum CalmGlassPreviewMode: String, CaseIterable, Hashable {
    case standard
    case reduceTransparency = "reduce-transparency"
    case increaseContrast = "increase-contrast"
    case reduceMotion = "reduce-motion"

    var override: CalmGlassAccessibilityOverride {
        switch self {
        case .standard: CalmGlassAccessibilityOverride()
        case .reduceTransparency: CalmGlassAccessibilityOverride(reduceTransparency: true)
        case .increaseContrast: CalmGlassAccessibilityOverride(increaseContrast: true)
        case .reduceMotion: CalmGlassAccessibilityOverride(reduceMotion: true)
        }
    }

    static var launchMode: CalmGlassPreviewMode {
        ProcessInfo.processInfo.environment["FOCUS_QC_GLASS"].flatMap(CalmGlassPreviewMode.init(rawValue:)) ?? .standard
    }
}

struct CalmGlassPreview: View {
    let page: CalmGlassPreviewPage

    init(page: String) { self.page = CalmGlassPreviewPage(rawValue: page) ?? .final }

    var body: some View {
        Group {
            switch page {
            case .final: HomeReferencePreview()
            case .stage2: HomeFinalStage2Preview()
            case .stage3: HomeFinalStage3Concept()
            case .routinen: RoutinesView()
            case .neuro: NeuroTrainingView(showsTabBar: true)
            }
        }
        .environment(\.calmGlassOverride, CalmGlassPreviewMode.launchMode.override)
        .toolbar(.hidden, for: .navigationBar)
    }
}
#endif
