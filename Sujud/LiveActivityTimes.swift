//
//  LiveActivityTimes.swift
//  Sujud
//

#if os(iOS)
import CoreLocation
import SwiftUI

/// Today's prayer times. Tapping the countdown at the top starts a Live
/// Activity with it, and tapping it again stops it.
struct LiveActivityTimes: View {
    let location: CLLocation
    @Environment(\.scenePhase) private var scenePhase
    @Environment(FlightDeck.self) private var flightDeck
    /// The prayer time the running Live Activity counts down to.
    @State private var countingDownTo: Date?
    @State private var starts = 0
    @State private var stops = 0
    @State private var failures = 0

    var body: some View {
        PrayerTimesView(
            timetable: { Timetable(location: location) },
            isSelected: isCountingDown(to:),
            onTitleTap: toggle
        )
        .sensoryFeedback(.success, trigger: starts)
        .sensoryFeedback(.impact(weight: .light), trigger: stops)
        .sensoryFeedback(.error, trigger: failures)
        .onChange(of: scenePhase, initial: true) { _, phase in
            // It may have been dismissed from the Lock Screen.
            if phase == .active {
                countingDownTo = PrayerLiveActivity.current
            }
        }
    }

    private func isCountingDown(to event: PrayerEvent) -> Bool {
        guard let countingDownTo else { return false }
        return abs(event.date.timeIntervalSince(countingDownTo)) < 1
    }

    private func toggle(_ next: PrayerEvent, from frame: CGRect) {
        if isCountingDown(to: next) {
            PrayerLiveActivity.end()
            countingDownTo = nil
            stops += 1
        } else if PrayerLiveActivity.start(for: next) {
            countingDownTo = next.date
            flightDeck.flight = LiveActivityFlight(
                source: frame,
                name: next.prayer.shortName,
                countdown: Countdown.string(from: .now, to: next.date)
            )
            starts += 1
        } else {
            failures += 1
        }
    }
}
#endif
