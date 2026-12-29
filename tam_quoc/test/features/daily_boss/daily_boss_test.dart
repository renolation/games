import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/daily_boss/daily_boss_di.dart';
import 'package:tam_quoc/features/daily_boss/domain/entities/daily_boss.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    // Thứ Hai.
    now = DateTime(2027, 1, 11, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 15);
  });

  DailyBossController boss() => game.read(dailyBossControllerProvider);
  void nextDay(int days) {
    now = now.add(Duration(days: days));
    game.invalidate(todayProvider);
  }

  DailyBossResult play(BattleMission mission, {int seed = 1}) {
    final outcome = mission.settle(
      BattleEngine.run(
        allies: mission.ally.members,
        enemies: mission.enemy.members,
        seed: seed,
        rules: mission.rules,
      ),
    );
    return outcome.reportArgument! as DailyBossResult;
  }

  test('mỗi thứ một trùm, đủ bảy trùm có thật', () {
    final rules = game.read(dailyBossRulesProvider);
    expect(rules.bosses, hasLength(7));
    expect(rules.tiers, hasLength(10));
    final heroes = game.read(heroesProvider);
    for (final it in rules.bosses) {
      expect(heroes, contains(it.heroId));
    }
    expect(game.read(bossWeekdayProvider), 0);
    nextDay(6);
    expect(game.read(bossWeekdayProvider), 6);
  });

  test('quà cả ngày không quá 60 ngọc', () {
    final jade = game
        .read(dailyBossRulesProvider)
        .tiers
        .fold(
          0,
          (sum, it) => sum + it.bounty.fixed.resources[GameResource.jade],
        );
    expect(jade, lessThanOrEqualTo(60));
  });

  test('ba lượt tính điểm, mỗi mốc nhận quà một lần trong ngày', () {
    final jade = game.read(walletProvider)[GameResource.jade];
    final first = play(boss().scoredMission()!);
    expect(first.damage, greaterThan(0));
    expect(first.tier, greaterThan(0));
    expect(first.isRecord, isTrue);
    expect(
      game.read(walletProvider)[GameResource.jade],
      jade + first.reward.resources[GameResource.jade],
    );
    final second = play(boss().scoredMission()!);
    expect(second.tierBefore, first.tier);
    // Cùng hạt giống nên cùng điểm: không có mốc mới, không có quà.
    expect(second.reward.isEmpty, isTrue);
    expect(second.isRecord, isFalse);
    play(boss().scoredMission()!, seed: 9);
    expect(boss().scoredMission(), isNull);
    expect(game.read(hasBossNewsProvider), isFalse);
  });

  test('đánh nháp không mất lượt, không có quà, không ghi kỷ lục', () {
    final before = game.read(walletProvider);
    for (var day = 0; day < 7; day++) {
      final result = play(boss().practiceMission(day));
      expect(result.isPractice, isTrue);
      expect(result.reward.isEmpty, isTrue);
    }
    expect(game.read(walletProvider), before);
    expect(game.read(bossDayProvider), (turns: 3, best: 0, tier: 0));
    expect(game.read(dailyBossLogProvider).records, isEmpty);
  });

  test('sang ngày đủ lượt lại, kỷ lục còn; chỉnh giờ lùi không thêm lượt', () {
    final best = play(boss().scoredMission()!).damage;
    nextDay(1);
    expect(game.read(bossDayProvider), (turns: 3, best: 0, tier: 0));
    expect(game.read(dailyBossLogProvider).records['dong_trac'], best);
    play(boss().scoredMission()!);
    nextDay(-1);
    expect(game.read(bossDayProvider).turns, 2);
  });

  test('chưa xếp đội Thí Luyện thì dùng đội Chinh Chiến; xếp rồi thì tách', () {
    final lineups = game.read(lineupsProvider);
    final campaign = lineups.of(LineupKind.campaign);
    expect(lineups.of(LineupKind.trial), same(campaign));
    final other = campaign.remove(campaign.slots.values.first);
    game.read(lineupControllerProvider).save(LineupKind.trial, other);
    expect(game.read(lineupsProvider).of(LineupKind.trial).slots, other.slots);
    expect(
      game.read(lineupsProvider).of(LineupKind.campaign).slots,
      campaign.slots,
    );
  });

  test('người mở màn vào trận đủ nộ; rời đội thì tự chọn người khác', () {
    final lineup = game.read(lineupsProvider).of(LineupKind.trial);
    final chosen = lineup.slots.values.last;
    boss().chooseOpener(chosen);
    expect(game.read(bossOpenerProvider)!.id, chosen);
    final mission = boss().practiceMission(0);
    expect(mission.rules.ally.openerSlot, lineup.slotOf(chosen));
    game
        .read(lineupControllerProvider)
        .save(LineupKind.trial, lineup.remove(chosen));
    expect(game.read(bossOpenerProvider)!.id, isNot(chosen));
  });
}
