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
      debugPrint('Storage unavailable, settings will not be saved: $error');
      return MemoryStore();
    }
  }

  @override
  Object? read(String key) => _preferences.get(key);

  @override
  void write(String key, Object value) => unawaited(_write(key, value));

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
          throw ArgumentError('Unsupported type for "$key"');
      }
    } on Object catch (error) {
      debugPrint('Could not save "$key": $error');
    }
  }
}
