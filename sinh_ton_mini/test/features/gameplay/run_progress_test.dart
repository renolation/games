import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_type.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';
import 'package:sinh_ton_mini/features/progression/presentation/providers/progress_notifier.dart';

import '../../support/fakes.dart';

void main() {
  late ProviderContainer container;
  late RunNotifier run;
  RunState state() => container.read(runProvider);
  PlayerProgress progress() => container.read(progressProvider);

  void open([Map<String, Object> stored = const {}]) {
    container = ProviderContainer.test(
      overrides: testOverrides(stored: stored),
    );
    container
      ..listen(runProvider, (_, _) {})
      ..listen(progressProvider, (_, _) {});
    run = container.read(runProvider.notifier);
  }

  test('enough xp opens the upgrade choice and keeps the remainder', () {
    open();
    run.gainXp(4);
    expect(state().phase, RunPhase.playing);
    run.gainXp(3);
    expect(state().phase, RunPhase.choosingUpgrade);
    expect(state().level, 2);
    expect(state().xp, 2);
    expect(state().options, hasLength(3));
  });

  test('a big gain levels up one choice at a time', () {
    open();
    run.gainXp(5 + 9);
    expect(state().level, 2);
    run.chooseUpgrade(state().options.first);
    expect(state().phase, RunPhase.choosingUpgrade);
    expect(state().level, 3);
    run.chooseUpgrade(state().options.first);
    expect(state().phase, RunPhase.playing);
    expect(state().xp, 0);
  });

  test('only an offered upgrade can be chosen', () {
    open();
    run.gainXp(5);
    final hidden = UpgradeType.values.firstWhere(
      (type) => !state().options.contains(type),
    );
    run.chooseUpgrade(hidden);
    expect(state().phase, RunPhase.choosingUpgrade);
  });

  test('max hp raises the cap by 20 and heals 20', () {
    open();
    run.takeDamage(50);
    while (!state().upgrades.containsKey(UpgradeType.maxHp)) {
      run.gainXp(state().xpNeeded - state().xp);
      final options = state().options;
      run.chooseUpgrade(
        options.contains(UpgradeType.maxHp) ? UpgradeType.maxHp : options.first,
      );
    }
    expect(state().maxHp, 120);
    expect(state().hp, 70);
  });

  test('with everything full, levels rise without a choice', () {
    open();
    final total = UpgradeType.values
        .map(Balance.maxUpgradeLevel)
        .reduce((a, b) => a + b);
    for (var i = 0; i < total; i++) {
      run.gainXp(state().xpNeeded - state().xp);
      run.chooseUpgrade(state().options.first);
    }
    run.gainXp(state().xpNeeded - state().xp);
    expect(state().phase, RunPhase.playing);
    expect(state().level, total + 2);
  });

  test('permanent upgrades apply to a new run', () {
    open({'progress.hp_level': 3, 'progress.damage_level': 2});
    expect(state().hp, 130);
    expect(state().stats.damage, 14);
  });

  test('a finished run is credited once, and doubling pays the rest', () {
    open({'progress.coins': 5, 'progress.best_score': 100});
    run
      ..updateClock(80)
      ..win()
      ..win();
    expect(state().score, 500);
    expect(
      progress(),
      const PlayerProgress(
        bestScore: 500,
        coins: 15,
        completedRuns: 1,
        totalXp: 500,
      ),
    );
    run
      ..doubleCoins()
      ..doubleCoins();
    expect(progress().coins, 25);
    expect(progress().totalXp, 500);
    expect(progress().completedRuns, 1);
  });

  test('an abandoned run pays out but is not a completed run', () {
    open();
    run
      ..updateClock(80)
      ..pause()
      ..abandon();
    expect(progress().coins, 10);
    expect(progress().completedRuns, 0);
  });
}
