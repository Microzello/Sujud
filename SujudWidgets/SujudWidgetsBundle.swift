//
//  SujudWidgetsBundle.swift
//  SujudWidgets
//

import SwiftUI
import WidgetKit

@main
struct SujudWidgetsBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        PrayerTimesWidget()
        SunPathWidget()
        #if os(iOS)
        PrayerActivityWidget()
        #else
        if #available(macOS 27.3, *) {
            PrayerActivityWidget()
        }
        #endif
    }
}
