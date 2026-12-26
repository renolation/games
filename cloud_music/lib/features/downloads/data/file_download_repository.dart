import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/database/app_database.dart';
import '../../../core/network/network_monitor.dart';
import '../../library/data/track_mapper.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../../sources/domain/music_source.dart';
import '../domain/download_item.dart';
import '../domain/download_policy.dart';
import '../domain/download_repository.dart';

enum _Outcome { done, incomplete, interrupted, diskFull }

class FileDownloadRepository implements DownloadRepository {
  FileDownloadRepository({
    required this._db,
    required this._directory,
    required this._http,
    required this._network,
    required this._sourceOf,
    required this._isWifiOnly,
    required this._now,
    this._onDownloaded,
  });

  static const maxParallel = 2;
  static const _stallTimeout = Duration(seconds: 30);
  static const _noSpaceLeft = 28;

  final AppDatabase _db;
  final Directory _directory;
  final http.Client _http;
  final NetworkMonitor _network;
  final ServerSource? Function(String accountId) _sourceOf;
  final bool Function() _isWifiOnly;
  final DateTime Function() _now;

  /// Để lấy thêm những thứ đi kèm bài hát. Không được ảnh hưởng tới việc tải.
  final void Function(Track track)? _onDownloaded;

  final _running = <MediaKey, Future<void>>{};

  /// Bị người dùng bỏ trong lúc đang tải.
  final _cancelled = <MediaKey>{};
  final _attempts = <MediaKey, int>{};
  final _files = <MediaKey, String>{};
  final _holds = StreamController<DownloadHold>.broadcast();
  StreamSubscription<NetworkKind>? _networkSubscription;
  Timer? _retryTimer;
  DownloadHold _hold = DownloadHold.none;
  bool _isDiskFull = false;
  bool _isDisposed = false;
  bool _isPumping = false;
  bool _shouldPumpAgain = false;

  @override
  DownloadHold get hold => _hold;
  @override
  Stream<DownloadHold> get holds => _holds.stream;

  /// Đối chiếu với file thật trên máy rồi tải tiếp phần dở dang.
  Future<void> start() async {
    await _directory.create(recursive: true);
    for (final row in await _db.select(_db.downloads).get()) {
      final key = MediaKey(row.accountId, row.trackId);
      switch (DownloadStatus.values.byName(row.status)) {
        case DownloadStatus.running:
          await _setStatus(key, DownloadStatus.queued);
        case DownloadStatus.done:
          final file = _fileOf(row.fileName ?? '');
          if (await file.exists() && await file.length() == row.sizeBytes) {
            _files[key] = row.fileName!;
          } else {
            await _setStatus(key, DownloadStatus.failed);
          }
        case DownloadStatus.queued || DownloadStatus.failed:
          break;
      }
    }
    _networkSubscription = _network.changes.listen((_) => refresh());
    refresh();
  }

  File _fileOf(String name) => File('${_directory.path}/$name');

  @override
  Stream<List<DownloadItem>> watchAll() {
    final downloads = _db.downloads;
    final query =
        _db.select(downloads).join([
          innerJoin(
            _db.tracks,
            _db.tracks.accountId.equalsExp(downloads.accountId) &
                _db.tracks.remoteId.equalsExp(downloads.trackId),
          ),
        ])..orderBy([
          OrderingTerm.desc(downloads.addedAt),
          OrderingTerm.asc(coalesce([_db.tracks.discNo, const Constant(1)])),
          OrderingTerm.asc(_db.tracks.trackNo, nulls: NullsOrder.last),
          OrderingTerm.asc(_db.tracks.titleSort),
        ]);
    return query.map((row) {
      final download = row.readTable(downloads);
      return DownloadItem(
        track: row.readTable(_db.tracks).toTrack(),
        status: DownloadStatus.values.byName(download.status),
        sizeBytes: download.sizeBytes,
      );
    }).watch();
  }

  @override
  Future<Uri?> localFile(MediaKey key) async {
    final name = _files[key];
    if (name == null) return null;
    final file = _fileOf(name);
    if (await file.exists()) return file.uri;
    _files.remove(key);
    await _setStatus(key, DownloadStatus.failed);
    return null;
  }

  @override
  Future<void> add(List<Track> all) async {
    // Nhạc trong máy đã là file, không có gì để tải.
    final tracks = [
      for (final track in all)
        if (!track.key.isLocal) track,
    ];
    if (tracks.isEmpty) return;
    final addedAt = _now();
    await _db.batch(
      (batch) => batch.insertAll(_db.downloads, [
        for (final track in tracks)
          DownloadsCompanion.insert(
            accountId: track.key.accountId,
            trackId: track.key.id,
            status: DownloadStatus.queued.name,
            addedAt: addedAt,
          ),
      ], mode: InsertMode.insertOrIgnore),
    );
    // Bấm tải lần nữa trên album có bài lỗi nghĩa là muốn thử lại.
    final rows = await (_db.select(
      _db.downloads,
    )..where((d) => d.status.equals(DownloadStatus.failed.name))).get();
    final failed = {for (final r in rows) MediaKey(r.accountId, r.trackId)};
    await retry([
      for (final track in tracks)
        if (failed.contains(track.key)) track.key,
    ]);
  }

  @override
  Future<void> retry(List<MediaKey> keys) async {
    _isDiskFull = false;
    for (final key in keys) {
      _attempts.remove(key);
      await _setStatus(key, DownloadStatus.queued);
    }
    refresh();
  }

  @override
  Future<void> remove(List<MediaKey> keys) async {
    for (final key in keys) {
      if (_running.containsKey(key)) _cancelled.add(key);
      await _rowOf(key).go();
      final name = _files.remove(key);
      if (name != null) await _deleteFile(_fileOf(name));
    }
    _isDiskFull = false;
    refresh();
  }

  @override
  Future<void> removeAccount(String accountId) async {
    final rows = await (_db.select(
      _db.downloads,
    )..where((d) => d.accountId.equals(accountId))).get();
    await remove([for (final r in rows) MediaKey(r.accountId, r.trackId)]);
  }

  DeleteStatement<$DownloadsTable, DownloadRow> _rowOf(MediaKey key) =>
      _db.delete(_db.downloads)..where(
        (d) => d.accountId.equals(key.accountId) & d.trackId.equals(key.id),
      );

  Future<void> _setStatus(
    MediaKey key,
    DownloadStatus status, {
    String? fileName,
    int sizeBytes = 0,
  }) =>
      (_db.update(_db.downloads)..where(
            (d) => d.accountId.equals(key.accountId) & d.trackId.equals(key.id),
          ))
          .write(
            DownloadsCompanion(
              status: Value(status.name),
              fileName: Value(fileName),
              sizeBytes: Value(sizeBytes),
            ),
          );

  @override
  void refresh() => unawaited(_pump());

  /// Bắt đầu thêm bài cho tới khi đủ số tải song song.
  Future<void> _pump() async {
    if (_isDisposed) return;
    if (_isPumping) {
      _shouldPumpAgain = true;
      return;
    }
    _isPumping = true;
    try {
      do {
        _shouldPumpAgain = false;
        await _startMore();
      } while (_shouldPumpAgain && !_isDisposed);
    } finally {
      _isPumping = false;
    }
  }

  Future<void> _startMore() async {
    final queued =
        await (_db.select(_db.downloads)
              ..where((d) => d.status.equals(DownloadStatus.queued.name))
              ..orderBy([
                (d) => OrderingTerm.asc(d.addedAt),
                (d) => OrderingTerm.asc(d.rowId),
              ])
              ..limit(maxParallel + _running.length))
            .get();
    final hold = _isDiskFull ? DownloadHold.diskFull : _currentHold();
    _setHold(queued.isEmpty && _running.isEmpty ? DownloadHold.none : hold);
    if (hold != DownloadHold.none) return;
    for (final row in queued) {
      if (_running.length >= maxParallel) return;
      final key = MediaKey(row.accountId, row.trackId);
      if (_running.containsKey(key)) continue;
      await _setStatus(key, DownloadStatus.running);
      _running[key] = _run(key).whenComplete(() {
        _running.remove(key);
        refresh();
      });
    }
  }

  DownloadHold _currentHold() =>
      DownloadPolicy.holdFor(_network.current, wifiOnly: _isWifiOnly());

  Future<void> _run(MediaKey key) async {
    final outcome = await _download(key);
    if (_cancelled.remove(key) || _isDisposed) return;
    switch (outcome) {
      case _Outcome.done:
        _attempts.remove(key);
      case _Outcome.incomplete:
        final attempts = (_attempts[key] ?? 0) + 1;
        _attempts[key] = attempts;
        await _setStatus(
          key,
          attempts < DownloadPolicy.maxAttempts
              ? DownloadStatus.queued
              : DownloadStatus.failed,
        );
      case _Outcome.interrupted:
        // Mất mạng không tính là một lần thử. Có mạng mà server im thì chờ
        // một lúc, không gọi dồn dập.
        await _setStatus(key, DownloadStatus.queued);
        if (_currentHold() == DownloadHold.none) {
          _setHold(DownloadHold.waitingForNetwork);
          await _pause(const Duration(seconds: 20));
        }
      case _Outcome.diskFull:
        _isDiskFull = true;
        await _setStatus(key, DownloadStatus.queued);
    }
  }

  Future<void> _pause(Duration duration) {
    final done = Completer<void>();
    _retryTimer = Timer(duration, done.complete);
    return done.future;
  }

  Future<_Outcome> _download(MediaKey key) async {
    final source = _sourceOf(key.accountId);
    if (source == null) return _Outcome.incomplete;
    final track =
        await (_db.select(_db.tracks)..where(
              (t) =>
                  t.accountId.equals(key.accountId) & t.remoteId.equals(key.id),
            ))
            .getSingleOrNull();
    if (track == null) return _Outcome.incomplete;

    final suffix = RegExp(r'^\w{1,5}$').hasMatch(track.suffix ?? '')
        ? track.suffix!
        : 'audio';
    final name = '${sha1.convert(utf8.encode('$key'))}.$suffix';
    final part = _fileOf('$name.part');
    IOSink? sink;
    try {
      final response = await _http
          .send(http.Request('GET', source.streamUri(key.id)))
          .timeout(_stallTimeout);
      final type = response.headers['content-type'] ?? '';
      // Subsonic báo lỗi bằng JSON hoặc XML với mã 200.
      if (response.statusCode != 200 ||
          type.contains('json') ||
          type.contains('xml') ||
          type.contains('html')) {
        await response.stream.listen(null).cancel();
        return response.statusCode >= 500
            ? _Outcome.interrupted
            : _Outcome.incomplete;
      }
      sink = part.openWrite();
      var received = 0;
      await for (final chunk in response.stream.timeout(_stallTimeout)) {
        if (_cancelled.contains(key) || _isDisposed) return _Outcome.incomplete;
        if (_currentHold() != DownloadHold.none) return _Outcome.interrupted;
        sink.add(chunk);
        received += chunk.length;
        // Chờ ghi xuống đĩa, không thì cả bài nằm trong bộ nhớ.
        await sink.flush();
      }
      await sink.close();
      sink = null;
      final isComplete =
          await part.length() == received &&
          DownloadPolicy.isComplete(
            received: received,
            announced: response.contentLength,
            listed: track.sizeBytes,
          );
      if (!isComplete) return _Outcome.incomplete;
      if (_cancelled.contains(key)) return _Outcome.incomplete;
      await part.rename(_fileOf(name).path);
      _files[key] = name;
      await _setStatus(
        key,
        DownloadStatus.done,
        fileName: name,
        sizeBytes: received,
      );
      _onDownloaded?.call(track.toTrack());
      return _Outcome.done;
    } on FileSystemException catch (error) {
      return error.osError?.errorCode == _noSpaceLeft
          ? _Outcome.diskFull
          : _Outcome.incomplete;
    } on Object {
      // Không ghi lỗi gốc ra log vì nội dung có thể chứa URL có token.
      return _Outcome.interrupted;
    } finally {
      try {
        await sink?.close();
      } on Object {
        // Đĩa đầy: lỗi đã được xử lý ở trên.
      }
      await _deleteFile(part);
    }
  }

  static Future<void> _deleteFile(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (error) {
      debugPrint('Could not delete a file: ${error.osError?.errorCode}');
    }
  }

  void _setHold(DownloadHold next) {
    if (next == _hold || _isDisposed) return;
    _hold = next;
    _holds.add(next);
  }

  Future<void> dispose() async {
    _isDisposed = true;
    _retryTimer?.cancel();
    await _networkSubscription?.cancel();
    await _holds.close();
  }
}
