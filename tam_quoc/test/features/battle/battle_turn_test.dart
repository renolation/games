import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_event.dart';
import 'package:tam_quoc/features/battle/presentation/game/battle_turn.dart';

void main() {
  const vitals = Vitals(health: 10, maxHealth: 20, shield: 0, rage: 0);

  test('tách lượt: đầu lượt, lúc tung đòn, từng cú trúng', () {
    const reflect = DamageDealt(0, 1, source: DamageSource.reflect);
    final turns = BattleTurn.split(const [
      RoundStarted(1),
      TurnStarted(0),
      Healed(0, 5),
      ActionStarted(0, isUltimate: true, targets: [5, 6]),
      VitalsChanged(0, vitals),
      DamageDealt(5, 9),
      reflect,
      AttackDodged(6),
      RoundStarted(2),
      TurnStarted(5),
      TurnSkipped(5),
    ]);
    expect(
      [for (final turn in turns) (turn.round, turn.unit)],
      [(1, 0), (2, 5)],
    );
    expect(turns[0].opening, hasLength(1));
    expect(turns[0].cost, hasLength(1));
    expect(turns[0].hits, hasLength(2));
    expect(turns[0].hits[0], contains(reflect));
    expect(turns[1].action, isNull);
    expect(turns[1].opening.single, isA<TurnSkipped>());
  });

  test('đòn chỉ hỗ trợ đồng đội thì gom vào một nhóm', () {
    final turn = BattleTurn.split(const [
      TurnStarted(0),
      ActionStarted(0, isUltimate: true, targets: []),
      Healed(1, 5),
      Healed(2, 5),
    ]).single;
    expect(turn.hits.single, hasLength(2));
  });
}
