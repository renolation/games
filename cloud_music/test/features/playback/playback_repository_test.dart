import 'dart:math';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/playback/data/drift_playback_repository.dart';
import 'package:cloud_music/features/playback/domain/entities/play_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('lưu rồi mở lại, kể cả khi có bài đã bị xóa khỏi thư viện', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = DriftLibraryRepository(db);
    final songs = [for (var i = 0; i < 4; i++) track('$i')];
    await library.writePage('a', 1, albums: const [], tracks: songs);
    final store = MemoryStore();
    DriftPlaybackRepository open() =>
        DriftPlaybackRepository(db: db, store: store, library: library);

    expect(await open().load(), isNull);
    final queue = PlayQueue.of(
      [track('gone'), ...songs],
      label: 'Sunday',
      startAt: 2,
      random: Random(1),
    ).addLast([songs[3]]).withRepeat(QueueRepeat.all);
    final repository = open()
      ..saveQueue(queue)
      ..savePosition(const Duration(seconds: 42));
    await Future<void>.delayed(const Duration(milliseconds: 700));

    var saved = (await open().load())!;
    expect(saved.position, const Duration(seconds: 42));
    expect(saved.queue.label, 'Sunday');
    expect(saved.queue.current, songs[1]);
    expect(saved.queue.added, [songs[3]]);
    expect(saved.queue.upcoming, [songs[2], songs[3]]);
    expect(saved.queue.repeat, QueueRepeat.all);

    // Sang bài trong danh sách gốc chỉ ghi vị trí, không ghi lại cả danh sách.
    final cleared = queue.clearAdded();
    repository.saveQueue(cleared);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    saved = (await open().load())!;
    expect(saved.queue.current, songs[1]);
    expect(saved.queue.added, isEmpty);
  });
}
