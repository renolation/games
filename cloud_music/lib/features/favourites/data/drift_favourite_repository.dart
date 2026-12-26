import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../library/domain/entities/media_key.dart';
import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import '../domain/favourite_repository.dart';

/// Những lần bấm của một bài chưa gửi xong.
class _Pending {
  _Pending(this.confirmedAt);

  /// Trạng thái server đang giữ: lúc gắn sao, null là không gắn.
  DateTime? confirmedAt;
  int latest = 0;
  Future<void> tail = Future.value();
}

class DriftFavouriteRepository implements FavouriteRepository {
  DriftFavouriteRepository({
    required this._db,
    required this._sourceOf,
    required this._now,
  });

  final AppDatabase _db;
  final ServerSource? Function(String accountId) _sourceOf;
  final DateTime Function() _now;
  final _pending = <MediaKey, _Pending>{};

  /// Tăng mỗi lần bấm, để đồng bộ biết danh sách vừa tải đã cũ.
  int _edits = 0;

  @override
  Stream<Set<MediaKey>> watchKeys() => _db
      .select(_db.favourites)
      .map((row) => MediaKey(row.accountId, row.trackId))
      .watch()
      .map((keys) => keys.toSet());

  @override
  Future<void> setFavourite(MediaKey key, {required bool isFavourite}) async {
    final target = isFavourite ? _now() : null;
    if (key.isLocal) return _write(key, target);
    final source =
        _sourceOf(key.accountId) ??
        (throw const SourceException(SourceErrorKind.unreachable));
    _edits++;
    final before = await _addedAt(key);
    final pending = _pending.putIfAbsent(key, () => _Pending(before));
    final id = ++pending.latest;
    await _write(key, target);
    final previous = pending.tail;
    final sending = previous.then(
      (_) => _send(source, key, pending, id, target),
    );
    // Lần sau vẫn phải chạy khi lần này lỗi.
    pending.tail = sending.catchError((Object _) {});
    return sending;
  }

  Future<void> _send(
    ServerSource source,
    MediaKey key,
    _Pending pending,
    int id,
    DateTime? target,
  ) async {
    // Đã bấm thêm lần nữa: chỉ lần cuối mới đáng gửi.
    if (id != pending.latest) return;
    try {
      if ((pending.confirmedAt == null) != (target == null)) {
        await source.setFavourite(key.id, isFavourite: target != null);
      }
      pending.confirmedAt = target;
    } on Object {
      if (id == pending.latest) await _write(key, pending.confirmedAt);
      rethrow;
    } finally {
      _edits++;
      if (id == pending.latest) _pending.remove(key);
    }
  }

  @override
  Future<void> syncAccount(String accountId) async {
    if (accountId == MediaKey.localAccountId) return;
    final source = _sourceOf(accountId);
    if (source == null) return;
    final edits = _edits;
    final Map<String, DateTime?> starred;
    try {
      starred = await source.fetchFavourites();
    } on SourceException catch (error) {
      // Server không có lệnh này thì thư viện vẫn phải đồng bộ được.
      if (error.kind == SourceErrorKind.notFound ||
          error.kind == SourceErrorKind.server ||
          error.kind == SourceErrorKind.notAllowed) {
        return;
      }
      rethrow;
    }
    // Người dùng vừa bấm tim trong lúc tải: danh sách này có thể thiếu nó.
    if (edits != _edits || _pending.isNotEmpty) return;
    final now = _now();
    await _db.transaction(() async {
      await (_db.delete(
        _db.favourites,
      )..where((f) => f.accountId.equals(accountId))).go();
      await _db.batch(
        (batch) => batch.insertAll(_db.favourites, [
          for (final MapEntry(key: id, value: at) in starred.entries)
            FavouritesCompanion.insert(
              accountId: accountId,
              trackId: id,
              addedAt: at ?? now,
            ),
        ]),
      );
    });
  }

  Future<DateTime?> _addedAt(MediaKey key) async => (await (_db.select(
    _db.favourites,
  )..where((f) => _is(f, key))).getSingleOrNull())?.addedAt;

  Future<void> _write(MediaKey key, DateTime? addedAt) async {
    if (addedAt == null) {
      await (_db.delete(_db.favourites)..where((f) => _is(f, key))).go();
      return;
    }
    await _db
        .into(_db.favourites)
        .insertOnConflictUpdate(
          FavouritesCompanion.insert(
            accountId: key.accountId,
            trackId: key.id,
            addedAt: addedAt,
          ),
        );
  }

  static Expression<bool> _is($FavouritesTable f, MediaKey key) =>
      f.accountId.equals(key.accountId) & f.trackId.equals(key.id);
}
