//
//  PrayerTimesView.swift
//  Sujud
//

import CoreLocation
import SwiftUI

/// Today's prayer times. On iPhone, iPad and Mac they're laid out like the
/// Clock app's World Clock page, titled with the countdown to the next prayer.
struct PrayerTimesView: View {
    let location: CLLocation
    #if os(iOS)
    @Environment(\.scenePhase) private var scenePhase
    /// The prayer time the running Live Activity counts down to.
    @State private var liveActivityDate: Date?
    @Environment(FlightDeck.self) private var flightDeck
    @State private var liveActivityStarts = 0
    @State private var liveActivityStops = 0
    @State private var liveActivityFailures = 0
    #endif

    var body: some View {
        // Ticks on whole seconds so the countdowns never skip a digit.
        let start = Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down))
        TimelineView(.periodic(from: start, by: 1)) { context in
            let timetable = Timetable(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            content(timetable: timetable, now: context.date)
        }
        #if os(iOS)
        .sensoryFeedback(.success, trigger: liveActivityStarts)
        .sensoryFeedback(.impact(weight: .light), trigger: liveActivityStops)
        .sensoryFeedback(.error, trigger: liveActivityFailures)
        .onChange(of: scenePhase, initial: true) { _, phase in
            // The countdown may have been dismissed from the Lock Screen.
            if phase == .active {
                liveActivityDate = PrayerLiveActivity.current
            }
        }
        #endif
    }

    @ViewBuilder
    private func content(timetable: Timetable, now: Date) -> some View {
        let status = timetable.status(at: now)
        #if os(watchOS)
        // One screen under the clock, with the rows closer together if need
        // be, scrolling only if it still doesn't fit.
        ViewThatFits(in: .vertical) {
            PrayerPage(status: status, now: now, rowPadding: 5)
                .frame(maxHeight: .infinity, alignment: .top)
            PrayerPage(status: status, now: now, rowPadding: 3)
                .frame(maxHeight: .infinity, alignment: .top)
            PrayerPage(status: status, now: now, rowPadding: 1.5)
                .frame(maxHeight: .infinity, alignment: .top)
            ScrollView { PrayerPage(status: status, now: now, rowPadding: 5) }
        }
        // The space kept for the screen's round corners is more than the
        // last row needs, so the page brings its own.
        .ignoresSafeArea(edges: .bottom)
        #else
        let upcoming = timetable.upcoming(after: now)
        ScrollView {
            ClockListContent(
                title: status.next.map { next in
                    String(localized: "\(next.prayer.localizedName) in \(Countdown.string(from: now, to: next.date))")
                } ?? String(localized: "Prayer Times"),
                rows: Prayer.allCases.map { prayer in
                    ClockRow(
                        id: prayer.rawValue,
                        caption: Self.caption(for: upcoming[prayer], now: now),
                        name: prayer.localizedName,
                        date: upcoming[prayer]?.date,
                        isSelected: hasLiveActivity(upcoming[prayer]),
                        onTap: tapAction(for: upcoming[prayer])
                    )
                }
            )
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        #endif
    }

    /// "1:23:45", or "20:12:05, tomorrow".
    private static func caption(for event: PrayerEvent?, now: Date) -> String {
        // A non-empty placeholder keeps rows the same height when a time can't be calculated.
        guard let event else { return " " }
        let countdown = Countdown.string(from: now, to: event.date)
        return Calendar.autoupdatingCurrent.isDate(event.date, inSameDayAs: now)
            ? countdown
            : String(localized: "\(countdown), tomorrow")
    }

    private func hasLiveActivity(_ event: PrayerEvent?) -> Bool {
        #if os(iOS)
        guard let event, let liveActivityDate else { return false }
        return abs(event.date.timeIntervalSince(liveActivityDate)) < 1
        #else
        return false
        #endif
    }

    /// Tapping a prayer starts a Live Activity counting down to it, and
    /// tapping it again stops it (iPhone only).
    private func tapAction(for event: PrayerEvent?) -> ((CGRect) -> Void)? {
        #if os(iOS)
        guard let event else { return nil }
        return { frame in toggleLiveActivity(for: event, from: frame) }
        #else
        return nil
        #endif
    }

    #if os(iOS)
    private func toggleLiveActivity(for event: PrayerEvent, from frame: CGRect) {
        if hasLiveActivity(event) {
            PrayerLiveActivity.end()
            liveActivityDate = nil
            liveActivityStops += 1
        } else if PrayerLiveActivity.start(for: event) {
            liveActivityDate = event.date
            flightDeck.flight = LiveActivityFlight(
                source: frame,
                name: event.prayer.shortName,
                countdown: Countdown.string(from: .now, to: event.date)
            )
            liveActivityStarts += 1
        } else {
            liveActivityFailures += 1
        }
    }
    #endif
}

#if os(watchOS)
/// The countdown above today's times.
private struct PrayerPage: View {
    let status: PrayerStatus
    let now: Date
    let rowPadding: CGFloat

    var body: some View {
        VStack(spacing: rowPadding + 3) {
            NextPrayerHeader(next: status.next, now: now)
            PrayerTable(schedule: status.today, current: status.current?.prayer, rowPadding: rowPadding)
        }
        .scenePadding(.horizontal)
        .padding(.bottom, 20)
    }
}

/// "Maghrib in 1:23:45"
struct NextPrayerHeader: View {
    let next: PrayerEvent?
    let now: Date

    var body: some View {
        if let next {
            Text("\(next.prayer.localizedName) in \(Countdown.string(from: now, to: next.date))")
                .font(.headline)
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

struct PrayerTable: View {
    let schedule: DaySchedule
    let current: Prayer?
    let rowPadding: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Prayer.allCases) { prayer in
                if prayer != .fajr {
                    RowSeparator()
                }
                PrayerRow(prayer: prayer, date: schedule.date(for: prayer), isCurrent: prayer == current)
                    .padding(.vertical, rowPadding)
            }
        }
    }
}

struct PrayerRow: View {
    let prayer: Prayer
    let date: Date?
    let isCurrent: Bool

    var body: some View {
        HStack {
            Text(prayer.localizedName)
            Spacer()
            if let date {
                Text(date, format: .dateTime.hour().minute())
            } else {
                Text(verbatim: "—")
            }
        }
        .font(.body)
        .fontWeight(isCurrent ? .bold : .regular)
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
#endif

extension Color {
    /// White in light mode, black in dark mode, like the Clock app.
    static var appBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #elseif os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .black : .white
        })
        #else
        .black
        #endif
    }
}
