import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/tower/domain/entities/tower.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 10, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 18);
  });

  TowerController tower() => game.read(towerControllerProvider);
  int turns() => game.read(towerTurnsProvider);
  void nextDay(int days) {
    now = now.add(Duration(days: days));
    game.invalidate(todayProvider);
  }

  BattleOutcome settle({required bool isWin}) => tower().nextMission()!.settle(
    BattleReport(isWin: isWin, rounds: 1, events: const [], units: const []),
  );

  test('trận đầu không tốn lượt, sau đó thắng hay thua đều tốn', () {
    settle(isWin: false);
    expect(turns(), 3);
    settle(isWin: true);
    expect((game.read(towerProvider), turns()), (1, 2));
    settle(isWin: false);
    expect((game.read(towerProvider), turns()), (1, 1));
    final last = settle(isWin: true);
    expect(turns(), 0);
    // Hết lượt thì không mời đánh tiếp.
    expect(last.next, isNull);
    expect(last.retry, isNull);
    expect(tower().nextMission(), isNull);
    expect(tower().sweep(), isNull);
  });

  test('sang ngày thì đủ lượt lại, tầng vẫn giữ', () {
    settle(isWin: true);
    settle(isWin: true);
    expect(turns(), 2);
    nextDay(1);
    expect((game.read(towerProvider), turns()), (2, 3));
    // Bay sang múi giờ lùi một ngày thì không được thêm lượt.
    tower().sweep();
    nextDay(-1);
    expect(turns(), 2);
    // Giờ máy từng bị chỉnh tới tương lai thì không khóa người chơi.
    nextDay(400);
    tower().sweep();
    nextDay(-399);
    expect(turns(), 3);
  });

  test('thưởng qua tầng vào kho đúng một lần', () {
    final before = game.read(walletProvider);
    final mission = tower().nextMission()!;
    const win = BattleReport(isWin: true, rounds: 1, events: [], units: []);
    final reward = mission.settle(win).reward;
    expect(
      reward.toJson(),
      game.read(towerRulesProvider).rewardFor(1).toJson(),
    );
    expect(game.read(walletProvider), before + reward.resources);
    expect(mission.settle(win).reward.isEmpty, isTrue);
  });

  test('quét cho vàng theo tiến độ và nguyên liệu theo tầng', () {
    expect(tower().sweep(), isNull);
    settle(isWin: true);
    final reward = tower().sweep()!;
    expect(reward.resources[GameResource.gold], greaterThan(0));
    expect(reward.resources[GameResource.ember], greaterThan(0));
    expect(turns(), 2);
  });

  test('cứ 20 tầng có rương, tầng 300 là tầng cuối', () {
    final rules = game.read(towerRulesProvider);
    expect(rules.rewardFor(20).items[ItemKind.gearChest], 1);
    expect(rules.rewardFor(21).items, isEmpty);
    expect(TowerRules.nextChestFloor(20), 20);
    expect(TowerRules.nextChestFloor(21), 40);
    game
        .read(gameSaveProvider.notifier)
        .commit((draft) => draft.write(towerSlice, TowerRules.floors));
    expect(tower().nextMission(), isNull);
    expect(tower().sweep(), isNotNull);
  });

  test('địch của tầng mạnh hơn ải cùng số 10% máu và công', () {
    final guard = game.read(towerFloorProvider(5));
    expect(guard.members, isNotEmpty);
    expect(guard.members.every((member) => member.scale >= 1.1), isTrue);
  });

  test('mỗi tầng thứ năm có một luật, xoay vòng đủ các luật', () {
    final rules = game.read(towerRulesProvider);
    expect([for (var i = 1; i < 5; i++) ?rules.ruleOf(i)], isEmpty);
    final names = {for (var i = 5; i <= 25; i += 5) rules.ruleOf(i)!.name};
    expect(names, hasLength(5));
    expect(rules.ruleOf(30), rules.ruleOf(5));

    for (var i = 0; i < 4; i++) {
      game
          .read(gameSaveProvider.notifier)
          .commit((d) => d.write(towerSlice, i));
      expect(tower().nextMission()!.ruleText, isNull);
    }
    game.read(gameSaveProvider.notifier).commit((d) => d.write(towerSlice, 4));
    final mission = tower().nextMission()!;
    expect(mission.ruleText, rules.ruleOf(5)!.text);
    expect(mission.rules, rules.ruleOf(5)!.rules);
  });
}
