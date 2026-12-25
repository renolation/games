/// Kho lưu trữ đơn giản cho số nguyên, bool và chuỗi. Đọc đồng bộ để màn đầu
/// tiên có dữ liệu ngay; ghi chạy nền và không bao giờ ném lỗi ra ngoài.
abstract interface class KeyValueStore {
  Object? read(String key);
  void write(String key, Object value);

  /// Xóa một khóa. Dùng cho dữ liệu tạm như ván đang dở.
  void remove(String key);
}

extension TypedRead on KeyValueStore {
  /// Thiếu, sai kiểu hoặc ngoài khoảng cho phép thì dùng [fallback].
  int readInt(String key, {int fallback = 0, int min = 0, int? max}) {
    final value = read(key);
    if (value is! int || value < min || (max != null && value > max)) {
      return fallback;
    }
    return value;
  }

  bool readBool(String key, {required bool fallback}) {
    final value = read(key);
    return value is bool ? value : fallback;
  }

  /// Thiếu hoặc sai kiểu thì trả về null.
  String? readString(String key) {
    final value = read(key);
    return value is String ? value : null;
  }
}

/// Dùng cho test, và khi không mở được kho thật để game vẫn chơi được.
class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, Object>? initial]) : _values = {...?initial};

  final Map<String, Object> _values;

  @override
  Object? read(String key) => _values[key];

  @override
  void write(String key, Object value) => _values[key] = value;

  @override
  void remove(String key) => _values.remove(key);
}
