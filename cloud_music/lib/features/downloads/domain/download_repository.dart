import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import 'download_item.dart';

abstract interface class DownloadRepository {
  /// Mới thêm đứng trước.
  Stream<List<DownloadItem>> watchAll();

  DownloadHold get hold;
  Stream<DownloadHold> get holds;

  /// File đã tải xong và còn trên máy.
  Future<Uri?> localFile(MediaKey key);

  Future<void> add(List<Track> tracks);
  Future<void> retry(List<MediaKey> keys);

  /// Xóa khỏi máy, hoặc bỏ khỏi hàng chờ.
  Future<void> remove(List<MediaKey> keys);
  Future<void> removeAccount(String accountId);

  /// Xem lại điều kiện tải, ví dụ khi đổi cài đặt chỉ dùng Wi-Fi.
  void refresh();
}
