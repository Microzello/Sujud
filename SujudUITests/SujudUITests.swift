//
//  SujudUITests.swift
//  SujudUITests
//
//  Created by Omar on 2026-09-30.
//

import XCTest

final class SujudUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Walks through both tabs. Needs location access, e.g.
    /// `xcrun simctl privacy booted grant location com.omarahmed.sujud`.
    @MainActor
    func testPrayerTimesAndQibla() throws {
        let app = XCUIApplication()
        app.launch()

        // The first launch asks for location, then notification, permission.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for title in ["Allow While Using App", "Allow"] {
            let allow = springboard.buttons[title]
            if allow.waitForExistence(timeout: 5) {
                allow.tap()
            }
        }

        for prayer in ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"] {
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prayer)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10), "\(prayer) row missing")
        }
        attachScreenshot(named: "Prayer Times")

        // iPad's tab bar can list a tab more than once.
        let qiblaTab = app.buttons["Qibla"].firstMatch
        guard qiblaTab.exists else { return }
        qiblaTab.tap()
        XCTAssertTrue(qiblaTab.isSelected)
        sleep(2)
        attachScreenshot(named: "Qibla")
    }

    /// Only the countdown at the top starts a Live Activity.
    @MainActor
    func testCountdownTogglesTheLiveActivity() throws {
        let app = XCUIApplication()
        app.launch()
        let countdown = app.buttons.matching(NSPredicate(format: "label CONTAINS ' in '")).firstMatch
        XCTAssertTrue(countdown.waitForExistence(timeout: 10))
        if countdown.isSelected { countdown.tap() }

        let maghrib = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Maghrib'")).firstMatch
        XCTAssertTrue(maghrib.exists)
        maghrib.tap()
        XCTAssertFalse(countdown.isSelected)

        countdown.tap()
        XCTAssertTrue(countdown.wait(for: \.isSelected, toEqual: true, timeout: 5))
        attachScreenshot(named: "Live Activity")
        countdown.tap()
        XCTAssertTrue(countdown.wait(for: \.isSelected, toEqual: false, timeout: 5))
    }

    private static let london = URL(string: "https://appclip.apple.com/id?p=com.omarahmed.sujud.Clip&at=51.50,-0.10&tz=Europe/London&city=London")!

    /// With the app installed, links to the App Clip open it instead.
    @MainActor
    func testLinksOpenInTheApp() throws {
        let app = XCUIApplication()
        app.open(Self.london)
        XCTAssertTrue(app.navigationBars["London"].waitForExistence(timeout: 10))
        attachScreenshot(named: "Shared Times")
        app.navigationBars["London"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["London"].waitForNonExistence(timeout: 5))
        // Back to the user's own times or, before there's a location, the map.
        let next = app.buttons.matching(NSPredicate(format: "label == 'Set Location' OR label CONTAINS ' in '")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        attachScreenshot(named: "After Shared Times")
    }

    /// Needs the App Clip on its own, which the app's scheme doesn't install:
    /// `xcrun simctl install booted SujudClip.app`.
    @MainActor
    func testAppClip() throws {
        let clip = XCUIApplication(bundleIdentifier: "com.omarahmed.sujud.Clip")
        try XCTSkipUnless(ProcessInfo.processInfo.environment["APP_CLIP"] != nil, "The App Clip isn't installed")
        clip.open(Self.london)
        XCTAssertTrue(clip.navigationBars["London"].waitForExistence(timeout: 10))
        attachScreenshot(named: "App Clip")
        // Opened again without the link, it's still there.
        clip.terminate()
        clip.launch()
        XCTAssertTrue(clip.navigationBars["London"].waitForExistence(timeout: 10))
        clip.buttons["Location"].tap()
        attachScreenshot(named: "App Clip Location")
    }

    @MainActor
    private func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
