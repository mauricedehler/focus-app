import Foundation

/// V9 Dynamic Alpine Breathwork: the landscape behind a breathwork session – a visual addition only, never a
/// requirement for the exercise and never stored with the session (docs/design/V9_DESIGN_STUDY.md §11–12).
/// Signature environment: the Stellisee with the Matterhorn, at sunrise and at sunset (real photographs, CC BY-SA 4.0).
public enum BreathworkLandscape: String, Sendable, CaseIterable {
    case sunrise, sunset
}

/// Which landscape a session shows, from the local device time only (no location, no weather or other service).
/// The choice is made once when a session starts; pausing, resuming or a change of the time of day during the session
/// never change it – the caller keeps the value for the whole session.
public enum BreathworkLandscapeSchedule {
    /// 05:00–17:59 Alpine Sunrise, 18:00–04:59 Alpine Sunset. The one place where the boundaries are configured.
    public static let sunriseStartHour = 5
    public static let sunsetStartHour = 18

    /// The landscape for a session starting at `date`, read in `calendar` (the device calendar and time zone).
    public static func landscape(at date: Date, calendar: Calendar = .current) -> BreathworkLandscape {
        let hour = calendar.component(.hour, from: date)
        return (sunriseStartHour..<sunsetStartHour).contains(hour) ? .sunrise : .sunset
    }
}
