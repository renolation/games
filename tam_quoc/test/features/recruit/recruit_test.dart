import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/random/game_random.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/recruit/domain/entities/recruit_state.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 1, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(isNewcomer: true),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
  });

  void setOrders(int count) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.write(
          walletSlice,
          ResourceBag({GameResource.recruitOrder: count}),
        ),
      );

  test('tỉ lệ thật khớp tỉ lệ công bố trên 100.000 lượt', () {
    final recruiter = game.read(recruiterProvider);
    final heroes = game.read(heroesProvider);
    final random = GameRandom(11);
    final counts = <Rarity, int>{};
    const draws = 100000;
    for (var i = 0; i < draws; i++) {
      // Không cộng dồn lượt, để đo riêng tỉ lệ gốc.
      final id = recruiter
          .draw(const RecruitState(total: 1), 1, random)
          .heroes
          .single;
      counts.update(heroes[id]!.rarity, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final MapEntry(:key, :value)
        in game.read(recruitRulesProvider).rates.entries) {
      expect(counts[key]! / draws * 100, closeTo(value, 0.5), reason: '$key');
    }
  });

  test('không bao giờ quá 50 lượt mà thiếu SSR, rút 10 luôn có R trở lên', () {
    final recruiter = game.read(recruiterProvider);
    final heroes = game.read(heroesProvider);
    final random = GameRandom(3);
    var state = const RecruitState();
    var dry = 0;
    for (var batch = 0; batch < 3000; batch++) {
      final result = recruiter.draw(state, 10, random);
      state = result.state;
      final rarities = [for (final id in result.heroes) heroes[id]!.rarity];
      expect(rarities.any((rarity) => rarity != Rarity.n), isTrue);
      for (final rarity in rarities) {
        dry = rarity == Rarity.ssr ? 0 : dry + 1;
        expect(dry, lessThan(50));
      }
    }
  });

  test('tâm điểm: khoảng nửa SSR đúng tướng, trượt thì lần sau chắc trúng', () {
    final recruiter = game.read(recruiterProvider);
    final heroes = game.read(heroesProvider);
    final random = GameRandom(5);
    var state = const RecruitState();
    var hits = 0;
    var total = 0;
    var missedLast = false;
    for (var i = 0; i < 40000; i++) {
      final result = recruiter.draw(state, 1, random, focus: 'chu_du');
      state = result.state;
      final id = result.heroes.single;
      if (heroes[id]!.rarity != Rarity.ssr) continue;
      total++;
      if (id == 'chu_du') hits++;
      if (missedLast) expect(id, 'chu_du');
      missedLast = id != 'chu_du';
    }
    // Trượt 50%, rồi chắc trúng: trung bình 2 trên 3 SSR là tướng tâm điểm.
    expect(hits / total, closeTo(2 / 3, 0.05));
  });

  test('lượt đầu gặp Trương Phi, lượt mười đầu có Triệu Vân và Quách Gia', () {
    final controller = game.read(recruitControllerProvider);
    expect(controller.draw(RecruitStand.premium, 1)!.heroes, ['truong_phi']);
    setOrders(10);
    expect(
      controller.draw(RecruitStand.premium, 10)!.heroes,
      containsAll(['trieu_van', 'quach_gia']),
    );
    expect(game.read(walletProvider).isEmpty, isTrue);
    expect(game.read(rosterProvider).owns('trieu_van'), isTrue);
  });

  test('mỗi ngày một lượt miễn phí; hết lượt và hết lệnh thì không rút', () {
    final controller = game.read(recruitControllerProvider);
    expect(controller.draw(RecruitStand.premium, 1), isNotNull);
    expect(controller.draw(RecruitStand.premium, 1), isNull);
    expect(game.read(recruitProvider).total, 1);
    now = DateTime(2027, 1, 2);
    game.invalidate(todayProvider);
    expect(game.read(hasFreeDrawProvider), isTrue);
    // Chỉnh giờ máy lùi lại thì không được thêm lượt.
    expect(controller.draw(RecruitStand.premium, 1), isNotNull);
    now = DateTime(2027);
    game.invalidate(todayProvider);
    expect(game.read(hasFreeDrawProvider), isFalse);
  });

  test('đủ 100 lượt thì nhận quà mốc đúng một lần', () {
    final controller = game.read(recruitControllerProvider);
    setOrders(100);
    expect(controller.claimMilestone(), isFalse);
    for (var i = 0; i < 10; i++) {
      controller.draw(RecruitStand.premium, 10);
    }
    expect(controller.claimMilestone(), isTrue);
    expect(controller.claimMilestone(), isFalse);
  });

  test('thiếu lệnh thì đổi ngọc cho đủ, chỉ khi người chơi đồng ý', () {
    final controller = game.read(recruitControllerProvider);
    void setWallet(int orders, int jade) => game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.write(
            walletSlice,
            ResourceBag({
              GameResource.recruitOrder: orders,
              GameResource.jade: jade,
            }),
          ),
        );
    const stand = RecruitStand.premium;
    setWallet(4, 1130);
    expect(controller.exchangeFor(stand, 10), (orders: 6, jade: 900));
    expect(controller.draw(stand, 10), isNull);
    expect(controller.draw(stand, 10, usesJade: true)!.heroes, hasLength(10));
    expect(game.read(walletProvider)[GameResource.jade], 230);
    expect(game.read(walletProvider)[GameResource.recruitOrder], 0);
    // Thiếu một ngọc cũng không đổi, và không mất gì.
    setWallet(4, 899);
    expect(controller.exchangeFor(stand, 10), isNull);
    expect(controller.draw(stand, 10, usesJade: true), isNull);
    expect(game.read(walletProvider)[GameResource.jade], 899);
    // Đủ lệnh hay còn lượt miễn phí thì không hỏi đổi.
    setWallet(10, 5000);
    expect(controller.exchangeFor(stand, 10), isNull);
    setWallet(0, 5000);
    expect(controller.exchangeFor(stand, 1), isNull);
  });
}
