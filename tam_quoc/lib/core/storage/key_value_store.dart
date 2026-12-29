/// Kho khóa và giá trị kiểu số nguyên, bool, chuỗi. Đọc đồng bộ để màn đầu tiên
/// có dữ liệu ngay; ghi chạy nền và không bao giờ ném lỗi ra ngoài.
abstract interface class KeyValueStore {
  Object? read(String key);
  void write(String key, Object value);
  void remove(String key);

  /// Hoàn tất khi mọi lần ghi trước đó đã xuống đĩa. Gọi lúc app sắp bị ẩn.
  Future<void> flush();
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

  @override
  Future<void> flush() async {}
}
