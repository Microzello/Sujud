//
//  MenuBarTimes.swift
//  Sujud
//
//  "Maghrib in 1:23:45" in the Mac's menu bar. Clicking it lists the prayer
//  times, laid out like the small widget. Clicking those opens the app, as
//  it does on the widget.
//

#if os(macOS)
import AppKit
import CoreLocation
import SwiftUI

struct MenuBarTimes: Scene {
    static let isShownKey = "showsInMenuBar"

    let locationService: LocationService
    @AppStorage(isShownKey) private var isShown = true

    var body: some Scene {
        MenuBarExtra(isInserted: isInserted) {
            MenuBarList(location: locationService.location)
        } label: {
            MenuBarCountdown(location: locationService.location)
        }
        .menuBarExtraStyle(.window)
    }

    /// Set to false when the item is dragged out of the menu bar. Passing
    /// `$isShown` instead turns the setting back to what it was before.
    private var isInserted: Binding<Bool> {
        Binding(get: { isShown }, set: { isShown = $0 })
    }
}

private struct MenuBarCountdown: View {
    let location: CLLocation?
    @State private var clock = MenuBarClock()

    var body: some View {
        if let next = location.flatMap({ Timetable(location: $0).status(at: clock.now).next }) {
            let title = String(localized: "\(next.prayer.localizedName) in \(Countdown.string(from: clock.now, to: next.date))")
            Image(nsImage: Self.image(of: title))
                .accessibilityLabel(title)
        } else {
            Text(verbatim: "Sujud")
        }
    }

    /// The menu bar ignores fonts on text. Without fixed-width digits, the
    /// item would change width, and move the ones beside it, every second.
    private static func image(of title: String) -> NSImage {
        let size = NSFont.menuBarFont(ofSize: 0).pointSize
        let text = NSAttributedString(
            string: title,
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)]
        )
        let bounds = text.size()
        let image = NSImage(
            size: NSSize(width: bounds.width.rounded(.up), height: bounds.height.rounded(.up)),
            flipped: false
        ) { rect in
            text.draw(in: rect)
            return true
        }
        // Drawn in the menu bar's own color.
        image.isTemplate = true
        image.accessibilityDescription = title
        return image
    }
}

/// Ticks on whole seconds, so the countdown never skips a digit. The menu
/// bar draws its items once, without the timelines used elsewhere.
@Observable
private final class MenuBarClock {
    private(set) var now = Date.wholeSecond
    @ObservationIgnored private var timer: Timer?
    /// Keeps the system from slowing the timer down, or quitting the app,
    /// while no window is open.
    @ObservationIgnored private var activity: NSObjectProtocol?

    init() {
        let timer = Timer(fire: .wholeSecond.addingTimeInterval(1), interval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.now = .wholeSecond }
        }
        // Also ticks while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Showing the countdown in the menu bar"
        )
    }

    isolated deinit {
        timer?.invalidate()
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
        }
    }
}

private struct MenuBarList: View {
    let location: CLLocation?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        content
            .contentShape(Rectangle())
            .onTapGesture(perform: openApp)
            .help("Open Sujud")
            .accessibilityAction(named: "Open Sujud", openApp)
    }

    private func openApp() {
        dismiss()
        NSApp.activate()
        NSApp.reopen()
    }

    @ViewBuilder
    private var content: some View {
        if let location {
            TimelineView(.periodic(from: .wholeSecond, by: 1)) { context in
                list(timetable: Timetable(location: location), now: context.date)
            }
        } else {
            Text("Open Sujud")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(24)
        }
    }

    private func list(timetable: Timetable, now: Date) -> some View {
        let upcoming = timetable.upcoming(after: now)
        return VStack(alignment: .leading, spacing: 8) {
            if let next = timetable.status(at: now).next {
                Text("\(next.prayer.localizedName) in \(Countdown.string(from: now, to: next.date))")
                    .font(.headline)
                    .monospacedDigit()
                    .padding(.bottom, 2)
            }
            ForEach(Prayer.allCases) { prayer in
                HStack {
                    Text(prayer.localizedName)
                    Spacer(minLength: 16)
                    if let date = upcoming[prayer]?.date {
                        Text(date, format: .dateTime.hour().minute())
                    } else {
                        Text(verbatim: "—")
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .lineLimit(1)
        .padding(16)
        .frame(width: 210)
    }
}
#endif
