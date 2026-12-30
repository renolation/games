import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._preferences);

  final SharedPreferencesWithCache _preferences;

  /// Nối đuôi các lần ghi để lần ghi cũ không đè lên lần ghi mới hơn.
  Future<void> _pending = Future.value();

  /// Những gì chưa ghi xong, null là đã xóa. Nhờ nó, vừa ghi là đọc lại được
  /// ngay như trong bộ nhớ.
  final _unsaved = <String, Object?>{};

  static Future<KeyValueStore> open() async {
    try {
      return SharedPreferencesStore._(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        ),
      );
    } on Object catch (error) {
      debugPrint('Storage unavailable, progress will not be saved: $error');
      return MemoryStore();
    }
  }

  @override
  Object? read(String key) =>
      _unsaved.containsKey(key) ? _unsaved[key] : _preferences.get(key);

  @override
  void write(String key, Object value) => _enqueue(
    key,
    value,
    () => switch (value) {
      final int number => _preferences.setInt(key, number),
      final bool flag => _preferences.setBool(key, flag),
      final String text => _preferences.setString(key, text),
      _ => throw ArgumentError.value(value, key, 'Unsupported type'),
    },
  );

  @override
  void remove(String key) =>
      _enqueue(key, null, () => _preferences.remove(key));

  @override
  Future<void> flush() => _pending;

  void _enqueue(String key, Object? value, Future<void> Function() action) {
    _unsaved[key] = value;
    _pending = _pending.then((_) async {
      try {
        await action();
        // Đã có lần ghi mới hơn thì để nó tự dọn.
        if (identical(_unsaved[key], value)) _unsaved.remove(key);
      } on Object catch (error) {
        debugPrint('Could not save "$key": $error');
      }
    });
  }
}
