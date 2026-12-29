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
            GeometryReader { proxy in
                let shape = SunPathShape(size: proxy.size)
                ZStack {
                    SunPathDrawing(path: path, next: next.prayer)
                    ForEach(Prayer.allCases) { prayer in
                        if let position = path.positions[prayer] {
                            SunPathLabel(prayer: prayer, isNext: prayer == next.prayer, point: shape.point(at: position), shape: shape)
                        }
                    }
                    // VoiceOver reads the countdown; the names have no times.
                    .accessibilityHidden(true)
                    countdown(to: next, shape: shape)
                }
            }
        } else {
            OpenAppView()
        }
    }

    private func countdown(to next: PrayerEvent, shape: SunPathShape) -> some View {
        VStack(spacing: shape.unit * 0.1) {
            NextPrayerStatus(next: next, now: entry.date)
                .font(.system(size: shape.unit * 1.62, weight: .bold))
                .widgetAccentable()
            Text("at \(next.date, format: .dateTime.hour().minute())")
                .font(.system(size: shape.unit * 1.08))
                .opacity(0.62)
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        // Between Fajr and Isha.
        .frame(width: shape.unit * 17.6)
        .position(x: shape.size.width / 2, y: (shape.horizon + shape.size.height) / 2)
    }
}

/// The path's measurements, all in proportion to the widget.
struct SunPathShape {
    let size: CGSize

    /// The size of the prayers' names.
    var unit: CGFloat { min(size.width / 30, size.height / 13.5) }
    var horizon: CGFloat { size.height * 0.6 }
    var sunRadius: CGFloat { unit * 0.72 }
    /// From sunrise to sunset.
    var dayWidth: CGFloat { unit * 18.2 }
    private var amplitude: CGFloat { unit * 5.15 }

    func point(at position: Double) -> CGPoint {
        CGPoint(
            x: size.width / 2 + (position - 0.5) * dayWidth,
            y: horizon - sin(.pi * position) * amplitude
        )
    }
}

/// A prayer's name beside its point: over Dhuhr, inside the path under Fajr
/// and Isha, where the sun doesn't pass over them at night, and outside it
/// for the others.
private struct SunPathLabel: View {
    let prayer: Prayer
    let isNext: Bool
    let point: CGPoint
    let shape: SunPathShape

    var body: some View {
        // "Sonnenaufgang" is too long for beside the horizon.
        ViewThatFits(in: .horizontal) {
            Text(prayer.localizedName)
            Text(prayer.shortName)
                .minimumScaleFactor(0.6)
        }
        .font(.system(size: shape.unit, weight: isNext ? .bold : .medium))
        .foregroundStyle(.white.opacity(isNext ? 1 : 0.72))
        .lineLimit(1)
        .frame(width: width, alignment: alignment)
        .position(center)
    }

    private var margin: CGFloat { shape.unit * 0.7 }
    private var gap: CGFloat { shape.unit * 0.75 }

    private var width: CGFloat {
        switch prayer {
        case .fajr, .isha: shape.unit * 4
        case .sunrise: point.x - gap - margin
        case .dhuhr: shape.unit * 12
        case .asr, .maghrib: shape.size.width - point.x - gap - margin
        }
    }

    private var alignment: Alignment {
        switch prayer {
        case .sunrise, .isha: .trailing
        case .fajr, .asr, .maghrib: .leading
        case .dhuhr: .center
        }
    }

    private var center: CGPoint {
        let unit = shape.unit
        return switch prayer {
        case .fajr: CGPoint(x: point.x - unit * 0.4 + width / 2, y: point.y + unit * 1.2)
        case .isha: CGPoint(x: point.x + unit * 0.4 - width / 2, y: point.y + unit * 1.2)
        case .dhuhr: CGPoint(x: point.x, y: point.y - unit * 1.65)
        case .sunrise: CGPoint(x: point.x - gap - width / 2, y: point.y - unit * 0.85)
        case .maghrib: CGPoint(x: point.x + gap + width / 2, y: point.y - unit * 0.85)
        case .asr: CGPoint(x: point.x + gap + width / 2, y: point.y - unit * 0.3)
        }
    }
}

/// The horizon, the path with a dot at each prayer, and the sun.
private struct SunPathDrawing: View {
    let path: SunPath
    let next: Prayer

    var body: some View {
        Canvas { context, size in
            let shape = SunPathShape(size: size)
            let unit = shape.unit
            let light = max(min(path.altitude / 0.3, 1), path.twilight)
            let above = Path(CGRect(x: 0, y: 0, width: size.width, height: shape.horizon))
            let below = Path(CGRect(x: 0, y: shape.horizon, width: size.width, height: size.height - shape.horizon))

            let horizon = Path(CGRect(x: 0, y: shape.horizon - 0.5, width: size.width, height: 1))
            context.fill(horizon, with: .linearGradient(
                Gradient(colors: [.white.opacity(0), .white.opacity(0.36), .white.opacity(0)]),
                startPoint: CGPoint(x: -size.width * 0.1, y: 0), endPoint: CGPoint(x: size.width * 1.1, y: 0)
            ))

            var line = Path()
            // Past both ends, to the widget's edges.
            line.addLines(stride(from: SunPath.start - 0.1, through: SunPath.end + 0.1, by: 0.01).map(shape.point(at:)))
            context.drawLayer { day in
                day.clip(to: above)
                day.stroke(line, with: .color(.white.opacity(0.6 + 0.3 * light)), lineWidth: unit * 0.13)
            }
            context.drawLayer { night in
                night.clip(to: below)
                night.stroke(line, with: .linearGradient(
                    // Fades toward the edges of the widget.
                    Gradient(stops: [
                        .init(color: .white.opacity(0), location: 0), .init(color: .white.opacity(0.34), location: 0.17),
                        .init(color: .white.opacity(0.34), location: 0.83), .init(color: .white.opacity(0), location: 1),
                    ]),
                    startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)
                ), lineWidth: unit * 0.1)
            }

            // The sun covers the dot it's passing.
            for (prayer, position) in path.positions where abs(position - path.sun) * shape.dayWidth > shape.sunRadius * 0.8 {
                let isNext = prayer == next
                context.fill(circle(shape.point(at: position), unit * (isNext ? 0.36 : 0.27)), with: .color(.white.opacity(isNext ? 1 : 0.85)))
            }

            if path.sunRises {
                drawSun(in: context, shape: shape, above: above)
            }
        }
        // As the names are, in right-to-left languages.
        .flipsForRightToLeftLayoutDirection(true)
    }

    private func drawSun(in context: GraphicsContext, shape: SunPathShape, above: Path) {
        let center = shape.point(at: path.sun)
        let radius = shape.sunRadius
        // Under the horizon it's only an outline, over the path's line.
        if center.y > shape.horizon {
            var night = context
            night.opacity = min(max((center.y - shape.horizon) / radius - 0.4, 0), 1)
            night.blendMode = .destinationOut
            night.fill(circle(center, radius * 0.62), with: .color(.white))
            night.blendMode = .normal
            night.stroke(circle(center, radius * 0.62), with: .color(.white.opacity(0.9)), lineWidth: shape.unit * 0.12)
        }
        guard center.y - radius < shape.horizon else { return }
        let warmth = 1 - min(max(path.altitude / 0.5, 0), 1)
        let glow = Color(red: 1, green: 0.886 - 0.16 * warmth, blue: 0.722 - 0.2 * warmth)
        var sky = context
        sky.clip(to: above)
        for (reach, strength) in [(9.0, 0.34), (2.9, 0.7)] {
            sky.fill(circle(center, radius * reach), with: .radialGradient(
                Gradient(stops: stride(from: 0.0, through: 1, by: 0.1).map {
                    .init(color: glow.opacity(strength * pow(1 - $0, 2.6)), location: $0)
                }),
                center: center, startRadius: 0, endRadius: radius * reach
            ))
        }
        sky.fill(circle(center, radius), with: .color(Color(red: 1, green: 1 - 0.05 * warmth, blue: 1 - 0.12 * warmth)))
    }

    private func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

/// The sky behind the path: blue around the sun by day, warm where it rises
/// and sets, and stars at night.
struct SkyView: View {
    /// Nil shows the night.
    let path: SunPath?

    var body: some View {
        Canvas { context, size in
            let shape = SunPathShape(size: size)
            let sun = path.map { shape.point(at: $0.sun).x } ?? size.width / 2
            let day = min(max((path?.altitude ?? -1) / 0.7, 0), 1)
            let twilight = path?.twilight ?? 0
            let light = max(day, twilight)
            let horizon = shape.horizon

            // Not quite black, which iOS 27 turns gray.
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.004, green: 0.008, blue: 0.035)))
            context.blendMode = .plusLighter

            var sky = context
            sky.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: horizon)))
            sky.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: horizon)), with: .linearGradient(
                fade(Color(red: 0.078, green: 0.106, blue: 0.322), 0.5 + 0.45 * light, power: 2.2),
                startPoint: CGPoint(x: 0, y: horizon), endPoint: .zero
            ))
            for star in Star.all {
                let point = CGPoint(x: star.x * size.width, y: star.y * horizon)
                let radius = star.radius * shape.unit
                sky.fill(
                    Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(Color(red: 0.85, green: 0.9, blue: 1).opacity(star.brightness * (1 - star.y) * (1 - 0.9 * light)))
                )
            }
            // Blue around the sun, then pink and orange low down.
            glow(in: sky, at: CGPoint(x: sun, y: horizon), width: 0.95 * size.width, height: horizon * 1.1,
                 Color(red: 0.184, green: 0.333, blue: 0.69), 0.62 * day, power: 1.5)
            // By day both ends keep a little color, as the sun comes from one and goes to the other.
            for position in [0.0, 1] {
                let x = shape.point(at: position).x
                let nearness = exp(-pow((sun - x) / (size.width * 0.3), 2))
                let strength = twilight * (nearness + (1 - nearness) * 0.55 * min(day * 2, 1))
                glow(in: sky, at: CGPoint(x: x, y: horizon), width: 0.62 * size.width, height: horizon * 0.62,
                     Color(red: 1, green: 0.40, blue: 0.45), 0.42 * strength, power: 2)
                glow(in: sky, at: CGPoint(x: x, y: horizon), width: 0.42 * size.width, height: horizon * 0.34,
                     Color(red: 1, green: 0.56, blue: 0.27), 0.75 * strength, power: 2)
            }

            var ground = context
            let rest = CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)
            ground.clip(to: Path(rest))
            ground.fill(Path(rest), with: .linearGradient(
                fade(Color(red: 0.043, green: 0.063, blue: 0.188), 0.45 + 0.3 * light, power: 2.5),
                startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)
            ))
        }
        .flipsForRightToLeftLayoutDirection(true)
    }

    private func fade(_ color: Color, _ strength: Double, power: Double) -> Gradient {
        Gradient(stops: stride(from: 0.0, through: 1, by: 0.1).map {
            .init(color: color.opacity(strength * pow(1 - $0, power)), location: $0)
        })
    }

    /// An oval of light, `width` and `height` from its center.
    private func glow(in context: GraphicsContext, at center: CGPoint, width: CGFloat, height: CGFloat, _ color: Color, _ strength: Double, power: Double) {
        guard strength > 0.004 else { return }
        var context = context
        context.translateBy(x: center.x, y: center.y)
        context.scaleBy(x: width / height, y: 1)
        context.fill(
            Path(ellipseIn: CGRect(x: -height, y: -height, width: height * 2, height: height * 2)),
            with: .radialGradient(fade(color, strength, power: power), center: .zero, startRadius: 0, endRadius: height)
        )
    }
}

private struct Star {
    /// Across the widget, and down to the horizon.
    let x, y: Double
    /// In the shape's units.
    let radius: Double
    let brightness: Double

    /// The same stars every time.
    static let all: [Star] = {
        var state: UInt64 = 9301
        func random() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 40) / Double(1 << 24)
        }
        return (0..<90).map { _ in
            Star(x: random(), y: pow(random(), 1.3), radius: 0.03 + random() * 0.045, brightness: 0.25 + random() * 0.6)
        }
    }()
}

#Preview("Medium", as: .systemMedium) {
    SunPathWidget()
} timeline: {
    PrayerEntry.sample
}
#endif
