import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_buff.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_node.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_rules.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_run.dart';
import 'package:tam_quoc/features/pass/domain/services/pass_map.dart';
import 'package:tam_quoc/features/pass/pass_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 11, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 30);
  });

  PassController pass() => game.read(passControllerProvider);
  PassRun run() => game.read(passRunProvider)!;
  int merit() => game.read(walletProvider)[GameResource.merit];
  void later(int days) {
    now = now.add(Duration(days: days));
    game.invalidate(todayProvider);
  }

  void change(PassRun Function(PassRun run) next) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(passSlice, (log) => log.withRun(next(run()))),
      );

  void setMerit(int amount) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) =>
            draft.write(walletSlice, ResourceBag({GameResource.merit: amount})),
      );

  /// Đánh một trận với đội địch yếu tới mức chắc thắng, hoặc ngược lại.
  BattleOutcome fight(int index, {required bool wins}) {
    final mission = pass().mission(index)!;
    final weak = wins ? mission.enemy.members : mission.ally.members;
    final report = BattleEngine.run(
      allies: wins ? mission.ally.members : [mission.ally.members.last],
      enemies: wins ? [weak.first] : mission.enemy.members,
      seed: mission.seed!,
      rules: mission.rules,
    );
    expect(report.isWin, wins);
    return mission.settle(report);
  }

  test('bản đồ: 6 tầng, chặng nào cũng tới trùm, trước trùm được nghỉ', () {
    for (var seed = 0; seed < 300; seed++) {
      final map = PassMap.build(seed * 7919, seed % 3);
      expect(map, hasLength(PassRules.layers));
      expect(map.first.single.kind, NodeKind.battle);
      expect(map.last.single.kind, NodeKind.boss);
      expect(
        {for (final node in map[4]) node.kind},
        {NodeKind.rest, NodeKind.merchant},
      );
      for (var layer = 0; layer < map.length - 1; layer++) {
        final reached = <int>{};
        for (final node in map[layer]) {
          expect(node.next, isNotEmpty);
          reached.addAll(node.next);
        }
        // Không có chặng nào đứng riêng ngoài đường.
        expect(reached, {for (var i = 0; i < map[layer + 1].length; i++) i});
      }
    }
  });

  test('dữ liệu: 30 bùa có đủ ba cấp, trùm và người gặp có thật', () {
    final rules = game.read(passRulesProvider);
    final heroes = game.read(heroesProvider);
    expect(rules.buffs, hasLength(30));
    for (final buff in rules.buffs.values) {
      expect(buff.sides, hasLength(PassBuff.maxLevel), reason: buff.id);
      expect({for (var i = 1; i <= 3; i++) buff.textAt(i)}, hasLength(3));
    }
    for (final tier in BuffTier.values) {
      expect(
        rules.buffs.values.where((it) => it.tier == tier).length,
        greaterThanOrEqualTo(3),
      );
    }
    for (final stage in rules.stages) {
      expect(heroes, contains(stage.bossId));
    }
    for (final event in rules.events) {
      expect(heroes, contains(event.heroId));
      expect(event.options, hasLength(2));
      // Luôn có một lối đi được khi trắng tay.
      expect(event.options.any((it) => it.effect.merit >= 0), isTrue);
    }
    final jade = rules.stages.fold(
      0,
      (sum, it) => sum + it.gift.resources[GameResource.jade],
    );
    expect(jade, lessThanOrEqualTo(80));
  });

  test('thắng: giữ máu, được quân công, ba bùa khác nhau để chọn', () {
    pass().start();
    final outcome = fight(0, wins: true);
    expect(outcome.reportRoute, AppRoutes.passBuff);
    expect(merit(), game.read(passRulesProvider).stages.first.merit);
    expect(run().steps, 1);
    expect(run().offer.toSet(), hasLength(3));
    final before = run().offer;
    pass().reroll();
    expect(run().offer, isNot(before));
    expect(run().rerolls, 0);
    final second = run().offer;
    pass().reroll();
    expect(run().offer, second);
    pass().takeBuff(second.first);
    expect(run().buffs, {second.first: 1});
    expect(run().offer, isEmpty);
  });

  test('tướng gục thì nghỉ, thua hết người mới hết chuyến', () {
    pass().start();
    final troops = game.read(passTroopsProvider);
    // Đội có một tướng mượn chưa từng có.
    expect(troops, hasLength(game.read(rosterHeroesProvider).length + 1));
    final outcome = fight(0, wins: false);
    expect(outcome.reportRoute, isNull);
    expect(run().isOver, isFalse);
    expect(run().steps, 0);
    final fallen = run().fallen.single;
    expect(
      game
          .read(squadProvider(LineupKind.pass))
          .heroes
          .values
          .map((it) => it.id),
      isNot(contains(fallen)),
    );
    change(
      (run) => run.copyWith(
        health: {
          for (final hero in troops)
            hero.id: hero.id == troops.first.id ? 0.01 : 0,
        },
      ),
    );
    game
        .read(lineupControllerProvider)
        .save(LineupKind.pass, const Lineup().fill([troops.first.profile]));
    expect(fight(0, wins: false).reportRoute, AppRoutes.passEnd);
    expect(run().isOver, isTrue);
    expect(game.read(hasPassNewsProvider), isFalse);
  });

  test('máu trong chuyến không ảnh hưởng đội Chinh Chiến', () {
    pass().start();
    final before = game.read(squadProvider(LineupKind.campaign)).heroes;
    change(
      (run) => run.copyWith(
        health: {for (final it in game.read(passTroopsProvider)) it.id: 0},
      ),
    );
    expect(game.read(squadProvider(LineupKind.campaign)).heroes, before);
    expect(game.read(squadProvider(LineupKind.pass)).isEmpty, isTrue);
    expect(pass().mission(0), isNull);
  });

  test('trạm nghỉ: hồi người còn đứng, hoặc gọi một người dậy', () {
    pass().start();
    final ids = [for (final it in game.read(passTroopsProvider)) it.id];
    change((run) => run.copyWith(health: {ids[0]: 0, ids[1]: 0.3}));
    final hurt = run();
    pass().rest(0);
    expect(run().healthOf(ids[0]), 0);
    expect(run().healthOf(ids[1]), closeTo(0.7, 1e-9));
    change((_) => hurt);
    pass().rest(0, reviveId: ids[0]);
    expect(run().healthOf(ids[0]), 0.5);
    expect(run().healthOf(ids[1]), 0.3);
  });

  test('thương nhân: thiếu quân công thì thôi, mỗi món mua một lần', () {
    pass().start();
    final goods = game.read(passRulesProvider).merchant;
    setMerit(0);
    expect(pass().buyGood(0, 0), isFalse);
    setMerit(1000);
    final revive = goods.indexWhere((it) => it.effect.revive > 0);
    for (var good = 0; good < goods.length; good++) {
      if (good == revive) continue;
      expect(pass().buyGood(0, good), isTrue);
      expect(pass().buyGood(0, good), isFalse);
    }
    expect(run().steps, 0);
    pass().leave(0);
    expect(run().bought, isEmpty);
  });

  test('qua hết ba quan: đủ quà, chuyến kết thúc, hai ngày sau có lại', () {
    final jade = game.read(walletProvider)[GameResource.jade];
    pass().start();
    final seed = run().seed;
    while (!run().isOver) {
      pass().leave(game.read(passChoicesProvider).first);
    }
    expect(run().steps, game.read(passRulesProvider).totalSteps);
    expect(merit(), 420);
    expect(game.read(walletProvider)[GameResource.jade], jade + 80);
    pass().start();
    expect(run().seed, seed);
    final period = game.read(passRulesProvider);
    final today = game.read(todayProvider);
    later(period.nextPeriodOf(today).daysSince(today));
    expect(game.read(passRunProvider), isNull);
    expect(game.read(passLogProvider).best, 18);
    pass().start();
    expect(run().previousBest, 18);
    // Lùi giờ về kỳ trước không cho thêm chuyến.
    later(-1);
    expect(game.read(passRunProvider), isNotNull);
  });

  test('đổi quân công: đúng số lượt mỗi tuần, sang tuần có lại', () {
    setMerit(100000);
    final offer = game.read(passRulesProvider).shop.first;
    for (var i = 0; i < offer.limit; i++) {
      expect(pass().buyOffer(offer), isTrue);
    }
    expect(pass().buyOffer(offer), isFalse);
    later(7);
    expect(pass().buyOffer(offer), isTrue);
    setMerit(0);
    expect(pass().buyOffer(offer), isFalse);
  });

  test('lưu rồi đọc lại vẫn y nguyên chuyến đang đi', () {
    pass().start();
    fight(0, wins: true);
    final hurt = run().guestId;
    change((run) => run.copyWith(health: {hurt: 0.25}, bought: {1}));
    final json = passSlice.encode(game.read(passLogProvider));
    final back = passSlice.decode(json);
    expect(passSlice.encode(back), json);
    expect(back.run!.healthOf(hurt), 0.25);
    expect(back.run!.offer, run().offer);
  });
}
