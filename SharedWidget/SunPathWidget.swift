//
//  SunPathWidget.swift
//  Sujud
//
//  The six times along the sun's path, with the sun where it is now and the
//  countdown to the next prayer under the horizon.
//

#if os(iOS) || os(macOS)
import SwiftUI
import WidgetKit

struct SunPathWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SunPath", provider: PrayerTimelineProvider()) { entry in
            SunPathWidgetView(entry: entry)
                // The sky is dark in light mode too.
                .environment(\.colorScheme, .dark)
                .containerBackground(for: .widget) {
                    SkyView(path: entry.path?.sunRises == true ? entry.path : nil)
                }
        }
        .configurationDisplayName("Sun Path")
        .description("Today’s prayers along the sun’s path, and the countdown to the next.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct SunPathWidgetView: View {
    let entry: PrayerEntry

    var body: some View {
        if let next = entry.next, let path = entry.path {
            SunPathView(path: path, next: next) {
                NextPrayerStatus(next: next, now: entry.date)
                    .widgetAccentable()
            }
        } else {
            OpenAppView()
        }
    }
}

#Preview("Medium", as: .systemMedium) {
    SunPathWidget()
} timeline: {
    PrayerEntry.sample
}
#endif
