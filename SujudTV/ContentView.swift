//
//  ContentView.swift
//  SujudTV
//

import SwiftUI

/// The countdown once a location is known. Until then "Locating…", or,
/// with Location Services off, a way to choose a city instead.
struct ContentView: View {
    @Environment(LocationService.self) private var locationService
    @State private var choosingCity = false
    @State private var isLocatingSlowly = false

    var body: some View {
        Group {
            if let location = locationService.location {
                CountdownView(
                    location: location,
                    // With Location Services on, the Apple TV's own location is used.
                    chooseCity: locationService.access == .authorized ? nil : { choosingCity = true }
                )
            } else if locationService.access == .denied {
                ContentUnavailableView {
                    Label("Location Access Needed", systemImage: "location.slash")
                } description: {
                    Text("Allow location access for Sujud in Settings, or choose a city.")
                } actions: {
                    Button("Choose City") { choosingCity = true }
                }
            } else {
                VStack(spacing: 40) {
                    ProgressView("Locating…")
                    // In case the Apple TV can't work out where it is.
                    Button("Choose City") { choosingCity = true }
                        .opacity(isLocatingSlowly ? 1 : 0)
                        .disabled(!isLocatingSlowly)
                }
                .task {
                    try? await Task.sleep(for: .seconds(10))
                    isLocatingSlowly = true
                }
            }
        }
        .fullScreenCover(isPresented: $choosingCity) {
            CityPicker()
        }
    }
}
