import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_state.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_card.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/shop.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/gameplay/gameplay_di.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/resume_request_provider.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/providers/run_notifier.dart';
import 'package:sinh_ton_mini/features/progression/progression_di.dart';
import 'package:sinh_ton_mini/features/dailies/dailies_di.dart';
import 'package:sinh_ton_mini/features/dailies/domain/entities/dailies_state.dart';
import 'package:sinh_ton_mini/features/dailies/domain/repositories/dailies_repository.dart';
import 'package:sinh_ton_mini/features/dailies/domain/run_report.dart';

import '../../support/fakes.dart';

/// Chỉ giữ lại [RunReport] cuối cùng để kiểm nhiệm vụ ngày đếm đúng.
class _CapturingDailies implements DailiesRepository {
  RunReport? last;

  @override
  DailiesState get current => const DailiesState(day: 0, quests: []);

  @override
  Stream<DailiesState> get changes => const Stream.empty();

  @override
  void recordRun(RunReport report) => last = report;

  @override
  int claimQuest(int index) => 0;

  @override
  int claimChest({required bool withVideo}) => 0;
}

/// Qua màn rồi đi tiếp tới Lên cấp hoặc Cửa hàng, bỏ qua màn "Qua màn" trung
/// gian mà hầu hết test không quan tâm.
extension on RunNotifier {
  void clearWaveAndContinue() {
    clearWave();
    continueAfterClear();
  }
}

void main() {
  late ProviderContainer container;
  late RunNotifier run;
  RunState state() => container.read(runProvider);

  void open([Map<String, Object> stored = const {}]) {
    container = ProviderContainer.test(
      overrides: testOverrides(stored: stored),
    );
    // Giữ provider autoDispose sống suốt test.
    container.listen(runProvider, (_, _) {});
    run = container.read(runProvider.notifier);
  }

  setUp(open);

  test('a run starts at wave 1 with one weapon and full hp', () {
    expect(state().phase, RunPhase.playing);
    expect(state().wave, 1);
    expect(state().secondsLeft, 20);
    expect(state().loadout.weapons, [const Weapon(WeaponType.pistol)]);
    expect((state().hp, state().maxHp), (110, 110));
  });

  test('permanent levels add 10 hp and 4 percent damage each', () {
    open({'progress.hp_level': 2, 'progress.damage_level': 5});
    expect(state().hp, 130);
    expect(state().loadout.stats[StatType.damage], 20);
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
      ..chooseUpgrade(const UpgradeCard(StatType.damage, Tier.one))
      ..rerollUpgrades();
    expect(state(), before);

    run.pause();
    final paused = state();
    run
      ..collectGems(5)
      ..takeDamage(10)
      ..heal(1)
      ..addKill()
      ..updateClock(5)
      ..clearWave()
      ..die()
      ..win()
      ..loseToClock();
    expect(state(), paused);
  });

  test('abandoning shows the result and still earns player xp', () {
    run
      ..updateClock(0)
      ..pause()
      ..abandon();
    expect(state().phase, RunPhase.finished);
    final progress = container.read(progressRepositoryProvider).current;
    expect(progress.totalXp, 20 * Balance.scorePerSecond);
    expect(progress.completedRuns, 0);
  });

  test('every pick is used before the next wave, which heals fully', () {
    run
      ..takeDamage(60)
      ..collectGems(8 + 14)
      ..clearWaveAndContinue();
    expect(state().phase, RunPhase.levelUp);
    expect(state().wallet.pendingUpgrades, 2);
    expect(state().cards, hasLength(4));
    run.chooseUpgrade(state().cards.first);
    expect(state().phase, RunPhase.levelUp);
    run.chooseUpgrade(state().cards.last);
    expect(state().phase, RunPhase.shop);
    run.leaveShop();
    expect(state().phase, RunPhase.playing);
    expect(state().wave, 2);
    expect(state().secondsLeft, 25);
    expect(state().hp, state().maxHp);
    expect(state().loadout.upgrades, hasLength(2));
  });

  test('a wave without a level up goes straight to the shop', () {
    run.clearWaveAndContinue();
    expect((state().phase, state().wave), (RunPhase.shop, 1));
    expect(state().shop!.offers, hasLength(4));
    run.leaveShop();
    expect((state().phase, state().wave), (RunPhase.playing, 2));
  });

  test('clearing a wave stops on the level-cleared screen with its tally', () {
    run
      ..collectGems(8 + 14)
      ..clearWave(gemsLeftBehind: 6);
    expect(state().phase, RunPhase.levelCleared);
    expect(state().gemsThisWave, 8 + 14);
    expect(state().gemsLeftBehind, 6);
    // Thưởng qua màn đã cộng vào ngọc.
    expect(state().wallet.gems, 8 + 14 + Balance.levelClearGems);
    // Chỉ sau khi bấm tiếp mới rời màn "Qua màn".
    run.continueAfterClear();
    expect(state().phase, RunPhase.levelUp);
    // Màn mới dọn sạch số đếm ngọc của màn trước.
    run
      ..chooseUpgrade(state().cards.first)
      ..chooseUpgrade(state().cards.last)
      ..leaveShop();
    expect((state().gemsThisWave, state().gemsLeftBehind), (0, 0));
  });

  test('buying moves the offer into the loadout and takes its price', () {
    run
      ..collectGems(100)
      ..clearWaveAndContinue();
    while (state().phase == RunPhase.levelUp) {
      run.chooseUpgrade(state().cards.first);
    }
    final offer = state().shop!.offers.first!;
    expect(run.buy(0), isTrue);
    expect(state().wallet.gems, 100 + Balance.levelClearGems - offer.price);
    expect(state().shop!.offers.first, isNull);
    expect(state().loadout.weapons.length + state().loadout.items.length, 2);
    expect(run.buy(0), isFalse);
  });

  test('an item pricier than the bonus, and a second reroll, are refused', () {
    run.clearWaveAndContinue(); // Qua màn thưởng Balance.levelClearGems ngọc.
    expect(state().wallet.gems, Balance.levelClearGems);
    expect(run.buy(0), isFalse); // Mọi món Bậc I đắt hơn 10 ngọc.
    expect(run.rerollShop(), isTrue); // Đổi lần đầu 7 ngọc, còn 3.
    expect(run.rerollShop(), isFalse); // Lần sau 11 ngọc, không đủ.
  });

  test('videos reroll and give gems any number of times, without xp', () {
    run.clearWaveAndContinue();
    for (var i = 1; i <= 3; i++) {
      run.collectVideoGems();
      expect(
        state().wallet.gems,
        Balance.levelClearGems + Balance.videoGems * i,
      );
      expect(run.rerollShopFree(), isTrue);
      expect(state().shop!.rerollPrice, Balance.rerollPriceStart);
    }
    expect(state().wallet.xp, 0);
    expect(state().usedRewardedAd, isTrue);
  });

  test('a held offer is still there in the next shop', () {
    run
      ..clearWaveAndContinue()
      ..toggleHeld(2);
    final held = state().shop!.offers[2]!;
    expect(held.isHeld, isTrue);
    run
      ..rerollShopFree()
      ..leaveShop()
      ..clearWaveAndContinue();
    expect(state().shop!.offers[2]!.price, held.price);
    expect(state().shop!.offers[2]!.isHeld, isTrue);
  });

  test('weapons merge and sell only in the shop, never the last one', () {
    expect(run.sellWeaponAt(0), isFalse);
    run.clearWaveAndContinue();
    expect(run.mergeWeapon(0), isFalse);
    expect(run.sellWeaponAt(0), isFalse);
    // Đổi hàng tới khi mua được khẩu thứ hai.
    int slot() => state().shop!.offers.indexWhere(
      (offer) =>
          offer is WeaponOffer &&
          offer.weapon == const Weapon(WeaponType.pistol),
    );
    while (slot() < 0) {
      run.rerollShopFree();
    }
    run.collectVideoGems();
    expect(run.buy(slot()), isTrue);
    expect(run.mergeWeapon(1), isTrue);
    expect(state().loadout.weapons, [
      const Weapon(WeaponType.pistol, Tier.two),
    ]);
  });

  test('shop actions are ignored during a wave', () {
    final before = state();
    run
      ..buy(0)
      ..toggleHeld(0)
      ..rerollShop()
      ..rerollShopFree()
      ..collectVideoGems()
      ..leaveShop();
    expect(state(), before);
  });

  test('nhiệm vụ nhặt ngọc chỉ đếm ngọc nhặt trên sân, bỏ ngọc video', () {
    final dailies = _CapturingDailies();
    final c = ProviderContainer.test(
      overrides: [
        ...testOverrides(),
        dailiesRepositoryProvider.overrideWithValue(dailies),
      ],
    );
    addTearDown(c.dispose);
    c.listen(runProvider, (_, _) {});
    final r = c.read(runProvider.notifier);
    RunState s() => c.read(runProvider);

    // 30 ngọc nhặt trên sân, qua màn vào Cửa hàng rồi xem video nhận ngọc.
    r
      ..collectGems(30)
      ..clearWave();
    r.continueAfterClear();
    while (s().phase == RunPhase.levelUp) {
      r.chooseUpgrade(s().cards.first);
    }
    expect(s().phase, RunPhase.shop);
    r.collectVideoGems(); // 35 ngọc video: chỉ là tiền, KHÔNG tính vào nhiệm vụ
    r.leaveShop();
    r.collectGems(50); // thêm 50 ngọc nhặt trên sân
    r
      ..pause()
      ..abandon();

    expect(s().phase, RunPhase.finished);
    expect(dailies.last!.gems, 80); // 30 + 50, bỏ qua ngọc video
  });

  test('a card that is not on offer cannot be taken', () {
    run
      ..collectGems(8)
      ..clearWaveAndContinue();
    final before = state();
    final missing = [
      for (final stat in StatType.values) UpgradeCard(stat, Tier.four),
    ].firstWhere((card) => !before.cards.contains(card));
    run.chooseUpgrade(missing);
    expect(state(), before);
  });

  test('cards can be rerolled any number of times', () {
    run
      ..collectGems(8)
      ..clearWaveAndContinue();
    for (var i = 0; i < 5; i++) {
      final before = state().cards;
      run.rerollUpgrades();
      expect(state().cards, isNot(before));
      expect(state().cards, hasLength(4));
    }
    expect(state().wallet.pendingUpgrades, 1);
    expect(state().usedRewardedAd, isTrue);
  });

  test('revive restores half hp any number of times', () {
    for (var i = 0; i < 3; i++) {
      run.takeDamage(1000);
      expect((state().phase, state().hp), (RunPhase.reviving, 0));
      run.revive();
      expect((state().phase, state().hp), (RunPhase.playing, 55));
    }
    run
      ..die()
      ..declineRevive();
    expect(state().phase, RunPhase.finished);
    expect(state().ending, RunEnding.died);
  });

  test('thắng còn đầy máu, không hồi sinh: đủ ba sao', () {
    run.win();
    expect(state().runStarMask, 7);
  });

  test('hồi sinh mất sao 2, dưới nửa máu mất sao 3', () {
    run
      ..takeDamage(1000) // gục
      ..revive() // hồi sinh: usedRevive = true, máu về 55 (nửa)
      ..takeDamage(1) // xuống dưới nửa máu
      ..win();
    final mask = state().runStarMask;
    expect(mask & 1, 1); // vẫn có sao hạ trùm
    expect(mask & 2, 0); // đã hồi sinh: không sao "không hồi sinh"
    expect(mask & 4, 0); // dưới nửa máu: không sao "còn nửa máu"
    expect(state().newStarMask, 1);
  });

  test('healing stops at max hp', () {
    run
      ..takeDamage(3)
      ..heal(2);
    expect(state().hp, 109);
    run.heal(5);
    expect(state().hp, 110);
  });

  test('running out of time against the boss ends without a revive', () {
    run.loseToClock();
    expect(state().phase, RunPhase.finished);
    expect(state().ending, RunEnding.timeUp);
    run.revive();
    expect(state().phase, RunPhase.finished);
  });

  test('score counts kills and the seconds of every wave so far', () {
    for (var i = 0; i < 38; i++) {
      run.addKill();
    }
    run
      ..clearWaveAndContinue()
      ..leaveShop()
      ..updateClock(15)
      ..win();
    // Đợt 1 đủ 20 giây, đợt 2 mới qua 10 giây.
    expect(state().score, 38 * 10 + 30 * 5);
    expect(state().coins, 10);
    final progress = container.read(progressRepositoryProvider).current;
    // Thắng bản đồ 1 còn đầy máu, không hồi sinh: đủ 3 sao, +20+30+50 xu.
    expect(progress.coins, 10 + 20 + 30 + 50);
    expect(progress.totalStars, 3);
    expect(state().newStarMask, 7);
    expect(progress.totalXp, 530); // sao không cộng XP
    expect(progress.completedRuns, 1);
  });

  test('result videos add coins only after the run, without xp', () {
    run.collectVideoCoins();
    expect(state().videoCoins, 0);
    run.win();
    final progress = container.read(progressRepositoryProvider);
    final before = progress.current;
    run
      ..collectVideoCoins()
      ..collectVideoCoins();
    expect(state().videoCoins, 40);
    expect(progress.current.coins, before.coins + 40);
    expect(progress.current.totalXp, before.totalXp);
  });

  group('checkpoint of an adventure run', () {
    late MemoryStore store;
    late ProviderContainer c;
    late RunNotifier r;
    RunState st() => c.read(runProvider);

    ProviderContainer build({bool resume = false}) {
      final container = ProviderContainer.test(
        overrides: testOverrides(store: store),
      );
      if (resume) container.read(resumeRequestProvider.notifier).request();
      container.listen(runProvider, (_, _) {});
      return container;
    }

    setUp(() {
      store = MemoryStore();
      c = build();
      r = c.read(runProvider.notifier);
    });

    // Xong màn 1 rồi rời cửa hàng để sang màn 2.
    void advanceOneLevel() {
      r.clearWave();
      r.continueAfterClear();
      r.leaveShop();
    }

    test('passing a level saves the run at the start of the next', () {
      expect(c.read(checkpointRepositoryProvider).current, isNull);
      advanceOneLevel();
      final saved = c.read(checkpointRepositoryProvider).current;
      expect(saved, isNotNull);
      expect(saved!.wave, 2);
      expect(saved.mapIndex, st().mapIndex);
    });

    test('the save happens as soon as the level is cleared', () {
      // "Đã lưu" ở màn Qua màn phải đúng ngay cả khi chưa vào cửa hàng.
      r.clearWave();
      final saved = c.read(checkpointRepositoryProvider).current;
      expect(saved, isNotNull);
      expect(saved!.wave, 2);
    });

    test('dying without reviving clears the saved run', () {
      advanceOneLevel();
      r
        ..takeDamage(st().maxHp)
        ..declineRevive();
      expect(st().ending, RunEnding.died);
      expect(c.read(checkpointRepositoryProvider).current, isNull);
    });

    test('winning the map clears the saved run', () {
      advanceOneLevel();
      r.win();
      expect(c.read(checkpointRepositoryProvider).current, isNull);
    });

    test('a resume request rebuilds the run from the saved level', () {
      advanceOneLevel();
      final savedLoadout = st().loadout;
      c.dispose();

      // Mở lại như một phiên mới, dùng chung kho lưu.
      c = build(resume: true);
      expect(st().phase, RunPhase.playing);
      expect(st().wave, 2);
      expect(st().hp, st().maxHp);
      expect(st().loadout.weapons, savedLoadout.weapons);
    });

    test('without a resume request a new session starts a fresh run', () {
      advanceOneLevel();
      c.dispose();
      c = build();
      expect(st().wave, 1);
    });
  });
}
