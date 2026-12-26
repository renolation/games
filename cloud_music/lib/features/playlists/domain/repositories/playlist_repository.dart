import '../../../library/domain/entities/media_key.dart';
import '../entities/playlist.dart';

/// Playlist nhạc trong máy chỉ lưu ở máy này, không cần mạng. Các playlist khác
/// nằm trên server; máy giữ một bản để xem khi không có mạng. Mọi
/// thay đổi gửi lên server trước, thành công mới ghi vào máy. Ném
/// `SourceException` khi server từ chối hoặc không tới được.
abstract interface class PlaylistRepository {
  Stream<List<Playlist>> watchAll();
  Stream<Playlist?> watch(MediaKey key);
  Stream<List<PlaylistEntry>> watchEntries(MediaKey key);

  Future<void> syncAccount(String accountId);
  Future<void> refresh(MediaKey key);

  Future<MediaKey> create(
    String accountId,
    String name, {
    List<MediaKey> tracks = const [],
  });
  Future<void> addTracks(MediaKey key, List<MediaKey> tracks);
  Future<void> removeEntry(MediaKey key, PlaylistEntry entry);
  Future<void> rename(MediaKey key, String name);
  Future<void> delete(MediaKey key);
}
