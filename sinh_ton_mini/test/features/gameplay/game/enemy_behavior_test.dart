import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/hazard.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  Enemy place(SurvivalGame game, EnemyType type, Offset fromPlayer) {
    final enemy = Enemy()
      ..spawn(
        type,
        game.player.position.toOffset() + fromPlayer,
        wave: Wave(5),
        firstAttackDelay: 0,
      )
      ..hp = 9999;
    game.enemies.add(enemy);
    game.world.add(enemy);
    return enemy;
  }

  testWidgets('Ma Trơi để lại vệt lửa xanh khi di chuyển', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    place(game, EnemyType.willOWisp, const Offset(220, 0));
    await runGame(tester, game, 1);
    expect(game.hazards, isNotEmpty);
    expect(game.hazards.every((h) => h.kind == HazardKind.fire), isTrue);
  });

  testWidgets('Sầu Riêng Nổ tới sát người chơi thì nổ và để lại mùi', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final durian = place(game, EnemyType.durianBomb, const Offset(60, 0));
    await runGame(tester, game, 2);
    expect(game.enemies.contains(durian), isFalse);
    expect(game.hazards.any((h) => h.kind == HazardKind.smell), isTrue);
  });

  testWidgets('Xe Máy Điên lao nhanh hơn hẳn tốc độ thường', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final bike = place(game, EnemyType.crazyBike, const Offset(250, 0));
    var maxStep = 0.0;
    var prev = bike.position.clone();
    final total =
        Balance.bikeChargeCooldown +
        Balance.bikeWindup +
        Balance.bikeChargeDuration +
        0.2;
    await runGame(
      tester,
      game,
      total,
      eachFrame: () {
        maxStep = max(maxStep, bike.position.distanceTo(prev));
        prev = bike.position.clone();
      },
    );
    final chargeStep = Balance.bikeChargeSpeed * frame;
    final walkStep = Balance.enemies[EnemyType.crazyBike]!.speed * frame;
    expect(maxStep, greaterThan(walkStep * 2));
    expect(maxStep, greaterThan(chargeStep * 0.8));
  });

  testWidgets('nọc làm chậm giảm đúng tốc độ người chơi', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    game.player.direction.setValues(1, 0);
    final startX = game.player.position.x;
    await runGame(tester, game, 0.2);
    final normal = game.player.position.x - startX;

    game.player.applySlow(Balance.jellySlowFactor, 1);
    final slowStartX = game.player.position.x;
    await runGame(tester, game, 0.2);
    final slowed = game.player.position.x - slowStartX;

    expect(slowed, closeTo(normal * Balance.jellySlowFactor, 1));
  });

  testWidgets('chỉ đạn Sứa Độc mới làm chậm', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final player = game.player.position;
    for (final type in [EnemyType.poisonJelly, EnemyType.slime]) {
      game.enemyFire.shoot(
        type,
        Balance.enemies[type]!.attack,
        damage: 1,
        from: player - Vector2(60, 0),
        target: player,
      );
    }
    final jelly = game.enemyFire.projectiles[0];
    final slime = game.enemyFire.projectiles[1];
    expect(jelly.slowsPlayer, isTrue);
    expect(slime.slowsPlayer, isFalse);
  });
}
