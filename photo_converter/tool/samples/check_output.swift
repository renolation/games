// Compares converted JPGs with the manifest of make_samples, using Apple's decoder
// so the app's own reading of the files is not trusted.
// Usage: check <manifest.json> <app log.json> <folder with JPGs>
import CoreGraphics
import Foundation
import ImageIO

struct Row: Codable {
  var path, name: String
  var orientation, uprightWidth, uprightHeight: Int
  var dateTimeOriginal, offset: String?
  var modifiedUtc: Double
  var lat, lon: Double?
}
let a = CommandLine.arguments
let rows = try! JSONDecoder().decode([Row].self, from: Data(contentsOf: URL(fileURLWithPath: a[1])))
let log = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: a[2]))) as! [String: Any]
let photos = log["photos"] as! [[String: Any]]
let nfc = { (s: String) in s.precomposedStringWithCanonicalMapping }

// Expected colors: red, green, blue, yellow from top left, reading order.
let expected: [[Double]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 0]]
func corners(_ image: CGImage) -> Bool {
  let w = image.width / 16, h = image.height / 16
  var px = [UInt8](repeating: 0, count: w * h * 4)
  let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
    space: CGColorSpace(name: CGColorSpace.displayP3)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
  for (i, (x, y)) in [(10, 10), (w - 10, 10), (10, h - 10), (w - 10, h - 10)].enumerated() {
    for c in 0..<3 where abs(Double(px[(y * w + x) * 4 + c]) / 255 - expected[i][c]) > 0.25 { return false }
  }
  return true
}

var ok = ["file": 0, "name": 0, "pixels": 0, "tag": 0, "date": 0, "fallbackDate": 0, "gps": 0, "p3": 0]
var totals = ["date": 0, "fallbackDate": 0, "gps": 0]
var bad: [String] = []
let fallback = DateFormatter()
fallback.locale = Locale(identifier: "en_US_POSIX"); fallback.dateFormat = "yyyy:MM:dd HH:mm:ssxxx"
for p in photos where p["saved"] is String {
  let source = nfc(p["source"] as! String), saved = p["saved"] as! String
  let url = URL(fileURLWithPath: a[3]).appendingPathComponent(saved)
  guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(src, 0, nil),
    let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any] else { bad.append("\(saved): unreadable"); continue }
  ok["file"]! += 1
  let exif = props["{Exif}"] as? [String: Any] ?? [:], gps = props["{GPS}"] as? [String: Any]
  let date = exif["DateTimeOriginal"] as? String
  // Names from the system picker are not real names, so rows are matched by date or location then.
  let named = rows.filter { nfc($0.name) == source }
  let match = named.count == 1 ? named[0]
    : (named.isEmpty ? rows : named).first { $0.dateTimeOriginal != nil && $0.dateTimeOriginal == date }
      ?? named.first
  guard let row = match else { bad.append("\(saved): no matching sample (date \(date ?? "none"))"); continue }
  func check(_ key: String, _ pass: Bool, _ why: @autoclosure () -> String) {
    if pass { ok[key]! += 1 } else { bad.append("\(saved): \(key) \(why())") }
  }
  let stem = { (s: String) in (s as NSString).deletingPathExtension }
  check("name", nfc(stem(saved)) == nfc(stem(row.name)) || nfc(stem(saved)).hasPrefix(nfc(stem(row.name)) + " ("), "from \(row.name)")
  check("pixels", image.width == row.uprightWidth && image.height == row.uprightHeight && corners(image), "\(image.width)x\(image.height), original orientation \(row.orientation)")
  check("tag", (props["Orientation"] as? Int ?? 1) == 1, "orientation \(props["Orientation"] ?? "none")")
  if (props["ProfileName"] as? String ?? "").contains("P3") { ok["p3"]! += 1 }
  if let want = row.dateTimeOriginal {
    totals["date"]! += 1
    check("date", date == want && exif["OffsetTimeOriginal"] as? String == row.offset, "\(date ?? "none") instead of \(want)")
  } else {
    totals["fallbackDate"]! += 1
    let got = fallback.date(from: (date ?? "") + (exif["OffsetTimeOriginal"] as? String ?? ""))?.timeIntervalSince1970
    check("fallbackDate", got.map { abs($0 - row.modifiedUtc) < 2 } ?? false, "\(date ?? "none") instead of the file date")
  }
  if let lat = row.lat, let lon = row.lon {
    totals["gps"]! += 1
    let gLat = (gps?["Latitude"] as? Double).map { $0 * ((gps?["LatitudeRef"] as? String) == "S" ? -1 : 1) }
    let gLon = (gps?["Longitude"] as? Double).map { $0 * ((gps?["LongitudeRef"] as? String) == "W" ? -1 : 1) }
    check("gps", gLat.map { abs($0 - lat) < 1e-4 } ?? false && gLon.map { abs($0 - lon) < 1e-4 } ?? false, "\(gLat ?? .nan), \(gLon ?? .nan)")
  } else if gps?["Latitude"] != nil { bad.append("\(saved): location invented") }
}
let n = ok["file"]!
print("readable \(n), name \(ok["name"]!)/\(n), pixels upright \(ok["pixels"]!)/\(n), tag=1 \(ok["tag"]!)/\(n), date \(ok["date"]!)/\(totals["date"]!), date without EXIF \(ok["fallbackDate"]!)/\(totals["fallbackDate"]!), location \(ok["gps"]!)/\(totals["gps"]!), Display P3 \(ok["p3"]!)/\(n)")
for (key, group) in Dictionary(grouping: bad, by: { $0.split(separator: ":").dropFirst().first?.split(separator: " ").first.map(String.init) ?? "" }) {
  print("\(key): \(group.count) mismatches, e.g.\n  " + group.prefix(3).joined(separator: "\n  "))
}
