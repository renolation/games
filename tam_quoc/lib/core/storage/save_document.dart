import 'dart:convert';

import '../utils/json_reader.dart';
import 'key_value_store.dart';

/// Nâng dữ liệu từ một phiên bản lên phiên bản kế tiếp.
typedef SaveMigration = Map<String, Object?> Function(
  Map<String, Object?> sections,
);

/// Toàn bộ tiến trình của người chơi trong một JSON có số phiên bản. Mỗi
/// feature giữ một phần riêng, đọc và ghi qua repository của mình.
///
/// Đổi cấu trúc dữ liệu thì tăng [currentVersion] và thêm một mục vào
/// [_migrations]; không sửa mục đã phát hành.
class SaveDocument {
  SaveDocument(
    this._store, {
    this._version = currentVersion,
    Map<int, SaveMigration> migrations = _migrations,
  }) {
    _sections = _load(migrations);
  }

  static const currentVersion = 1;

  /// Khóa là phiên bản cũ, giá trị đưa nó lên phiên bản kế tiếp.
  static const _migrations = <int, SaveMigration>{};

  static const mainKey = 'save.main';

  /// Bản tốt gần nhất lúc mở app, dùng khi bản chính bị hỏng.
  static const backupKey = 'save.backup';

  /// Bản không đọc được, giữ lại để còn cứu bằng tay.
  static const unreadableKey = 'save.unreadable';

  final KeyValueStore _store;
  final int _version;
  late Map<String, Object?> _sections;

  /// Phần của một feature; chưa có thì trả về map rỗng.
  Map<String, Object?> section(String name) => _sections.readObject(name);

  /// Mọi phần, theo tên.
  Map<String, Map<String, Object?>> get sections => {
    for (final name in _sections.keys) name: section(name),
  };

  /// Toàn bộ tiến trình kèm số phiên bản, đọc lại được bằng [SaveDocument.of].
  String export() => _encode(_sections);

  /// Đọc bản đã xuất; [isEmpty] khi hỏng hoặc do bản app mới hơn ghi ra.
  static SaveDocument of(String exported) =>
      SaveDocument(MemoryStore({mainKey: exported}));

  String _encode(Map<String, Object?> sections) =>
      jsonEncode({'version': _version, 'sections': sections});

  bool get isEmpty => _sections.isEmpty;

  /// Bỏ hết phần cũ rồi ghi [sections].
  void replaceAll(Map<String, Map<String, Object?>> sections) {
    _sections = {};
    write(sections);
  }

  /// Ghi một hoặc nhiều phần trong cùng một lần. Thay đổi đi với nhau, như trừ
  /// vàng và lên cấp tướng, phải nằm chung một lần gọi để không bị lưu dở dang.
  void write(Map<String, Map<String, Object?>> changes) {
    final next = {..._sections, ...changes};
    final json = _encode(next);
    // Đọc lại từ JSON để không giữ chung map mà nơi gọi còn sửa được.
    _sections = _decode(json)!.sections;
    _store.write(mainKey, json);
  }

  Map<String, Object?> _load(Map<int, SaveMigration> migrations) {
    for (final key in const [mainKey, backupKey]) {
      final raw = _store.read(key);
      if (raw is! String) continue;
      final sections = _upgrade(_decode(raw), migrations);
      if (sections != null) {
        if (key == mainKey) _store.write(backupKey, raw);
        return sections;
      }
      if (key == mainKey) _store.write(unreadableKey, raw);
    }
    return {};
  }

  /// Null khi không đọc được, hoặc do bản app mới hơn ghi ra.
  Map<String, Object?>? _upgrade(
    ({int version, Map<String, Object?> sections})? saved,
    Map<int, SaveMigration> migrations,
  ) {
    if (saved == null || saved.version > _version) return null;
    var sections = saved.sections;
    try {
      for (var from = saved.version; from < _version; from++) {
        sections = migrations[from]!(sections);
      }
    } on Object {
      return null;
    }
    return sections;
  }

  static ({int version, Map<String, Object?> sections})? _decode(String raw) {
    try {
      if (jsonDecode(raw)
          case {
            'version': final int version,
            'sections': final Map<String, Object?> sections,
          }
          when version >= 1) {
        return (version: version, sections: sections);
      }
    } on FormatException {
      // JSON hỏng, xử lý như không đọc được.
    }
    return null;
  }
}
