import 'dart:convert';
import 'dart:io';

/// Đổi file lưu thành một đoạn mã ngắn để người chơi chép ra ngoài, và ngược
/// lại. Mã mang số kiểm tra, vì bộ giải nén không báo khi thiếu hay sai chữ.
abstract final class BackupCode {
  static const _prefix = 'TAMQUOC1';

  /// Mã dài hơn mức này chắc chắn không phải của game.
  static const _maxLength = 400000;

  static String encode(String save) {
    final body = base64Url.encode(gzip.encode(utf8.encode(save)));
    return '$_prefix.${_checksum(body)}.$body';
  }

  /// Null khi không phải mã của game hoặc bị chép sai.
  static String? decode(String code) {
    // Ứng dụng nhắn tin hay tự xuống dòng giữa đoạn dài.
    final text = code.replaceAll(RegExp(r'\s'), '');
    if (text.length > _maxLength) return null;
    if (text.split('.') case [_prefix, final sum, final body]
        when sum == _checksum(body)) {
      try {
        return utf8.decode(gzip.decode(base64Url.decode(body)));
      } on Exception {
        return null;
      }
    }
    return null;
  }

  /// FNV-1a 32 bit.
  static String _checksum(String text) {
    var hash = 0x811C9DC5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16);
  }
}
