//
//  PrayerTimesView.swift
//  Sujud
//

import CoreLocation
import SwiftUI

/// Today's prayer times. On iPhone, iPad and Mac they're laid out like the
/// Clock app's World Clock page, titled with the countdown to the next prayer.
struct PrayerTimesView: View {
    /// Made again every second, as the settings may have changed.
    let timetable: () -> Timetable
    #if !os(watchOS)
    var titleTop = ClockMetrics.titleTop
    /// Tints the title, while the next prayer's Live Activity is running.
    var isSelected: (PrayerEvent) -> Bool = { _ in false }
    /// Called with the next prayer and the title's frame in global
    /// coordinates, when the title is tapped.
    var onTitleTap: ((PrayerEvent, CGRect) -> Void)?
    #endif

    var body: some View {
        TimelineView(.periodic(from: .wholeSecond, by: 1)) { context in
            content(timetable: timetable(), now: context.date)
        }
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
                titleTop: titleTop,
                isTitleSelected: status.next.map(isSelected) ?? false,
                onTitleTap: titleAction(for: status.next),
                rows: Prayer.allCases.map { prayer in
                    ClockRow(
                        id: prayer.rawValue,
                        caption: Self.caption(for: upcoming[prayer], now: now, calendar: timetable.calendar),
                        name: prayer.localizedName,
                        date: upcoming[prayer]?.date
                    )
                }
            )
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        #endif
    }

    #if !os(watchOS)
    private func titleAction(for next: PrayerEvent?) -> ((CGRect) -> Void)? {
        guard let next, let onTitleTap else { return nil }
        return { frame in onTitleTap(next, frame) }
    }

    /// "1:23:45", or "20:12:05, tomorrow".
    private static func caption(for event: PrayerEvent?, now: Date, calendar: Calendar) -> String {
        // A non-empty placeholder keeps rows the same height when a time can't be calculated.
        guard let event else { return " " }
        let countdown = Countdown.string(from: now, to: event.date)
        return calendar.isDate(event.date, inSameDayAs: now)
            ? countdown
            : String(localized: "\(countdown), tomorrow")
    }
    #endif
}

extension PrayerTimesView {
    /// The times for `location`, calculated as chosen in Settings.
    init(location: CLLocation) {
        self.init(timetable: { Timetable(location: location) })
    }
}

extension Timetable {
    init(location: CLLocation) {
        self.init(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
    }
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
