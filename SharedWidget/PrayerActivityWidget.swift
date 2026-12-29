//
//  PrayerActivityWidget.swift
//  Sujud
//
//  The Live Activity started by tapping the countdown in the app.
//

#if os(iOS) || os(macOS)
import ActivityKit
import SwiftUI
import WidgetKit

@available(macOS 27.3, *)
struct PrayerActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            PrayerActivityLockScreenView(attributes: context.attributes)
        } dynamicIsland: { context in
            let attributes = context.attributes
            let prayer = attributes.prayerValue
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(prayer.localizedName)
                        .font(.headline)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(attributes.date, format: .dateTime.hour().minute())
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    PrayerActivityCountdown(attributes: attributes)
                        .font(.system(size: 40, weight: .semibold))
                        .multilineTextAlignment(.center)
                }
            } compactLeading: {
                IslandWidthReader { isLimited in
                    if isLimited {
                        Text(prayer.shortName)
                            .font(.system(size: 12, weight: .semibold))
                            .fontWidth(.condensed)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    } else {
                        Text(prayer.shortName)
                    }
                }
            } compactTrailing: {
                IslandWidthReader { isLimited in
                    if isLimited {
                        PrayerActivityCountdown(attributes: attributes)
                            .font(.system(size: 11, weight: .semibold))
                            .fontWidth(.compressed)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    } else {
                        PrayerActivityCountdown(attributes: attributes)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 64)
                    }
                }
            } minimal: {
                Text(prayer.shortName)
                    .font(.caption2)
                    .minimumScaleFactor(0.5)
            }
        }
    }
}

/// Tells `content` whether the Dynamic Island is too narrow for the usual
/// compact layout, as it is on iPhone Duo and on its side.
@available(macOS 27.3, *)
private struct IslandWidthReader<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
        if #available(iOS 27.0, macOS 27.3, *) {
            Reader(content: content)
        } else {
            content(false)
        }
    }

    @available(iOS 27.0, macOS 27.3, *)
    private struct Reader: View {
        @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited
        let content: (Bool) -> Content

        var body: some View {
            content(isLimited)
        }
    }
}

/// Counts down to the prayer and stops at zero.
@available(macOS 27.3, *)
struct PrayerActivityCountdown: View {
    let attributes: PrayerActivityAttributes

    var body: some View {
        Text(timerInterval: attributes.startDate...max(attributes.startDate, attributes.date), countsDown: true)
            .monospacedDigit()
    }
}

/// Lock Screen and banner: the prayer and its time, with the countdown beside them.
@available(macOS 27.3, *)
struct PrayerActivityLockScreenView: View {
    let attributes: PrayerActivityAttributes

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(attributes.prayerValue.localizedName)
                    .font(.title2.bold())
                Text("at \(attributes.date, format: .dateTime.hour().minute())")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            PrayerActivityCountdown(attributes: attributes)
                .font(.system(size: 40, weight: .semibold))
                .multilineTextAlignment(.trailing)
        }
        .padding(20)
    }
}

#if os(iOS)
#Preview("Lock Screen", as: .content, using: PrayerActivityAttributes(prayer: "maghrib", date: .now.addingTimeInterval(5025), startDate: .now)) {
    PrayerActivityWidget()
} contentStates: {
    PrayerActivityAttributes.ContentState()
}
#endif
#endif
