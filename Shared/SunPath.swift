//
//  SunPath.swift
//  Sujud
//
//  One day as the sun's path: above the horizon from sunrise to sunset,
//  and below it at night.
//

import Foundation

/// Places times on the path. A position is 0 at sunrise, 0.5 at Dhuhr and 1
/// at sunset, so the path's height is the sine of half a turn times it.
/// Fajr and Isha keep the same places all year, so their names always have
/// room; between them, everything is in proportion.
nonisolated struct SunPath: Hashable, Sendable {
    /// The middle of the night, at either end of the widget.
    static let start = -0.29, end = 1.29
    private static let fajr = -0.136, isha = 1.13

    /// Where each prayer is on the path. Those that don't happen are missing.
    let positions: [Prayer: Double]
    /// Where the sun is.
    let sun: Double
    /// False near the poles, on days without a sunrise and a sunset.
    let sunRises: Bool

    /// How high the sun is: 1 at Dhuhr, 0 on the horizon, less at night.
    var altitude: Double { sin(.pi * sun) }

    /// How much color dawn or dusk gives the horizon: it comes up from Fajr
    /// to sunrise, goes from Maghrib to Isha, and mostly gives way by day.
    var twilight: Double {
        switch sun {
        case ..<0: max(1 - sun / Self.fajr, 0)
        case ...1: 1 - 0.75 * min(altitude / 0.7, 1)
        default: max(1 - (sun - 1) / (Self.isha - 1), 0)
        }
    }

    /// Between Asr and Maghrib, for placeholders.
    static let sample = SunPath(
        positions: [.fajr: fajr, .sunrise: 0, .dhuhr: 0.5, .asr: 0.78, .maghrib: 1, .isha: isha],
        sun: 0.88
    )

    private init(positions: [Prayer: Double], sun: Double) {
        self.positions = positions
        self.sun = sun
        sunRises = true
    }

    /// The path of the day from one middle of the night to the next. Where
    /// the clocks are far from the sun, that isn't always `date`'s own day.
    init?(at date: Date, timetable: Timetable) {
        let halfDay: TimeInterval = 12 * 60 * 60
        let days = [0, -1, 1].compactMap { timetable.calendar.date(byAdding: .day, value: $0, to: date) }
        let schedules = days.map(timetable.schedule(for:)).filter { $0.times.dhuhr != nil }
        guard let schedule = schedules.first(where: { abs($0.times.dhuhr!.timeIntervalSince(date)) <= halfDay }) ?? schedules.first,
              let dhuhr = schedule.times.dhuhr else { return nil }
        self.init(at: date, schedule: schedule, dhuhr: dhuhr, halfDay: halfDay)
    }

    private init(at date: Date, schedule: DaySchedule, dhuhr: Date, halfDay: TimeInterval) {
        let times = schedule.times
        // Where the sun doesn't rise or set, the path keeps its shape.
        let sunrise = times.sunrise ?? dhuhr.addingTimeInterval(-halfDay / 2)
        let sunset = times.sunset ?? dhuhr.addingTimeInterval(halfDay / 2)
        var known: [(date: Date, position: Double)] = [(sunrise, 0), (dhuhr, 0.5), (sunset, 1)]
        if let fajr = times.fajr, fajr < sunrise { known.insert((fajr, Self.fajr), at: 0) }
        if let isha = times.isha, isha > sunset { known.append((isha, Self.isha)) }
        // In high summer Fajr and Isha can be in the middle of the night.
        known.insert((min(dhuhr.addingTimeInterval(-halfDay), known[0].date), Self.start), at: 0)
        known.append((max(dhuhr.addingTimeInterval(halfDay), known[known.count - 1].date), Self.end))

        func position(of date: Date) -> Double {
            guard date > known[0].date else { return Self.start }
            guard let next = known.firstIndex(where: { $0.date >= date }) else { return Self.end }
            let (from, to) = (known[next - 1], known[next])
            let length = to.date.timeIntervalSince(from.date)
            guard length > 0 else { return to.position }
            return from.position + (to.position - from.position) * date.timeIntervalSince(from.date) / length
        }
        sun = position(of: date)
        sunRises = times.sunrise != nil && times.sunset != nil
        positions = Dictionary(uniqueKeysWithValues: schedule.events.map { ($0.prayer, position(of: $0.date)) })
    }
}
