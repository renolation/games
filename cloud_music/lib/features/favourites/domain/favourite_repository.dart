import '../../library/domain/entities/media_key.dart';

/// Bài yêu thích. Bài của server gắn sao ngay trên server; bài trong máy chỉ
/// lưu trên máy.
abstract interface class FavouriteRepository {
  Stream<Set<MediaKey>> watchKeys();

  /// Đổi trên máy ngay, rồi gửi lên server. Server từ chối hoặc không tới được
  /// thì trả lại như cũ và ném `SourceException`.
  Future<void> setFavourite(MediaKey key, {required bool isFavourite});

  /// Lấy lại danh sách từ server. Với nhạc trong máy thì không làm gì.
  Future<void> syncAccount(String accountId);
}
