//
//  LiveActivities.swift
//  Sujud
//

#if os(iOS) || os(macOS)
import ActivityKit
import Foundation

/// The countdown to the next prayer on the Lock Screen and in the Dynamic
/// Island, or in the Mac's menu bar, started by tapping the one at the top of
/// the app. Only one runs at a time.
@available(macOS 27.3, *)
enum PrayerLiveActivity {
    /// The prayer time the running countdown is for, if there is one.
    static var current: Date? {
        Activity<PrayerActivityAttributes>.activities
            .filter { $0.activityState == .active }
            .max { $0.attributes.startDate < $1.attributes.startDate }?
            .attributes.date
    }

    /// Starts a countdown to `event`, replacing any other. Returns false if
    /// Live Activities are turned off.
    @discardableResult
    static func start(for event: PrayerEvent) -> Bool {
        guard event.date > .now, ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
        let attributes = PrayerActivityAttributes(prayer: event.prayer.rawValue, date: event.date, startDate: .now)
        let content = ActivityContent(state: PrayerActivityAttributes.ContentState(), staleDate: event.date)
        guard let activity = try? Activity.request(attributes: attributes, content: content) else { return false }
        Task {
            for other in Activity<PrayerActivityAttributes>.activities where other.id != activity.id {
                await other.end(nil, dismissalPolicy: .immediate)
            }
        }
        return true
    }

    static func end() {
        Task {
            for activity in Activity<PrayerActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    /// Clears countdowns whose prayer time has already come.
    static func endFinished() {
        Task {
            for activity in Activity<PrayerActivityAttributes>.activities where activity.attributes.date <= .now {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
#endif
