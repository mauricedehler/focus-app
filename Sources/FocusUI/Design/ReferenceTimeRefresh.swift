#if canImport(UIKit)
import SwiftUI
import UIKit
import FocusCore

/// V7.5/V8: renews a screen's one reference time (`now`) only when something visible can change – at the next greeting
/// boundary or midnight (`HomeClock.nextRefresh`, one scheduled wake-up, no polling timer), on a system time change
/// (midnight, time zone, clock) and on return to the app when the day or the time of day changed. Used by Home and
/// Progress, so both always show the same day, week, month and year.
struct ReferenceTimeRefresh: ViewModifier {
    @Binding var now: Date
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in now = .now }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active, HomeClock.isStale(shown: now, now: .now) { now = .now }
            }
            .task(id: now) {
                // Sleeps until the next moment a text can change; a new `now` restarts it, leaving the view cancels it.
                let wait = HomeClock.nextRefresh(after: now).timeIntervalSince(.now)
                try? await Task.sleep(for: .seconds(max(1, wait)))
                if !Task.isCancelled { now = .now }
            }
    }
}

extension View {
    func referenceTimeRefresh(_ now: Binding<Date>) -> some View { modifier(ReferenceTimeRefresh(now: now)) }
}
#endif
