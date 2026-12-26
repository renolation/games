import '../../library/domain/entities/album.dart';
import '../../library/domain/entities/track.dart';
import '../../lyrics/domain/entities/lyrics.dart';
import '../../playlists/domain/entities/remote_playlist.dart';
import 'entities/server_info.dart';

/// Nguồn nhạc bất kỳ, kể cả nhạc có sẵn trong máy. Đồng bộ thư viện chỉ cần
/// interface này.
abstract interface class MusicSource {
  String get accountId;

  /// Nguồn trả về rỗng có đáng tin không. Server đang quét dở có thể báo rỗng,
  /// còn máy quét xong mà không thấy bài nào thì đúng là không có.
  bool get canBeEmpty;

  /// Toàn bộ thư viện, theo từng trang. Chỉ kết thúc bình thường khi đã nhận
  /// đủ; thiếu trang nào thì ném `SourceException`.
  Stream<LibraryPage> fetchLibrary();

  /// Địa chỉ phát. [transcode] xin bản MP3 cho máy không giải mã được file gốc;
  /// nguồn không chuyển mã được thì trả về file gốc.
  Uri streamUri(String trackId, {bool transcode = false});
}

class LibraryPage {
  const LibraryPage({this.albums = const [], this.tracks = const []});

  final List<Album> albums;
  final List<Track> tracks;
}

/// Nguồn là server đã có sẵn thư viện, ảnh bìa và playlist.
abstract interface class ServerSource implements MusicSource {
  Uri coverUri(String coverId, {required int size});

  /// Ném `SourceException` khi không dùng được.
  Future<ServerInfo> ping();

  Future<List<RemotePlaylist>> fetchPlaylists();
  Future<RemotePlaylist> fetchPlaylist(String id);
  Future<String> createPlaylist(String name, List<String> trackIds);
  Future<void> addToPlaylist(String id, List<String> trackIds);

  /// [index] là vị trí trên server, đếm từ 0.
  Future<void> removeFromPlaylist(String id, int index);
  Future<void> renamePlaylist(String id, String name);
  Future<void> deletePlaylist(String id);

  /// Null khi server trả lời là bài này không có lời.
  Future<Lyrics?> fetchLyrics(Track track);

  Future<void> reportPlayed(String trackId, DateTime at);

  /// Mọi bài đã gắn sao, kèm lúc gắn nếu server có ghi.
  Future<Map<String, DateTime?>> fetchFavourites();
  Future<void> setFavourite(String trackId, {required bool isFavourite});
}
