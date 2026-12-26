import AVFoundation
import Flutter
import UIKit

/// Bản iOS chỉ để thử app trên simulator: đọc nhạc trong thư mục Documents của
/// app, chép vào bằng app Files. Trả về cùng dạng dữ liệu với bản Kotlin.
class LocalMusicPlugin: NSObject, FlutterPlugin {
  private static let suffixes: Set<String> = [
    "mp3", "m4a", "aac", "flac", "wav", "aif", "aiff", "caf", "alac",
  ]
  private let scanning = DispatchQueue(label: "local_music.scan", qos: .userInitiated)
  private let covers = DispatchQueue(label: "local_music.covers", qos: .userInitiated)

  private struct ScanFailed: Error {}

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.renolation.music/local_music", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(LocalMusicPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "access", "requestAccess":
      result("granted")
    case "openSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
      }
      result(nil)
    case "songs":
      let after = arguments["after"] as? String
      let limit = arguments["limit"] as? Int ?? 500
      let minimum = arguments["minDurationMs"] as? Int ?? 0
      run(on: scanning, result) { try self.songs(after: after, limit: limit, minimum: minimum) }
    case "fingerprint":
      run(on: scanning, result) { try self.fingerprint() }
    case "cover":
      let id = arguments["id"] as? String ?? ""
      let pixels = arguments["pixels"] as? Int ?? 300
      run(on: covers, result) { self.cover(id: id, pixels: pixels) }
    case "read":
      let id = arguments["id"] as? String ?? ""
      let offset = arguments["offset"] as? Int ?? 0
      let length = arguments["length"] as? Int ?? 0
      run(on: scanning, result) { try self.read(id: id, offset: offset, length: length) }
    case "sidecarLyrics":
      let id = arguments["id"] as? String ?? ""
      run(on: scanning, result) {
        let file = self.root.appendingPathComponent(id).deletingPathExtension()
          .appendingPathExtension("lrc")
        return (try? Data(contentsOf: file)).map { FlutterStandardTypedData(bytes: $0) }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func run(
    on queue: DispatchQueue, _ result: @escaping FlutterResult, _ body: @escaping () throws -> Any?
  ) {
    queue.async {
      do {
        let value = try body()
        DispatchQueue.main.async { result(value) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "failed", message: nil, details: nil))
        }
      }
    }
  }

  private var root: URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  }

  /// Đường dẫn tính từ Documents, đã xếp thứ tự.
  private func files() throws -> [String] {
    guard let all = FileManager.default.enumerator(atPath: root.path) else { throw ScanFailed() }
    return all.compactMap { $0 as? String }
      .filter { Self.suffixes.contains(($0 as NSString).pathExtension.lowercased()) }
      .sorted()
  }

  private func fingerprint() throws -> String {
    try files().map { path in
      let info = try FileManager.default.attributesOfItem(atPath: root.appendingPathComponent(path).path)
      let time = (info[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
      return "\(path)|\(time)|\(info[.size] ?? 0)"
    }.joined(separator: "\n")
  }

  private func songs(after: String?, limit: Int, minimum: Int) throws -> [[String: Any]] {
    var songs: [[String: Any]] = []
    for path in try files() where after == nil || path > after! {
      if songs.count >= limit { break }
      let song = try self.song(at: path)
      if song["durationMs"] as? Int ?? 0 >= minimum { songs.append(song) }
    }
    return songs
  }

  private func song(at path: String) throws -> [String: Any] {
    let url = root.appendingPathComponent(path)
    let asset = AVURLAsset(url: url)
    let info = try FileManager.default.attributesOfItem(atPath: url.path)
    let folder = url.deletingLastPathComponent().lastPathComponent
    var song: [String: Any] = [
      "id": path,
      "title": url.deletingPathExtension().lastPathComponent,
      "suffix": url.pathExtension,
      "folder": folder,
      "path": "phone/\(path)",
      "sizeBytes": info[.size] as? Int ?? 0,
    ]
    let seconds = asset.duration.seconds
    song["durationMs"] = seconds.isFinite ? Int(seconds * 1000) : 0
    if let date = info[.creationDate] as? Date {
      song["addedAtMs"] = Int(date.timeIntervalSince1970 * 1000)
    }
    if let date = info[.modificationDate] as? Date {
      song["modifiedAtMs"] = Int(date.timeIntervalSince1970 * 1000)
    }
    for item in asset.commonMetadata {
      guard let key = item.commonKey, let value = item.stringValue, !value.isEmpty else { continue }
      switch key {
      case .commonKeyTitle: song["title"] = value
      case .commonKeyArtist: song["artist"] = value
      case .commonKeyAlbumName: song["album"] = value
      default: break
      }
    }
    for item in asset.metadata {
      switch item.identifier {
      case .id3MetadataBand, .iTunesMetadataAlbumArtist:
        song["albumArtist"] = item.stringValue
      case .id3MetadataTrackNumber:
        song["track"] = Int(item.stringValue?.split(separator: "/").first ?? "")
      case .id3MetadataPartOfASet:
        song["disc"] = item.stringValue
      case .id3MetadataYear, .id3MetadataRecordingTime, .iTunesMetadataReleaseDate:
        song["year"] = Int(item.stringValue?.prefix(4) ?? "")
      default: break
      }
    }
    if song["album"] == nil { song["album"] = folder }
    let artist = song["albumArtist"] as? String ?? ""
    song["albumId"] = "\(song["album"] ?? "")/\(artist)"
    return song.compactMapValues { $0 }
  }

  private func read(id: String, offset: Int, length: Int) throws -> Any? {
    let file = try FileHandle(forReadingFrom: root.appendingPathComponent(id))
    defer { try? file.close() }
    try file.seek(toOffset: UInt64(max(0, offset)))
    return FlutterStandardTypedData(bytes: try file.read(upToCount: length) ?? Data())
  }

  private func cover(id: String, pixels: Int) -> Any? {
    let asset = AVURLAsset(url: root.appendingPathComponent(id))
    guard
      let data = asset.commonMetadata.first(where: { $0.commonKey == .commonKeyArtwork })?.dataValue,
      let image = UIImage(data: data)
    else { return nil }
    let side = CGFloat(pixels)
    let scale = min(1, side / min(image.size.width, image.size.height))
    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let jpeg = UIGraphicsImageRenderer(size: size, format: format)
      .jpegData(withCompressionQuality: 0.88) { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    return FlutterStandardTypedData(bytes: jpeg)
  }
}
