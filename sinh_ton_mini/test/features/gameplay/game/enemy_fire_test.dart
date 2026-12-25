import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy_projectile.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  const frame = 1 / 60;

  Future<void> run(
    WidgetTester tester,
    SurvivalGame game,
    double seconds,
  ) async {
    for (var i = 0; i < (seconds / frame).round(); i++) {
      game.update(frame);
      await tester.idle();
    }
  }

  /// Quái trâu máu để đạn người chơi không hạ được giữa chừng.
  Enemy place(
    SurvivalGame game,
    EnemyType type,
    Offset fromPlayer, {
    double delay = 0,
    int wave = 7,
  }) {
    final enemy = Enemy()
      ..spawn(
        type,
        game.player.position.toOffset() + fromPlayer,
        wave: Wave(wave),
        firstAttackDelay: delay,
      )
      ..hp = 9999;
    game.enemies.add(enemy);
    game.world.add(enemy);
    return enemy;
  }

  /// Đạn bay vào người chơi từ bên trái, bắt đầu cách tâm [distance].
  EnemyProjectile shootAtPlayer(
    SurvivalGame game,
    EnemyType type, {
    double distance = 60,
  }) {
    final player = game.player.position;
    game.enemyFire.shoot(
      type,
      Balance.enemies[type]!.attack,
      damage: Balance.enemies[type]!.attack.damage.toDouble(),
      from: player - Vector2(distance, 0),
      target: player,
    );
    return game.enemyFire.projectiles.last;
  }

  test('the numbers match the design', () {
    const baseTypes = [EnemyType.slime, EnemyType.bat, EnemyType.giant];
    final attacks = [
      for (final type in baseTypes) Balance.enemies[type]!.attack,
    ];
    expect(
      [
        for (final a in attacks)
          (a.damage, a.interval, a.range, a.speed, a.radius),
      ],
      [(6, 3.5, 180, 130, 7), (5, 2.8, 200, 190, 8), (14, 4.0, 260, 110, 12)],
    );
  });

  testWidgets('stands still to wind up, then shoots where the player is', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, EnemyType.giant, const Offset(200, 0));
    await run(tester, game, 0.1);
    expect(giant.isWindingUp, isTrue);
    final from = giant.position.clone();
    await run(tester, game, 0.2);
    expect(giant.position, from);
    expect(game.enemyFire.projectiles, isEmpty);

    // Người chơi né trong lúc quái lấy đà: đạn nhắm vào chỗ mới.
    game.player.position.y += 100;
    final target = game.player.position.clone();
    await run(tester, game, 0.2);
    final projectile = game.enemyFire.projectiles.single;
    final start = projectile.position.clone();
    // Sau khi bắn thì người chơi đi chỗ khác, đạn vẫn bay thẳng.
    game.player.position.setValues(100, 100);
    await run(tester, game, 0.5);
    final flown = projectile.position - start;
    expect(flown.length, closeTo(55, 0.5));
    expect(flown.angleTo(target - start), closeTo(0, 0.01));
  });

  testWidgets('does not shoot a player out of range', (tester) async {
    for (final type in [EnemyType.bat, EnemyType.giant]) {
      final (:game, state: _) = await pumpSurvivalGame(tester);
      final attack = Balance.enemies[type]!.attack;
      final enemy = place(game, type, Offset(attack.range + 30, 0));
      await run(tester, game, 0.1);
      expect(enemy.isWindingUp, isFalse, reason: type.name);
      enemy.position.setFrom(
        game.player.position + Vector2(attack.range - 5, 0),
      );
      await run(tester, game, 0.1);
      expect(enemy.isWindingUp, isTrue, reason: type.name);
    }
  });

  testWidgets('each type only shoots from its own wave on', (tester) async {
    for (final (type, from) in [
      (EnemyType.slime, 3),
      (EnemyType.bat, 5),
      (EnemyType.giant, 7),
    ]) {
      final (:game, state: _) = await pumpSurvivalGame(tester);
      final early = place(game, type, const Offset(100, 0), wave: from - 1);
      final ready = place(game, type, const Offset(-100, 0), wave: from);
      final late = place(
        game,
        type,
        const Offset(0, 100),
        wave: from,
        delay: 1,
      );
      await run(tester, game, 0.2);
      expect(early.isWindingUp, isFalse, reason: type.name);
      expect(ready.isWindingUp, isTrue, reason: type.name);
      expect(late.isWindingUp, isFalse, reason: type.name);
    }
  });

  testWidgets('at most 12 projectiles fly; the rest of the enemies wait', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    for (var i = 0; i < 20; i++) {
      final angle = i * pi / 10;
      place(game, EnemyType.giant, Offset(cos(angle), sin(angle)) * 240);
    }
    await run(tester, game, 0.6);
    expect(game.enemyFire.projectiles, hasLength(12));
    expect(game.enemies.where((enemy) => enemy.isWindingUp), isEmpty);

    game.enemyFire.remove(game.enemyFire.projectiles.first);
    await run(tester, game, 0.6);
    expect(game.enemyFire.projectiles, hasLength(12));
    expect(
      game.world.children.query<EnemyProjectile>().length,
      game.enemyFire.projectiles.length,
    );
  });

  testWidgets('a projectile disappears after 320', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    game.enemyFire.shoot(
      EnemyType.bat,
      Balance.enemies[EnemyType.bat]!.attack,
      damage: 5,
      from: Vector2(100, 100),
      target: Vector2(200, 100),
    );
    final projectile = game.enemyFire.projectiles.single;
    await run(tester, game, 310 / 190);
    expect(projectile.isMounted, isTrue);
    await run(tester, game, 20 / 190);
    expect(game.enemyFire.projectiles, isEmpty);
    expect(projectile.isMounted, isFalse);
    expect(projectile.position.x, closeTo(420, 4));
  });

  testWidgets('a hit costs its damage once and gives invulnerability', (
    tester,
  ) async {
    for (final (type, damage) in [
      (EnemyType.slime, 6),
      (EnemyType.bat, 5),
      (EnemyType.giant, 14),
    ]) {
      final (:game, :state) = await pumpSurvivalGame(tester);
      shootAtPlayer(game, type);
      await run(tester, game, 0.4);
      expect(state().hp, 110 - damage, reason: type.name);
      expect(game.player.isInvulnerable, isTrue);
      expect(game.enemyFire.projectiles, isEmpty);
    }
  });

  testWidgets('passes harmlessly through an invulnerable player', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final projectile = shootAtPlayer(game, EnemyType.giant);
    // Hết bất tử khi đạn vẫn còn nằm trong người chơi.
    game.player.makeInvulnerable(0.5);
    await run(tester, game, 0.55);
    expect(game.player.isInvulnerable, isFalse);
    expect(
      projectile.position.distanceTo(game.player.position),
      lessThan(Balance.playerRadius),
    );
    await run(tester, game, 1);
    expect(state().hp, 110);
    expect(projectile.position.x, greaterThan(game.player.position.x));
  });

  testWidgets('ignores other enemies and the bullets of the player', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(
      game,
      EnemyType.giant,
      const Offset(-120, 0),
      delay: double.infinity,
    );
    // Đạn quái nằm trên đường đạn người chơi bay tới con quái.
    final projectile = shootAtPlayer(game, EnemyType.giant, distance: 160);
    await run(tester, game, 0.7);
    expect(giant.hp, lessThan(9999));
    expect(9999 - giant.hp, 12);
    expect(game.enemyFire.projectiles, [projectile]);
    expect(projectile.isHarmful, isTrue);
  });

  testWidgets('reviving and starting again clear every projectile', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    for (final clear in [game.revivePlayer, game.startWave]) {
      shootAtPlayer(game, EnemyType.slime, distance: 200);
      await run(tester, game, 0.05);
      expect(game.world.children.query<EnemyProjectile>(), isNotEmpty);
      clear();
      await run(tester, game, 0.05);
      expect(game.enemyFire.projectiles, isEmpty);
      expect(game.world.children.query<EnemyProjectile>(), isEmpty);
    }
  });
}
