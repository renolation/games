import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/anim_spec.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/boss.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/slam_warning.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  Future<TestRun> enterBossWave(
    WidgetTester tester, {
    Map<String, Object> stored = const {},
  }) async {
    final run = await pumpSurvivalGame(tester, stored: stored);
    run.game.ref.read(runProvider.notifier)
      ..debugClearWave(9)
      ..continueAfterClear()
      ..leaveShop();
    run.game.startWave();
    expect(run.state().wave, 10);
    return run;
  }

  /// Bỏ qua những gì không liên quan: người chơi không mất máu, trùm không mất
  /// máu vì súng.
  void keepAlive(TestRun run) {
    run.game.player.makeInvulnerable(1);
    run.game.boss!.hp = Balance.boss.hp;
  }

  /// Trùm rơi xuống đáp rồi mới ra đòn và bị đánh; chờ qua pha rơi.
  Future<void> landBoss(WidgetTester tester, TestRun run) => runGame(
    tester,
    run.game,
    AnimSpec.bossDropTime + 0.1,
    eachFrame: () => keepAlive(run),
  );

  testWidgets('the boss appears with full hp only in the last wave', (
    tester,
  ) async {
    final first = await pumpSurvivalGame(tester);
    expect(first.game.boss, isNull);
    final run = await enterBossWave(tester);
    final (:game, :state) = run;
    expect(game.boss!.hp, 4500);
    expect(state().bossHp, 4500);
    expect(state().secondsLeft, 60);
    // Đang rơi thì chưa bị đánh; đáp xong mới trừ máu.
    await landBoss(tester, run);
    game.hitEnemy(game.boss!, 100);
    expect(state().bossHp, 4400);
  });

  testWidgets('killing the boss wins at once', (tester) async {
    final (:game, :state) = await enterBossWave(tester);
    await runGame(tester, game, 1);
    game.hitEnemy(game.boss!, 99999);
    expect(state().bossHp, 0);
    await runGame(tester, game, 0.1);
    expect(state().ending, RunEnding.won);
    expect(state().phase, RunPhase.finished);
  });

  testWidgets('time running out with the boss alive loses without a revive', (
    tester,
  ) async {
    final run = await enterBossWave(tester);
    await runGame(tester, run.game, 59.5, eachFrame: () => keepAlive(run));
    expect(run.state().phase, RunPhase.playing);
    await runGame(
      tester,
      run.game,
      1,
      eachFrame: () {
        if (run.state().phase == RunPhase.playing) keepAlive(run);
      },
    );
    expect(run.state().phase, RunPhase.finished);
    expect(run.state().ending, RunEnding.timeUp);
  });

  testWidgets('shoots 8 ways every 3 seconds and stays under the limit', (
    tester,
  ) async {
    final run = await enterBossWave(tester);
    final fire = run.game.bossFire;
    // Nhịp bắn tính từ lúc đáp, nên cộng thêm thời gian rơi.
    await runGame(
      tester,
      run.game,
      AnimSpec.bossDropTime + 2.9,
      eachFrame: () => keepAlive(run),
    );
    expect(fire.projectiles, isEmpty);
    await runGame(tester, run.game, 0.2, eachFrame: () => keepAlive(run));
    expect(fire.projectiles, hasLength(8));
    expect(fire.projectiles.first.damage, 12);
    var most = 0;
    await runGame(
      tester,
      run.game,
      12,
      eachFrame: () {
        keepAlive(run);
        if (fire.projectiles.length > most) most = fire.projectiles.length;
      },
    );
    expect(most, lessThanOrEqualTo(Balance.maxBossProjectiles));
  });

  testWidgets('the slam lands on the warned spot and can be dodged', (
    tester,
  ) async {
    final run = await enterBossWave(tester);
    final game = run.game;
    await runGame(
      tester,
      game,
      AnimSpec.bossDropTime + 6.1,
      eachFrame: () => keepAlive(run),
    );
    expect(game.world.children.query<SlamWarning>(), hasLength(1));
    final target = game.player.position.clone();
    game.player.position.add(Vector2(400, 0));
    await runGame(tester, game, 1, eachFrame: () => keepAlive(run));
    expect(game.world.children.query<SlamWarning>(), isEmpty);
    expect(game.boss!.position.distanceTo(target), lessThan(5));
  });

  testWidgets('the slam costs 30 hp inside the ring, none outside', (
    tester,
  ) async {
    final (:game, :state) = await enterBossWave(tester);
    final hp = state().hp;
    final center = game.player.position.clone();
    game.slamPlayer(center + Vector2(84, 0));
    expect(state().hp, hp);
    game.slamPlayer(center + Vector2(83, 0));
    expect(state().hp, hp - 30);
    game.slamPlayer(center);
    expect(state().hp, hp - 30);
  });

  testWidgets('a revive changes neither the clock nor the boss hp', (
    tester,
  ) async {
    final run = await enterBossWave(tester);
    final (:game, :state) = run;
    await runGame(tester, game, 5.5, eachFrame: () => keepAlive(run));
    game.hitEnemy(game.boss!, 500);
    game.ref.read(runProvider.notifier)
      ..die()
      ..revive();
    game.revivePlayer();
    expect(state().bossHp, 4000);
    expect(game.boss!.hp, 4000);
    expect(state().secondsLeft, 55);
    expect(game.bossFire.projectiles, isEmpty);
  });

  testWidgets('a revive during the slam warning keeps the boss away', (
    tester,
  ) async {
    final run = await enterBossWave(tester);
    final (:game, :state) = run;
    await runGame(
      tester,
      game,
      AnimSpec.bossDropTime + 6.5,
      eachFrame: () => keepAlive(run),
    );
    expect(game.world.children.query<SlamWarning>(), hasLength(1));
    game.ref.read(runProvider.notifier)
      ..die()
      ..revive();
    game.revivePlayer();
    final hp = state().hp;
    await runGame(tester, game, 1);
    expect(game.world.children.query<SlamWarning>(), isEmpty);
    expect(
      game.boss!.position.distanceTo(game.player.position),
      greaterThanOrEqualTo(Balance.revivePushRadius - Balance.boss.speed * 1.1),
    );
    expect(state().hp, hp);
  });

  testWidgets('the boss is neither knocked back nor slowed', (tester) async {
    final run = await enterBossWave(
      tester,
      stored: const {'progress.total_xp': 1000000, 'progress.skin': 7},
    );
    final game = run.game;
    // Trùm chỉ đi lại sau khi đã đáp đất.
    await landBoss(tester, run);
    final boss = game.boss!;
    final from = boss.position.clone();
    boss.knockBack(game.player.position);
    boss.update(1);
    expect(from.distanceTo(boss.position), closeTo(Balance.boss.speed, 0.01));
    expect(boss.position.y, greaterThan(from.y));
    expect(boss, isA<Boss>());
  });
}
