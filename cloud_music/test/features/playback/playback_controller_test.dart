import 'dart:math';

import 'package:cloud_music/core/network/network_monitor.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:cloud_music/features/playback/domain/entities/play_queue.dart';
import 'package:cloud_music/features/playback/domain/entities/playback_state.dart';
import 'package:cloud_music/features/playback/domain/playback_controller.dart';
import 'package:cloud_music/features/playback/domain/repositories/playback_repository.dart';
import 'package:cloud_music/features/playback/domain/track_resolver.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;

import '../../support/fakes.dart';

class _Resolver implements TrackResolver {
  bool isServerUp = true;
  final downloaded = <String>{};
  final missing = <String>{};

  @override
  Future<PlayableSource?> resolve(Track track, {bool transcode = false}) async {
    final id = track.key.id;
    if (missing.contains(id)) return null;
    final isLocal = downloaded.contains(id);
    return PlayableSource(
      Uri.parse(
        isLocal ? 'file:///$id' : 'https://x/$id${transcode ? '.mp3' : ''}',
      ),
      isLocal: isLocal,
    );
  }

  @override
  Future<bool> isReachable(String accountId) async => isServerUp;
}

class _Repository implements PlaybackRepository {
  SavedPlayback? saved;
  PlayQueue? queue;
  Duration position = Duration.zero;

  @override
  Future<SavedPlayback?> load() async => saved;
  @override
  void saveQueue(PlayQueue queue) => this.queue = queue;
  @override
  void savePosition(Duration position) => this.position = position;
}

void main() {
  late FakeEngine engine;
  late _Resolver resolver;
  late FakeNetwork network;
  late _Repository repository;
  late List<Track> listened;
  late List<PlaybackNotice> notices;
  var preparesNext = true;
  final songs = [for (var i = 0; i < 6; i++) track('$i')];

  /// Chạy trong đồng hồ giả, để bước qua các lần chờ mà không phải đợi thật.
  void run(void Function(FakeAsync async, PlaybackController player) body) =>
      fakeAsync((async) {
        engine = FakeEngine();
        resolver = _Resolver();
        network = FakeNetwork();
        repository = _Repository();
        listened = [];
        notices = [];
        preparesNext = true;
        final start = DateTime(2026);
        final player = PlaybackController(
          engine: engine,
          resolver: resolver,
          network: network,
          repository: repository,
          random: Random(1),
          now: () => start.add(async.elapsed),
          shouldPrepareNext: () => preparesNext,
          onListened: (track, _) => listened.add(track),
        );
        player.notices.listen(notices.add);
        body(async, player);
      });

  String current(PlaybackController p) => p.state.track!.key.id;

  test('phát, chuẩn bị bài kế và nối liền', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
      expect(engine.next, Uri.parse('https://x/1'));
      engine.advance();
      async.flushMicrotasks();
      expect(current(player), '1');
      expect(engine.loads, hasLength(1));
      expect(engine.next, Uri.parse('https://x/2'));
    });
  });

  test('nối liền từ bài server sang file trong máy: mất mạng vẫn phát', () {
    run((async, player) {
      resolver.downloaded.add('1');
      player.playTracks(songs.take(2).toList());
      async.flushMicrotasks();
      engine.advance();
      async.flushMicrotasks();
      expect(current(player), '1');
      resolver.isServerUp = false;
      engine.fail();
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
      expect(engine.loads.last.source, Uri.parse('file:///1'));
    });
  });

  test('gỡ một nguồn: chỉ dừng khi đang phát bài của nguồn đó', () {
    run((async, player) {
      player.playTracks([songs[0], track('x', account: 'b'), songs[1]]);
      async.flushMicrotasks();
      player.removeAccount('b');
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
      expect(engine.loads, hasLength(1));
      expect(engine.next, Uri.parse('https://x/1'));
      player.removeAccount('a');
      async.flushMicrotasks();
      expect(player.state.queue.isEmpty, isTrue);
    });
  });

  test('gỡ nguồn của bài đang phát thì dừng ở bài kế còn lại', () {
    run((async, player) {
      player.playTracks([track('x', account: 'b'), songs[1], songs[2]]);
      async.flushMicrotasks();
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 50));
      player.removeAccount('b');
      async.flushMicrotasks();
      expect(current(player), '1');
      expect(player.state.phase, PlayPhase.paused);
      expect(player.position.position, Duration.zero);
      expect(engine.loads, hasLength(1));
      player.play();
      async.flushMicrotasks();
      expect(engine.loads, hasLength(2));
      expect(current(player), '1');
    });
  });

  test('đang mở bài mới thì bỏ qua tín hiệu còn sót của bài cũ', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      player.skipNext();
      // Bài cũ vẫn còn kêu cho tới khi bộ phát nhận bài mới.
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 50));
      expect(player.position.position, Duration.zero);
      engine.advance();
      async.flushMicrotasks();
      expect(current(player), '1');
    });
  });

  test('bài cũ đang phát không làm bài hỏng mất lượt thử bản mp3', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      engine.failsOn = (uri) => uri.path == '/1';
      player.skipNext();
      engine.emit(EnginePhase.ready);
      async.flushMicrotasks();
      expect(engine.loads.last.source, Uri.parse('https://x/1.mp3'));
      expect(current(player), '1');
      expect(notices, isEmpty);
    });
  });

  group('bộ phát bỏ dở ngay sau khi tua', () {
    const middle = Duration(seconds: 60);

    test('thì nghe lại từ đầu bài, không nhảy sang bài kế', () {
      run((async, player) {
        player.playTracks(songs);
        async.flushMicrotasks();
        player.seek(middle);
        async.flushMicrotasks();
        engine.advance();
        async.flushMicrotasks();
        expect(current(player), '0');
        expect(engine.loads.last.source, Uri.parse('https://x/0'));
        expect(engine.loads.last.position, Duration.zero);
        // Lần này là hết bài thật.
        engine.advance();
        async.flushMicrotasks();
        expect(current(player), '1');
      });
    });

    test('kể cả khi không chuẩn bị bài kế', () {
      run((async, player) {
        preparesNext = false;
        player.playTracks(songs);
        async.flushMicrotasks();
        player.seek(middle);
        async.flushMicrotasks();
        engine.emit(EnginePhase.completed);
        async.flushMicrotasks();
        expect(current(player), '0');
        expect(engine.loads.last.position, Duration.zero);
      });
    });

    test('nhưng đã phát qua một đoạn hoặc tua gần cuối thì sang bài', () {
      run((async, player) {
        player.playTracks(songs);
        async.flushMicrotasks();
        player.seek(middle);
        async.flushMicrotasks();
        engine.emit(
          EnginePhase.ready,
          position: middle + const Duration(seconds: 6),
        );
        engine.advance();
        async.flushMicrotasks();
        expect(current(player), '1');
        player.seek(songs[1].duration - const Duration(seconds: 10));
        async.flushMicrotasks();
        engine.advance();
        async.flushMicrotasks();
        expect(current(player), '2');
      });
    });
  });

  test('không chuẩn bị bài kế thì hết bài mới mở', () {
    run((async, player) {
      preparesNext = false;
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(engine.next, isNull);
      engine.emit(EnginePhase.completed);
      async.flushMicrotasks();
      expect(current(player), '1');
      expect(engine.loads, hasLength(2));
    });
  });

  test('sửa hàng đợi thì đổi luôn bài đã chuẩn bị', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      player.playNext([track('x')]);
      async.flushMicrotasks();
      expect(engine.next, Uri.parse('https://x/x'));
      expect(engine.loads, hasLength(1));
    });
  });

  test('mất mạng: giữ vị trí, không nhảy bài, tự phát tiếp', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 134));
      async.flushMicrotasks();
      resolver.isServerUp = false;
      engine.fail();
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.waiting);
      expect(current(player), '0');

      async.elapse(const Duration(minutes: 2));
      expect(player.state.phase, PlayPhase.waiting);
      expect(engine.loads, hasLength(1));

      resolver.isServerUp = true;
      async.elapse(const Duration(seconds: 30));
      expect(player.state.phase, PlayPhase.playing);
      expect(current(player), '0');
      expect(engine.loads.last.position, const Duration(seconds: 134));
      expect(notices, isEmpty);
    });
  });

  test('bộ phát báo mất mạng dù ping vẫn qua: chờ, không coi là bài hỏng', () {
    run((async, player) {
      engine
        ..failure = EngineFailure.network
        ..failsOn = (_) => true;
      player.playTracks(songs);
      async.elapse(const Duration(minutes: 3));
      expect(player.state.phase, PlayPhase.waiting);
      expect(current(player), '0');
      expect(notices, isEmpty);
      // Vẫn giãn cách các lần thử, không mở lại liên tục.
      expect(engine.loads.length, lessThan(12));
      expect(engine.loads.map((l) => l.source).toSet(), {
        Uri.parse('https://x/0'),
      });

      engine.failsOn = (_) => false;
      async.elapse(const Duration(seconds: 31));
      expect(player.state.phase, PlayPhase.playing);
      expect(current(player), '0');
    });
  });

  test('có mạng lại thì thử ngay, không chờ hết giờ', () {
    run((async, player) {
      resolver.isServerUp = false;
      engine.failsOn = (_) => !resolver.isServerUp;
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.waiting);
      async.elapse(const Duration(seconds: 100));
      resolver.isServerUp = true;
      network.set(NetworkKind.mobile);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
    });
  });

  test('bấm dừng khi đang chờ mạng thì không tự phát lại', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      resolver.isServerUp = false;
      engine.fail();
      async.flushMicrotasks();
      player.pause();
      resolver.isServerUp = true;
      async.elapse(const Duration(minutes: 5));
      network.set(NetworkKind.wifi);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.paused);
      expect(engine.loads, hasLength(1));
    });
  });

  test('đứng chờ dữ liệu quá lâu và server im thì chuyển sang chờ mạng', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      resolver.isServerUp = false;
      engine.emit(EnginePhase.buffering, position: const Duration(seconds: 9));
      async.elapse(const Duration(seconds: 13));
      expect(player.state.phase, PlayPhase.waiting);
      expect(player.position.position, const Duration(seconds: 9));
    });
  });

  test('máy không đọc được file gốc thì xin bản chuyển mã', () {
    run((async, player) {
      engine.failsOn = (uri) => uri.path == '/0';
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(engine.loads.last.source, Uri.parse('https://x/0.mp3'));
      expect(player.state.phase, PlayPhase.playing);
      expect(notices, isEmpty);
    });
  });

  test('bài hỏng thì báo và sang bài kế', () {
    run((async, player) {
      engine.failsOn = (uri) => uri.path.startsWith('/0');
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(current(player), '1');
      expect(player.state.phase, PlayPhase.playing);
      expect((notices.single as TrackSkipped).track.key.id, '0');
    });
  });

  test('ba bài hỏng liên tiếp thì dừng', () {
    run((async, player) {
      engine.failsOn = (_) => true;
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(current(player), '2');
      expect(player.state.phase, PlayPhase.paused);
      expect(notices.last, isA<PlaybackGaveUp>());
    });
  });

  group('bài DSD trong máy', () {
    List<Track> queue(String kinds) => [
      for (final (i, kind) in kinds.split('').indexed)
        track('$i', suffix: kind == 'd' ? 'dsf' : 'flac'),
    ];

    void runLocal(
      String kinds,
      void Function(FakeAsync async, PlaybackController player) body, {
      int startAt = 0,
      bool canPlayDsd = false,
      bool Function(Uri source)? cannotRead,
    }) => run((async, player) {
      engine.canPlayDsd = canPlayDsd;
      if (cannotRead != null) {
        engine
          ..failure = EngineFailure.unsupportedDsd
          ..failsOn = cannotRead;
      }
      resolver.downloaded.addAll([for (var i = 0; i < kinds.length; i++) '$i']);
      player.playTracks(queue(kinds), startAt: startAt);
      async.flushMicrotasks();
      body(async, player);
    });

    test('bỏ qua hơn ba bài liền, báo một lần, không gọi bộ phát', () {
      runLocal('dddddf', (async, player) {
        expect(current(player), '5');
        expect(player.state.phase, PlayPhase.playing);
        expect(notices.single, isA<DsdSkipped>());
        expect(engine.loads.single.source, Uri.parse('file:///5'));
      });
    });

    test('hết bài thì tự qua bài DSD, không đưa nó vào bộ phát', () {
      runLocal('fdf', (async, player) {
        expect(engine.next, isNull);
        engine.emit(EnginePhase.completed);
        async.flushMicrotasks();
        expect(current(player), '2');
        expect(player.state.phase, PlayPhase.playing);
      });
    });

    test('cả hàng đợi là DSD và đang lặp thì dừng ở bài đã chọn', () {
      runLocal('dddd', startAt: 1, (async, player) {
        player.cycleRepeat();
        async.flushMicrotasks();
        player.play();
        async.flushMicrotasks();
        expect(current(player), '1');
        expect(player.state.phase, PlayPhase.paused);
        expect(engine.loads, isEmpty);
        expect(notices, everyElement(isA<DsdSkipped>()));
      });
    });

    test('bấm lùi thì nhảy qua bài DSD', () {
      runLocal('fddf', startAt: 3, (async, player) {
        player.skipPrevious();
        async.flushMicrotasks();
        expect(current(player), '0');
      });
    });

    test('máy phát được DSD thì phát, và chuẩn bị sẵn bài DSD kế', () {
      runLocal('dd', canPlayDsd: true, (async, player) {
        expect(engine.loads.single.source, Uri.parse('file:///0'));
        expect(engine.next, Uri.parse('file:///1'));
        expect(notices, isEmpty);
      });
    });

    test('loại DSD không đọc được thì qua bài, báo một lần cho cả đoạn', () {
      bool cannotRead(Uri uri) => uri.path != '/4';
      runLocal('ddddf', canPlayDsd: true, cannotRead: cannotRead, (
        async,
        player,
      ) {
        expect(current(player), '4');
        expect(player.state.phase, PlayPhase.playing);
        expect(notices.single, isA<DsdSkipped>());
      });
    });

    test('bài DSD chuẩn bị sẵn bị lỗi thì bài đang nghe vẫn phát tiếp', () {
      runLocal('fdf', canPlayDsd: true, (async, player) {
        const at = Duration(seconds: 90);
        engine
          ..emit(EnginePhase.ready, position: at)
          ..failure = EngineFailure.unsupportedDsd
          ..fail();
        async.flushMicrotasks();
        expect(current(player), '0');
        expect(engine.loads.last.source, Uri.parse('file:///0'));
        expect(engine.loads.last.position, at);
        expect(player.state.phase, PlayPhase.playing);
        expect(engine.next, isNull);
        expect(notices, isEmpty);
      });
    });

    test('DSD trên server thì vẫn nhờ server đổi dạng', () {
      run((async, player) {
        player.playTracks(queue('df'));
        async.flushMicrotasks();
        expect(engine.loads.single.source, Uri.parse('https://x/0.mp3'));
        expect(notices, isEmpty);
      });
    });
  });

  test('bài không còn nguồn phát cũng bị bỏ qua', () {
    run((async, player) {
      resolver.missing.add('0');
      player.playTracks(songs);
      async.flushMicrotasks();
      expect(current(player), '1');
    });
  });

  test('đứt giữa chừng khi server còn sống thì mở lại file gốc đúng chỗ', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 50));
      async.flushMicrotasks();
      engine.fail();
      async.flushMicrotasks();
      expect(engine.loads.last.source, Uri.parse('https://x/0'));
      expect(engine.loads.last.position, const Duration(seconds: 50));
    });
  });

  test('cuộc gọi làm bộ phát dừng thì trạng thái đổi theo', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      engine.emit(EnginePhase.ready, playing: false);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.paused);
      engine.emit(EnginePhase.ready, playing: true);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
    });
  });

  test('hẹn giờ tắt theo phút', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      player.setSleepTimer(
        SleepTimer.at(DateTime(2026).add(const Duration(minutes: 15))),
      );
      async.elapse(const Duration(minutes: 14));
      expect(player.state.phase, PlayPhase.playing);
      async.elapse(const Duration(minutes: 2));
      expect(player.state.phase, PlayPhase.paused);
      expect(player.state.sleepTimer, isNull);
    });
  });

  test('hẹn hết bài: dừng ở đầu bài kế', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      player.setSleepTimer(const SleepTimer.endOfSong());
      async.flushMicrotasks();
      expect(engine.next, isNull);
      engine.emit(EnginePhase.completed);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.paused);
      expect(current(player), '1');
      expect(engine.loads, hasLength(1));
      player.play();
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
      expect(engine.loads.last.source, Uri.parse('https://x/1'));
    });
  });

  test('mở lại app: khôi phục ở trạng thái dừng, đúng vị trí', () {
    run((async, player) {
      repository.saved = SavedPlayback(
        queue: PlayQueue.of(songs, startAt: 3, random: Random(1)),
        position: const Duration(seconds: 77),
      );
      player.restore();
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.paused);
      expect(engine.loads, isEmpty);
      player.play();
      async.flushMicrotasks();
      expect(engine.loads.single.position, const Duration(seconds: 77));
      expect(current(player), '3');
    });
  });

  test('đang dừng mà sang bài thì vẫn dừng', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      player.pause();
      player.skipNext();
      async.flushMicrotasks();
      expect(current(player), '1');
      expect(player.state.phase, PlayPhase.paused);
      expect(engine.loads, hasLength(1));
    });
  });

  test('lùi bài: đã nghe hơn 3 giây thì về đầu bài', () {
    run((async, player) {
      player.playTracks(songs, startAt: 2);
      async.flushMicrotasks();
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 10));
      async.flushMicrotasks();
      player.skipPrevious();
      async.flushMicrotasks();
      expect(current(player), '2');
      expect(player.position.position, Duration.zero);
      player.skipPrevious();
      async.flushMicrotasks();
      expect(current(player), '1');
    });
  });

  test('nghe quá nửa bài thì ghi nhận đúng một lần', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      for (final seconds in [50, 99, 101, 150]) {
        engine.emit(EnginePhase.ready, position: Duration(seconds: seconds));
        async.flushMicrotasks();
      }
      expect([for (final t in listened) t.key.id], ['0']);
    });
  });

  test('hết hàng đợi thì dừng, bấm phát nghe lại bài cuối', () {
    run((async, player) {
      player.playTracks([songs.first]);
      async.flushMicrotasks();
      engine.emit(EnginePhase.completed);
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.paused);
      player.play();
      async.flushMicrotasks();
      expect(player.state.phase, PlayPhase.playing);
    });
  });

  test('bấm bài khác trong lúc đang xử lý lỗi thì bài mới vẫn phát', () {
    run((async, player) {
      player.playTracks(songs);
      async.flushMicrotasks();
      engine.fail();
      player.playTracks(songs, startAt: 4);
      async.flushMicrotasks();
      expect(current(player), '4');
      expect(player.state.phase, PlayPhase.playing);
      engine.emit(EnginePhase.ready, position: const Duration(seconds: 3));
      async.flushMicrotasks();
      expect(player.position.position, const Duration(seconds: 3));
    });
  });
}
