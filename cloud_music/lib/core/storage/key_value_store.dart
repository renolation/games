/// Kho lưu trữ đơn giản cho số nguyên, bool và chuỗi. Đọc đồng bộ để màn đầu
/// tiên có dữ liệu ngay; ghi chạy nền và không bao giờ ném lỗi ra ngoài.
/// Không lưu mật khẩu hay API key ở đây.
abstract interface class KeyValueStore {
  Object? read(String key);
  void write(String key, Object value);
}

extension TypedRead on KeyValueStore {
  int? readIntOrNull(String key) => switch (read(key)) {
    final int value => value,
    _ => null,
  };

  bool readBool(String key, {required bool fallback}) => switch (read(key)) {
    final bool value => value,
    _ => fallback,
  };

  String? readString(String key) => switch (read(key)) {
    final String value => value,
    _ => null,
  };
}

/// Dùng cho test, và khi không mở được kho thật để app vẫn chạy được.
class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, Object>? initial]) : _values = {...?initial};

  final Map<String, Object> _values;

  @override
  Object? read(String key) => _values[key];

  @override
  void write(String key, Object value) => _values[key] = value;
}
