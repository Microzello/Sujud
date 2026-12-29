//
//  SujudClipApp.swift
//  SujudClip
//
//  The App Clip: the prayer times at the place in the link it was opened
//  with, or anywhere chosen on the map, and nothing else.
//

import CoreLocation
import SwiftUI

@main
struct SujudClipApp: App {
    @State private var locationService = LocationService()

    var body: some Scene {
        WindowGroup {
            ClipView()
                .environment(locationService)
        }
    }
}

struct ClipView: View {
    @Environment(LocationService.self) private var locationService
    /// The last link opened. From the App Switcher the clip opens without
    /// one, so it's kept until a place is chosen instead.
    @AppStorage("link") private var link: URL?
    @State private var choosingLocation = false

    var body: some View {
        NavigationStack {
            times
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Location", systemImage: "mappin.and.ellipse") { choosingLocation = true }
                    }
                }
        }
        .sheet(isPresented: pickerPresented) {
            LocationPicker(initialLocation: place.map { CLLocation(latitude: $0.latitude, longitude: $0.longitude) } ?? locationService.location)
                // Until there's a location, there's nothing to go back to.
                .interactiveDismissDisabled(!hasTimes)
        }
        .onChange(of: locationService.location) {
            // Chosen on the map, or the device's own.
            if choosingLocation { link = nil }
        }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { open($0.webpageURL) }
        .onOpenURL(perform: open)
    }

    private var place: SharedPlace? { link.flatMap(SharedPlace.init(url:)) }
    private var hasTimes: Bool { place != nil || locationService.location != nil }

    @ViewBuilder
    private var times: some View {
        if let place {
            SharedTimesView(place: place)
        } else if let location = locationService.location {
            PrayerTimesView(timetable: { Timetable(location: location) }, titleTop: 4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.appBackground.ignoresSafeArea())
        } else {
            Color.appBackground.ignoresSafeArea()
        }
    }

    /// The picker also opens by itself when there's no place to show.
    private var pickerPresented: Binding<Bool> {
        Binding(get: { choosingLocation || !hasTimes }, set: { choosingLocation = $0 })
    }

    private func open(_ url: URL?) {
        guard let url, SharedPlace(url: url) != nil else { return }
        choosingLocation = false
        link = url
    }
}
