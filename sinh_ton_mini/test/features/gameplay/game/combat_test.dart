import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/anim_spec.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/bullet.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/gem.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  const run = runGame;

  Enemy place(SurvivalGame game, EnemyType type, Offset fromPlayer) {
    final enemy = Enemy()
      ..spawn(
        type,
        game.player.position.toOffset() + fromPlayer,
        wave: const Wave(1),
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
    expect(near.hp, 68);
    expect(further.hp, 80);
    expect(far.hp, 80);
  });

  testWidgets('fires every second and one bullet hits one enemy once', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, EnemyType.giant, const Offset(100, 0));
    final behind = place(game, EnemyType.giant, const Offset(110, 0));
    // Bắn ở giây 0, 1 và 2.
    await run(tester, game, 2.5);
    expect(giant.hp + behind.hp, 160 - 3 * 12);
  });

  testWidgets('a slime dies after two hits and drops its gem', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final slime = place(game, EnemyType.slime, const Offset(180, 0));
    await run(tester, game, 1.5);
    expect(slime.isAlive, isFalse);
    expect(game.enemies, isNot(contains(slime)));
    expect(state().kills, 1);
    expect(game.gems.single.value, slime.stats.gems);
    // Quái chết chơi nốt cú nén/giãn (chỉ hình) rồi mới rời sân.
    await run(tester, game, AnimSpec.deathDuration + 0.1);
    expect(slime.isMounted, isFalse);
  });

  testWidgets('gems wait until the player is near, then fly to them', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    game
      ..dropGem(game.player.position + Vector2(75, 0), 2)
      ..dropGem(game.player.position + Vector2(65, 0), 2);
    final [far, near] = game.gems.toList();
    await run(tester, game, 0.5);
    expect(near.isMounted, isFalse);
    expect(far.isMounted, isTrue);
    expect(state().wallet.gems, 2);
    expect(state().wallet.xp, 2);
  });

  testWidgets('a touch hurts once per invulnerability window', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    place(game, EnemyType.giant, const Offset(35, 0));
    place(game, EnemyType.giant, const Offset(-35, 0));
    await run(tester, game, 0.4);
    expect(state().hp, 90);
    await run(tester, game, 0.3);
    expect(state().hp, 70);
  });

  testWidgets('enemies walk 8 percent slower against the penguin', (
    tester,
  ) async {
    Future<double> walked(Map<String, Object> stored) async {
      final (:game, state: _) = await pumpSurvivalGame(tester, stored: stored);
      final slime = place(game, EnemyType.slime, const Offset(200, 0));
      final from = slime.position.x;
      slime.update(1);
      return from - slime.position.x;
    }

    final normal = await walked(const {});
    final slowed = await walked(const {
      'progress.total_xp': 1000000,
      'progress.skin': 7,
    });
    expect(normal, closeTo(Balance.enemies[EnemyType.slime]!.speed, 0.01));
    expect(slowed / normal, closeTo(0.92, 0.001));
  });

  testWidgets('hp reaching zero offers a revive that clears the area', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final enemies = [
      place(game, EnemyType.giant, const Offset(30, 0)),
      place(game, EnemyType.giant, Offset.zero),
    ];
    await run(tester, game, 3.1);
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

  testWidgets('a wave ends on time and leftover gems vanish', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final seconds = Balance.waveSeconds.first;
    // Lệch nửa frame để sai số cộng dồn không rơi đúng vào mốc giây.
    game.update(frame / 2);
    // Ngọc ở xa, ngoài tầm hút, nên không bị nhặt khi đang chơi.
    game.dropGem(game.player.position + Vector2(700, 0), 1);
    for (var second = 0; second < seconds - 1; second++) {
      expect(state().secondsLeft, seconds - second);
      game.player.makeInvulnerable(2);
      await run(tester, game, 1);
    }
    // Còn khoảng một giây: ngọc ở xa vẫn nằm trên sân, đợt vẫn đang chơi.
    expect(game.gems, isNotEmpty);
    expect(state().phase, RunPhase.playing);

    game.player.makeInvulnerable(2);
    await run(tester, game, 1 + frame * 2);
    // Hết đợt: dọn quái, đạn và ngọc; ngọc còn lại biến mất, không bay về.
    expect(game.enemies, isEmpty);
    expect(game.enemyFire.projectiles, isEmpty);
    expect(game.gems, isEmpty);
    expect(state().phase, isNot(RunPhase.playing));
  });

  testWidgets('a busy late wave keeps every cap', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    game.ref.read(runProvider.notifier)
      ..debugClearWave(8)
      ..continueAfterClear();
    while (state().phase == RunPhase.levelUp) {
      final card = state().cards.first;
      game.ref.read(runProvider.notifier).chooseUpgrade(card);
    }
    game.ref.read(runProvider.notifier).leaveShop();
    game.startWave();
    var most = 0;
    await run(
      tester,
      game,
      45,
      eachFrame: () {
        game.player.makeInvulnerable(1);
        most = max(most, game.enemies.length);
        expect(game.bullets.length, lessThanOrEqualTo(120));
        expect(game.enemyFire.projectiles.length, lessThanOrEqualTo(12));
      },
    );
    expect(most, greaterThan(30));
    expect(most, lessThanOrEqualTo(Balance.maxEnemies));
    // Pool trả lại component: số còn trên sân khớp với danh sách.
    expect(game.world.children.query<Enemy>().length, game.enemies.length);
    expect(game.world.children.query<Gem>().length, game.gems.length);
  });

  testWidgets('starting again clears the arena and the clock', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    place(game, EnemyType.giant, const Offset(150, 0));
    await run(tester, game, 1);
    expect(game.enemies, isNotEmpty);
    game.startWave();
    expect(game.enemies, isEmpty);
    expect(game.bullets, isEmpty);
    // Viên vừa bắn ở frame trước chưa kịp gắn vào sân vẫn phải biến mất.
    await run(tester, game, frame * 3);
    expect(bullets(game), game.bullets.length);
    expect(game.world.children.query<Enemy>().length, game.enemies.length);
    expect(state().secondsLeft, Balance.waveSeconds.first);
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
      // Súng nằm lệch bên hông nên đạn bay chếch một chút.
      if (!spins) expect(before, closeTo(pi / 2, 0.25));
      await run(tester, game, 0.1);
      expect(bullet.imageAngle, spins ? greaterThan(before) : before);
    }
  });
}
