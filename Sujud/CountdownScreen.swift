//
//  CountdownScreen.swift
//  Sujud
//
//  A screen saver of sorts for the Mac: every display goes black, and the
//  main one shows the countdown to the next prayer, laid out like the small
//  Next Prayer widget. Any key or click closes it.
//

#if os(macOS)
import AppKit
import CoreLocation
import SwiftUI

enum CountdownScreen {
    private static var windows: [NSWindow] = []
    private static var observers: [NSObjectProtocol] = []
    /// Keeps the display on, and the system's own screen saver off, while showing.
    private static var activity: NSObjectProtocol?

    static func show(location: CLLocation) {
        guard windows.isEmpty else { return }
        let main = NSScreen.main
        for screen in NSScreen.screens {
            let window = CountdownWindow(screen: screen)
            if screen == main {
                window.contentView = NSHostingView(rootView: CountdownView(location: location))
            }
            windows.append(window)
        }

        NSApp.activate()
        for window in windows {
            window.alphaValue = 0
            if window.screen == main {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderFrontRegardless()
            }
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.5
            for window in windows {
                window.animator().alphaValue = 1
            }
        }
        NSCursor.hide()

        activity = ProcessInfo.processInfo.beginActivity(
            options: .idleDisplaySleepDisabled,
            reason: "Showing the countdown to the next prayer"
        )
        // Switching apps or plugging in a display closes it too.
        observers = [NSApplication.didResignActiveNotification, NSApplication.didChangeScreenParametersNotification].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { close() }
            }
        }
    }

    static func close() {
        guard !windows.isEmpty else { return }
        let closing = windows
        windows = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
        }
        activity = nil
        NSCursor.unhide()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            for window in closing {
                window.animator().alphaValue = 0
            }
        } completionHandler: {
            for window in closing {
                window.orderOut(nil)
            }
        }
    }
}

/// A black window over a whole display, menu bar and Dock included.
private final class CountdownWindow: NSWindow {
    init(screen: NSScreen) {
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        setFrame(screen.frame, display: false)
        backgroundColor = .black
        isOpaque = true
        hasShadow = false
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }

    override func keyDown(with event: NSEvent) {
        CountdownScreen.close()
    }

    /// Keyboard shortcuts close it instead of reaching the app behind it.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        CountdownScreen.close()
        return true
    }

    override func mouseDown(with event: NSEvent) {
        CountdownScreen.close()
    }

    override func rightMouseDown(with event: NSEvent) {
        CountdownScreen.close()
    }

    override func otherMouseDown(with event: NSEvent) {
        CountdownScreen.close()
    }
}

/// The next prayer, how long until then, and when it is, about a quarter of
/// the screen wide. It drifts a little every minute so that on OLED displays
/// no pixels stay lit in one place for hours.
private struct CountdownView: View {
    let location: CLLocation

    var body: some View {
        // Ticks on whole seconds so the countdown never skips a digit.
        let start = Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down))
        GeometryReader { proxy in
            TimelineView(.periodic(from: start, by: 1)) { context in
                let timetable = Timetable(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
                if let next = timetable.status(at: context.date).next {
                    // The small widget's layout, scaled up from its 158-point size.
                    let scale = min(proxy.size.width * 0.25, proxy.size.height * 0.4) / 158
                    let radius = min(proxy.size.width, proxy.size.height) * 0.04
                    let minute = Int(context.date.timeIntervalSinceReferenceDate / 60)
                    VStack(spacing: 2 * scale) {
                        Text(next.prayer.localizedName)
                            .font(.system(size: 34 * scale, weight: .bold))
                        Text("in \(Countdown.string(from: context.date, to: next.date))")
                            .font(.system(size: 24 * scale, weight: .semibold))
                            .monospacedDigit()
                        Text("at \(next.date, format: .dateTime.hour().minute())")
                            .font(.system(size: 18 * scale))
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    // Only the drift is animated, so the digits don't cross-fade.
                    .animation(.easeInOut(duration: 2)) { content in
                        content.offset(Self.drift(minute: minute, radius: radius))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(.black)
        .environment(\.colorScheme, .dark)
    }

    /// A different spot within `radius` of the center for each minute,
    /// spread evenly over the circle like the seeds in a sunflower.
    private static func drift(minute: Int, radius: CGFloat) -> CGSize {
        let n = CGFloat(minute)
        let angle = n * 2.399_963
        let distance = radius * (n * 0.618_034).truncatingRemainder(dividingBy: 1).squareRoot()
        return CGSize(width: distance * cos(angle), height: distance * sin(angle))
    }
}
#endif
