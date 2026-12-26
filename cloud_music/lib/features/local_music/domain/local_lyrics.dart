import '../../lyrics/domain/entities/lyrics.dart';
import '../../lyrics/domain/lrc.dart';
import 'local_music_device.dart';
import 'tags/song_tag_reader.dart';
import 'tags/tag_text.dart';

/// Lời của nhạc trong máy: file `.lrc` cạnh bài hát và lời nằm trong file nhạc.
class LocalLyrics {
  const LocalLyrics(this._device, {this.embedded = true, this.sidecar = true});

  final LocalMusicDevice _device;

  /// Có đọc lời trong file nhạc, và file `.lrc`, hay không.
  final bool embedded;
  final bool sidecar;

  Future<Lyrics?> of(String songId) async {
    final tags = embedded
        ? await readSongTags(
            (offset, length) =>
                _device.read(songId, offset: offset, length: length),
          )
        : null;
    final file = sidecar ? await _device.sidecarLyrics(songId) : null;
    // Trong cùng một loại thì lời trong file đứng trước, nhưng lời có thời gian
    // luôn thắng lời thường.
    return Lyrics.pick([
      ...?tags?.lyrics,
      if (file != null) parseLrc(decodeUnmarkedText(file)),
    ]);
  }
}
