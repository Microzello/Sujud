//
//  SharedTimesView.swift
//  Sujud
//

#if os(iOS)
import SwiftUI

/// The times somebody sent, titled with their city, for the App Clip,
/// Messages, and the app when it's installed. Goes in a navigation stack.
struct SharedTimesView: View {
    let place: SharedPlace

    var body: some View {
        // The bar with the city takes the place of the space over the title.
        PrayerTimesView(timetable: { place.timetable }, titleTop: 4)
            .environment(\.timeZone, place.timeZone)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle(place.name ?? "")
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SharedTimesView(place: SharedPlace(url: URL(string: "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=43.65,-79.40&tz=America/Toronto&city=Toronto")!)!)
    }
}
#endif
