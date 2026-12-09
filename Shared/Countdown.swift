//
//  Countdown.swift
//  Sujud
//

import Foundation

nonisolated enum Countdown {
    /// Always with two digits for the hours, so it reads as a countdown.
    private static let pattern = Duration.TimeFormatStyle.Pattern.hourMinuteSecond(padHourToLength: 2)

    /// "00:54:26", rounded up so it reaches 00:00:00 exactly on time.
    static func string(from now: Date, to date: Date) -> String {
        let seconds = max(Int(date.timeIntervalSince(now).rounded(.up)), 0)
        return Duration.seconds(seconds).formatted(.time(pattern: pattern))
    }

    /// "00:46:--": the countdown through the minute that starts at `now`,
    /// with dashes for the seconds. For the Always-On display, where widgets
    /// update once a minute and a ticking timer would be written out as
    /// "46 minutes" instead.
    static func minutesString(from now: Date, to date: Date) -> String {
        let seconds = secondsShown(from: now, to: date)
        let minutes = Duration.seconds(seconds / 60 * 60)
        var string = minutes.formatted(Duration.TimeFormatStyle(pattern: pattern).attributed)
        for run in string.runs.reversed() where run.durationField == .seconds {
            string.replaceSubrange(run.range, with: AttributedString("--"))
        }
        return String(string.characters)
    }

    /// The zeros a widget's live timer leaves out in the minute that starts
    /// at `now`: "00:" before "54:26", "00:0" before "4:05", "0" before
    /// "1:23:45". The timeline has an entry every minute, so this changes in
    /// time with the timer.
    static func timerPadding(from now: Date, to date: Date) -> String {
        let seconds = secondsShown(from: now, to: date)
        let full = Duration.seconds(seconds).formatted(.time(pattern: pattern))
        let timer = Duration.seconds(seconds).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond))
        guard full.hasSuffix(timer) else { return "" }
        return String(full.dropLast(timer.count))
    }

    /// The most a countdown shows through the minute that starts at `now`:
    /// it shows the whole time left only at that instant, then less.
    private static func secondsShown(from now: Date, to date: Date) -> Int {
        max(Int(date.timeIntervalSince(now).rounded(.up)) - 1, 0)
    }
}
