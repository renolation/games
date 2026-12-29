/// Đọc JSON đã giải mã mà không ném lỗi khi thiếu hoặc sai kiểu. Dùng cho dữ
/// liệu lưu: một trường hỏng thì lấy mặc định, phần còn lại vẫn giữ.
extension JsonReader on Map<String, Object?> {
  int readInt(String key, {int fallback = 0, int min = 0, int? max}) {
    final value = this[key];
    if (value is! int || value < min || (max != null && value > max)) {
      return fallback;
    }
    return value;
  }

  bool readBool(String key, {required bool fallback}) {
    final value = this[key];
    return value is bool ? value : fallback;
  }

  String? readString(String key) {
    final value = this[key];
    return value is String ? value : null;
  }

  Map<String, Object?> readObject(String key) {
    final value = this[key];
    return value is Map<String, Object?> ? value : const {};
  }

  /// Chỉ giữ các phần tử đúng kiểu [T].
  List<T> readList<T extends Object>(String key) {
    final value = this[key];
    return value is List<Object?> ? value.whereType<T>().toList() : const [];
  }

  /// Mọi khóa có số lượng nguyên dương.
  Map<String, int> readCounts() => {
    for (final MapEntry(:key, :value) in entries)
      if (value is int && value > 0) key: value,
  };

  /// Giá trị enum lưu bằng tên; tên lạ thì trả về null.
  T? readEnum<T extends Enum>(String key, List<T> values) =>
      values.asNameMap()[this[key]];
}
