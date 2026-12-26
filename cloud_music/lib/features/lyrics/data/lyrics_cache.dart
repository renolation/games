import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/entities/lyrics.dart';

/// Lời đã lấy thì giữ trong máy, để xem được khi offline. [Lyrics] null nghĩa
/// là nơi đó đã trả lời rằng bài không có lời.
class LyricsCache {
  const LyricsCache(this._db);

  final AppDatabase _db;

  Future<({Lyrics? lyrics, DateTime checkedAt})?> read(
    String source,
    String id,
  ) async {
    final row =
        await (_db.select(_db.trackLyrics)
              ..where((l) => l.accountId.equals(source) & l.trackId.equals(id)))
            .getSingleOrNull();
    if (row == null) return null;
    final content = row.content;
    return (
      lyrics: content == null ? null : _decode(content),
      checkedAt: row.checkedAt,
    );
  }

  Future<void> write(String source, String id, Lyrics? lyrics, DateTime now) =>
      _db
          .into(_db.trackLyrics)
          .insertOnConflictUpdate(
            TrackLyricsCompanion.insert(
              accountId: source,
              trackId: id,
              content: Value(lyrics == null ? null : _encode(lyrics)),
              checkedAt: now,
            ),
          );

  static String _encode(Lyrics lyrics) => jsonEncode({
    'synced': lyrics.isSynced,
    'lines': [
      for (final line in lyrics.lines) [line.start.inMilliseconds, line.text],
    ],
  });

  static Lyrics _decode(String content) {
    final json = jsonDecode(content) as Map<String, Object?>;
    final lines = [
      for (final line in json['lines']! as List<Object?>)
        if (line case [final int start, final String text])
          LyricLine(text, start: Duration(milliseconds: start)),
    ];
    return json['synced'] == true
        ? Lyrics.synced(lines)
        : Lyrics.plain(lines.map((line) => line.text));
  }
}
