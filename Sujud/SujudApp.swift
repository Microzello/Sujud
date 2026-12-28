//
//  SujudApp.swift
//  Sujud
//
//  Created by Omar on 2026-09-30.
//

import CoreLocation
import SwiftUI
import WidgetKit

@main
struct SujudApp: App {
    @State private var locationService = LocationService()
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(Preferences.methodKey, store: Preferences.store)
    private var method = CalculationMethod.default.rawValue
    @AppStorage(Preferences.asrKey, store: Preferences.store)
    private var asr = AsrMethod.default.rawValue

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(locationService)
                .onChange(of: scenePhase, initial: true) { _, phase in
                    guard phase == .active else { return }
                    // Settings may have changed in the Settings app while we
                    // were away, and the user may have travelled.
                    locationService.refresh()
                    settingsDidChange()
                }
                .onChange(of: "\(method)/\(asr)") {
                    settingsDidChange()
                }
                .onChange(of: locationService.location) {
                    settingsDidChange()
                }
        }
        #if os(macOS)
        .defaultSize(width: 440, height: 720)
        // A seamless window, like the Clock app.
        .windowStyle(.hiddenTitleBar)
        .windowBackgroundDragBehavior(.enabled)
        .commands {
            CommandGroup(after: .toolbar) {
                Button("Full-Screen Countdown") {
                    if let location = locationService.location {
                        CountdownScreen.show(location: location)
                    }
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                .disabled(locationService.location == nil)
            }
        }
        #endif
        #if os(iOS)
        .backgroundTask(.appRefresh(NotificationScheduler.refreshTaskIdentifier)) {
            await NotificationScheduler.refreshInBackground()
        }
        #endif

        #if os(macOS)
        Settings {
            SettingsView()
        }
        #endif
    }

    private func settingsDidChange() {
        #if os(iOS)
        PrayerLiveActivity.endFinished()
        WatchSync.shared.activate()
        WatchSync.shared.push()
        #endif
        WidgetCenter.shared.reloadAllTimelines()
        rescheduleNotifications()
    }

    private func rescheduleNotifications() {
        guard let location = locationService.location else { return }
        Task { await NotificationScheduler.reschedule(for: location) }
    }
}
