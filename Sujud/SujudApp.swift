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
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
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
                #if os(macOS)
                .frame(minWidth: 420, minHeight: Self.minHeight)
                #endif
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
        MenuBarTimes(locationService: locationService)

        Settings {
            SettingsView()
        }
        #endif
    }

    #if os(macOS)
    /// Room below the title bar for all six times and the buttons in the
    /// corners, or as much as fits on the screen. The width fits the longest
    /// names.
    private static let minHeight = min(672, (NSScreen.main?.visibleFrame.height ?? 704) - 32)
    #endif

    private func settingsDidChange() {
        #if os(iOS)
        PrayerLiveActivity.endFinished()
        WatchSync.shared.activate()
        WatchSync.shared.push()
        #else
        if #available(macOS 27.3, *) {
            PrayerLiveActivity.endFinished()
        }
        #endif
        WidgetCenter.shared.reloadAllTimelines()
        rescheduleNotifications()
    }

    private func rescheduleNotifications() {
        guard let location = locationService.location else { return }
        Task { await NotificationScheduler.reschedule(for: location) }
    }
}

#if os(macOS)
/// Opens the window when a widget is clicked. The click arrives as a user
/// activity, and SwiftUI ignores those while the app has no window open.
private final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(
        _ application: NSApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        application.reopen()
        return true
    }
}

extension NSApplication {
    /// Does what a click on the Dock icon does: brings back a closed or
    /// minimized window, and nothing if there's one on screen.
    func reopen() {
        let event = NSAppleEventDescriptor(
            eventClass: AEEventClass(kCoreEventClass),
            eventID: AEEventID(kAEReopenApplication),
            targetDescriptor: .currentProcess(),
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        _ = try? event.sendEvent(options: .noReply, timeout: TimeInterval(kAEDefaultTimeout))
    }
}
#endif
