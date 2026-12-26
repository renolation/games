/// Nơi app được tìm lời. Server của người dùng thì luôn được hỏi.
class LyricsSettings {
  const LyricsSettings({
    this.embedded = true,
    this.sidecar = true,
    this.online = false,
  });

  /// Lời nằm trong file nhạc.
  final bool embedded;

  /// File `.lrc` cạnh bài hát.
  final bool sidecar;

  /// Hỏi LRCLIB. Tắt cho tới khi người dùng tự bật, vì tên bài phải gửi đi.
  final bool online;

  LyricsSettings copyWith({bool? embedded, bool? sidecar, bool? online}) =>
      LyricsSettings(
        embedded: embedded ?? this.embedded,
        sidecar: sidecar ?? this.sidecar,
        online: online ?? this.online,
      );
}
