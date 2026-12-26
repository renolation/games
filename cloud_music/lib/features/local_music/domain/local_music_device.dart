import 'dart:typed_data';

import 'local_song.dart';

/// Quyền đọc nhạc trong máy.
enum MusicAccess {
  granted,

  /// Chưa hỏi, hoặc từ chối mà hệ điều hành vẫn cho hỏi lại.
  denied,

  /// Hệ điều hành không hiện hộp hỏi nữa, chỉ còn cách mở trang cài đặt.
  blocked,
}

/// Phần của hệ điều hành: quyền, danh sách bài, ảnh bìa. Chỉ đọc, không có
/// lệnh nào ghi hay xóa file.
///
/// `songs` và `fingerprint` ném `SourceException` khi thiếu quyền hoặc quét
/// lỗi, không bao giờ trả về rỗng thay cho lỗi.
abstract interface class LocalMusicDevice {
  Future<MusicAccess> access();
  Future<MusicAccess> requestAccess();

  /// Trang cài đặt của app trong hệ điều hành.
  Future<void> openSettings();

  /// Các bài dài từ [minDuration], xếp theo id. [after] là id cuối của trang
  /// trước. Trang rỗng là đã hết.
  Future<List<LocalSong>> songs({
    required String? after,
    required int limit,
    required Duration minDuration,
  });

  /// Đổi khi có bài thêm, bớt hoặc sửa. Rẻ hơn quét lại nhiều.
  Future<String> fingerprint({required Duration minDuration});

  Future<Uint8List?> cover(String songId, {required int pixels});

  /// Tối đa [length] byte của file nhạc, từ [offset]. Hết file hoặc không đọc
  /// được thì trả về ngắn hơn, có thể là rỗng.
  Future<Uint8List> read(
    String songId, {
    required int offset,
    required int length,
  });

  /// Hệ điều hành này có cho đọc file `.lrc` cạnh bài hát không.
  bool get canReadSidecars;

  /// Nội dung file `.lrc` cùng tên, nằm cạnh file nhạc. Null khi không có hoặc
  /// hệ điều hành không cho đọc.
  Future<Uint8List?> sidecarLyrics(String songId);

  Uri uriOf(String songId);
}
