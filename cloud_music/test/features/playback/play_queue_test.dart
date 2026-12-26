import 'dart:math';

import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/playback/domain/entities/play_queue.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  final songs = [for (var i = 0; i < 5; i++) track('$i')];
  PlayQueue queue({int? startAt, bool shuffle = false}) => PlayQueue.of(
    songs,
    startAt: startAt,
    shuffle: shuffle,
    random: Random(7),
  );
  List<String> ids(Iterable<Track> tracks) => [
    for (final t in tracks) t.key.id,
  ];

  test('phát từ bài được chọn tới hết', () {
    var q = queue(startAt: 3);
    expect(q.current!.key.id, '3');
    q = q.next()!;
    expect(q.current!.key.id, '4');
    expect(q.next(), isNull);
  });

  test('bài tự thêm phát trước, rồi quay lại danh sách gốc', () {
    var q = queue().addLast([track('x')]).playNext([track('y')]);
    expect(ids(q.added), ['y', 'x']);
    q = q.next()!;
    expect(q.current!.key.id, 'y');
    q = q.next()!;
    expect(q.current!.key.id, 'x');
    q = q.next()!;
    expect(q.current!.key.id, '1');
  });

  test('bỏ bài của một nguồn, bài đang phát và thứ tự giữ nguyên', () {
    final mixed = [
      track('b0', account: 'b'),
      track('0'),
      track('b1', account: 'b'),
      track('1'),
      track('2'),
    ];
    var q = PlayQueue.of(
      mixed,
      startAt: 3,
      shuffle: false,
      random: Random(1),
    ).addLast([track('b2', account: 'b'), track('x')]).withoutAccount('b');
    expect(q.current!.key.id, '1');
    expect(ids(q.added), ['x']);
    expect(ids(q.upcoming), ['2']);
    // Bài tự thêm đang phát, bài trước nó trong danh sách gốc bị bỏ.
    q = PlayQueue.of(
      mixed,
      startAt: 2,
      shuffle: false,
      random: Random(1),
    ).addLast([track('x')]).next()!.withoutAccount('b');
    expect(q.current!.key.id, 'x');
    expect(q.next()!.current!.key.id, '1');
    expect(identical(q.withoutAccount('b'), q), isTrue);
  });

  group('bỏ nguồn của bài đang phát', () {
    PlayQueue without(List<Track> tracks, int startAt, [List<Track>? added]) =>
        PlayQueue.of(
          tracks,
          startAt: startAt,
          random: Random(1),
        ).addLast(added ?? const []).withoutAccount('b');
    Track b(String id) => track(id, account: 'b');

    test('sang bài kế còn lại', () {
      final q = without([track('0'), b('b1'), b('b2'), track('1')], 1);
      expect(q.current!.key.id, '1');
      expect(ids(q.tracks), ['0', '1']);
      expect(q.next(), isNull);
      expect(q.previous()!.current!.key.id, '0');
    });

    test('bài tự thêm còn lại được phát trước, không sót bài nào', () {
      final q = without(
        [b('b0'), track('0'), track('1')],
        0,
        [b('b1'), track('x'), track('y')],
      );
      expect(q.current!.key.id, 'x');
      expect(ids(q.added), ['y']);
      expect(ids(q.upcoming), ['0', '1']);
    });

    test('bài tự thêm bị bỏ thì về phần còn lại của danh sách gốc', () {
      final q = PlayQueue.of([
        track('0'),
        track('1'),
      ], random: Random(1)).addLast([b('b0')]).next()!.withoutAccount('b');
      expect(q.current!.key.id, '1');
      expect(q.playingAdded, isNull);
    });

    test('sau nó không còn bài nào thì về bài đầu', () {
      final q = without([track('0'), track('1'), b('b0')], 2);
      expect(q.current!.key.id, '0');
      expect(ids(q.upcoming), ['1']);
    });

    test('không còn bài nào thì rỗng', () {
      expect(without([b('b0'), b('b1')], 0, [b('b2')]).isEmpty, isTrue);
    });
  });

  test('lùi lại từ bài tự thêm thì về bài của danh sách gốc', () {
    final q = queue(startAt: 2).playNext([track('y')]).next()!;
    expect(q.previous()!.current!.key.id, '2');
  });

  test('thêm vào hàng đợi rỗng thì phát ngay bài đó', () {
    final q = const PlayQueue.empty().addLast([track('x'), track('y')]);
    expect(q.current!.key.id, 'x');
    expect(ids(q.added), ['y']);
    expect(q.next()!.next(), isNull);
  });

  test('trộn giữ bài đang phát, đủ bài; tắt trộn về thứ tự gốc', () {
    final on = queue(startAt: 2).withShuffle(enabled: true, random: Random(1));
    expect(on.current!.key.id, '2');
    expect({...ids(on.upcoming)}, {'0', '1', '3', '4'});
    final off = on.next()!.withShuffle(enabled: false, random: Random(1));
    expect(off.current, on.next()!.current);
    expect(off.order, [0, 1, 2, 3, 4]);
  });

  test('trộn ngay từ đầu với bài được chọn', () {
    final q = queue(startAt: 4, shuffle: true);
    expect(q.current!.key.id, '4');
    expect(q.upcoming, hasLength(4));
  });

  test('lặp một bài chỉ áp dụng khi tự hết bài', () {
    final q = queue().withRepeat(QueueRepeat.one);
    expect(q.afterCurrent()!.current!.key.id, '0');
    expect(q.next()!.current!.key.id, '1');
  });

  test('lặp tất cả quay về đầu và lùi về cuối', () {
    final q = queue(startAt: 4).withRepeat(QueueRepeat.all);
    expect(q.next()!.current!.key.id, '0');
    expect(q.next()!.previous()!.current!.key.id, '4');
  });

  test('đổi thứ tự, bỏ bài, nhảy tới bài', () {
    final q = queue().addLast([track('x'), track('y')]);
    expect(ids(q.moveUpcoming(0, 2).upcoming), ['2', '3', '1', '4']);
    expect(ids(q.moveAdded(1, 0).added), ['y', 'x']);
    expect(ids(q.removeUpcoming(1).upcoming), ['1', '3', '4']);
    expect(ids(q.removeAdded(0).added), ['y']);
    expect(q.jumpToAdded(1).current!.key.id, 'y');
    expect(q.jumpToAdded(1).added, isEmpty);
    final jumped = q.jumpToUpcoming(2);
    expect(jumped.current!.key.id, '3');
    expect(ids(jumped.added), ['x', 'y']);
    expect(q.clearAdded().added, isEmpty);
    expect(ids(q.clearAdded().upcoming), ['1', '2', '3', '4']);
    expect(q.clearAdded().current!.key.id, '0');
  });

  test('dữ liệu lưu hỏng thì ra hàng đợi rỗng', () {
    PlayQueue restore(List<int> order, int position) => PlayQueue.restore(
      label: null,
      tracks: songs,
      order: order,
      position: position,
      added: const [],
      playingAdded: null,
      isShuffled: false,
      repeat: QueueRepeat.off,
    );
    expect(restore([0, 9], 0).isEmpty, isTrue);
    expect(restore([0], 3).isEmpty, isTrue);
    expect(restore([2, 0], 0).current!.key.id, '2');
  });
}
