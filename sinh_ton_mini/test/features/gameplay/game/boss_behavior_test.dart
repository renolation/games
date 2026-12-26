import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/anim_spec.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/boss.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/charge_warning.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/fruit_bomb.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/hazard.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/water_orb.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  Boss summon(SurvivalGame game, int mapIndex) {
    final boss = Boss()
      ..appear(
        game.player.position - Vector2(0, 200),
        hp: 99999,
        mapIndex: mapIndex,
      );
    game
      ..boss = boss
      ..enemies.add(boss);
    game.world.add(boss);
    return boss;
  }

  testWidgets('Vua Sầu Riêng thả trái nổ, nổ ra mùi', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    summon(game, 1);
    // Trùm chỉ ra chiêu sau khi đã rơi xuống đáp.
    await runGame(
      tester,
      game,
      AnimSpec.bossDropTime + Balance.bossSpecialInterval + 0.1,
    );
    expect(game.bossAttacks.whereType<FruitBomb>(), isNotEmpty);

    await runGame(tester, game, Balance.fruitBombWarn + 0.1);
    expect(game.hazards.any((h) => h.kind == HazardKind.smell), isTrue);
  });

  testWidgets('Xe Buýt Số 0 hiện vệt đỏ rồi lao nhanh', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final bus = summon(game, 2);
    var sawWarning = false;
    var maxStep = 0.0;
    var prev = bus.position.clone();
    final total =
        AnimSpec.bossDropTime +
        Balance.bossSpecialInterval +
        Balance.busWarn +
        Balance.busChargeDuration +
        0.2;
    await runGame(
      tester,
      game,
      total,
      eachFrame: () {
        if (game.world.children.whereType<ChargeWarning>().isNotEmpty) {
          sawWarning = true;
        }
        maxStep = max(maxStep, bus.position.distanceTo(prev));
        prev = bus.position.clone();
      },
    );
    expect(sawWarning, isTrue);
    expect(maxStep, greaterThan(Balance.busChargeSpeed * frame * 0.8));
  });

  testWidgets('Thuồng Luồng phun cầu nước lớn dần', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    summon(game, 3);
    await runGame(
      tester,
      game,
      AnimSpec.bossDropTime + Balance.bossSpecialInterval + 0.1,
    );
    final orbs = game.bossAttacks.whereType<WaterOrb>().toList();
    expect(orbs.length, Balance.waterOrbCount);
    final radiusBefore = orbs.first.radius;
    await runGame(tester, game, 0.5);
    expect(orbs.first.radius, greaterThan(radiusBefore));
  });

  testWidgets('Chằn Tinh quét ra nhiều vùng lửa', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    summon(game, 4);
    await runGame(
      tester,
      game,
      AnimSpec.bossDropTime +
          Balance.bossSpecialInterval +
          Balance.fireSweepStep * Balance.fireSweepZones +
          0.1,
    );
    final fires = game.hazards.where((h) => h.kind == HazardKind.fire).length;
    expect(fires, greaterThan(1));
  });
}
