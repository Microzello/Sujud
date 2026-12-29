// Renders "App Clip.png", the picture on the App Clip's card. From the project's folder:
// swiftc -parse-as-library -O -default-isolation MainActor Shared/*.swift "AppStore/Artwork/App Clip.swift" -o /tmp/clip && /tmp/clip "AppStore/Artwork/App Clip.png"
import AppKit
import SwiftUI

@main
struct Card {
    static func main() {
        // Toronto, 50 minutes before sunset.
        let calendar = { var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "America/Toronto")!; return calendar }()
        let timetable = Timetable(latitude: 43.65, longitude: -79.4, calculator: PrayTimes(method: .mwl, asr: .standard), calendar: calendar)
        let day = calendar.date(from: DateComponents(year: 2026, month: 9, day: 28, hour: 12))!
        let sunset = timetable.schedule(for: day).date(for: .maghrib)!
        let path = SunPath(at: sunset.addingTimeInterval(-50 * 60), timetable: timetable)!

        // Without text, as the card has its own.
        let (width, height, scale) = (1800, 1200, 3.0)
        let picture = SunPathDrawing(path: path, next: .maghrib)
            .background { SkyView(path: path) }
            .frame(width: Double(width) / scale, height: Double(height) / scale)

        // In floating point, then with a little noise, so the sky has no bands.
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let deep = CGContext(data: nil, width: width, height: height, bitsPerComponent: 16, bytesPerRow: width * 8, space: space,
                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)!
        deep.scaleBy(x: scale, y: scale)
        ImageRenderer(content: picture).render { _, draw in draw(deep) }
        let source = deep.data!.assumingMemoryBound(to: UInt16.self)
        let flat = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        let result = flat.data!.assumingMemoryBound(to: UInt8.self)
        var random = SystemRandomNumberGenerator()
        for pixel in 0..<(width * height) {
            for channel in 0..<3 {
                let noise = Double.random(in: 0..<1, using: &random)
                result[pixel * 4 + channel] = UInt8(min(Double(source[pixel * 4 + channel]) / 257 + noise, 255))
            }
        }
        let png = NSBitmapImageRep(cgImage: flat.makeImage()!).representation(using: .png, properties: [:])!
        try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
