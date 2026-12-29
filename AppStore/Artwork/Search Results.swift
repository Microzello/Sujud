// Renders "Search Results.mp4". From this folder:
// swiftc -O "Search Results.swift" -o /tmp/banner && /tmp/banner "Search Results.mp4" 3840 60 8 hevc
import AppKit
import AVFoundation
import CoreText
import VideoToolbox
typealias V = SIMD3<Float>
func hex(_ h: Int) -> V { V(Float(h >> 16 & 255), Float(h >> 8 & 255), Float(h & 255)) / 255 }
func smooth(_ a: Double, _ b: Double, _ x: Double) -> Double { let t = min(max((x-a)/(b-a), 0), 1); return t*t*(3-2*t) }
func gauss(_ d: Double, _ s: Double) -> Double { exp(-d*d/(2*s*s)) }

let args = CommandLine.arguments
let still = args[1] == "frames"
let W = Int(args[2])!, H = W*2/3, k = Double(W)/3840 // Drawn in 3840 × 2560 coordinates.

// MARK: The day
let names = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
let labels = ["5:38 AM", "7:14 AM", "1:07 PM", "4:24 PM", "7:01 PM", "8:30 PM"]
let at: [Double] = [5+38/60.0, 7+14/60.0, 13+7/60.0, 16.4, 19+1/60.0, 20.5]
// One smooth turn. `f` goes round once, 0 at Dhuhr. The sun is up for 65% of the
// loop, so the clock runs faster at night, with no steps in its speed.
let loop = 13.6, noon = at[2], lift = 0.45
let setAngle = acos(-lift), dayHalf = at[4] - noon
let warp = (dayHalf*Double.pi/12 - setAngle)/sin(setAngle)
func hours(_ f: Double) -> Double { noon + (f + warp*sin(f))*12 / .pi }
func angle(_ h: Double) -> Double { // Of an hour from this noon to the next
  var lo = 0.0, hi = 2 * Double.pi
  for _ in 0..<60 { let m = (lo+hi)/2; if hours(m) < h { lo = m } else { hi = m } }
  return lo
}
/// Starts at the approved still, 17:43 before Maghrib.
let begin = angle(at[4] - (17*60+42.98)/3600.0)
/// The clock ticks real seconds for the first two, speeds up smoothly, and
/// slows down again as the sun comes back to the same place.
let ticking = 2.0, ramp = 1.6
/// The video starts this long before that, near Dhuhr. App Store Connect takes
/// the cover picture from 5 seconds in, which is then the sunset.
let lead = 4.2
let real = (1/3600.0) / ((1 + warp*cos(begin))*12 / .pi)
/// How much of full speed has built up by `t`: a smooth step's area.
func area(_ x: Double) -> Double { let q = min(max(x/ramp, 0), 1); return ramp*(q*q*q*q*(q*q - 3*q + 2.5)) + max(x-ramp, 0) }
func run(_ t: Double) -> Double { area(min(t, loop-ramp) - ticking) + (t > loop-ramp ? ramp/2 - area(loop-t) : 0) }
let full = (2 * .pi - real*loop) / run(loop)
func phase(_ t: Double) -> Double { begin + real*t + full*run(t) }
/// When in the loop each time comes.
let changes: [Double] = at.map { h in
  var target = angle(h < noon ? h+24 : h); if target < begin { target += 2 * .pi }
  var lo = 0.0, hi = loop
  for _ in 0..<60 { let m = (lo+hi)/2; if phase(m) < target { lo = m } else { hi = m } }
  return lo
}
func sun(_ t: Double) -> (x: Double, y: Double, alt: Double) {
  let lift = -cos(begin) // Half set while the seconds tick
  let up = (cos(phase(t)) + lift)/(1 + lift)*1770
  return (cx, horizon - up, up > 0 ? up/1770 : up/(1770*(1-lift)/(1+lift))*0.75)
}
func clock(_ t: Double) -> Double { let h = hours(phase(t)); return h.truncatingRemainder(dividingBy: 24) }

let cx = 1920.0, horizon = 2170.0

var seed: UInt64 = 88172645463325252
func rnd() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Double(seed % 65536) / 65536 }
let noise: [Float] = (0..<(256*256)).map { _ in Float(rnd() + rnd() - 0.5) }
struct Star { let x, y, r, a, phase: Double; let turns: Int }
var starSeed: UInt64 = 9301; func srnd() -> Double { starSeed = starSeed &* 6364136223846793005 &+ 1442695040888963407; return Double(starSeed >> 40) / Double(1 << 24) }
let stars: [Star] = (0..<520).map { n in
  let x = srnd()*3840, y = pow(srnd(), 1.4)*1300, r = 1.2+srnd()*2, a = 0.10+srnd()*0.45
  return Star(x: x, y: y, r: r, a: a, phase: Double(n)*2.39996, turns: 2 + n%5)
}.filter { !CGRect(x: 760, y: 640, width: 2320, height: 1250).contains(CGPoint(x: $0.x, y: $0.y)) }

let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func cg(_ v: V, _ a: Double) -> CGColor { CGColor(srgbRed: CGFloat(v.x), green: CGFloat(v.y), blue: CGFloat(v.z), alpha: a) }
func glow(_ c: CGContext, _ x: Double, _ y: Double, _ r: Double, _ col: V, _ a: Double) {
  guard a > 0.002 else { return }
  let n = 24, cols = (0...n).map { i -> CGColor in cg(col, a * pow(1-Double(i)/Double(n), 2.6)) }
  let g = CGGradient(colorsSpace: rgb, colors: cols as CFArray, locations: (0...n).map { CGFloat($0)/CGFloat(n) })!
  c.saveGState(); c.setBlendMode(.plusLighter); c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: []); c.restoreGState()
}
func dot(_ c: CGContext, _ x: Double, _ y: Double, _ r: Double, _ v: V, _ a: Double) { c.setFillColor(cg(v, a)); c.fillEllipse(in: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r)) }
enum Align { case left, center, right }
func text(_ c: CGContext, _ s: String, _ x: Double, _ baseline: Double, _ size: Double, _ w: NSFont.Weight, _ a: Double, _ al: Align = .center) {
  guard a > 0.002 else { return }
  let l = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: w), .foregroundColor: NSColor(white: 1, alpha: a)]))
  let width = CTLineGetTypographicBounds(l, nil, nil, nil)
  c.saveGState(); c.translateBy(x: x - (al == .center ? width/2 : al == .right ? width : 0), y: baseline); c.scaleBy(x: 1, y: -1)
  c.textPosition = .zero; CTLineDraw(l, c); c.restoreGState()
}
func time(_ s: Double) -> String { let n = Int(s.rounded(.up)); return String(format: "%d:%02d:%02d", n/3600, n/60%60, n%60) }

func draw(_ t: Double, into p: UnsafeMutablePointer<UInt16>, _ stride: Int) { // stride in UInt16s
  let s = sun(t), alt = s.alt
  let day = smooth(0.05, 0.70, alt)
  let dusk = smooth(-0.58, 0, alt) * (1 - 0.86*smooth(0.05, 0.70, alt)) // Colour near the horizon
    // Everything that varies across is worked out once per column, and down once per row.
  let colA = (0..<W).map { Float(gauss(Double($0)/k-cx, 1250)) }, colB = (0..<W).map { Float(gauss(Double($0)/k-cx, 820)) }, colC = (0..<W).map { Float(gauss(Double($0)/k-cx, 1350)) }
  let up = 1 - smooth(horizon, horizon+260, s.y), high = smooth(200, 1300, horizon-s.y)
  let core = hex(0xfff3e0) + (V(1,1,1) - hex(0xfff3e0))*Float(high), halo = hex(0xffb070) + (hex(0xffe2b8) - hex(0xffb070))*Float(high)
  let gy = min(s.y, horizon), r = 118 - 40*high
  let behind = smooth(620, 860, s.y) * (1 - smooth(1680, 1900, s.y)) // Softer while it's behind the text
  let g1 = halo*Float((0.34 - 0.14*behind)*up), g2 = hex(0xffe2b8)*Float((0.70 - 0.38*behind)*up), r1 = Float(1000), r2 = Float(380 - 60*high)
  let navy = hex(0x141b52), blue = hex(0x2f55b0), pink = hex(0xff5f7a), orange = hex(0xff8a4c), deep = hex(0x0b1030)
  DispatchQueue.concurrentPerform(iterations: H) { yi in
    let y = Double(yi)/k; var base = hex(0x000002), A = V.zero, B = V.zero, C = V.zero
    if y < horizon {
      let low = 1-(horizon-y)/horizon
      base += navy * Float((0.55 + 0.40*max(day, dusk)) * pow(low, 2.4))
      C = blue * Float(0.50 * day * pow(low, 1.2))
      A = pink * Float(0.34 * dusk * pow(low, 5.5))
      B = orange * Float(0.70 * dusk * pow(low, 10))
    } else {
      let d = (y-horizon)/(2560-horizon)
      base += deep * Float(0.75 * pow(1-d, 2)) * Float(0.6 + 0.4*max(day, dusk))
      B = orange * Float(0.20 * dusk * pow(1-d, 6)); C = blue * Float(0.14 * day * pow(1-d, 3))
    }
    let row = p + yi*stride, n = (yi & 255) << 8, dy2 = Float((y-gy)*(y-gy)), near = up > 0.002 && abs(y-gy) < 1000
    for xi in 0..<W {
      var v = base + A*colA[xi] + B*colB[xi] + C*colC[xi]
      if near { let dx = Float(Double(xi)/k - s.x), q = (dx*dx + dy2).squareRoot()
        if q < r1 { v += g1*pow(1-q/r1, 2.6) }; if q < r2 { v += g2*pow(1-q/r2, 2.6) } }
      let z = noise[n | (xi & 255)]*0.5, i = xi*4 // A little grain, in 8-bit steps
      row[i] = UInt16(min(max((v.x*255 + z)*257, 0), 65535)); row[i+1] = UInt16(min(max((v.y*255 + z)*257, 0), 65535)); row[i+2] = UInt16(min(max((v.z*255 + z)*257, 0), 65535)); row[i+3] = 65535
    }
  }
  let c = CGContext(data: p, width: W, height: H, bitsPerComponent: 16, bytesPerRow: stride*2, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)!
  c.translateBy(x: 0, y: CGFloat(H)); c.scaleBy(x: k, y: -k)
  // Stars, twinkling a whole number of times per loop
  let bright = 1 - 0.85*day
  for q in stars { let f = 0.75 + 0.25*sin(2 * .pi*Double(q.turns)*t/loop + q.phase); dot(c, q.x, q.y, q.r, V(0.85,0.9,1), q.a*(1-q.y/1300)*bright*f) }
  // Horizon
  let hs = 24.0; for x in Swift.stride(from: 0.0, to: 3840, by: hs) { c.setFillColor(cg(V(1,1,1), (0.16 + 0.24*max(dusk, day*0.6))*gauss(x-cx, 1000))); c.fill(CGRect(x: x, y: horizon-2, width: hs, height: 4)) }
  // The sun, hidden below the horizon. It's smaller high up, so it passes between the two columns.
  if s.y < horizon + 130 { c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: 3840, height: horizon)); dot(c, s.x, s.y, r, core, 1 - 0.25*behind); c.restoreGState() }
  // The text. The countdown never stops; names fade quickly from one to the next.
  let h = clock(t), next = at.firstIndex { $0 > h } ?? 0
  text(c, "in " + time((at[next] - h + (at[next] > h ? 0 : 24))*3600), 1360, 1398, 192, .semibold, 1)
  let fade = 0.11, w = 0.13
  for n in 0..<6 {
    // How far into this prayer's turn it is, and how long the turn lasts.
    let from = changes[(n+5)%6]; var len = changes[n] - from; if len < 0 { len += loop }
    var d = t - from; while d < -(loop-len)/2 { d += loop }; while d > len + (loop-len)/2 { d -= loop }
    let a = smooth(0, fade, d) * (1 - smooth(-fade, 0, d-len))
    text(c, names[n], 1360, 1168, 256, .bold, a); text(c, "at " + labels[n], 1360, 1580, 138, .regular, 0.62*a)
    let on = smooth(-w, w, d) * (1 - smooth(-w, w, d-len)) // The highlight moves down the list
    let y = 878 + Double(n)*170, weight = NSFont.Weight(rawValue: NSFont.Weight.bold.rawValue*on), al = 0.86 + 0.14*on
    text(c, names[n], 2010, y, 114, weight, al, .left); text(c, labels[n], 2976, y, 114, weight, al, .right)
  }
}

if still {
  for s in args[3...] {
    let t = Double(s)!; var buf = [UInt16](repeating: 0, count: W*H*4)
    buf.withUnsafeMutableBufferPointer { draw(t, into: $0.baseAddress!, W*4) }
    let c = CGContext(data: &buf, width: W, height: H, bitsPerComponent: 16, bytesPerRow: W*8, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)!
    let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "f\(s).png") as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(d, c.makeImage()!, nil); CGImageDestinationFinalize(d)
  }
  for (n, c) in zip(names, changes) { print(n, String(format: "%.2f", c), terminator: "  ") }; print()
} else {
  let url = URL(fileURLWithPath: args[1]), fps = Int32(args[3])!, mbps = Double(args[4])!, hevc = args.count > 5 && args[5] == "hevc"
  try? FileManager.default.removeItem(at: url)
  let w = try! AVAssetWriter(outputURL: url, fileType: url.pathExtension == "mp4" ? .mp4 : .mov)
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: hevc ? AVVideoCodecType.hevc : .h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
    AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: Int(mbps*1_000_000), AVVideoProfileLevelKey: hevc ? kVTProfileLevel_HEVC_Main10_AutoLevel as String : AVVideoProfileLevelH264HighAutoLevel, AVVideoExpectedSourceFrameRateKey: fps, AVVideoMaxKeyFrameIntervalKey: fps*2]])
  input.expectsMediaDataInRealTime = false
  let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_64RGBALE, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
  w.add(input); w.startWriting(); w.startSession(atSourceTime: .zero)
  let n = Int((loop*Double(fps)).rounded())
  for i in 0..<n { autoreleasepool {
    while !input.isReadyForMoreMediaData { usleep(2000) }
    var pb: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb)
    CVBufferSetAttachment(pb!, kCVImageBufferCGColorSpaceKey, rgb, .shouldPropagate)
    CVPixelBufferLockBaseAddress(pb!, []); draw((Double(i)/Double(fps) + loop - lead).truncatingRemainder(dividingBy: loop), into: CVPixelBufferGetBaseAddress(pb!)!.assumingMemoryBound(to: UInt16.self), CVPixelBufferGetBytesPerRow(pb!)/2); CVPixelBufferUnlockBaseAddress(pb!, [])
    ad.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: fps))
  } }
  input.markAsFinished(); w.endSession(atSourceTime: CMTime(value: CMTimeValue(n), timescale: fps))
  let g = DispatchSemaphore(value: 0); w.finishWriting { g.signal() }; g.wait()
  print(w.status.rawValue, w.error as Any, n, "frames", (try! FileManager.default.attributesOfItem(atPath: url.path)[.size] as! Int)/1000, "KB")
}
