import Foundation
import Testing
@testable import FocusCore

/// V9 premium breathing figures: they draw exactly the existing engine presentation (curve / square), have no clock or
/// animation of their own, honour Reduce Motion, and the protocols they draw are unchanged.
@Suite struct PremiumBreathFiguresTests {
    private func text(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private var figures: String { get throws { try text("Sources/FocusUI/Breathwork/PremiumBreathFigures.swift") } }
    /// Code only – the doc comments may name what is deliberately absent ("no gold", "no real-time blur").
    private var code: String {
        get throws {
            try figures.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        }
    }

    @Test func bothFiguresDrawTheExistingPresentationOnly() throws {
        let f = try figures
        #expect(f.contains("final class PremiumBreathWaveView: UIView, BreathFigureView"))
        #expect(f.contains("final class PremiumBoxSquareView: UIView, BreathFigureView"))
        #expect(f.contains("draw(BreathCurvePresentation(frame: frame, pattern: pattern, style: style))"))
        #expect(f.contains("let p = BoxSquarePresentation(frame: frame, pattern: pattern, style: style)"))
        #expect(f.contains("let l = BreathCurveLayout(pattern: pattern, rect: rect)"))
        #expect(f.contains("BoxSquarePresentation.side(phase)") && f.contains("viewPoint(p.dot ?? s.to)"))
        // No mirrored second wave below the baseline (removed after the device check, 2026-10-30).
        #expect(!f.contains("reflection"))
        // Side names sized once for the bold weight – the current side's name is never truncated („Halt…“).
        #expect(f.contains("UIFont.systemFont(ofSize: 12, weight: .bold)") && !f.contains("sizeToFit()"))
    }

    @Test func noClockNoAnimationNoBlur() throws {
        let f = try code
        for forbidden in ["Timer", "CADisplayLink", "Date()", ".now", "withAnimation", "CABasicAnimation", "UIView.animate",
                          "UIVisualEffectView", "CIFilter", "blur", "TimelineView", "DispatchQueue"] {
            #expect(!f.contains(forbidden), "\(forbidden)")
        }
        // Every layer without implicit animations; every change inside a transaction with actions disabled.
        #expect(f.contains("l.actions = [\"position\": NSNull(), \"path\": NSNull(), \"hidden\": NSNull(), \"opacity\": NSNull()"))
        #expect(f.components(separatedBy: "CATransaction.setDisableActions(true)").count - 1 == 4)
    }

    @Test func reduceMotionAndDimmingFollowThePresentation() throws {
        let f = try figures
        // Curve: the point only when the presentation shows it, the highlighted phase otherwise; dimmed in preparation/pause.
        #expect(f.contains("if p.showsDot, let ms = p.cycleMs {") && f.contains("if let phase = p.highlightedPhase {"))
        // Square: point only when the presentation has one (nil with Reduce Motion), the whole side otherwise.
        #expect(f.contains("if let d = p.dot {"))
        #expect(f.components(separatedBy: "layer.opacity = p.dimmed ? 0.45 : 1").count - 1 == 2)
        // Decorative for VoiceOver: the phase texts of the session screen carry the information.
        #expect(f.components(separatedBy: "accessibilityElementsHidden = true").count - 1 == 2)
    }

    @Test func boxBreathingStaysGreenAndTheProtocolsAreUnchanged() throws {
        let f = try code
        #expect(!f.contains("warmGold") && !f.contains("gold"))
        // The figures read the protocols; they never define timing.
        for forbidden in ["inhaleMs:", "holdFullMs:", "durationMs =", "cycleMs ="] { #expect(!f.contains(forbidden), "\(forbidden)") }
        #expect(BreathPattern.designDefault.inhaleMs == 2000 && BreathPattern.designDefault.topUpMs == 800 && BreathPattern.designDefault.exhaleMs == 6000)
        let box = BoxBreathingConfiguration.classic().pattern
        #expect(BoxBreathing.allPhases.map { box.durationMs($0) } == [4000, 4000, 4000, 4000])
    }
}
