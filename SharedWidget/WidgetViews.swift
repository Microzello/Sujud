//
//  WidgetViews.swift
//  Sujud
//
//  Home Screen widget layouts, kept as plain as the app.
//

import SwiftUI
import WidgetKit

extension Text {
    /// Counts down to `date` every second as "0:54:26", or once a minute as
    /// "0:46:--" on the Always-On display, where widgets can't update every
    /// second and the system would otherwise write the timer out as
    /// "46 minutes". `now` is the timeline entry's date. Only the ticking
    /// digits are fixed-width, so callers shouldn't add `monospacedDigit()`.
    init(countdownTo date: Date, from now: Date, isLuminanceReduced: Bool) {
        if isLuminanceReduced {
            self.init(verbatim: Countdown.minutesString(from: now, to: date))
        } else {
            let live = Countdown.live(from: now, to: date)
            let timer = Text(live.timerDate, style: .timer).monospacedDigit()
            self.init("\(Text(verbatim: live.padding))\(timer)")
        }
    }
}

/// "Maghrib in 1:23:45", counting down live.
struct NextPrayerStatus: View {
    /// Shorter forms, for where there's less room.
    enum Form {
        /// "Maghrib in 1:23:45"
        case full
        /// "Maghrib 1:23:45"
        case withoutIn
        /// "Mgrb 1:23:45"
        case shortName
        /// "1:23:45"
        case countdownOnly
    }

    let next: PrayerEvent
    let now: Date
    var form = Form.full
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        text
    }

    private var text: Text {
        let countdown = Text(countdownTo: next.date, from: now, isLuminanceReduced: isLuminanceReduced)
        return switch form {
        case .full: Text("\(next.prayer.localizedName) in \(countdown)")
        case .withoutIn: Text("\(next.prayer.localizedName) \(countdown)")
        case .shortName: Text("\(next.prayer.shortName) \(countdown)")
        case .countdownOnly: countdown
        }
    }
}

/// "Isha at 18:17", or "Isha 18:17" where there's no room for "at".
struct NextPrayerTitle: View {
    let next: PrayerEvent

    var body: some View {
        let time = Text(next.date, format: .dateTime.hour().minute())
        ViewThatFits(in: .horizontal) {
            line(Text("at \(time)"))
            line(time)
        }
    }

    private func line(_ time: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(next.prayer.localizedName)
                .widgetAccentable()
            time
        }
    }
}

/// The next prayer, how long until then, and when it is, centered and large.
struct NextPrayerHomeView: View {
    let next: PrayerEvent
    let now: Date
    var isLarge = false
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        VStack(spacing: isLarge ? 10 : 2) {
            Text(next.prayer.localizedName)
                .font(.system(size: isLarge ? 64 : 34, weight: .bold))
                .widgetAccentable()
            Text("in \(Text(countdownTo: next.date, from: now, isLuminanceReduced: isLuminanceReduced))")
                .font(.system(size: isLarge ? 44 : 24, weight: .semibold))
            Text("at \(next.date, format: .dateTime.hour().minute())")
                .font(.system(size: isLarge ? 32 : 18))
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Two columns of names and times, under the countdown in bold.
struct PrayerListView: View {
    let entry: PrayerEntry
    var isLarge = false
    var showsStatus = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsStatus, let next = entry.next {
                NextPrayerStatus(next: next, now: entry.date)
                    .font(isLarge ? .title.bold() : .subheadline.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .widgetAccentable()
                    .frame(maxHeight: .infinity, alignment: .top)
            }
            ForEach(Prayer.allCases) { prayer in
                HStack {
                    Text(prayer.localizedName)
                    Spacer(minLength: 4)
                    if let date = entry.times[prayer] {
                        Text(date, format: .dateTime.hour().minute())
                    } else {
                        Text(verbatim: "—")
                    }
                }
                .font(isLarge ? .title2 : .footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxHeight: .infinity)
            }
        }
    }
}

/// The two small widgets side by side. The countdown appears once, on the left.
struct PrayerPairView: View {
    let entry: PrayerEntry

    var body: some View {
        HStack(spacing: 16) {
            if let next = entry.next {
                NextPrayerHomeView(next: next, now: entry.date)
            }
            PrayerListView(entry: entry, showsStatus: false)
        }
    }
}


/// Shown until the app has been opened and location allowed.
struct OpenAppView: View {
    var body: some View {
        Text("Open Sujud")
            .font(.headline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// White in light mode, black in dark mode, like the app.
extension ShapeStyle where Self == Color {
    static var widgetBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #elseif os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .black : .white
        })
        #else
        .black
        #endif
    }
}
