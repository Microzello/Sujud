//
//  ContentView.swift
//  Sujud
//

import CoreLocation
import SwiftUI

struct ContentView: View {
    @Environment(LocationService.self) private var locationService
    @State private var choosingLocation = false
    #if os(iOS)
    /// From a link somebody sent. With the app installed, it opens here
    /// instead of the App Clip.
    @State private var sharedPlace: SharedPlace?
    #endif
    private static let locationSymbol = "mappin.and.ellipse"

    var body: some View {
        screens
            .sheet(isPresented: pickerPresented) {
                LocationPicker(initialLocation: locationService.location)
                    // Until there's a location, there's nothing to go back to.
                    .interactiveDismissDisabled(locationService.location == nil)
            }
            #if os(iOS)
            .sheet(isPresented: sharedTimesPresented) {
                if let sharedPlace {
                    SharedTimesSheet(place: sharedPlace)
                }
            }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                open(activity.webpageURL)
            }
            .onOpenURL(perform: open)
            #endif
    }

    /// The picker also opens by itself while no location is known.
    private var pickerPresented: Binding<Bool> {
        Binding(
            get: { (choosingLocation || locationService.location == nil) && !isShowingSharedTimes },
            set: { choosingLocation = $0 }
        )
    }

    private var isShowingSharedTimes: Bool {
        #if os(iOS)
        sharedPlace != nil
        #else
        false
        #endif
    }

    #if os(iOS)
    private var sharedTimesPresented: Binding<Bool> {
        Binding(get: { sharedPlace != nil }, set: { if !$0 { sharedPlace = nil } })
    }

    private func open(_ url: URL?) {
        guard let place = url.flatMap(SharedPlace.init(url:)) else { return }
        choosingLocation = false
        sharedPlace = place
    }
    #endif

    #if os(iOS)
    private enum Screen: Hashable {
        case prayerTimes, qibla, location
    }

    @State private var screen = Screen.prayerTimes
    @State private var isLandscape = false
    @State private var flightDeck = FlightDeck()
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var screens: some View {
        ZStack {
            if hasRoomForBoth {
                bothScreens
            } else {
                tabs
            }
        }
        .onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { isLandscape = $0 }
        .environment(flightDeck)
        .overlay {
            if let flight = flightDeck.flight {
                LiveActivityFlightView(flight: flight) { flightDeck.flight = nil }
                    .id(flight.id)
            }
        }
    }

    /// An iPad or an open iPhone Duo, on its side. Other iPhones stay
    /// upright, and these have the tabs while they are too.
    private var hasRoomForBoth: Bool {
        horizontalSizeClass == .regular && isLandscape && LocationService.hasCompass
    }

    private var bothScreens: some View {
        NavigationStack {
            timesBesideCompass
                .toolbar {
                    // Where the tabs would have it: at the top on iPad, and
                    // last in the bar down the side of iPhone Duo.
                    ToolbarItem(placement: Self.isPad ? .topBarTrailing : .bottomBar) {
                        Button("Location", systemImage: Self.locationSymbol) {
                            choosingLocation = true
                        }
                    }
                }
        }
    }

    @ViewBuilder
    private var timesBesideCompass: some View {
        if #available(iOS 27.1, *) {
            // Each keeps to its own side of iPhone Duo's fold.
            ArrangementView {
                PrayerTimesScreen()
            } secondary: {
                QiblaScreen()
            }
            .arrangementViewStyle(.split.axes(.horizontal))
        } else {
            HStack(spacing: 0) {
                PrayerTimesScreen()
                QiblaScreen()
            }
        }
    }

    private static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    /// The button that opens the location picker stands apart from the tabs.
    /// Only the search role shows just its icon in iPad's tab bar.
    private static var locationRole: TabRole {
        if #available(iOS 27.0, *), !isPad { .prominent } else { .search }
    }

    /// Like Photos: the tabs on the left and, on its own on the right, a
    /// button that opens the location picker rather than a screen.
    private var tabs: some View {
        TabView(selection: Binding(
            get: { screen },
            set: { newValue in
                if newValue == .location {
                    choosingLocation = true
                } else {
                    screen = newValue
                }
            }
        )) {
            Tab("Prayer Times", systemImage: "clock", value: .prayerTimes) {
                PrayerTimesScreen()
            }
            if LocationService.hasCompass {
                Tab("Qibla", systemImage: "location.north.line", value: .qibla) {
                    QiblaScreen()
                }
            }
            Tab("Location", systemImage: Self.locationSymbol, value: .location, role: Self.locationRole) {
                Color.clear
            }
        }
    }
    #else
    private var screens: some View {
        PrayerTimesScreen()
            .overlay(alignment: .bottomLeading) {
                CornerButton("Full-Screen Countdown", systemImage: "arrow.up.left.and.arrow.down.right") {
                    if let location = locationService.location {
                        CountdownScreen.show(location: location)
                    }
                }
                .disabled(locationService.location == nil)
            }
            .overlay(alignment: .bottomTrailing) {
                CornerButton("Location", systemImage: Self.locationSymbol) {
                    choosingLocation = true
                }
            }
    }
    #endif
}

#if os(macOS)
/// A round button floating in a corner of the window.
private struct CornerButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void

    init(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                Button(action: action) { icon }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
            } else {
                Button(action: action) { icon }
                    .buttonStyle(.borderless)
                    .background(.regularMaterial, in: Circle())
            }
        }
        .help(title)
        .padding(16)
    }

    private var icon: some View {
        Label(title, systemImage: systemImage)
            .labelStyle(.iconOnly)
            .font(.title3)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
    }
}
#endif

#if os(iOS)
private struct SharedTimesSheet: View {
    let place: SharedPlace
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SharedTimesView(place: place)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
    }
}
#endif

private struct PrayerTimesScreen: View {
    var body: some View {
        LocationGate { location in
            #if os(iOS)
            LiveActivityTimes(location: location)
            #else
            if #available(macOS 27.3, *) {
                LiveActivityTimes(location: location)
            } else {
                PrayerTimesView(location: location)
            }
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground.ignoresSafeArea())
    }
}

private struct QiblaScreen: View {
    var body: some View {
        LocationGate { location in
            QiblaView(location: location)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground.ignoresSafeArea())
    }
}

#Preview {
    ContentView()
        .environment(LocationService(previewLocation: CLLocation(latitude: 43.6532, longitude: -79.3832)))
}
