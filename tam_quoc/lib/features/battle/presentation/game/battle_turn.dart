import '../../domain/entities/battle_event.dart';

/// Các sự kiện của một lượt, tách sẵn theo thời điểm cần diễn.
class BattleTurn {
  BattleTurn._({
    required this.round,
    required this.unit,
    required this.opening,
    required this.action,
    required this.cost,
    required this.hits,
  });

  final int round;
  final int unit;

  /// Bỏng, hồi máu đầu lượt, mất lượt: xảy ra trước khi tung đòn.
  final List<BattleEvent> opening;
  final ActionStarted? action;

  /// Xảy ra ngay lúc tung đòn, như nộ về 0.
  final List<BattleEvent> cost;

  /// Hệ quả của từng cú trúng đòn, theo thứ tự mục tiêu. Đòn chỉ hỗ trợ thì có
  /// đúng một nhóm.
  final List<List<BattleEvent>> hits;

  static List<BattleTurn> split(List<BattleEvent> events) {
    final turns = <BattleTurn>[];
    var round = 1;
    // Luật đầu vòng xảy ra trước lượt nào thì diễn cùng lượt đó.
    var pending = <BattleEvent>[];
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (event is RoundStarted) {
        round = event.round;
        continue;
      }
      if (event is! TurnStarted) {
        pending.add(event);
        continue;
      }
      var end = i + 1;
      while (end < events.length &&
          events[end] is! TurnStarted &&
          events[end] is! RoundStarted) {
        end++;
      }
      turns.add(
        _turn(round, event.unit, [...pending, ...events.sublist(i + 1, end)]),
      );
      pending = [];
      i = end - 1;
    }
    return turns;
  }

  static BattleTurn _turn(int round, int unit, List<BattleEvent> events) {
    final start = events.indexWhere((event) => event is ActionStarted);
    if (start < 0) {
      return BattleTurn._(
        round: round,
        unit: unit,
        opening: events,
        action: null,
        cost: const [],
        hits: const [],
      );
    }
    final action = events[start] as ActionStarted;
    final cost = <BattleEvent>[];
    final hits = <List<BattleEvent>>[];
    if (action.targets.isEmpty) {
      hits.add(events.sublist(start + 1));
    } else {
      for (final event in events.skip(start + 1)) {
        final isNewHit = switch (event) {
          DamageDealt(:final source) => source == DamageSource.hit,
          AttackDodged() => true,
          _ => false,
        };
        if (isNewHit) hits.add([]);
        (hits.isEmpty ? cost : hits.last).add(event);
      }
    }
    return BattleTurn._(
      round: round,
      unit: unit,
      opening: events.sublist(0, start),
      action: action,
      cost: cost,
      hits: hits,
    );
  }
}
