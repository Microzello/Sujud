//
//  Countdown.swift
//  Sujud
//

import Foundation

nonisolated enum Countdown {
    /// Always with the hours, so it reads as a countdown.
    private static let pattern = Duration.TimeFormatStyle.Pattern.hourMinuteSecond

    /// "0:54:26", rounded up so it reaches 0:00:00 exactly on time.
    static func string(from now: Date, to date: Date) -> String {
        let seconds = max(Int(date.timeIntervalSince(now).rounded(.up)), 0)
        return Duration.seconds(seconds).formatted(.time(pattern: pattern))
    }

    /// "0:46:--": the countdown through the minute that starts at `now`,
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

    /// How a widget shows the countdown through the minute that starts at
    /// `now`: `padding`, then a live timer counting down to `timerDate`.
    /// The timer leaves out leading zeros, so `padding` adds them: "0:"
    /// before "54:26", "0:0" before "4:05". From 10 hours the timer counts
    /// the hours past 10, after a "1", so the 1 needn't be as wide as the
    /// timer's fixed-width digits. The timeline has an entry every minute,
    /// so this changes in time with the timer.
    static func live(from now: Date, to date: Date) -> (padding: String, timerDate: Date) {
        let seconds = secondsShown(from: now, to: date)
        let tens = seconds >= 36000 ? 36000 : 0
        let shown = seconds - tens
        let full = Duration.seconds(seconds).formatted(.time(pattern: pattern))
        let timer = Duration.seconds(shown).formatted(.time(pattern: shown >= 3600 ? .hourMinuteSecond : .minuteSecond))
        guard full.hasSuffix(timer) else { return ("", date) }
        return (String(full.dropLast(timer.count)), date.addingTimeInterval(-TimeInterval(tens)))
    }

    /// The most a countdown shows through the minute that starts at `now`:
    /// it shows the whole time left only at that instant, then less.
    private static func secondsShown(from now: Date, to date: Date) -> Int {
        max(Int(date.timeIntervalSince(now).rounded(.up)) - 1, 0)
    }
}

nonisolated extension Date {
    /// The start of this second. Countdowns that tick from here never skip a digit.
    static var wholeSecond: Date {
        Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down))
    }
}
