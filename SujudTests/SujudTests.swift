//
//  SujudTests.swift
//  SujudTests
//
//  Created by Omar on 2026-09-30.
//

import CoreGraphics
import Foundation
import Testing
@testable import Sujud

/// Expected values were produced by the reference praytime.js v3.2.
struct ReferenceCase: Sendable, CustomTestStringConvertible {
    let name: String
    let latitude: Double
    let longitude: Double
    let method: CalculationMethod
    let asr: AsrMethod
    let year: Int, month: Int, day: Int
    /// Fajr, sunrise, Dhuhr, Asr, sunset, Maghrib, Isha in ms since 1970.
    let expected: [Int64?]

    var testDescription: String { name }

    static let all = [
        ReferenceCase(name: "Toronto MWL summer", latitude: 43.65, longitude: -79.38, method: .mwl, asr: .standard,
                      year: 2026, month: 6, day: 15,
                      expected: [1781507580000, 1781516100000, 1781543880000, 1781558640000, 1781571660000, 1781571720000, 1781579520000]),
        ReferenceCase(name: "London ISNA Hanafi winter", latitude: 51.5074, longitude: -0.1278, method: .isna, asr: .hanafi,
                      year: 2026, month: 12, day: 15,
                      expected: [1797315360000, 1797321600000, 1797335760000, 1797343500000, 1797349920000, 1797349980000, 1797356100000]),
        ReferenceCase(name: "Makkah Umm al-Qura", latitude: 21.4225, longitude: 39.8262, method: .makkah, asr: .standard,
                      year: 2026, month: 4, day: 15,
                      expected: [1776217380000, 1776222120000, 1776244860000, 1776257100000, 1776267600000, 1776267660000, 1776273060000]),
        ReferenceCase(name: "Tehran with Maghrib angle", latitude: 35.69, longitude: 51.39, method: .tehran, asr: .standard,
                      year: 2026, month: 9, day: 28,
                      expected: [1790557380000, 1790562420000, 1790583900000, 1790596140000, 1790605380000, 1790606460000, 1790609280000]),
        ReferenceCase(name: "Tromsø midnight sun", latitude: 69.65, longitude: 18.96, method: .mwl, asr: .standard,
                      year: 2026, month: 6, day: 15,
                      expected: [nil, nil, 1781520300000, 1781538960000, nil, nil, nil]),
    ]
}

struct PrayTimesTests {
    private func milliseconds(_ date: Date?) -> Int64? {
        date.map { Int64(($0.timeIntervalSince1970 * 1000).rounded()) }
    }

    @Test(arguments: ReferenceCase.all)
    func matchesReferenceImplementation(_ reference: ReferenceCase) {
        let times = PrayTimes(method: reference.method, asr: reference.asr).times(
            year: reference.year, month: reference.month, day: reference.day,
            latitude: reference.latitude, longitude: reference.longitude
        )
        let actual = [times.fajr, times.sunrise, times.dhuhr, times.asr, times.sunset, times.maghrib, times.isha]
        #expect(actual.map(milliseconds) == reference.expected)
    }

    @Test func ummAlQuraIshaIsLaterDuringRamadan() throws {
        // 1 March 2026 falls in Ramadan 1447.
        let times = PrayTimes(method: .makkah).times(year: 2026, month: 3, day: 1, latitude: 21.4225, longitude: 39.8262)
        let maghrib = try #require(times.maghrib)
        let isha = try #require(times.isha)
        #expect(isha.timeIntervalSince(maghrib) == 120 * 60)
    }
}

struct TimetableTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Toronto")!
        return calendar
    }

    private var timetable: Timetable {
        Timetable(latitude: 43.65, longitude: -79.38, calculator: PrayTimes(), calendar: calendar)
    }

    private func date(_ hour: Int, _ minute: Int, day: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute))!
    }

    @Test func afternoonIsAsrWithMaghribNext() {
        let status = timetable.status(at: date(18, 0))
        #expect(status.current?.prayer == .asr)
        #expect(status.next?.prayer == .maghrib)
    }

    @Test func beforeFajrIsStillIsha() {
        let status = timetable.status(at: date(1, 0))
        #expect(status.current?.prayer == .isha)
        #expect(status.next?.prayer == .fajr)
        #expect(calendar.component(.day, from: status.next!.date) == 15)
    }

    @Test func afterIshaCountsDownToTomorrowsFajr() {
        let status = timetable.status(at: date(23, 30))
        #expect(status.current?.prayer == .isha)
        #expect(status.next?.prayer == .fajr)
        #expect(calendar.component(.day, from: status.next!.date) == 16)
    }

    @Test func upcomingUsesTomorrowForPrayersThatHavePassed() throws {
        let now = date(18, 0)
        let upcoming = timetable.upcoming(after: now)
        #expect(upcoming.count == 6)
        // Fajr through Asr have passed at 6 PM; Maghrib and Isha are still ahead.
        for prayer in [Prayer.fajr, .sunrise, .dhuhr, .asr] {
            let event = try #require(upcoming[prayer])
            #expect(calendar.component(.day, from: event.date) == 16)
        }
        for prayer in [Prayer.maghrib, .isha] {
            let event = try #require(upcoming[prayer])
            #expect(calendar.component(.day, from: event.date) == 15)
        }
    }

    @Test func progressIsBetweenZeroAndOne() {
        let now = date(18, 0)
        let progress = timetable.status(at: now).progress(at: now)
        #expect(progress > 0 && progress < 1)
    }

    /// Some regions use another calendar, but the sun doesn't.
    @Test(arguments: [Calendar.Identifier.persian, .islamicUmmAlQura, .buddhist, .hebrew])
    func timesAreTheSameInEveryCalendar(_ identifier: Calendar.Identifier) throws {
        var gregorian = Calendar(identifier: .gregorian), other = Calendar(identifier: identifier)
        let zone = try #require(TimeZone(identifier: "Asia/Tehran"))
        gregorian.timeZone = zone
        other.timeZone = zone
        let date = Date(timeIntervalSince1970: 1_798_532_000)
        let calculator = PrayTimes(method: .mwl, asr: .standard)
        let expected = Timetable(latitude: 35.69, longitude: 51.39, calculator: calculator, calendar: gregorian).schedule(for: date)
        let actual = Timetable(latitude: 35.69, longitude: 51.39, calculator: calculator, calendar: other).schedule(for: date)
        #expect(actual == expected)
    }

    @Test func eventsCoverConsecutiveDays() {
        let events = timetable.events(startingOn: date(12, 0), days: 3)
        #expect(events.count == 18)
        #expect(events == events.sorted { $0.date < $1.date })
    }
}

struct SunPathTests {
    private func path(_ zone: String, _ latitude: Double, _ longitude: Double, _ components: DateComponents) throws -> (path: SunPath, status: PrayerStatus) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        let timetable = Timetable(latitude: latitude, longitude: longitude, calculator: PrayTimes(), calendar: calendar)
        let date = try #require(calendar.date(from: components))
        return (try #require(SunPath(at: date, timetable: timetable)), timetable.status(at: date))
    }

    private func toronto(_ month: Int, _ hour: Int, _ minute: Int = 0) throws -> SunPath {
        try path("America/Toronto", 43.65, -79.38, DateComponents(year: 2026, month: month, day: 15, hour: hour, minute: minute)).path
    }

    @Test(arguments: [1, 4, 7, 10])
    func prayersAreInOrderAndTheSunCrossesTheHorizonAtSunriseAndSunset(month: Int) throws {
        let path = try toronto(month, 12)
        let positions = try Prayer.allCases.map { try #require(path.positions[$0]) }
        #expect(positions == positions.sorted())
        #expect(path.positions[.sunrise] == 0)
        #expect(path.positions[.dhuhr] == 0.5)
        // Maghrib is a minute after sunset by this method.
        #expect(abs(try #require(path.positions[.maghrib]) - 1) < 0.01)
        #expect(path.sunRises)
    }

    @Test func theSunOnlyMovesForwardThroughTheDay() throws {
        // From after the middle of the night, which is 1:20 AM in summer.
        let suns = try (2...24).map { try toronto(7, $0).sun }
        #expect(suns == suns.sorted())
        #expect(suns.allSatisfy { $0 >= SunPath.start && $0 <= SunPath.end })
    }

    @Test func eveningCarriesOnPastMidnightUntilTheMiddleOfTheNight() throws {
        #expect(try toronto(7, 1).sun > 1)
        #expect(try toronto(7, 2).sun < 0)
        // Clocks in Ürümqi are two hours ahead of the sun.
        let urumqi = { try self.path("Asia/Shanghai", 43.8, 87.6, DateComponents(year: 2026, month: 12, day: 15, hour: $0)).path.sun }
        #expect(try urumqi(1) > 1)
        #expect(try urumqi(3) < 0)
    }

    @Test func twilightLastsFromFajrToIsha() throws {
        #expect(try toronto(1, 3).twilight == 0)
        #expect(try toronto(1, 22).twilight == 0)
        #expect(try toronto(1, 7, 30).twilight > 0.5)
        #expect(try toronto(1, 17, 15).twilight > 0.5)
        #expect(abs(try toronto(1, 12, 27).twilight - 0.25) < 0.01)
    }

    @Test(arguments: [(6, 1), (6, 13), (12, 13)])
    func polarDaysHaveAPathWithoutASunrise(month: Int, hour: Int) throws {
        let path = try path("Europe/Oslo", 69.65, 18.96, DateComponents(year: 2026, month: month, day: 15, hour: hour)).path
        #expect(!path.sunRises)
        #expect(path.positions[.dhuhr] == 0.5)
        #expect(path.positions[.sunrise] == nil)
    }
}

struct SharedPlaceTests {
    private func toronto() throws -> SharedPlace {
        var place = try #require(SharedPlace(latitude: 43.6532, longitude: -79.3832))
        place.name = "Toronto"
        place.timeZone = try #require(TimeZone(identifier: "America/Toronto"))
        return place
    }

    @Test func linkOpensTheAppClipWithAnApproximatePlace() throws {
        #expect(try toronto().url.absoluteString == "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=43.65,-79.40&tz=America/Toronto&city=Toronto")
    }

    @Test func linksCarryEverything() throws {
        var place = try toronto()
        #expect(SharedPlace(url: place.url) == place)
        place.name = "São Paulo & عمّان"
        place.method = .isna
        place.asr = .hanafi
        #expect(SharedPlace(url: place.url) == place)
        place.name = nil
        #expect(SharedPlace(url: place.url) == place)

        let prayer = SharedPrayer(place: place, event: PrayerEvent(prayer: .maghrib, date: Date(timeIntervalSince1970: 1_798_580_000)))
        #expect(SharedPrayer(url: prayer.url) == prayer)
        // A message's link also opens the App Clip.
        #expect(SharedPlace(url: prayer.url) == place)
    }

    @Test(arguments: [
        "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip",
        "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=43.65",
        "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=91,0",
        "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=nan,0",
        "https://appclip.apple.com/id?p=com.example.Clip&at=43.65,-79.40",
        "https://example.com/id?p=com.omarahmed.sujud.Clip&at=43.65,-79.40",
    ])
    func otherLinksAreIgnored(_ link: String) throws {
        #expect(SharedPlace(url: try #require(URL(string: link))) == nil)
    }

    /// Within a minute of the sender's own times. In Stockholm that's but for
    /// a few nights, when it barely gets dark enough for Fajr and Isha.
    @Test(arguments: [(43.6532, -79.3832), (51.5074, -0.1278), (21.4225, 39.8262), (-33.8688, 151.2093), (59.3293, 18.0686)])
    func approximatePlaceKeepsTheTimes(latitude: Double, longitude: Double) throws {
        let calculator = PrayTimes(method: .mwl, asr: .standard)
        let place = try #require(SharedPlace(latitude: latitude, longitude: longitude))
        let start = Date(timeIntervalSince1970: 1_798_520_000)
        let exact = Timetable(latitude: latitude, longitude: longitude, calculator: calculator).events(startingOn: start, days: 365)
        let shared = Timetable(latitude: place.latitude, longitude: place.longitude, calculator: calculator).events(startingOn: start, days: 365)
        try #require(exact.count == shared.count)
        let further = zip(exact, shared).filter { abs($0.date.timeIntervalSince($1.date)) > 60 }.count
        #expect(Double(further) / Double(exact.count) < (latitude > 55 ? 0.01 : 0.0001))
    }

    @Test func timesAreInThePlacesTimeZone() throws {
        var place = try toronto()
        place.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(place.timetable.calendar.timeZone.identifier == "Asia/Tokyo")
    }
}

struct QiblaTests {
    @Test func bearingsMatchKnownValues() {
        #expect(abs(Qibla.bearing(latitude: 40.7128, longitude: -74.0060) - 58.5) < 0.5)
        #expect(abs(Qibla.bearing(latitude: 51.5074, longitude: -0.1278) - 119.0) < 0.5)
    }

    @Test func angleDifferenceTakesShortestPath() {
        #expect(Qibla.angleDifference(from: 350, to: 10) == 20)
        #expect(Qibla.angleDifference(from: 10, to: 350) == -20)
        #expect(Qibla.angleDifference(from: 90, to: 90) == 0)
    }
}

struct TimeFormattingTests {
    private let utc = TimeZone(identifier: "UTC")!

    private var morning: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return calendar.date(from: DateComponents(year: 2026, month: 9, day: 30, hour: 5, minute: 39))!
    }

    @Test func twelveHourTimesDropAMPMWithoutPaddingTheHour() {
        let locale = Locale(identifier: "en_US")
        #expect(TimeFormatting.hourMinute(morning, locale: locale, timeZone: utc) == "5:39")
        #expect(TimeFormatting.dayPeriod(morning, locale: locale, timeZone: utc) == "AM")
    }

    @Test func twentyFourHourTimesHaveNoDayPeriod() {
        let locale = Locale(identifier: "en_GB")
        #expect(TimeFormatting.hourMinute(morning, locale: locale, timeZone: utc) == "05:39")
        #expect(TimeFormatting.dayPeriod(morning, locale: locale, timeZone: utc) == nil)
    }
}

struct FoldLayoutTests {
    /// iPhone Duo's inner display, without the bars.
    private let upright = CGSize(width: 669, height: 786)
    private let landscape = CGSize(width: 867, height: 635)

    @Test func usesEverythingWithoutAFold() {
        #expect(FoldLayout.area(in: upright, clearOf: nil) == CGRect(origin: .zero, size: upright))
    }

    @Test func staysOnTheTallerSideOfALevelFold() {
        let fold = CGRect(x: 0, y: 374, width: 669, height: 40)
        #expect(FoldLayout.area(in: upright, clearOf: fold) == CGRect(x: 0, y: 0, width: 669, height: 374))
    }

    @Test func staysOnTheWiderSideOfAnUprightFold() {
        let fold = CGRect(x: 456, y: 0, width: 40, height: 635)
        #expect(FoldLayout.area(in: landscape, clearOf: fold) == CGRect(x: 0, y: 0, width: 456, height: 635))
        // Mirrored, as in right-to-left languages.
        let mirrored = CGRect(x: 371, y: 0, width: 40, height: 635)
        #expect(FoldLayout.area(in: landscape, clearOf: mirrored) == CGRect(x: 411, y: 0, width: 456, height: 635))
    }

    @Test func ignoresAFoldOutsideTheView() {
        let fold = CGRect(x: 900, y: 0, width: 40, height: 635)
        #expect(FoldLayout.area(in: landscape, clearOf: fold) == CGRect(origin: .zero, size: landscape))
    }
}
