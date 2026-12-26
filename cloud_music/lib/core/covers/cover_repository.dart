import 'dart:io';

import 'cover_ref.dart';

abstract interface class CoverRepository {
  /// File ảnh trong máy, tải về nếu chưa có. Trả về null khi không lấy được.
  Future<File?> file(CoverRef ref, CoverSize size);

  Future<void> removeAccount(String accountId);
}
