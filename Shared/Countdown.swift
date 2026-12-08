//
//  Countdown.swift
//  Sujud
//

import Foundation

nonisolated enum Countdown {
    /// "1:23:45", rounded up so it reaches 0:00:00 exactly on time.
    static func string(from now: Date, to date: Date) -> String {
        let seconds = max(Int(date.timeIntervalSince(now).rounded(.up)), 0)
        return Duration.seconds(seconds).formatted(.time(pattern: .hourMinuteSecond))
    }

    /// "46:--" or "1:23:--": the countdown through the minute that starts at
    /// `now`, with dashes for the seconds. For the Always-On display, where
    /// widgets update once a minute and a ticking timer would be written out
    /// as "46 minutes" instead.
    static func minutesString(from now: Date, to date: Date) -> String {
        // Through the coming minute the countdown runs from `seconds` down
        // to just above `seconds - 60`, so it shows whole minutes below it.
        let seconds = max(Int(date.timeIntervalSince(now).rounded(.up)) - 1, 0)
        let minutes = Duration.seconds(seconds / 60 * 60)
        let pattern: Duration.TimeFormatStyle.Pattern = seconds >= 3600 ? .hourMinuteSecond : .minuteSecond
        var string = minutes.formatted(Duration.TimeFormatStyle(pattern: pattern).attributed)
        for run in string.runs.reversed() where run.durationField == .seconds {
            string.replaceSubrange(run.range, with: AttributedString("--"))
        }
        return String(string.characters)
    }
}
