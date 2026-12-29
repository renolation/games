import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._preferences);

  final SharedPreferencesWithCache _preferences;

  /// Nối đuôi các lần ghi để lần ghi cũ không đè lên lần ghi mới hơn.
  Future<void> _pending = Future.value();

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
  Object? read(String key) => _preferences.get(key);

  @override
  void write(String key, Object value) => _enqueue(
    key,
    () => switch (value) {
      final int number => _preferences.setInt(key, number),
      final bool flag => _preferences.setBool(key, flag),
      final String text => _preferences.setString(key, text),
      _ => throw ArgumentError.value(value, key, 'Unsupported type'),
    },
  );

  @override
  void remove(String key) => _enqueue(key, () => _preferences.remove(key));

  @override
  Future<void> flush() => _pending;

  void _enqueue(String key, Future<void> Function() action) {
    _pending = _pending.then((_) async {
      try {
        await action();
      } on Object catch (error) {
        debugPrint('Could not save "$key": $error');
      }
    });
  }
}
