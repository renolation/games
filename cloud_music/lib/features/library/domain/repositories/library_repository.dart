import '../entities/album.dart';
import '../entities/artist.dart';
import '../entities/media_key.dart';
import '../entities/search_results.dart';
import '../entities/track.dart';

/// Thư viện đã lưu trong máy. Màn hình chỉ đọc từ đây, không gọi thẳng server.
abstract interface class LibraryRepository {
  Stream<List<Album>> watchAlbums();
  Stream<List<Album>> watchRecentlyAdded({required int limit});

  /// Album nghe gần nhất; thiếu thì bù bằng album mới thêm.
  Stream<List<Album>> watchShelf({required int limit});
  Stream<List<Artist>> watchArtists();
  Stream<List<Album>> watchArtistAlbums(String artistSortKey);
  Stream<List<Track>> watchSongs();
  Stream<Album?> watchAlbum(MediaKey key);
  Stream<List<Track>> watchAlbumTracks(MediaKey key);
  Stream<Map<String, int>> watchSongCounts();

  Future<List<Track>> artistTracks(String artistSortKey);

  /// Ca sĩ của một bài. Null khi không có album nào của ca sĩ đó.
  Future<Artist?> artistOf(Track track);

  /// Bài cùng ca sĩ rồi tới bài cùng thể loại, mỗi nhóm xáo ngẫu nhiên.
  Future<List<Track>> similarTracks(Track track, {required int limit});

  /// Có bài nào kèm số liệu âm lượng để làm đều tiếng không.
  Stream<bool> watchHasGain();
  Future<List<Track>> tracksByKeys(List<MediaKey> keys);
  Future<SearchResults> search(String query);
  Future<void> markAlbumPlayed(MediaKey key, DateTime at);
}

/// Phần ghi của thư viện, chỉ dùng khi đồng bộ.
abstract interface class LibraryWriter {
  Future<int> beginRun(String accountId);
  Future<void> writePage(
    String accountId,
    int run, {
    required List<Album> albums,
    required List<Track> tracks,
  });

  /// Chỉ gọi khi đã nhận đủ. [prune] xóa những gì lần đồng bộ [run] không còn
  /// thấy.
  Future<void> finishRun(
    String accountId,
    int run,
    DateTime at, {
    required bool prune,
  });

  /// Bỏ mọi bài và album của một nguồn. Playlist giữ nguyên.
  Future<void> clear(String accountId);
}
