//
//  ComposeView.swift
//  SujudMessages
//

import CoreLocation
import MapKit
import SwiftUI

/// The next prayer where the sender is, ready to send.
struct ComposeView: View {
    enum Form {
        /// Opens the App Clip, so it works for anyone with an iPhone.
        case link
        /// Ticks in the conversation, for people who have Sujud.
        case countdown
    }

    let send: (SharedPrayer, Form) -> Void
    /// The app's, as Messages has no location of its own.
    private let location = Preferences.savedLocation
    @State private var city: String?

    var body: some View {
        if let location {
            // Changes as each prayer comes.
            TimelineView(.periodic(from: .wholeSecond, by: 1)) { context in
                if let prayer = prayer(at: location, now: context.date) {
                    content(for: prayer, now: context.date)
                }
            }
            .task { city = await Self.city(at: location) }
        } else {
            ContentUnavailableView {
                Label("Location Access Needed", systemImage: "location.slash")
            } description: {
                Text("Open Sujud")
            }
        }
    }

    private func content(for prayer: SharedPrayer, now: Date) -> some View {
        VStack(spacing: 14) {
            PrayerPicture(prayer: prayer, now: now, countsDown: true)
                .aspectRatio(PrayerMessageView.aspectRatio, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            HStack(spacing: 10) {
                Button { send(prayer, .link) } label: {
                    Label("Link", systemImage: "link").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                Button { send(prayer, .countdown) } label: {
                    Label("Countdown", systemImage: "timer").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
            .controlSize(.large)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: 360)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func prayer(at location: CLLocation, now: Date) -> SharedPrayer? {
        guard let place = SharedPlace.current(at: location, name: city),
              let next = Timetable(location: location).status(at: now).next else { return nil }
        return SharedPrayer(place: place, event: next)
    }

    /// The city's name, from Apple Maps. Nil offline.
    private static func city(at location: CLLocation) async -> String? {
        guard let items = try? await MKReverseGeocodingRequest(location: location)?.mapItems else { return nil }
        return items.first?.addressRepresentations?.cityName
    }
}
