import Foundation

// FOCUS Home Final, Stage 2: the texts of the new Home header and Today's Focus card as pure, testable rules. The name
// is optional (A2): without one the greeting stays a single line; nothing is invented. Durations are the drill's real
// nominal duration (A7).

public enum HomeGreeting {
    /// UserDefaults key of the optional first name (Profil › Dein Name). Stored on its own – never in `profile.json`.
    public static let nameKey = "focus.profile.displayName"

    /// "Guten Morgen" / "Guten Tag" / "Guten Abend" – the existing time-of-day periods of `HomeClock`.
    public static func salutation(_ period: HomeClock.Period) -> String {
        switch period {
        case .morning: "Guten Morgen"
        case .day: "Guten Tag"
        case .evening: "Guten Abend"
        }
    }

    /// The greeting lines as in the reference: "Guten Morgen," / "Maurice" with a name, "Guten Morgen" without one.
    /// The name is trimmed; an empty name counts as none.
    public static func lines(_ period: HomeClock.Period, name: String?) -> [String] {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? [salutation(period)] : [salutation(period) + ",", trimmed]
    }
}

public enum FocusDurationLabel {
    /// Short duration of a drill for the Today's Focus card: "30 s" under a minute, "4 Min" for whole minutes,
    /// "≈ 4 Min" when rounded (the reference's style). Never shorter than the real duration suggests: 90 s → "≈ 2 Min".
    public static func short(seconds: Int) -> String {
        guard seconds >= 60 else { return "\(max(seconds, 0)) s" }
        if seconds % 60 == 0 { return "\(seconds / 60) Min" }
        return "≈ \(Int((Double(seconds) / 60).rounded())) Min"
    }

    /// Spoken form for VoiceOver ("30 Sekunden", "etwa 4 Minuten").
    public static func spoken(seconds: Int) -> String {
        guard seconds >= 60 else { return seconds == 1 ? "1 Sekunde" : "\(max(seconds, 0)) Sekunden" }
        let minutes = Int((Double(seconds) / 60).rounded())
        let unit = minutes == 1 ? "Minute" : "Minuten"
        return seconds % 60 == 0 ? "\(minutes) \(unit)" : "etwa \(minutes) \(unit)"
    }
}
