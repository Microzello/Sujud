//
//  CountdownView.swift
//  SujudTV
//
//  The countdown to the next prayer, white on black and laid out like the
//  small Next Prayer widget. Pressing Select slides it aside to make room
//  for today's times, like the medium Prayer Times widget, and back again.
//

import CoreLocation
import SwiftUI

struct CountdownView: View {
    let location: CLLocation
    @State private var showsTimes = false

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.5, bounce: 0.15)) {
                showsTimes.toggle()
            }
        } label: {
            display
        }
        .buttonStyle(BareButtonStyle())
        .focusEffectDisabled()
    }

    private var display: some View {
        // Ticks on whole seconds so the countdown never skips a digit.
        let start = Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down))
        return GeometryReader { proxy in
            TimelineView(.periodic(from: start, by: 1)) { context in
                let status = Timetable(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                ).status(at: context.date)
                // The widgets' layouts, scaled up from the small widget's
                // 158 points to about a quarter of the screen.
                let scale = min(proxy.size.width * 0.25, proxy.size.height * 0.4) / 158
                let minute = Int(context.date.timeIntervalSinceReferenceDate / 60)
                HStack(spacing: 16 * scale) {
                    if let next = status.next {
                        NextPrayer(next: next, now: context.date, scale: scale)
                            .frame(width: 145 * scale)
                    }
                    if showsTimes {
                        TodaysTimes(schedule: status.today, scale: scale)
                            .frame(width: 145 * scale, height: 126 * scale)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .offset(Self.drift(minute: minute, radius: min(proxy.size.width, proxy.size.height) * 0.04))
                .animation(.easeInOut(duration: 2), value: minute)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoresSafeArea()
    }

    /// A different spot within `radius` of the center for each minute, so
    /// that on OLED TVs no pixels stay lit in one place for hours. The spots
    /// are spread evenly over the circle like the seeds in a sunflower.
    private static func drift(minute: Int, radius: CGFloat) -> CGSize {
        let n = CGFloat(minute)
        let angle = n * 2.399_963
        let distance = radius * (n * 0.618_034).truncatingRemainder(dividingBy: 1).squareRoot()
        return CGSize(width: distance * cos(angle), height: distance * sin(angle))
    }
}

/// "Maghrib", "in 1:23:45", "at 7:12 PM", like the small Next Prayer widget.
private struct NextPrayer: View {
    let next: PrayerEvent
    let now: Date
    let scale: CGFloat

    var body: some View {
        VStack(spacing: 2 * scale) {
            Text(next.prayer.localizedName)
                .font(.system(size: 34 * scale, weight: .bold))
            Text("in \(Countdown.string(from: now, to: next.date))")
                .font(.system(size: 24 * scale, weight: .semibold))
                .monospacedDigit()
            Text("at \(next.date, format: .dateTime.hour().minute())")
                .font(.system(size: 18 * scale))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
}

/// Today's six times, like the right half of the medium Prayer Times widget.
private struct TodaysTimes: View {
    let schedule: DaySchedule
    let scale: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Prayer.allCases) { prayer in
                HStack {
                    Text(prayer.localizedName)
                    Spacer(minLength: 4 * scale)
                    if let date = schedule.date(for: prayer) {
                        Text(date, format: .dateTime.hour().minute())
                    } else {
                        Text(verbatim: "—")
                    }
                }
                .font(.system(size: 13 * scale))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxHeight: .infinity)
            }
        }
    }
}

/// Shows the label as it is, without the focus highlight, so the screen stays black.
private struct BareButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}
