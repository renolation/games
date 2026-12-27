import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/last_batch.dart';
import '../domain/entities/photo_format.dart';

class StoredLastBatchRepository implements LastBatchRepository {
  const StoredLastBatchRepository(this._preferences);

  static const _key = 'last_batch';

  final SharedPreferences _preferences;

  @override
  LastBatch? read() {
    final text = _preferences.getString(_key);
    if (text == null) return null;
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      return LastBatch(
        count: map['count']! as int,
        format: PhotoFormat.values.byName(map['format']! as String),
        finishedAt: DateTime.fromMillisecondsSinceEpoch(map['at']! as int),
        previewUris: (map['previews']! as List<Object?>).cast(),
      );
    } on Object {
      // Written by another version. It is only a reminder, so it is dropped.
      return null;
    }
  }

  @override
  Future<void> write(LastBatch batch) => _preferences.setString(
    _key,
    jsonEncode({
      'count': batch.count,
      'format': batch.format.name,
      'at': batch.finishedAt.millisecondsSinceEpoch,
      'previews': batch.previewUris,
    }),
  );
}
