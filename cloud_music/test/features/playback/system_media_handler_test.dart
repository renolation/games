import 'dart:math';

import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/favourites/data/drift_favourite_repository.dart';
import 'package:cloud_music/features/playback/data/system_media_handler.dart';
import 'package:cloud_music/features/playback/domain/entities/play_queue.dart';
import 'package:cloud_music/features/playback/domain/playback_controller.dart';
import 'package:cloud_music/features/playback/domain/repositories/playback_repository.dart';
import 'package:cloud_music/features/playback/domain/track_resolver.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

class _Resolver implements TrackResolver {
  @override
  Future<PlayableSource?> resolve(
    Track track, {
    bool transcode = false,
  }) async =>
      PlayableSource(Uri.parse('file:///${track.key.id}'), isLocal: true);
  @override
  Future<bool> isReachable(String accountId) async => true;
}

class _Repository implements PlaybackRepository {
  @override
  Future<SavedPlayback?> load() async => null;
  @override
  void saveQueue(PlayQueue queue) {}
  @override
  void savePosition(Duration position) {}
}

void main() {
  late AppDatabase db;
  late FakeServer server;
  late PlaybackController player;
  late SystemMediaHandler handler;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer();
    player = PlaybackController(
      engine: FakeEngine(),
      resolver: _Resolver(),
      network: FakeNetwork(),
      repository: _Repository(),
      random: Random(1),
      now: () => DateTime(2026),
      shouldPrepareNext: () => false,
      onListened: (_, _) {},
    );
    handler = SystemMediaHandler()
      ..attach(
        player,
        FakeCovers(),
        DriftFavouriteRepository(
          db: db,
          sourceOf: (_) => server,
          now: () => DateTime(2026),
        ),
        defaultArt: () async => null,
      );
  });
  tearDown(() async {
    await handler.stop();
    await player.dispose();
    await db.close();
  });

  List<String> icons() => [
    for (final control in handler.playbackState.value.controls)
      control.androidIcon.split('/').last,
  ];

  test('chưa có bài thì bấm nút không lỗi', () async {
    await handler.customAction('favourite');
    await handler.customAction('shuffle');
    await settle();
    expect(server.starCalls, isEmpty);
  });

  test('nút tim và trộn đổi hình theo trạng thái thật', () async {
    await player.playTracks([track('1'), track('2'), track('3')]);
    await settle();
    expect(icons(), hasLength(5));
    expect(icons().first, 'ic_favourite');
    expect(icons().last, 'ic_shuffle');

    await handler.customAction('favourite');
    await handler.customAction('shuffle');
    await settle();
    expect(server.starCalls, [('1', true)]);
    expect(icons().first, 'ic_favourite_on');
    expect(icons().last, 'ic_shuffle_on');

    await player.skipNext();
    await settle();
    expect(icons().first, 'ic_favourite');
  });

  test('server từ chối yêu thích thì tim trở lại như cũ', () async {
    server.isReachable = false;
    await player.playTracks([track('1')]);
    await handler.customAction('favourite');
    await settle();
    expect(icons().first, 'ic_favourite');
  });
}
