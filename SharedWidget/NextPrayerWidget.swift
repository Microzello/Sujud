//
//  NextPrayerWidget.swift
//  Sujud
//
//  Counts down to the next prayer: on the Lock Screen, the Home Screen
//  and the Mac's desktop (small and large), and as Apple Watch complications.
//

import SwiftUI
import WidgetKit

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPrayer", provider: PrayerTimelineProvider()) { entry in
            NextPrayerWidgetView(entry: entry)
                .containerBackground(.widgetBackground, for: .widget)
        }
        .configurationDisplayName("Next Prayer")
        .description("Counts down to the next prayer.")
        .supportedFamilies(Self.families)
    }

    #if os(watchOS)
    private static let families: [WidgetFamily] = [.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline]
    #elseif os(macOS)
    private static let families: [WidgetFamily] = [.systemSmall, .systemLarge]
    #else
    private static let families: [WidgetFamily] = [.accessoryCircular, .accessoryRectangular, .accessoryInline, .systemSmall, .systemLarge]
    #endif
}

struct NextPrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let entry: PrayerEntry

    var body: some View {
        if let next = entry.next {
            let countdown = Text(countdownTo: next.date, from: entry.date, isLuminanceReduced: isLuminanceReduced)
            switch family {
            #if !os(macOS)
            case .accessoryCircular:
                // A ring that fills from the last prayer to the next.
                Gauge(value: entry.progress) {
                    Text(next.prayer.shortName)
                } currentValueLabel: {
                    // Narrow enough for "12:00:00" inside the ring; timers don't shrink to fit.
                    countdown
                        .font(.system(size: 11, weight: .semibold))
                        .fontWidth(.compressed)
                        .multilineTextAlignment(.center)
                }
                .gaugeStyle(.accessoryCircular)
            case .accessoryInline:
                // Some watch faces leave less room at the top than the
                // bottom; the Solar face's top only fits the countdown.
                ViewThatFits {
                    NextPrayerStatus(next: next, now: entry.date)
                    NextPrayerStatus(next: next, now: entry.date, form: .withoutIn)
                    NextPrayerStatus(next: next, now: entry.date, form: .shortName)
                    NextPrayerStatus(next: next, now: entry.date, form: .countdownOnly)
                }
            #endif
            #if os(watchOS)
            case .accessoryCorner:
                countdown
                    .widgetCurvesContent()
                    .widgetLabel {
                        Text(next.prayer.localizedName)
                    }
            #else
            case .systemSmall:
                NextPrayerHomeView(next: next, now: entry.date)
            case .systemLarge:
                NextPrayerHomeView(next: next, now: entry.date, isLarge: true)
            #endif
            default:
                // Laid out like the Clock app's World Clock widget: the name
                // and time on one line, and the countdown large below.
                #if os(watchOS)
                NextPrayerRectangularView(next: next, countdown: countdown)
                #else
                VStack(alignment: .leading, spacing: 0) {
                    NextPrayerTitle(next: next)
                        .font(.headline)
                        .minimumScaleFactor(0.7)
                    // "0:54:26" is wider than the World Clock's "04:32".
                    countdown
                        .font(.title3)
                        .minimumScaleFactor(0.6)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                #endif
            }
        } else {
            switch family {
            #if !os(macOS)
            case .accessoryCircular:
                Image(systemName: "location.slash")
                    .font(.title2)
            case .accessoryInline:
                Text("Open Sujud")
            #endif
            default:
                OpenAppView()
            }
        }
    }
}

#if os(watchOS)
/// The rectangular complication, sized from its slot. Text styles don't
/// suit it: Modular Ultra makes `.title3` so large that the countdown
/// crowds out the name.
struct NextPrayerRectangularView: View {
    let next: PrayerEvent
    let countdown: Text

    var body: some View {
        GeometryReader { proxy in
            // Two lines down, and "0:00:00" across with room to spare.
            let size = min(proxy.size.height * 0.48, proxy.size.width / 4.4)
            VStack(alignment: .leading, spacing: -size * 0.08) {
                NextPrayerTitle(next: next)
                    .font(.system(size: size * 0.56, weight: .semibold))
                    .minimumScaleFactor(0.7)
                // The weight is explicit: faces such as Modular Ultra
                // otherwise make complication text bold.
                countdown
                    .font(.system(size: size, weight: .regular))
                    .minimumScaleFactor(0.6)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}
#endif

#if os(iOS) || os(macOS)
#Preview("Small", as: .systemSmall) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}

#Preview("Large", as: .systemLarge) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}
#endif

#if !os(macOS)
#Preview("Circular", as: .accessoryCircular) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}

#Preview("Rectangular", as: .accessoryRectangular) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}
#endif

#if os(watchOS)
#Preview("Corner", as: .accessoryCorner) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}
#endif
