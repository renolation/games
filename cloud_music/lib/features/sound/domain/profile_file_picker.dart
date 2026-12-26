import 'dart:typed_data';

abstract interface class ProfileFilePicker {
  /// Để người dùng chọn một file nhỏ. Null khi họ đổi ý. Ném lỗi khi máy không
  /// mở được hộp chọn file hoặc không đọc được file.
  Future<({String name, Uint8List bytes})?> pick();
}
