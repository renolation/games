import '../../lyrics/domain/entities/lyrics.dart';
import '../../lyrics/domain/lrc.dart';
import 'local_music_device.dart';
import 'tags/song_tag_reader.dart';
import 'tags/tag_text.dart';

/// Lời của nhạc trong máy: file `.lrc` cạnh bài hát và lời nằm trong file nhạc.
class LocalLyrics {
  const LocalLyrics(this._device);

  final LocalMusicDevice _device;

  Future<Lyrics?> of(String songId) async {
    final sidecar = await _device.sidecarLyrics(songId);
    final tags = await readSongTags(
      (offset, length) => _device.read(songId, offset: offset, length: length),
    );
    // File .lrc là do người dùng tự đặt cạnh bài hát nên đứng trước.
    return Lyrics.pick([
      if (sidecar != null) parseLrc(decodeUnmarkedText(sidecar)),
      ...?tags?.lyrics,
    ]);
  }
}
