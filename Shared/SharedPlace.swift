//
//  SharedPlace.swift
//  Sujud
//
//  Prayer times sent to somebody, as a link that opens the App Clip. It has
//  the place rather than the times, so they're right on any day.
//

import CoreLocation
import Foundation

/// Where somebody's prayer times are for, and how they're calculated.
nonisolated struct SharedPlace: Hashable, Sendable {
    /// To the nearest 0.05°, about 5 km: enough for the times to be within a
    /// minute, without giving away where the sender is.
    let latitude, longitude: Double
    /// The city's.
    var name: String?
    /// The times are shown as they are on the clocks there.
    var timeZone = TimeZone.current
    /// The standard ones, unless the sender chose others. The clip has no
    /// settings, and has to agree with the message it was opened from.
    var method = CalculationMethod.default
    var asr = AsrMethod.default

    /// Nil unless the coordinates are on Earth.
    init?(latitude: Double, longitude: Double) {
        guard CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: latitude, longitude: longitude)) else { return nil }
        func rounded(_ degrees: Double) -> Double { (degrees * 20).rounded() / 20 }
        self.latitude = rounded(latitude)
        self.longitude = rounded(longitude)
    }

    /// The place the app calculates times for, as chosen in Settings.
    static func current(at location: CLLocation, name: String?) -> SharedPlace? {
        var place = SharedPlace(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        place?.name = name
        place?.method = Preferences.method
        place?.asr = Preferences.asr
        return place
    }

    var timetable: Timetable {
        var calendar = Calendar.autoupdatingCurrent
        calendar.timeZone = timeZone
        return Timetable(
            latitude: latitude, longitude: longitude,
            calculator: PrayTimes(method: method, asr: asr), calendar: calendar
        )
    }
}

nonisolated extension SharedPlace {
    /// Apple's own link to an App Clip, which needs no website, and may
    /// carry anything after the clip's identifier.
    private static let host = "appclip.apple.com", path = "/id"
    private static let clip = "com.omarahmed.sujud.Clip"

    var url: URL { Self.url(with: queryItems) }

    init?(url: URL) {
        guard let items = Self.values(in: url),
              let coordinates = items["at"]?.split(separator: ",").map({ Double($0) }), coordinates.count == 2,
              let latitude = coordinates[0], let longitude = coordinates[1] else { return nil }
        self.init(latitude: latitude, longitude: longitude)
        name = items["city"]
        timeZone = items["tz"].flatMap(TimeZone.init(identifier:)) ?? .current
        method = items["method"].flatMap(CalculationMethod.init(rawValue:)) ?? .default
        asr = items["asr"].flatMap(AsrMethod.init(rawValue:)) ?? .default
    }

    fileprivate var queryItems: [URLQueryItem] {
        var items = [
            URLQueryItem(name: "at", value: String(format: "%.2f,%.2f", latitude, longitude)),
            URLQueryItem(name: "tz", value: timeZone.identifier),
        ]
        if let name { items.append(URLQueryItem(name: "city", value: name)) }
        if method != .default { items.append(URLQueryItem(name: "method", value: method.rawValue)) }
        if asr != .default { items.append(URLQueryItem(name: "asr", value: asr.rawValue)) }
        return items
    }

    fileprivate static func url(with items: [URLQueryItem]) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        components.queryItems = [URLQueryItem(name: "p", value: clip)] + items
        return components.url!
    }

    fileprivate static func values(in url: URL) -> [String: String]? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.host == host, components.path == path, let items = components.queryItems else { return nil }
        let values = Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { first, _ in first })
        return values["p"] == clip ? values : nil
    }
}

/// The next prayer, sent in Messages. Its link also opens the App Clip.
nonisolated struct SharedPrayer: Hashable, Sendable {
    let place: SharedPlace
    /// As the sender's app has it, from their exact location.
    let event: PrayerEvent

    init(place: SharedPlace, event: PrayerEvent) {
        self.place = place
        self.event = event
    }

    var url: URL {
        SharedPlace.url(with: place.queryItems + [
            URLQueryItem(name: "prayer", value: event.prayer.rawValue),
            URLQueryItem(name: "time", value: String(Int(event.date.timeIntervalSince1970))),
        ])
    }

    init?(url: URL) {
        guard let place = SharedPlace(url: url), let items = SharedPlace.values(in: url),
              let prayer = items["prayer"].flatMap(Prayer.init(rawValue:)), let seconds = items["time"].flatMap(Int.init) else { return nil }
        self.init(place: place, event: PrayerEvent(prayer: prayer, date: Date(timeIntervalSince1970: TimeInterval(seconds))))
    }
}
