//
//  SujudTVApp.swift
//  SujudTV
//

import SwiftUI
import UIKit

@main
struct SujudTVApp: App {
    @State private var locationService = LocationService()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            LocationGate { location in
                CountdownView(location: location)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
            .preferredColorScheme(.dark)
            .environment(locationService)
            .onChange(of: scenePhase, initial: true) { _, phase in
                // Like a clock, it stays on screen instead of giving way to
                // the screen saver.
                UIApplication.shared.isIdleTimerDisabled = phase == .active
                if phase == .active {
                    locationService.refresh()
                }
            }
        }
    }
}
