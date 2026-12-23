import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/player_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_type.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/bullet.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/xp_orb.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  const frame = 1 / 60;

  /// Chạy từng frame và nhường microtask để hitbox kịp tải.
  Future<void> run(
    WidgetTester tester,
    SurvivalGame game,
    double seconds, {
    void Function()? eachFrame,
  }) async {
    for (var i = 0; i < (seconds / frame).round(); i++) {
      game.update(frame);
      eachFrame?.call();
      await tester.idle();
    }
  }

  Enemy place(SurvivalGame game, EnemyType type, Offset fromPlayer) {
    final enemy = Enemy()
      ..spawn(
        type,
        game.player.position.toOffset() + fromPlayer,
        // Các test ở đây chỉ xét va chạm và đạn của người chơi.
        firstAttackDelay: double.infinity,
      );
    game.enemies.add(enemy);
    game.world.add(enemy);
    return enemy;
  }

  int bullets(SurvivalGame game) => game.world.children.query<Bullet>().length;

  testWidgets('enemies walk toward the player at their own speed', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final slime = place(game, EnemyType.slime, const Offset(500, 0));
    final bat = place(game, EnemyType.bat, const Offset(0, 600));
    await run(tester, game, 1);
    final player = game.player.position;
    expect(slime.position.distanceTo(player), closeTo(440, 2));
    expect(bat.position.distanceTo(player), closeTo(490, 3));
  });

  testWidgets('shoots only enemies in range, nearest first', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final far = place(game, EnemyType.giant, const Offset(400, 0));
    await run(tester, game, 0.5);
    expect(bullets(game), 0);

    final near = place(game, EnemyType.giant, const Offset(0, -150));
    final further = place(game, EnemyType.giant, const Offset(-200, 0));
    await run(tester, game, 0.7);
    expect(near.hp, 70);
    expect(further.hp, 80);
    expect(far.hp, 80);
  });

  testWidgets('fires every 0.8s and one bullet hits one enemy once', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, EnemyType.giant, const Offset(100, 0));
    final behind = place(game, EnemyType.giant, const Offset(110, 0));
    // Bắn ở 0; 0,8; 1,6 giây.
    await run(tester, game, 2.2);
    expect(giant.hp + behind.hp, 160 - 3 * Balance.bulletDamage);
  });

  testWidgets('a slime dies after two hits and counts as a kill', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final slime = place(game, EnemyType.slime, const Offset(180, 0));
    await run(tester, game, 1.5);
    expect(slime.isAlive, isFalse);
    expect(slime.isMounted, isFalse);
    expect(game.enemies, isNot(contains(slime)));
    expect(state().kills, 1);
  });

  testWidgets('orbs wait until the player is near, then fly to them', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    XpOrb drop(double distance) {
      final orb = XpOrb()..drop(game.player.position + Vector2(distance, 0), 2);
      game.world.add(orb);
      return orb;
    }

    final far = drop(65);
    final near = drop(55);
    await run(tester, game, 0.5);
    expect(near.isMounted, isFalse);
    expect(far.isMounted, isTrue);
    expect(state().xp, 2);
  });

  testWidgets('a kill drops xp worth the enemy', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    place(game, EnemyType.giant, const Offset(200, 0)).hp = 1;
    await run(tester, game, 0.8);
    expect(state().kills, 1);
    expect(game.world.children.query<XpOrb>().single.value, 5);
  });

  testWidgets('extra bullets fan out and all hit a close enemy', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    game.stats = PlayerStats(upgrades: const {UpgradeType.extraBullet: 2});
    final giant = place(game, EnemyType.giant, const Offset(100, 0));
    await run(tester, game, 0.5);
    expect(giant.hp, 50);
  });

  testWidgets('a touch hurts once per invulnerability window', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    place(game, EnemyType.giant, const Offset(35, 0));
    place(game, EnemyType.giant, const Offset(-35, 0));
    await run(tester, game, 0.4);
    expect(state().hp, 80);
    await run(tester, game, 0.3);
    expect(state().hp, 60);
  });

  testWidgets('hp reaching zero offers a revive that clears the area', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final enemies = [
      place(game, EnemyType.giant, const Offset(30, 0)),
      place(game, EnemyType.giant, Offset.zero),
    ];
    await run(tester, game, 2.6);
    expect(state().phase, RunPhase.reviving);
    expect(state().hp, 0);

    game.revivePlayer();
    for (final enemy in enemies) {
      expect(
        enemy.position.distanceTo(game.player.position),
        closeTo(Balance.revivePushRadius, 0.01),
      );
    }
    await run(tester, game, 1.9);
    expect(game.player.isInvulnerable, isTrue);
    await run(tester, game, 0.2);
    expect(game.player.isInvulnerable, isFalse);
  });

  testWidgets('surviving the full three minutes finishes the run', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    var most = 0;
    // Lệch nửa frame để sai số cộng dồn không rơi đúng vào mốc giây.
    game.update(frame / 2);
    for (var second = 0; second < Balance.runSeconds; second++) {
      expect(state().secondsLeft, Balance.runSeconds - second);
      expect(state().phase, RunPhase.playing);
      game.player.makeInvulnerable(2);
      await run(
        tester,
        game,
        1,
        eachFrame: () {
          if (game.enemies.length > most) most = game.enemies.length;
          final options = state().options;
          if (options.isNotEmpty) {
            game.ref.read(runProvider.notifier).chooseUpgrade(options.first);
          }
        },
      );
    }
    await run(tester, game, 0.1);
    expect(state().phase, RunPhase.finished);
    expect(state().secondsLeft, 0);
    expect(state().kills, greaterThan(50));
    expect(most, lessThanOrEqualTo(Balance.maxEnemies));
    // Pool trả lại component: số còn trên sân khớp với danh sách địch sống.
    expect(game.world.children.query<Enemy>().length, game.enemies.length);
  });

  testWidgets('starting again clears the arena and the clock', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    place(game, EnemyType.giant, const Offset(150, 0));
    await run(tester, game, 1);
    expect(game.enemies, isNotEmpty);
    game.startRun();
    expect(game.enemies, isEmpty);
    await run(tester, game, frame);
    await run(tester, game, frame);
    expect(bullets(game), 0);
    expect(game.world.children.query<Enemy>().length, game.enemies.length);
    expect(state().secondsLeft, Balance.runSeconds);
  });

  testWidgets('bullet images point along the flight, but a shuriken spins', (
    tester,
  ) async {
    for (final (skin, spins) in [(Skin.robot, false), (Skin.ninjaCat, true)]) {
      final (:game, state: _) = await pumpSurvivalGame(tester, skin: skin);
      place(game, EnemyType.giant, const Offset(0, 200));
      await run(tester, game, 0.1);
      final bullet = game.world.children.query<Bullet>().single;
      final before = bullet.imageAngle;
      if (!spins) expect(before, closeTo(pi / 2, 0.01));
      await run(tester, game, 0.1);
      expect(bullet.imageAngle, spins ? greaterThan(before) : before);
    }
  });

  testWidgets('every skin plays with the same numbers', (tester) async {
    for (final skin in Skin.values) {
      final (:game, :state) = await pumpSurvivalGame(tester, skin: skin);
      expect(game.stats, PlayerStats(), reason: skin.id);
      expect(game.player.size, Vector2.all(Balance.playerRadius * 2));
      final giant = place(game, EnemyType.giant, const Offset(150, 0));
      await run(tester, game, 0.2);
      expect(
        game.world.children.query<Bullet>().single.size,
        Vector2.all(Balance.bulletRadius * 2),
      );
      await run(tester, game, 1.2);
      expect(giant.hp, 80 - 2 * Balance.bulletDamage, reason: skin.id);
      expect(state().hp, Balance.playerHp);
    }
  });
}
