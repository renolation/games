import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../library/domain/entities/track.dart';
import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import '../domain/entities/lyrics.dart';
import '../domain/lyrics_repository.dart';

/// Lời đã lấy thì giữ trong máy, để xem được khi offline.
class DriftLyricsRepository implements LyricsRepository {
  DriftLyricsRepository({
    required this._db,
    required this._sourceOf,
    required this._now,
    required this._localLyrics,
  });

  /// Người dùng có thể thêm lời trên server sau, nên "không có lời" chỉ tin
  /// trong một ngày.
  static const _recheckMissingAfter = Duration(days: 1);

  final AppDatabase _db;
  final ServerSource? Function(String accountId) _sourceOf;
  final DateTime Function() _now;
  final Future<Lyrics?> Function(String songId) _localLyrics;

  @override
  Future<Lyrics?> of(Track track) async {
    final key = track.key;
    // File ở ngay trong máy, đọc lại mỗi lần thì sửa lời trong file thấy ngay.
    if (key.isLocal) return _localLyrics(key.id);
    final row =
        await (_db.select(_db.trackLyrics)..where(
              (l) =>
                  l.accountId.equals(key.accountId) & l.trackId.equals(key.id),
            ))
            .getSingleOrNull();
    final content = row?.content;
    if (content != null) return _decode(content);
    if (row != null &&
        _now().difference(row.checkedAt) < _recheckMissingAfter) {
      return null;
    }
    try {
      final source = _sourceOf(key.accountId);
      if (source == null) {
        throw const SourceException(SourceErrorKind.unreachable);
      }
      final lyrics = await source.fetchLyrics(track);
      await _save(track, lyrics);
      return lyrics;
    } on SourceException {
      // Lần trước server đã nói không có lời: vẫn tin, còn hơn báo lỗi.
      if (row != null) return null;
      rethrow;
    }
  }

  @override
  Future<void> prefetch(Track track) async {
    try {
      await of(track);
    } on Object {
      // Lời chỉ là phần thêm. Mở màn lời khi có mạng sẽ lấy lại.
    }
  }

  Future<void> _save(Track track, Lyrics? lyrics) => _db
      .into(_db.trackLyrics)
      .insertOnConflictUpdate(
        TrackLyricsCompanion.insert(
          accountId: track.key.accountId,
          trackId: track.key.id,
          content: Value(lyrics == null ? null : _encode(lyrics)),
          checkedAt: _now(),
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
