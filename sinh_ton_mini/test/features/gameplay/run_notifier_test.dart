import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_type.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/progression_di.dart';

import '../../support/fakes.dart';

void main() {
  late ProviderContainer container;
  late RunNotifier run;
  RunState state() => container.read(runProvider);

  setUp(() {
    container = ProviderContainer.test(overrides: testOverrides());
    // Giữ provider autoDispose sống suốt test.
    container.listen(runProvider, (_, _) {});
    run = container.read(runProvider.notifier);
  });

  test('pause and resume keep the run unchanged', () {
    final before = state();
    run.pause();
    expect(state().phase, RunPhase.paused);
    run.resume();
    expect(state(), before);
  });

  test('transitions from the wrong phase are ignored', () {
    final before = state();
    run
      ..resume()
      ..abandon()
      ..revive()
      ..declineRevive()
      ..chooseUpgrade(UpgradeType.damage)
      ..rerollUpgrades()
      ..doubleCoins();
    expect(state(), before);

    run
      ..pause()
      ..gainXp(5)
      ..die()
      ..win();
    expect(state().phase, RunPhase.paused);
  });

  test('abandoning a paused run shows the result', () {
    run
      ..pause()
      ..abandon();
    expect(state().phase, RunPhase.finished);
  });

  test('abandoning still earns player xp', () {
    run
      ..updateClock(80)
      ..pause()
      ..abandon();
    final progress = container.read(progressRepositoryProvider).current;
    expect(progress.totalXp, 500);
    expect(progress.playerLevel.level, 2);
    expect(progress.completedRuns, 0);
  });

  test('reroll works once per run, not once per level', () {
    run.gainXp(5);
    final first = state().options;
    run.rerollUpgrades();
    final second = state().options;
    expect(second, isNot(first));
    run
      ..rerollUpgrades()
      ..chooseUpgrade(second.first)
      ..gainXp(9);
    final third = state().options;
    run.rerollUpgrades();
    expect(state().options, third);
  });

  test('revive restores half hp once; the next death ends the run', () {
    run.die();
    expect(state().phase, RunPhase.reviving);
    run.revive();
    expect(state().phase, RunPhase.playing);
    expect(state().hp, state().maxHp ~/ 2);
    run.die();
    expect(state().phase, RunPhase.finished);
  });

  test('damage lowers hp and reaching zero ends the life', () {
    run.takeDamage(30);
    expect(state().hp, 70);
    run.takeDamage(70);
    expect(state().hp, 0);
    expect(state().phase, RunPhase.reviving);
  });

  test('damage, kills and clock are ignored unless playing', () {
    run.pause();
    final paused = state();
    run
      ..takeDamage(10)
      ..addKill()
      ..updateClock(5);
    expect(state(), paused);
  });

  test('the clock ends the run exactly at zero', () {
    run.updateClock(1);
    expect(state().phase, RunPhase.playing);
    run.updateClock(0);
    expect(state().phase, RunPhase.finished);
    expect(state().secondsSurvived, 180);
  });

  test('score and coins follow kills and time; coins double only once', () {
    for (var i = 0; i < 38; i++) {
      run.addKill();
    }
    run
      ..updateClock(50)
      ..win();
    expect(state().score, 38 * 10 + 130 * 5);
    expect(state().coins, 20);
    run
      ..doubleCoins()
      ..doubleCoins();
    expect(state().coins, 40);
    final progress = container.read(progressRepositoryProvider).current;
    expect(progress.coins, 40);
    // Video x2 không nhân XP người chơi.
    expect(progress.totalXp, 1030);
  });

  test('restart clears once-per-run rewards', () {
    run
      ..die()
      ..revive()
      ..win()
      ..doubleCoins()
      ..restart();
    expect(state().phase, RunPhase.playing);
    expect(state().reviveUsed, isFalse);
    expect(state().coinsDoubled, isFalse);
  });
}
