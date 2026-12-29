//
//  PrayerMessageView.swift
//  SujudMessages
//

import SwiftUI

/// A prayer in a message, drawn like the Sun Path widget, counting down to
/// it. Once it comes, the sun stays where it was.
struct PrayerMessageView: View {
    let prayer: SharedPrayer

    /// The medium widget's.
    static let aspectRatio = 2.14

    var body: some View {
        TimelineView(.periodic(from: .wholeSecond, by: 1)) { context in
            PrayerPicture(prayer: prayer, now: context.date, countsDown: true)
        }
    }

    /// Without the countdown, which wouldn't tick.
    static func picture(of prayer: SharedPrayer) -> UIImage? {
        let size = CGSize(width: 320, height: (320 / aspectRatio).rounded())
        let renderer = ImageRenderer(content: PrayerPicture(prayer: prayer, now: .now, countsDown: false).frame(width: size.width, height: size.height))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

struct PrayerPicture: View {
    let prayer: SharedPrayer
    let now: Date
    let countsDown: Bool

    var body: some View {
        let moment = min(now, prayer.event.date)
        if let path = SunPath(at: moment, timetable: prayer.place.timetable) {
            SunPathView(path: path, next: prayer.event) {
                if countsDown, now < prayer.event.date {
                    Text("\(prayer.event.prayer.localizedName) in \(Countdown.string(from: now, to: prayer.event.date))")
                        .monospacedDigit()
                } else {
                    Text(prayer.event.prayer.localizedName)
                }
            }
            .overlay(alignment: .topTrailing) {
                // The picture has it in its caption.
                if countsDown, let city = prayer.place.name { cityLabel(city) }
            }
            .background { SkyView(path: path.sunRises ? path : nil) }
            .environment(\.timeZone, prayer.place.timeZone)
            // The sky is dark in light mode too.
            .environment(\.colorScheme, .dark)
        }
    }

    /// In the corner Messages leaves free: the app's icon is in the other.
    private func cityLabel(_ city: String) -> some View {
        GeometryReader { proxy in
            let unit = SunPathShape(size: proxy.size).unit
            Text(city)
                .font(.system(size: unit, weight: .medium))
                .foregroundStyle(.white.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: unit * 9, alignment: .trailing)
                .padding(unit)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}
