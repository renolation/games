import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/key_value_store.dart';
import '../../library/domain/entities/media_key.dart';
import '../../library/domain/entities/track.dart';
import '../../library/domain/repositories/library_repository.dart';
import '../domain/entities/play_queue.dart';
import '../domain/repositories/playback_repository.dart';

/// Hàng đợi lưu trong cơ sở dữ liệu dưới dạng danh sách id. Phần thay đổi ở
/// mỗi bài (vị trí) lưu riêng, để không ghi lại cả danh sách 10.000 bài.
class DriftPlaybackRepository implements PlaybackRepository {
  DriftPlaybackRepository({
    required this._db,
    required this._store,
    required this._library,
  });

  static const _indexKey = 'playback.index';
  static const _positionKey = 'playback.positionMs';
  static const _writeDelay = Duration(milliseconds: 500);

  final AppDatabase _db;
  final KeyValueStore _store;
  final LibraryRepository _library;
  PlayQueue? _saved;
  Timer? _timer;

  @override
  Future<SavedPlayback?> load() async {
    try {
      final row = await _db.select(_db.playbackStates).getSingleOrNull();
      if (row == null) return null;
      final json = jsonDecode(row.queueJson) as Map<String, Object?>;
      final queue = await _decode(json);
      if (queue.isEmpty) return null;
      _saved = queue;
      return SavedPlayback(
        queue: queue,
        position: Duration(
          milliseconds: _store.readIntOrNull(_positionKey) ?? 0,
        ),
      );
    } on Object catch (error) {
      debugPrint('Could not restore the queue: $error');
      return null;
    }
  }

  Future<PlayQueue> _decode(Map<String, Object?> json) async {
    final tracks = _keys(json['tracks']);
    final added = _keys(json['added']);
    final playing = _keys(json['playing']);
    final found = {
      for (final track in await _library.tracksByKeys([
        ...tracks,
        ...added,
        ...playing,
      ]))
        track.key: track,
    };
    // Bài không còn trong thư viện thì bỏ, nên phải đánh số lại thứ tự phát.
    final newIndex = <int, int>{};
    final kept = <Track>[];
    for (final (index, key) in tracks.indexed) {
      final track = found[key];
      if (track == null) continue;
      newIndex[index] = kept.length;
      kept.add(track);
    }
    final order = (json['order'] as List<Object?>).cast<int>();
    final position = _store.readIntOrNull(_indexKey) ?? 0;
    final current = position < order.length ? newIndex[order[position]] : null;
    final newOrder = [for (final i in order) ?newIndex[i]];
    return PlayQueue.restore(
      label: json['label'] as String?,
      tracks: kept,
      order: newOrder,
      position: current == null ? 0 : newOrder.indexOf(current),
      added: [for (final key in added) ?found[key]],
      playingAdded: playing.isEmpty ? null : found[playing.first],
      isShuffled: json['shuffled'] == true,
      repeat: QueueRepeat.values.byName(json['repeat'] as String),
    );
  }

  @override
  void saveQueue(PlayQueue queue) {
    final saved = _saved;
    final isListSame =
        saved != null &&
        identical(saved.tracks, queue.tracks) &&
        identical(saved.order, queue.order) &&
        identical(saved.added, queue.added) &&
        identical(saved.playingAdded, queue.playingAdded) &&
        saved.isShuffled == queue.isShuffled &&
        saved.repeat == queue.repeat;
    _saved = queue;
    if (isListSame) {
      _store.write(_indexKey, queue.position);
      return;
    }
    // Kéo thả đổi hàng đợi liên tục; chờ yên rồi mới ghi. Vị trí ghi cùng lúc
    // với danh sách, để tắt app giữa chừng không trỏ sang bài khác.
    _timer?.cancel();
    _timer = Timer(_writeDelay, () => unawaited(_write()));
  }

  Future<void> _write() async {
    final queue = _saved;
    if (queue == null) return;
    try {
      if (queue.isEmpty) {
        await _db.delete(_db.playbackStates).go();
        return;
      }
      _store.write(_indexKey, queue.position);
      await _db
          .into(_db.playbackStates)
          .insertOnConflictUpdate(
            PlaybackStatesCompanion.insert(
              // Khóa số nguyên trong SQLite tự tăng nếu không ghi rõ.
              id: const Value(0),
              queueJson: jsonEncode({
                'label': queue.label,
                'tracks': _encode(queue.tracks),
                'order': queue.order,
                'added': _encode(queue.added),
                'playing': _encode([?queue.playingAdded]),
                'shuffled': queue.isShuffled,
                'repeat': queue.repeat.name,
              }),
            ),
          );
    } on Object catch (error) {
      debugPrint('Could not save the queue: $error');
    }
  }

  static List<List<String>> _encode(List<Track> tracks) => [
    for (final track in tracks) [track.key.accountId, track.key.id],
  ];

  static List<MediaKey> _keys(Object? json) => [
    for (final pair in json as List<Object?>? ?? const [])
      if (pair case [final String accountId, final String id])
        MediaKey(accountId, id),
  ];

  @override
  void savePosition(Duration position) =>
      _store.write(_positionKey, position.inMilliseconds);
}
