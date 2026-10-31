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
}
