import '../../../core/database/app_database.dart';
import '../../library/domain/entities/track.dart';
import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import '../domain/entities/lyrics.dart';
import '../domain/lyrics_repository.dart';
import 'lyrics_cache.dart';

/// Lời đã lấy thì giữ trong máy, để xem được khi offline.
class DriftLyricsRepository implements LyricsRepository {
  DriftLyricsRepository({
    required AppDatabase db,
    required this._sourceOf,
    required this._now,
    required this._localLyrics,
  }) : _cache = LyricsCache(db);

  /// Người dùng có thể thêm lời trên server sau, nên "không có lời" chỉ tin
  /// trong một ngày.
  static const _recheckMissingAfter = Duration(days: 1);

  final LyricsCache _cache;
  final ServerSource? Function(String accountId) _sourceOf;
  final DateTime Function() _now;
  final Future<Lyrics?> Function(String songId) _localLyrics;

  @override
  Future<Lyrics?> of(Track track) async {
    final key = track.key;
    // File ở ngay trong máy, đọc lại mỗi lần thì sửa lời trong file thấy ngay.
    if (key.isLocal) return _localLyrics(key.id);
    final row = await _cache.read(key.accountId, key.id);
    if (row?.lyrics case final lyrics?) return lyrics;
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
      await _cache.write(key.accountId, key.id, lyrics, _now());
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
}
