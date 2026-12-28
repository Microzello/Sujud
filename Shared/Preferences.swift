//
//  Preferences.swift
//  Sujud
//
//  The calculation settings live in the system Settings app on iOS and
//  tvOS (Settings.bundle), in the Settings window on macOS, and are synced
//  from the iPhone on watchOS. Apart from them, only the location the
//  times are calculated for is stored, and only on the device.
//

import CoreLocation
import Foundation

nonisolated enum Preferences {
    #if os(macOS)
    /// Groups named after the team need no provisioning profile on the Mac.
    static let appGroup = "3T656WBX2L.com.omarahmed.sujud"
    #else
    static let appGroup = "group.com.omarahmed.sujud"
    #endif
    static let methodKey = "calculationMethod"
    static let asrKey = "asrMethod"
    static let latitudeKey = "latitude"
    static let longitudeKey = "longitude"

    /// Posted after `save(_:)` stores a new location.
    static let locationDidChange = Notification.Name("SujudLocationDidChange")

    /// Shared with widgets through the app group. Settings.bundle writes
    /// here via its `ApplicationGroupContainerIdentifier`.
    #if os(macOS)
    static let store: UserDefaults = {
        guard let group = UserDefaults(suiteName: appGroup) else { return .standard }
        // Before it had widgets, the Mac app kept these to itself.
        for key in [methodKey, asrKey, latitudeKey, longitudeKey] where group.object(forKey: key) == nil {
            if let value = UserDefaults.standard.object(forKey: key) {
                group.set(value, forKey: key)
            }
        }
        return group
    }()
    #else
    static var store: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }
    #endif

    static var method: CalculationMethod {
        value(forKey: methodKey).flatMap(CalculationMethod.init(rawValue:)) ?? .default
    }

    static var asr: AsrMethod {
        value(forKey: asrKey).flatMap(AsrMethod.init(rawValue:)) ?? .default
    }

    /// Falls back to the app's own defaults in case the Settings app wrote
    /// there (e.g. when the app group isn't provisioned).
    private static func value(forKey key: String) -> String? {
        store.string(forKey: key) ?? UserDefaults.standard.string(forKey: key)
    }

    static var calculator: PrayTimes {
        PrayTimes(method: method, asr: asr)
    }

    static func update(method: String?, asr: String?) {
        let store = store
        if let method, CalculationMethod(rawValue: method) != nil {
            store.set(method, forKey: methodKey)
        }
        if let asr, AsrMethod(rawValue: asr) != nil {
            store.set(asr, forKey: asrKey)
        }
    }

    /// The last location from Location Services, or the place chosen on the
    /// map, so the app, widgets and watch work without Location Services.
    static var savedLocation: CLLocation? {
        let store = store
        guard store.object(forKey: latitudeKey) != nil, store.object(forKey: longitudeKey) != nil else { return nil }
        return CLLocation(latitude: store.double(forKey: latitudeKey), longitude: store.double(forKey: longitudeKey))
    }

    static func save(_ coordinate: CLLocationCoordinate2D) {
        guard CLLocationCoordinate2DIsValid(coordinate) else { return }
        let store = store
        store.set(coordinate.latitude, forKey: latitudeKey)
        store.set(coordinate.longitude, forKey: longitudeKey)
        NotificationCenter.default.post(name: locationDidChange, object: nil)
    }
}
