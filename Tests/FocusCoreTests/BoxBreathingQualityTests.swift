import Foundation
import CoreGraphics
import Testing
@testable import FocusCore

/// BREATH-002 Phase B5.1: safety texts, Science Layer hero, adaptive session layout, skipped holds, VoiceOver,
/// DEBUG/release separation and the BREATH-001 mode count. UI wiring as source text (FocusUI is not a test target).
@Suite struct BoxBreathingQualityTests {
    static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Labels of a session at training ms `ms` (3 s preparation first), driven like the display link.
    private func labels(_ c: BreathModeConfiguration, atTrainingMs ms: Double) -> BreathSessionLabels {
        var r = BreathSessionRun(configuration: c, userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: Self.t0)
        try? r.start(at: Self.t0)
        var t = 0.0
        while t <= 3000 + ms { _ = r.advance(toMs: t, at: Self.t0); t += 1000.0 / 60 }
        return BreathSessionLabels(frame: r.frame(atMs: 3000 + ms), configuration: c)
    }

    // 1, 2: safety texts – BREATH-002 only

    @Test func boxHasItsOwnFinishingNoteAndBreath001KeepsItsText() {
        // Classic: target 180 s, the 12th cycle runs until 192 s.
        #expect(labels(.classicBox(.classic()), atTrainingMs: 185_000).finishingNote == "Der letzte Zyklus läuft noch zu Ende.")
        #expect(labels(.classicBox(.classic()), atTrainingMs: 170_000).finishingNote == nil)
        // BREATH-001 Daily Regulation: unchanged wording after the 5-min target.
        #expect(labels(.dailyRegulation(.init()), atTrainingMs: 302_000).finishingNote == "Letzten Atemzyklus vollständig beenden.")
        #expect(BreathTexts.finishingNote == "Letzten Atemzyklus vollständig beenden.")
        #expect(BreathTexts.allUserFacing.contains(BreathTexts.finishingNote) && !BreathTexts.allUserFacing.contains(BoxBreathingTexts.finishingNote))
    }

    @Test func holdReminderAppearsInBothHoldsOnly() {
        #expect(BoxBreathingTexts.holdHint == "Locker bleiben · Nicht pressen" && BoxBreathingTexts.holdHintSpoken == "Locker bleiben, nicht pressen")
        #expect(BoxBreathing.allPhases.map(BoxBreathingTexts.holdHint) == [nil, "Locker bleiben · Nicht pressen", nil, "Locker bleiben · Nicht pressen"])
        #expect(BoxBreathingTexts.holdHint(nil) == nil && BoxBreathingTexts.holdHint(.topUp) == nil)
        #expect(BoxBreathingTexts.allUserFacing.contains(BoxBreathingTexts.holdHint) && BoxBreathingTexts.allUserFacing.contains(BoxBreathingTexts.finishingNote))
        let lower = [BoxBreathingTexts.holdHint, BoxBreathingTexts.finishingNote].joined(separator: " ").lowercased()
        for phrase in ["durchhalten", "länger", "maximal", "schaffst", "rekord"] { #expect(!lower.contains(phrase), "\(phrase)") }
    }

    @Test func holdReminderIsLaidOutOutsideTheCountdownAndForEveryStyle() throws {
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        let details = v.components(separatedBy: "private func details(pause: Bool) -> some View {")[1].components(separatedBy: "\n    }\n")[0]
        let center = v.components(separatedBy: "private func center(")[1].components(separatedBy: "\n    }\n")[0]
        // Below the square (details), never inside the centre with the countdown; not tied to Reduce Motion.
        #expect(details.contains("Text(BoxBreathingTexts.holdHint)") && !center.contains("holdHint"))
        #expect(!details.contains("reduceMotion") && !details.contains("isReduceMotionEnabled"))
        // Fixed space (opacity instead of insertion): nothing jumps when a hold starts; wraps at large text sizes.
        #expect(details.contains(".opacity(BoxBreathingTexts.holdHint(l.phase) == nil ? 0 : 1)")
            && details.contains("Text(BoxBreathingTexts.holdHint).focusFont(.statLabel)") && details.contains(".fixedSize(horizontal: false, vertical: true)"))
    }

    // 9: VoiceOver

    @Test func voiceOverReadsTheReminderWithoutRepeatingIt() throws {
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        let details = v.components(separatedBy: "private func details(pause: Bool) -> some View {")[1].components(separatedBy: "\n    }\n")[0]
        // Readable when focused, hidden outside the holds, never posted as an announcement and not "updates frequently".
        #expect(details.contains(".accessibilityLabel(BoxBreathingTexts.holdHintSpoken)")
            && details.contains(".accessibilityHidden(BoxBreathingTexts.holdHint(l.phase) == nil)"))
        #expect(!v.contains("updatesFrequently") && !v.contains("UIAccessibility.post"))
        // Spoken phase cues stay as they are (the controller posts them once per phase start).
        #expect(BoxBreathingTexts.spokenCue(.holdFull) == "Halten nach Einatmen" && BoxBreathingTexts.spokenCue(.holdEmpty) == "Halten nach Ausatmen")
    }

    // 3: Science Layer hero

    @Test func scienceHeroUsesTheCompactSquareClearOfTheTitle() throws {
        let preview = try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift")
        #expect(preview.contains("drillTitle: BoxBreathing.name, visual: .boxSquareCompact,")
            && preview.contains("figure: ScienceFigure(visual: .boxSquare,"))
        // Shared hero geometry and BREATH-001 unchanged.
        #expect(preview.contains("NeuroHero(visual: content.visual, height: 168)") && preview.contains("drillTitle: PhysiologicalSigh.name, visual: .breathCurve,"))
        let art = try text("Sources/FocusUI/Design/NeuroLineArt.swift")
        #expect(art.contains("static let boxCornersCompact = [CGPoint(x: 200, y: 64), CGPoint(x: 200, y: 12), CGPoint(x: 252, y: 12), CGPoint(x: 252, y: 64)]"))
        #expect(art.contains("static let boxCorners = [CGPoint(x: 90, y: 120), CGPoint(x: 90, y: 20), CGPoint(x: 190, y: 20), CGPoint(x: 190, y: 120)]"))
        #expect(art.contains("NeuroIllustration(visual: visual).padding(.horizontal, 28).padding(.vertical, 22)"))
        // Accessibility text sizes: the larger title would reach the square – only BREATH-002's figure steps back.
        #expect(preview.contains("var hidesHeroFigureAtLargeText = false") && preview.contains("hidesHeroFigureAtLargeText: true,")
            && preview.contains(".opacity(content.hidesHeroFigureAtLargeText && dynamicTypeSize.isAccessibilitySize ? 0 : 1)"))
        #expect(preview.components(separatedBy: "hidesHeroFigureAtLargeText: true").count == 2)          // BREATH-002 only
        // Geometry of the hero (168 pt; illustration inset 28 / 22; design 280 × 140 scaled to fit): the compact square
        // ends at y ≤ 80 pt for every iPhone width, the title block starts below ~88 pt (bottom-left overlay).
        for width in stride(from: 288.0, through: 420.0, by: 4) {
            let scale = min((width - 56) / 280, 124.0 / 140)
            let top = 22 + (124 - 140 * scale) / 2
            #expect(top + 64 * scale <= 80, "width \(width)")
            // Horizontally in the right part of the hero.
            let left = 28 + ((width - 56) - 280 * scale) / 2 + 200 * scale
            #expect(left >= width * 0.55, "width \(width)")
        }
    }

    // 4, 5, 6: adaptive layout

    @Test func squareFitsPortraitAndLandscapeOnEveryIPhone() {
        // Points: iPhone SE, 16, 16 Pro, 16 Pro Max (safe-area heights approximated).
        let portrait: [CGSize] = [CGSize(width: 375, height: 647), CGSize(width: 393, height: 793), CGSize(width: 402, height: 814),
                                  CGSize(width: 440, height: 896)]
        for size in portrait {
            #expect(!BoxSessionGeometry.isLandscape(size, compactHeight: false))
            for accessibility in [false, true] {
                let side = BoxSessionGeometry.portraitSide(size, accessibilityText: accessibility)
                #expect(side <= size.width - 32 && side <= BoxSessionGeometry.maxSide && side >= 180, "\(size) \(accessibility)")
                #expect(size.height - side >= (accessibility ? 420 : 330) || side == 180, "room for texts and controls \(size)")
            }
        }
        #expect(BoxSessionGeometry.portraitSide(CGSize(width: 402, height: 814), accessibilityText: false) == 340)
        #expect(BoxSessionGeometry.portraitSide(CGSize(width: 375, height: 647), accessibilityText: true) == 227)
        let landscape: [CGSize] = [CGSize(width: 647, height: 355), CGSize(width: 793, height: 372), CGSize(width: 814, height: 381),
                                   CGSize(width: 896, height: 419)]
        for size in landscape {
            #expect(BoxSessionGeometry.isLandscape(size, compactHeight: true))
            let side = BoxSessionGeometry.landscapeSide(size)
            #expect(side <= size.height - 64 && side <= size.width * 0.5 && side >= BoxSessionGeometry.minSide, "\(size)")
            #expect(size.width - side >= 300, "room for the controls next to it \(size)")
        }
        // The countdown always fits inside the square (two digits at most, inside the inner padding).
        for side in stride(from: BoxSessionGeometry.minSide, through: BoxSessionGeometry.maxSide, by: 10) {
            let inner = side - 2 * BoxSessionGeometry.centerInset(side: side)
            #expect(BoxSessionGeometry.countdownPointSize(side: side) * 1.3 <= inner * 0.6)
        }
    }

    @Test func layoutKeepsEveryControlReachable() throws {
        let v = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        let layout = v.components(separatedBy: "struct BoxSessionLayout: View {")[1]
        // Portrait: scrollable with large text sizes (centred otherwise), so neither square nor controls are cut off.
        #expect(layout.contains(".frame(minHeight: max(0, geo.size.height - 56 - (pinned ? Self.pauseBarHeight : 0)))") && layout.contains(".scrollBounceBehavior(.basedOnSize)"))
        // Landscape: square left, details (with the pause button) right in a scroll view – nothing cut off.
        #expect(layout.contains("HStack(alignment: .center, spacing: FocusSpacing.l)") && layout.contains("ScrollView(.vertical) { details"))
        #expect(layout.contains("BoxSessionGeometry.isLandscape(geo.size, compactHeight: verticalSizeClass == .compact)"))
        #expect(layout.contains("RoundPauseButton(action: { controller.pause() })") && layout.contains(".accessibilityLabel(\"Training unterbrechen\")"))
        #expect(layout.contains(".frame(width: 44, height: 44)"))
        // No global orientation lock.
        let project = try text("App/FocusApp.xcodeproj/project.pbxproj")
        #expect(project.contains("UIInterfaceOrientationLandscapeLeft") && !v.contains("supportedInterfaceOrientations") && !v.contains("OrientationLock"))
        // The app's existing lock (portrait unless a screen asks) is unchanged; only the debug QC entry can set landscape.
        let lock = try text("Sources/FocusUI/Support/OrientationLock.swift")
        #expect(lock.contains("public private(set) static var mask: UIInterfaceOrientationMask = .portrait"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        #expect(root.components(separatedBy: "enum QCLaunch {")[1].contains("OrientationLock.set(.landscapeRight)")
            && !root.components(separatedBy: "enum QCLaunch {")[0].contains("OrientationLock"))
    }

    // 7, 8: Reduce Motion and skipped holds

    @Test func reduceMotionAndSkippedHoldsStayAsApproved() throws {
        let p = BoxPattern.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 0)
        var r = BreathSessionRun(configuration: .customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 0, durationMinutes: 1)),
                                 userId: Fixtures.userId, appVersion: "0.1.0", device: Fixtures.device, createdAt: Self.t0)
        try r.start(at: Self.t0)
        var t = 0.0
        var events: [BreathEngineEvent] = []
        while t <= 3000 + 15_000 { events += r.advance(toMs: t, at: Self.t0); t += 1000.0 / 60 }
        let reduced = BoxSquarePresentation(frame: r.frame(atMs: t), pattern: p, style: .reducedMotion)
        #expect(reduced.dot == nil && reduced.fillLevel == nil && reduced.countdownSeconds != nil && reduced.highlightedSide != nil)
        #expect(reduced.skippedSides == [.holdFull, .holdEmpty] && !reduced.completedSides.contains(.holdFull))
        // Skipped holds: no phase start, so no haptic, no cue; no hold reminder; no permanent "0 s" in the session.
        let cues = events.flatMap { BreathModeConfiguration.customBox(.custom(hapticCues: true)).cues(for: $0, isForeground: true) }
        #expect(!cues.contains(.announcement("Halten nach Einatmen")) && !cues.contains(.announcement("Halten nach Ausatmen")))
        #expect(!events.contains { if case .phaseStarted(let m) = $0 { m.phase == .holdFull || m.phase == .holdEmpty } else { false } })
        let view = try text("Sources/FocusUI/Breathwork/BoxSquareView.swift")
        #expect(view.contains("skipped.lineDashPattern = [2, 5]") && !view.contains("\"0 s\""))
        let session = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift").components(separatedBy: "struct BoxSessionLayout: View {")[1]
        #expect(!session.contains("0 s") && !session.contains("skipped"))
    }

    // 10, 11: DEBUG / release separation, mode count

    @Test func productiveBoxScreensAreReleasedQCStaysDebugOnlyAndModesCountTwo() throws {
        // B5.2A: the productive screens are compiled into release builds …
        for path in ["Sources/FocusUI/Breathwork/BoxBreathingViews.swift", "Sources/FocusUI/Breathwork/BoxSquareView.swift"] {
            #expect(try text(path).hasPrefix("#if canImport(UIKit)"), "\(path)")
        }
        // … the Science Layer stays debug-only.
        #expect(try text("Sources/FocusUI/Screens/ScienceLayerPreview.swift").hasPrefix("#if DEBUG && canImport(UIKit)"))
        let root = try text("Sources/FocusUI/Navigation/RootView.swift")
        let qc = root.components(separatedBy: "enum QCLaunch {")[1]
        // The whole QC entry (box paths included) sits in the debug-only block.
        let before = root.components(separatedBy: "enum QCLaunch {")[0]
        #expect(before.components(separatedBy: "#if DEBUG && canImport(UIKit)").last?.contains("#endif") == false)
        #expect(qc.contains("private static func boxConfiguration(") && qc.contains("case \"xstart\""))
        let registry = try DrillCatalog.registry()
        #expect(DrillCatalog.breathworkDrillIds.contains(BoxBreathing.drillId) && registry.drill(id: BoxBreathing.drillId) == BoxBreathing.drill)
        #expect(BreathMode.modes(forDrill: BoxBreathing.drillId).count == 2)
        // Mode count: BREATH-001 shows its own two modes again (not every breathwork mode).
        let names = try text("Sources/FocusUI/Support/DisplayNames.swift")
        #expect(names.contains("case PhysiologicalSigh.drillId: BreathMode.modes(forDrill: PhysiologicalSigh.drillId).count")
            && !names.contains("BreathMode.allCases.count"))
        #expect(BreathMode.modes(forDrill: PhysiologicalSigh.drillId).count == 2 && BreathMode.allCases.count == 5)   // + BREATH-004
        // BREATH-002 display metadata: the square, its own two modes and the intro's equipment wording; BREATH-001 unchanged.
        #expect(names.contains("case BoxBreathing.drillId: .boxSquare")
            && names.contains("case BoxBreathing.drillId: BreathMode.modes(forDrill: BoxBreathing.drillId).count")
            && names.contains("case BoxBreathing.drillId: BoxBreathingTexts.equipment"))
        #expect(names.contains("case PhysiologicalSigh.drillId: .breathCurve") && names.contains("case PhysiologicalSigh.drillId: BreathTexts.equipment"))
        #expect(BoxBreathingTexts.equipment == "Nur deine Atmung")
    }

    // Ready screen: the phase line follows the pattern (a skipped 0-s hold is not named)

    @Test func readyPointsNameOnlyThePhasesThatHappen() throws {
        #expect(BoxBreathingTexts.readyPoints == BoxBreathingTexts.readyPoints(.classic))
        #expect(BoxBreathingTexts.readyPoints[1] == "Einatmen, halten, ausatmen, halten – im ruhigen Takt")
        let skipFull = BoxPattern(inhaleMs: 4000, holdFullMs: 0, exhaleMs: 6000, holdEmptyMs: 2000)
        let skipEmpty = BoxPattern(inhaleMs: 4000, holdFullMs: 2000, exhaleMs: 6000, holdEmptyMs: 0)
        let noHolds = BoxPattern(inhaleMs: 4000, holdFullMs: 0, exhaleMs: 6000, holdEmptyMs: 0)
        #expect(BoxBreathingTexts.readyPoints(skipFull)[1] == "Einatmen, ausatmen, halten – im ruhigen Takt")
        #expect(BoxBreathingTexts.readyPoints(skipEmpty)[1] == "Einatmen, halten, ausatmen – im ruhigen Takt")
        #expect(BoxBreathingTexts.readyPoints(noHolds)[1] == "Einatmen, ausatmen – im ruhigen Takt")
        for p in [skipFull, skipEmpty, noHolds] { #expect(BoxBreathingTexts.readyPoints(p).count == 3) }
        let view = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        #expect(view.contains("points: BoxBreathingTexts.readyPoints(box.pattern)"))
    }

    // Accessibility text sizes: the protocol facts stack label over value instead of splitting words

    @Test func protocolFactsStackWithAccessibilityTextSizes() throws {
        let view = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        let row = try #require(view.components(separatedBy: "private struct BoxFactRow: View {").last)
        #expect(row.contains("if dynamicTypeSize.isAccessibilitySize {") && row.contains("VStack(alignment: .leading")
            && row.contains(".accessibilityElement(children: .combine)") && row.contains("LabeledContent(title, value: value)"))
        // Every box fact uses it (protocol list, Custom steppers and totals); the shared BREATH-001 layouts are untouched.
        #expect(view.components(separatedBy: "LabeledContent(").count == 2 && view.components(separatedBy: "BoxFactRow(title:").count == 9)
        let sigh = try text("Sources/FocusUI/Breathwork/BreathworkIntroViews.swift")
        #expect(!sigh.contains("BoxFactRow"))
    }

    // Ready screen: haptics and end sound survive the mandatory instructions (device QA finding, 2026-10-29)

    @Test func readyOptionsSurviveTheMandatoryInstructions() throws {
        let view = try text("Sources/FocusUI/Breathwork/BoxBreathingViews.swift")
        let ready = try #require(view.components(separatedBy: "struct BoxReadyView: View {").last?.components(separatedBy: "private var isCustom").first)
        // The instructions return to `.boxReady(configuration)`, which rebuilds the screen: its state must come from that configuration.
        #expect(ready.contains("_haptics = State(initialValue: options?.hapticCues ?? false)")
            && ready.contains("_sound = State(initialValue: options?.completionSound ?? false)")
            && !ready.contains("@State private var haptics = false") && !ready.contains("@State private var sound = false"))
        #expect(view.contains("onFinish: { BoxIntro.markCompleted(configuration); router.show(.boxReady(configuration)) }"))
        // The configuration carries both options into the session record.
        let c = BreathModeConfiguration.customBox(.custom(inhaleSeconds: 4, holdFullSeconds: 0, exhaleSeconds: 6, holdEmptySeconds: 2,
                                                          durationMinutes: 1, hapticCues: true, completionSound: true))
        guard case .customBox(let b) = c else { Issue.record("custom"); return }
        #expect(b.hapticCues && b.completionSound)
        #expect(c.cues(for: .phaseStarted(BreathPhaseMark(cycle: 1, phase: .inhale, plannedTrainingMs: 0)), isForeground: true).contains(.haptic))
    }
}
