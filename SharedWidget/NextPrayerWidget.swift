//
//  NextPrayerWidget.swift
//  Sujud
//
//  Counts down to the next prayer: on the Lock Screen, the Home Screen
//  (small and large), and as Apple Watch complications.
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
            case .accessoryCircular:
                // A ring that fills from the last prayer to the next.
                Gauge(value: entry.progress) {
                    Text(next.prayer.shortName)
                } currentValueLabel: {
                    // Narrow enough for "12:00:00" inside the ring; timers don't shrink to fit.
                    countdown
                        .font(.system(size: 11, weight: .semibold))
                        .fontWidth(.compressed)
                        .monospacedDigit()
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
            #if os(watchOS)
            case .accessoryCorner:
                countdown
                    .monospacedDigit()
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
                    // "00:54:26" is wider than the World Clock's "04:32".
                    countdown
                        .font(.title3)
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                #endif
            }
        } else {
            switch family {
            case .accessoryCircular:
                Image(systemName: "location.slash")
                    .font(.title2)
            case .accessoryInline:
                Text("Open Sujud")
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
            // Two lines down, and "00:00:00" across.
            let size = min(proxy.size.height * 0.48, proxy.size.width / 4.4)
            VStack(alignment: .leading, spacing: -size * 0.08) {
                NextPrayerTitle(next: next)
                    .font(.system(size: size * 0.56, weight: .semibold))
                    .minimumScaleFactor(0.7)
                // The weight is explicit: faces such as Modular Ultra
                // otherwise make complication text bold.
                countdown
                    .font(.system(size: size, weight: .regular))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}
#endif

#if os(iOS)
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

#if os(watchOS)
#Preview("Corner", as: .accessoryCorner) {
    NextPrayerWidget()
} timeline: {
    PrayerEntry.sample
}
#endif
