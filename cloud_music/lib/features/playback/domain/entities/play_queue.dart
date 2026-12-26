import 'dart:math';

import '../../../library/domain/entities/track.dart';

enum QueueRepeat { off, all, one }

/// Hàng đợi phát, bất biến. Gồm danh sách gốc (album, playlist...) và những bài
/// người dùng tự thêm, luôn được phát trước phần còn lại của danh sách gốc.
class PlayQueue {
  const PlayQueue._({
    required this.label,
    required this.tracks,
    required this.order,
    required this.position,
    required this.added,
    required this.playingAdded,
    required this.isShuffled,
    required this.repeat,
  });

  const PlayQueue.empty()
    : label = null,
      tracks = const [],
      order = const [],
      position = 0,
      added = const [],
      playingAdded = null,
      isShuffled = false,
      repeat = QueueRepeat.off;

  /// Phát [tracks] từ bài thứ [startAt]. Với [shuffle] thì bắt đầu từ
  /// [startAt] nếu có, không thì từ một bài bất kỳ.
  factory PlayQueue.of(
    List<Track> tracks, {
    String? label,
    int? startAt,
    bool shuffle = false,
    QueueRepeat repeat = QueueRepeat.off,
    List<Track> added = const [],
    required Random random,
  }) {
    final order = List.generate(tracks.length, (i) => i);
    var position = startAt ?? 0;
    if (shuffle && tracks.isNotEmpty) {
      order.shuffle(random);
      if (startAt != null) {
        order
          ..remove(startAt)
          ..insert(0, startAt);
      }
      position = 0;
    }
    return PlayQueue._(
      label: label,
      tracks: List.unmodifiable(tracks),
      order: order,
      position: position,
      added: List.unmodifiable(added),
      playingAdded: null,
      isShuffled: shuffle,
      repeat: repeat,
    );
  }

  /// Dựng lại từ dữ liệu đã lưu. Trả về hàng đợi rỗng nếu dữ liệu không khớp.
  factory PlayQueue.restore({
    required String? label,
    required List<Track> tracks,
    required List<int> order,
    required int position,
    required List<Track> added,
    required Track? playingAdded,
    required bool isShuffled,
    required QueueRepeat repeat,
  }) {
    final isValid =
        order.every((i) => i >= 0 && i < tracks.length) &&
        (tracks.isEmpty
            ? playingAdded != null
            : position >= 0 && position < order.length);
    if (!isValid) return const PlayQueue.empty();
    return PlayQueue._(
      label: label,
      tracks: tracks,
      order: order,
      position: position,
      added: added,
      playingAdded: playingAdded,
      isShuffled: isShuffled,
      repeat: repeat,
    );
  }

  /// Tên album hoặc playlist đang phát.
  final String? label;

  /// Danh sách gốc, theo thứ tự ban đầu.
  final List<Track> tracks;

  /// Thứ tự phát, là chỉ số trong [tracks].
  final List<int> order;
  final int position;
  final List<Track> added;

  /// Bài tự thêm đang phát, đã được lấy ra khỏi [added].
  final Track? playingAdded;
  final bool isShuffled;
  final QueueRepeat repeat;

  Track? get current =>
      playingAdded ?? (order.isEmpty ? null : tracks[order[position]]);

  bool get isEmpty => current == null;

  /// Phần còn lại của danh sách gốc, không tính vòng lặp.
  List<Track> get upcoming => [
    for (final index in order.skip(position + 1)) tracks[index],
  ];

  int get upcomingCount => max(0, order.length - position - 1);

  /// Hàng đợi sau khi hết bài hiện tại. Null khi không còn gì để phát.
  PlayQueue? afterCurrent() =>
      repeat == QueueRepeat.one && !isEmpty ? this : next();

  /// Hàng đợi khi người dùng bấm sang bài kế: bỏ qua chế độ lặp một bài.
  PlayQueue? next() {
    if (added.isNotEmpty) {
      return _copy(added: added.sublist(1), playingAdded: () => added.first);
    }
    if (position + 1 < order.length) {
      return _copy(position: position + 1, playingAdded: () => null);
    }
    if (repeat != QueueRepeat.off && order.isNotEmpty) {
      return _copy(position: 0, playingAdded: () => null);
    }
    return null;
  }

  PlayQueue? previous() {
    if (playingAdded != null && order.isNotEmpty) {
      return _copy(playingAdded: () => null);
    }
    if (position > 0 && order.isNotEmpty) return _copy(position: position - 1);
    if (repeat == QueueRepeat.all && order.isNotEmpty) {
      return _copy(position: order.length - 1);
    }
    return null;
  }

  PlayQueue playNext(List<Track> items) => _add([...items, ...added]);

  PlayQueue addLast(List<Track> items) => _add([...added, ...items]);

  PlayQueue _add(List<Track> next) => isEmpty && next.isNotEmpty
      ? _copy(added: next.sublist(1), playingAdded: () => next.first)
      : _copy(added: next);

  /// Phát ngay bài thứ [index] trong [added]; những bài đứng trước bị bỏ.
  PlayQueue jumpToAdded(int index) =>
      _copy(added: added.sublist(index + 1), playingAdded: () => added[index]);

  /// Phát ngay bài thứ [index] trong [upcoming]. Bài tự thêm vẫn giữ nguyên.
  PlayQueue jumpToUpcoming(int index) =>
      _copy(position: position + 1 + index, playingAdded: () => null);

  PlayQueue moveAdded(int from, int to) =>
      _copy(added: _moved(added, from, to));

  PlayQueue moveUpcoming(int from, int to) =>
      _copy(order: _moved(order, position + 1 + from, position + 1 + to));

  PlayQueue removeAdded(int index) => _copy(added: [...added]..removeAt(index));

  PlayQueue removeUpcoming(int index) =>
      _copy(order: [...order]..removeAt(position + 1 + index));

  /// Bỏ các bài tự thêm; album hoặc playlist đang nghe giữ nguyên.
  PlayQueue clearAdded() => _copy(added: const []);

  /// Bỏ mọi bài của một nguồn, phần còn lại giữ thứ tự. Bài đang phát cũng bị
  /// bỏ thì [current] là bài kế còn lại; sau nó không còn bài nào thì quay về
  /// bài đầu.
  PlayQueue withoutAccount(String accountId) {
    bool isKept(Track track) => track.key.accountId != accountId;
    final playing = current;
    if (tracks.every(isKept) &&
        added.every(isKept) &&
        (playing == null || isKept(playing))) {
      return this;
    }
    final newIndex = <int, int>{};
    var kept = <Track>[];
    for (final (index, track) in tracks.indexed) {
      if (!isKept(track)) continue;
      newIndex[index] = kept.length;
      kept.add(track);
    }
    var newOrder = [for (final index in order) ?newIndex[index]];
    var rest = added.where(isKept).toList();
    // Số bài còn lại trong danh sách gốc, tính tới bài ở `position`.
    final heard = order.take(position + 1).where(newIndex.containsKey).length;
    var newPosition = max(0, heard - 1);
    var extra = playingAdded;
    if (playing != null && !isKept(playing)) {
      extra = rest.firstOrNull;
      if (extra != null) {
        rest = rest.sublist(1);
      } else {
        newPosition = heard < newOrder.length ? heard : 0;
      }
    }
    if (extra == null && newOrder.isEmpty) return const PlayQueue.empty();
    if (extra != null && heard == 0 && newOrder.isNotEmpty) {
      // Danh sách gốc chỉ còn bài chưa nghe, mà bài ở `position` luôn được coi
      // là đã nghe. Đưa bài đang phát vào đầu danh sách để không bài nào bị sót.
      newOrder = [0, for (final index in newOrder) index + 1];
      kept = [extra, ...kept];
      extra = null;
    }
    return PlayQueue._(
      label: label,
      tracks: List.unmodifiable(kept),
      order: newOrder,
      position: newPosition,
      added: List.unmodifiable(rest),
      playingAdded: extra,
      isShuffled: isShuffled,
      repeat: repeat,
    );
  }

  PlayQueue withRepeat(QueueRepeat repeat) => _copy(repeat: repeat);

  /// Bài đang phát không đổi. Tắt trộn thì về thứ tự gốc, tính từ bài đó.
  PlayQueue withShuffle({required bool enabled, required Random random}) {
    if (enabled == isShuffled || order.isEmpty) {
      return _copy(isShuffled: enabled);
    }
    final playing = order[position];
    if (enabled) {
      final rest = [...order]..removeAt(position);
      rest.shuffle(random);
      return _copy(order: [playing, ...rest], position: 0, isShuffled: true);
    }
    final original = [...order]..sort();
    return _copy(
      order: original,
      position: original.indexOf(playing),
      isShuffled: false,
    );
  }

  static List<T> _moved<T>(List<T> items, int from, int to) {
    final next = [...items];
    next.insert(to, next.removeAt(from));
    return next;
  }

  PlayQueue _copy({
    List<int>? order,
    int? position,
    List<Track>? added,
    Track? Function()? playingAdded,
    bool? isShuffled,
    QueueRepeat? repeat,
  }) => PlayQueue._(
    label: label,
    tracks: tracks,
    order: order ?? this.order,
    position: position ?? this.position,
    added: added ?? this.added,
    playingAdded: playingAdded == null ? this.playingAdded : playingAdded(),
    isShuffled: isShuffled ?? this.isShuffled,
    repeat: repeat ?? this.repeat,
  );
}
