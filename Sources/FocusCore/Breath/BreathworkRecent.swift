import Foundation

// Breathwork "Zuletzt genutzt" (08.11.2026): the breathing exercise last used, read from the stored sessions only – no
// second store, no invented history. Presentation and navigation only; the exercises themselves are not touched.

public enum BreathworkRecent {
    /// The most recently used breathing mode that can still be opened from the Breathwork areas.
    public struct Entry: Sendable, Equatable {
        public let mode: BreathMode
        /// Start of the session it comes from.
        public let date: Date
        /// The session ended regularly (false: ended early, or still open after an app end).
        public let completed: Bool

        public init(mode: BreathMode, date: Date, completed: Bool) {
            self.mode = mode; self.date = date; self.completed = completed
        }
    }

    /// Every mode a Breathwork area offers today (`BreathworkCategory.modes`).
    public static var availableModes: Set<BreathMode> { Set(BreathworkCategory.allCases.flatMap(\.modes)) }

    /// The newest breathwork session with real breathing time whose mode is still offered. Ended-early sessions count –
    /// the exercise was used – but a session without breathing time (left during the preparation) does not. Sessions
    /// of exercises without an entry in the areas (e.g. Breath & Focus, or a mode that no longer exists) are skipped,
    /// so the shortcut never leads to an exercise that cannot be opened. Equal start times: the later record wins.
    public static func lastUsed(_ sessions: [SessionRecord], available: Set<BreathMode> = availableModes) -> Entry? {
        var best: (record: SessionRecord, mode: BreathMode)?
        for s in sessions {
            guard let mode = s.breathwork?.modeId, available.contains(mode), TrainingActivity.activeSeconds(s) > 0 else { continue }
            if best == nil || s.createdAt >= best!.record.createdAt { best = (s, mode) }
        }
        return best.map { Entry(mode: $0.mode, date: $0.record.createdAt, completed: $0.record.phase == .completed) }
    }

    /// The exercise's name for the shortcut, with the area where one exercise has several modes, e.g.
    /// "Physiologischer Seufzer · Quick Reset" or "Box Breathing – Classic".
    public static func title(_ mode: BreathMode) -> String {
        switch mode {
        case .quickReset: "\(PhysiologicalSigh.name) · \(BreathworkCategory.quickReset.title)"
        case .dailyRegulation: "\(PhysiologicalSigh.name) · \(BreathworkCategory.dailyRegulation.title)"
        case .classicBox, .customBox, .fourSevenEight: BreathworkCategory.modeTitle(mode)
        }
    }
}
