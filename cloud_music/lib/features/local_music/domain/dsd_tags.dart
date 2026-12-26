import 'local_music_device.dart';
import 'local_song.dart';
import 'tags/song_tag_reader.dart';

/// Android gốc không đọc được thông tin trong file DSD, nên bài hiện bằng tên
/// file và nằm chung một album theo thư mục. Khi đó đọc thẳng từ file.
///
/// Hệ thống đã biết ca sĩ hay album thì giữ nguyên, không mở file.
Future<LocalSong> withDsdTags(LocalSong song, LocalMusicDevice device) async {
  if (!song.isUntagged || !const {'dsf', 'dff'}.contains(song.suffix)) {
    return song;
  }
  try {
    final tags = await readSongTags(
      (offset, length) => device.read(song.id, offset: offset, length: length),
    );
    if (tags == null) return song;
    final album = tags.album;
    return LocalSong(
      id: song.id,
      title: tags.title ?? song.title,
      duration: song.duration,
      artist: tags.artist ?? song.artist,
      album: album ?? song.album,
      albumArtist: tags.albumArtist ?? song.albumArtist,
      // Mã của hệ thống gom cả thư mục làm một album.
      albumId: album == null
          ? song.albumId
          : 'tag:${tags.albumArtist ?? tags.artist ?? ''}/$album',
      folder: song.folder,
      discNo: tags.discNo ?? song.discNo,
      trackNo: tags.trackNo ?? song.trackNo,
      year: tags.year ?? song.year,
      genre: tags.genre ?? song.genre,
      suffix: song.suffix,
      sizeBytes: song.sizeBytes,
      bitRate: song.bitRate,
      sampleRate: song.sampleRate,
      bitDepth: song.bitDepth,
      addedAt: song.addedAt,
      modifiedAt: song.modifiedAt,
    );
  } on Exception {
    // File hỏng không được làm hỏng cả lần quét.
    return song;
  }
}
