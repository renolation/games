// Generates synthetic HEIC photos (about 12 MP) for the conversion trial.
// Usage: swiftc -O make_samples.swift -o make && ./make <output dir> [count]
//
// Every photo, once shown upright, has red top-left, green top-right, blue
// bottom-left and yellow bottom-right corners, so a checker can detect a missing
// or a repeated rotation without comparing against another decoder.
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO

let out = URL(fileURLWithPath: CommandLine.arguments[1])
let count = CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2])! : 200
let duplicates = 5
let fm = FileManager.default
let dirA = out.appendingPathComponent("SampleA"), dirB = out.appendingPathComponent("SampleB")
for d in [dirA, dirB] { try! fm.createDirectory(at: d, withIntermediateDirectories: true) }

let space = CGColorSpace(name: CGColorSpace.displayP3)!
let ctx = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!])
let inverse: [Int: Int] = [1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 8, 7: 7, 8: 6]
let orientations = [1, 6, 3, 8, 1, 6, 2, 5]

func upright(_ w: Int, _ h: Int, _ seed: Int) -> CIImage {
  let rect = CGRect(x: 0, y: 0, width: w, height: h)
  let g = CIFilter.linearGradient()
  g.point0 = .zero; g.point1 = CGPoint(x: w, y: h)
  g.color0 = CIColor(red: 0.2 + Double(seed % 7) * 0.08, green: 0.45, blue: 0.7)
  g.color1 = CIColor(red: 0.8, green: 0.6, blue: 0.2 + Double(seed % 5) * 0.1)
  let shift = CGAffineTransform(translationX: CGFloat(seed * 37 % 500), y: CGFloat(seed * 91 % 500))
  let noise = CIFilter.randomGenerator().outputImage!.transformed(by: shift)
  // Large soft shapes plus weak fine grain: file sizes close to a phone photo.
  let soft = noise.transformed(by: CGAffineTransform(scaleX: 60, y: 60)).applyingGaussianBlur(sigma: 6)
    .applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0.35)])
  let grain = noise.applyingGaussianBlur(sigma: 0.8)
    .applyingFilter("CIColorMatrix", parameters: ["inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0.30)])
  var image = grain.composited(over: soft.composited(over: g.outputImage!)).cropped(to: rect)
  let s = 400, W = w, H = h
  // Core Image has its origin at the bottom left.
  let corners: [(CIColor, Int, Int)] = [
    (CIColor(red: 1, green: 0, blue: 0), 0, H - s), (CIColor(red: 0, green: 1, blue: 0), W - s, H - s),
    (CIColor(red: 0, green: 0, blue: 1), 0, 0), (CIColor(red: 1, green: 1, blue: 0), W - s, 0)]
  for (c, x, y) in corners {
    image = CIImage(color: c).cropped(to: CGRect(x: x, y: y, width: s, height: s)).composited(over: image)
  }
  return image.cropped(to: rect)
}

struct Row: Codable {
  var path, name: String
  var orientation, uprightWidth, uprightHeight: Int
  var dateTimeOriginal, offset: String?
  var modifiedUtc: Double
  var lat, lon: Double?
}
var rows = [Row?](repeating: nil, count: count)
let lock = NSLock()
let f = DateFormatter()
f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh"); f.dateFormat = "yyyy:MM:dd HH:mm:ss"
let base = f.date(from: "2019:01:05 07:12:31")!

let queue = OperationQueue(); queue.maxConcurrentOperationCount = 3
for i in 0..<count {
  queue.addOperation { autoreleasepool {
    let n = i + 1
    let inB = n > count - duplicates
    // The last few share their name with the first few, in another folder.
    let number = inB ? n - (count - duplicates) : n
    var name = String(format: "IMG_%04d.HEIC", number)
    if !inB && n % 40 == 0 { name = "Ảnh biển \(n).heic" }
    if !inB && n % 45 == 0 { name = "trip.day.\(n).heic" }
    let o = orientations[i % orientations.count]
    let sideways = o >= 5
    let (uw, uh) = sideways ? (3024, 4032) : (4032, 3024)
    let stored = upright(uw, uh, n).oriented(CGImagePropertyOrientation(rawValue: UInt32(inverse[o]!))!)
    let moved = stored.transformed(by: CGAffineTransform(translationX: -stored.extent.minX, y: -stored.extent.minY))
    let cg = ctx.createCGImage(moved, from: moved.extent, format: .RGBA8, colorSpace: space)!
    let taken = base.addingTimeInterval(Double(n) * 86400 * 11 + Double(n * 397))
    let modified = Date(timeIntervalSince1970: 1_750_000_000 + Double(n) * 3600)
    let hasDate = n % 25 != 0, hasGps = n % 20 != 0
    var props: [CFString: Any] = [kCGImagePropertyOrientation: o, kCGImageDestinationLossyCompressionQuality: 0.8]
    var exif: [CFString: Any] = [kCGImagePropertyExifISOSpeedRatings: [100]]
    if hasDate {
      exif[kCGImagePropertyExifDateTimeOriginal] = f.string(from: taken)
      exif[kCGImagePropertyExifDateTimeDigitized] = f.string(from: taken)
      exif[kCGImagePropertyExifOffsetTimeOriginal] = "+07:00"
    }
    props[kCGImagePropertyExifDictionary] = exif
    props[kCGImagePropertyTIFFDictionary] = [kCGImagePropertyTIFFMake: "Sample", kCGImagePropertyTIFFModel: "Synthetic 12MP"]
    let lat = -45 + Double(n) * 0.4137, lon = -170 + Double(n) * 1.6321
    if hasGps {
      props[kCGImagePropertyGPSDictionary] = [
        kCGImagePropertyGPSLatitude: abs(lat), kCGImagePropertyGPSLatitudeRef: lat < 0 ? "S" : "N",
        kCGImagePropertyGPSLongitude: abs(lon), kCGImagePropertyGPSLongitudeRef: lon < 0 ? "W" : "E"]
    }
    let url = (inB ? dirB : dirA).appendingPathComponent(name)
    let d = CGImageDestinationCreateWithURL(url as CFURL, "public.heic" as CFString, 1, nil)!
    CGImageDestinationAddImage(d, cg, props as CFDictionary)
    guard CGImageDestinationFinalize(d) else { fatalError("could not write \(name)") }
    try! fm.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
    lock.lock()
    rows[i] = Row(path: (inB ? "SampleB/" : "SampleA/") + name, name: name, orientation: o,
      uprightWidth: uw, uprightHeight: uh, dateTimeOriginal: hasDate ? f.string(from: taken) : nil,
      offset: hasDate ? "+07:00" : nil, modifiedUtc: modified.timeIntervalSince1970,
      lat: hasGps ? lat : nil, lon: hasGps ? lon : nil)
    lock.unlock()
  } }
}
queue.waitUntilAllOperationsAreFinished()
// Two deliberately broken files: they must fail with a reason and not stop the batch.
let good = try! Data(contentsOf: dirA.appendingPathComponent("IMG_0001.HEIC"))
try! good.prefix(good.count / 3).write(to: dirA.appendingPathComponent("BROKEN_truncated.HEIC"))
try! Data("not an image".utf8).write(to: dirA.appendingPathComponent("BROKEN_text.HEIC"))
let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
try! enc.encode(rows.compactMap { $0 }).write(to: out.appendingPathComponent("manifest.json"))
print("wrote \(count) photos")
