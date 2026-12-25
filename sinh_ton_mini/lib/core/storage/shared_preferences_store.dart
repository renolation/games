import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._preferences);

  final SharedPreferencesWithCache _preferences;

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
  void write(String key, Object value) => unawaited(_write(key, value));

  @override
  void remove(String key) => unawaited(_remove(key));

  Future<void> _write(String key, Object value) async {
    try {
      switch (value) {
        case final int number:
          await _preferences.setInt(key, number);
        case final bool flag:
          await _preferences.setBool(key, flag);
        case final String text:
          await _preferences.setString(key, text);
        default:
          throw ArgumentError.value(value, key, 'Unsupported type');
      }
    } on Object catch (error) {
      debugPrint('Could not save "$key": $error');
    }
  }

  Future<void> _remove(String key) async {
    try {
      await _preferences.remove(key);
    } on Object catch (error) {
      debugPrint('Could not remove "$key": $error');
    }
  }
}
