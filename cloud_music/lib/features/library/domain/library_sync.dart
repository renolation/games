import 'dart:async';

import '../../sources/domain/entities/source_exception.dart';
import '../../sources/domain/music_source.dart';
import 'entities/sync_status.dart';
import 'repositories/library_repository.dart';

/// Đồng bộ thư viện từ một nguồn vào cơ sở dữ liệu. Bị ngắt giữa chừng thì giữ
/// nguyên những gì đang có, chỉ thêm phần đã nhận.
class LibrarySync {
  LibrarySync({
    required this._sourceOf,
    required this._writer,
    required this._syncPlaylists,
    required this._syncFavourites,
    required this._now,
  });

  static const staleAfter = Duration(hours: 6);

  final MusicSource? Function(String accountId) _sourceOf;
  final LibraryWriter _writer;
  final Future<void> Function(String accountId) _syncPlaylists;
  final Future<void> Function(String accountId) _syncFavourites;
  final DateTime Function() _now;

  final _statuses = <String, SyncStatus>{};
  final _running = <String, Future<void>>{};
  final _changes = StreamController<Map<String, SyncStatus>>.broadcast();

  Map<String, SyncStatus> get statuses => Map.unmodifiable(_statuses);
  Stream<Map<String, SyncStatus>> get changes => _changes.stream;

  static bool isStale(DateTime? lastSyncAt, DateTime now) =>
      lastSyncAt == null || now.difference(lastSyncAt) >= staleAfter;

  /// Gọi khi đang chạy thì chờ lần đang chạy, không chạy thêm lần nữa.
  Future<void> sync(String accountId) =>
      _running[accountId] ??= _sync(accountId).whenComplete(() {
        _running.remove(accountId);
      });

  Future<void> _sync(String accountId) async {
    final source = _sourceOf(accountId);
    if (source == null) return;
    var songs = 0;
    _update(accountId, const SyncStatus(isRunning: true));
    try {
      final run = await _writer.beginRun(accountId);
      await for (final page in source.fetchLibrary()) {
        // Nguồn bị gỡ trong lúc đồng bộ: không ghi thêm gì nữa.
        if (_sourceOf(accountId) == null) return forget(accountId);
        await _writer.writePage(
          accountId,
          run,
          albums: page.albums,
          tracks: page.tracks,
        );
        songs += page.tracks.length;
        _update(accountId, SyncStatus(isRunning: true, songs: songs));
      }
      if (_sourceOf(accountId) == null) return forget(accountId);
      // Server vừa cài lại hoặc đang quét có thể trả về rỗng. Khi đó giữ thư
      // viện cũ, còn hơn xóa sạch của người dùng.
      await _writer.finishRun(
        accountId,
        run,
        _now(),
        prune: songs > 0 || source.canBeEmpty,
      );
      await _syncPlaylists(accountId);
      await _syncFavourites(accountId);
      _update(accountId, SyncStatus(songs: songs));
    } on SourceException catch (error) {
      _update(accountId, SyncStatus(songs: songs, error: error.kind));
    } on Object {
      _update(
        accountId,
        SyncStatus(songs: songs, error: SourceErrorKind.server),
      );
    }
  }

  void forget(String accountId) {
    _statuses.remove(accountId);
    if (!_changes.isClosed) _changes.add(statuses);
  }

  void _update(String accountId, SyncStatus status) {
    if (_changes.isClosed) return;
    _statuses[accountId] = status;
    _changes.add(statuses);
  }

  void dispose() => unawaited(_changes.close());
}
