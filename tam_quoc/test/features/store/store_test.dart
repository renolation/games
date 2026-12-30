import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/activity.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/time/game_day.dart';
import 'package:tam_quoc/features/ads/ads_di.dart';
import 'package:tam_quoc/features/ads/domain/entities/video_offer.dart';
import 'package:tam_quoc/features/ads/domain/services/rewarded_video.dart';
import 'package:tam_quoc/features/arena/arena_di.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';
import 'package:tam_quoc/features/store/domain/entities/purchase.dart';
import 'package:tam_quoc/features/store/domain/entities/store_catalog.dart';
import 'package:tam_quoc/features/store/domain/entities/store_mode.dart';
import 'package:tam_quoc/features/store/domain/services/store_gateway.dart';
import 'package:tam_quoc/features/store/domain/services/store_rights.dart';
import 'package:tam_quoc/features/store/store_controller.dart';
import 'package:tam_quoc/features/store/store_di.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';

import '../../support/fakes.dart';

/// Một máy của người chơi: tắt mở lại vẫn cùng kho, chỉnh được giờ.
class _Phone {
  final store = MemoryStore();
  DateTime now = DateTime(2027, 3, 8, 9);
  late ProviderContainer game;

  Future<void> open({
    StoreMode mode = StoreMode.test,
    bool isAdult = true,
  }) async {
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(store: store),
        clockProvider.overrideWithValue(() => now),
        storeModeProvider.overrideWithValue(mode),
      ],
    );
    addTearDown(game.dispose);
    if (isAdult) control.saveLimits(monthlyLimit: null, birthYear: 1990);
    control.startDay();
  }

  void pass(Duration time) {
    now = now.add(time);
    game.invalidate(todayProvider);
    control.startDay();
  }

  StoreController get control => game.read(storeControllerProvider);
  StoreRights get rights => control.rights();
  ResourceBag get wallet => game.read(walletProvider);
  int get jade => wallet[GameResource.jade];

  Future<Reward> buy(String id) async {
    final result = await control.buy(id);
    expect(result.status, BuyStatus.done, reason: id);
    return result.reward;
  }

  PurchaseBlock block(String id) =>
      rights.blockOf(rights.catalog.products[id]!);

  void clearTo(int stage) => game.read(gameSaveProvider.notifier).commit((
    draft,
  ) {
    for (var n = draft.read(campaignSlice).normalCleared + 1; n <= stage; n++) {
      draft.update(
        campaignSlice,
        (it) => it.clear(
          game.read(campaignMapProvider).stage(Difficulty.normal, n),
        ),
      );
      game.read(activityTrackerProvider)(draft, Activity.stageCleared);
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Phone phone;
  setUp(() async {
    phone = _Phone();
    await phone.open();
  });

  group('cờ mua thử', () {
    test('bản phát hành không bao giờ mua thử được', () {
      for (final flag in [true, false]) {
        expect(storeModeFor(testFlag: flag, isRelease: true), StoreMode.off);
      }
      expect(storeModeFor(testFlag: false, isRelease: false), StoreMode.off);
      expect(storeModeFor(testFlag: true, isRelease: false), StoreMode.test);
    });

    test('không file dựng nào bật cờ mua thử', () {
      final flagged = [
        for (final folder in ['android', 'ios', 'tool', '../fastlane'])
          if (Directory(folder).existsSync())
            for (final file in Directory(folder).listSync(recursive: true))
              if (file is File &&
                  RegExp(
                    r'\.(sh|js|py|rb|gradle|kts|xcconfig|plist|pbxproj|yaml|yml|json|properties)$|file$',
                  ).hasMatch(file.path) &&
                  file.readAsStringSync().contains('TEST_STORE'))
                file.path,
      ];
      expect(flagged, isEmpty);
    });

    test('tắt cờ thì không mua được, giao dịch thử không còn quyền', () async {
      await phone.buy('card_life');
      await phone.buy('jade_999');
      expect(phone.game.read(storePerksProvider).towerTurns, isPositive);

      await phone.open(mode: StoreMode.off);
      final jade = phone.jade;
      expect((await phone.control.buy('jade_25')).status, BuyStatus.blocked);
      expect(await phone.control.resume(), isNull);
      expect(await phone.control.restore(), 0);
      expect(phone.control.claimLifeCard(), isNull);
      expect(phone.control.claim('vip.1'), isNull);
      expect(phone.jade, jade);
      expect(phone.rights.hasLifeCard, isFalse);
      expect(phone.rights.vipLevel, 0);
      expect(phone.game.read(towerTurnsProvider), 3);
    });
  });

  group('giao dịch', () {
    test('gói ngọc nhân đôi đúng một lần, ghi đủ thông tin', () async {
      final before = phone.jade;
      await phone.buy('jade_99');
      expect(phone.jade - before, 2600);
      await phone.buy('jade_99');
      expect(phone.jade - before, 3900);

      final list = phone.game.read(storeBookProvider).purchases;
      expect(list.map((it) => it.id).toSet(), hasLength(2));
      expect(
        list.first.id,
        matches(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'),
      );
      expect(list.first.state, PurchaseState.granted);
      expect(list.first.isTest, isTrue);
      expect(list.first.time, phone.now);
    });

    test('ngọc mua và ngọc tặng tách nhau, tiêu ngọc tặng trước', () async {
      final free = phone.jade;
      await phone.buy('jade_99');
      expect(phone.wallet.paidJade, 1300);
      ResourceBag spend(int jade) =>
          phone.wallet.spend(ResourceBag({GameResource.jade: jade}));
      expect(spend(free + 1300).paidJade, 1300);
      expect(spend(free + 1400).paidJade, 1200);
      expect(ResourceBag.fromJson(phone.wallet.toJson()), phone.wallet);
    });

    test('hủy thì không để lại gì', () async {
      final before = phone.jade;
      phone.game.read(fakeStoreProvider).next = StoreAnswer.cancelled;
      expect((await phone.control.buy('jade_25')).status, BuyStatus.cancelled);
      expect(phone.jade, before);
      expect(phone.game.read(storeBookProvider).purchases, isEmpty);
    });

    test('mất mạng rồi tắt app: mở lại được trao đúng một lần', () async {
      final before = phone.jade;
      phone.game.read(fakeStoreProvider).next = StoreAnswer.unknown;
      expect((await phone.control.buy('jade_25')).status, BuyStatus.waiting);
      expect(phone.jade, before);
      expect(phone.block('jade_25'), PurchaseBlock.waiting);

      await phone.open();
      expect(await phone.control.resume(), isNotNull);
      expect(phone.jade - before, 600);
      expect(await phone.control.resume(), isNull);
      await phone.open();
      expect(await phone.control.resume(), isNull);
      expect(phone.jade - before, 600);
    });

    test('biên nhận nhắc lại mã cũ thì không trao thêm', () async {
      await phone.buy('jade_25');
      final jade = phone.jade;
      final raw = phone.store.read('store.fake')! as String;
      phone.store.write('store.fake', raw.replaceAll('true', 'false'));
      expect(await phone.control.resume(), isNull);
      expect(phone.jade, jade);
    });

    test('bấm mua hai lần liền chỉ mua một', () async {
      final results = await Future.wait([
        phone.control.buy('card_life'),
        phone.control.buy('card_life'),
      ]);
      expect(results.map((it) => it.status), [
        BuyStatus.done,
        BuyStatus.blocked,
      ]);
    });

    test('biên nhận sai thì không trao quà', () async {
      phone.game = ProviderContainer(
        overrides: [
          ...await testOverrides(store: phone.store),
          storeModeProvider.overrideWithValue(StoreMode.test),
          purchaseVerifierProvider.overrideWithValue(const _Refusing()),
        ],
      );
      addTearDown(phone.game.dispose);
      phone.control.saveLimits(monthlyLimit: null, birthYear: 1990);
      final jade = phone.jade;
      await phone.control.buy('jade_25');
      expect(phone.jade, jade);
    });

    test('khôi phục lấy lại thẻ và quỹ sau khi chơi lại từ đầu', () async {
      await phone.buy('card_life');
      await phone.buy('fund');
      await phone.buy('jade_999');
      phone.game
          .read(gameSaveProvider.notifier)
          .commit((draft) => draft.write(storeSlice, storeSlice.decode({})));
      final jade = phone.jade;
      expect(phone.rights.hasLifeCard, isFalse);
      expect(await phone.control.restore(), 2);
      expect(phone.rights.hasLifeCard, isTrue);
      expect(phone.rights.hasFund, isTrue);
      expect(phone.jade, jade, reason: 'ngọc đã mua không trao lại');
      expect(await phone.control.restore(), 0);
    });

    test('hoàn tiền thì mất quyền', () async {
      await phone.buy('card_life');
      phone.game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              storeSlice,
              (book) => book.put(
                book.purchases.single.withState(PurchaseState.refunded),
              ),
            ),
          );
      expect(phone.rights.hasLifeCard, isFalse);
      expect(phone.rights.vipPoints, 0);
      expect(phone.block('card_life'), PurchaseBlock.none);
    });
  });

  group('thẻ', () {
    test('Thẻ Tháng đủ 30 ngày ngọc, quên mở game không mất', () async {
      await phone.buy('card_month');
      final before = phone.jade;
      expect(phone.control.claimMonthCard(), isNotNull);
      expect(phone.control.claimMonthCard(), isNull);
      expect(phone.jade - before, 80);
      expect(phone.game.read(idleCapacityProvider), const Duration(hours: 10));
      phone.pass(const Duration(days: 9));
      phone.control.claimMonthCard();
      expect(phone.jade - before, 800);
      phone.pass(const Duration(days: 90));
      phone.control.claimMonthCard();
      expect(phone.jade - before, 2400);
      expect(phone.rights.hasMonthCard, isFalse);
      expect(phone.game.read(idleCapacityProvider), const Duration(hours: 8));
    });

    test('mua nối hai thẻ được 60 ngày', () async {
      await phone.buy('card_month');
      await phone.buy('card_month');
      expect(phone.rights.monthCardDaysLeft, 60);
      final before = phone.jade;
      for (var day = 0; day < 70; day++) {
        phone.control.claimMonthCard();
        phone.pass(const Duration(days: 1));
      }
      expect(phone.jade - before, 60 * 80);
    });

    test('chỉnh giờ lùi rồi tới không lấy được hai lần', () async {
      await phone.buy('card_month');
      await phone.buy('card_life');
      phone.control.claimMonthCard();
      phone.control.claimLifeCard();
      await phone.buy('jade_249');
      phone.control.claimIncomePack();
      final before = phone.jade;
      phone.pass(const Duration(days: -1));
      expect(phone.control.claimMonthCard(), isNull);
      expect(phone.control.claimIncomePack(), isNull);
      expect(phone.control.claimLifeCard(), isNull);
      phone.pass(const Duration(days: 1));
      expect(phone.control.claimMonthCard(), isNull);
      expect(phone.control.claimIncomePack(), isNull);
      expect(phone.control.claimLifeCard(), isNull);
      expect(phone.jade, before);
    });

    ResourceBag income(int hours) => phone.game
        .read(campaignControllerProvider)
        .idleGain(Duration(hours: hours))
        .resources;

    test('gói ngọc và Thẻ Tháng: 3 giờ treo máy mỗi ngày, 30 ngày', () async {
      await phone.buy('jade_249');
      await phone.buy('card_month');
      final before = phone.wallet;
      phone.control.claimIncomePack();
      phone.control.claimMonthCard();
      expect(
        phone.wallet,
        before + income(3) + income(3) + ResourceBag({GameResource.jade: 80}),
      );
      expect(phone.control.claimIncomePack(), isNull);
      expect(phone.control.claimMonthCard(), isNull);

      var days = 1;
      for (var day = 0; day < 40; day++) {
        phone.pass(const Duration(days: 1));
        if (phone.control.claimIncomePack() != null) days++;
      }
      expect(days, 30);
      expect(phone.rights.packDaysLeft, 0);
    });

    test('mua lại gói ngọc thì nối ngày, mỗi ngày vẫn 3 giờ', () async {
      await phone.buy('jade_249');
      await phone.buy('jade_249');
      expect(phone.rights.packDaysLeft, 60);
      expect(phone.control.claimIncomePack()!.resources, income(3));
      phone.pass(const Duration(days: 1));
      expect(phone.control.claimIncomePack()!.resources, income(3));
      // Nghỉ hết hạn thì vẫn lấy đủ phần còn lại, đúng một lần.
      phone.pass(const Duration(days: 200));
      expect(phone.control.claimIncomePack()!.resources, income(3 * 58));
      expect(phone.control.claimIncomePack(), isNull);
    });

    test('gói ngọc khác không kèm thu nhập', () async {
      for (final id in ['jade_99', 'jade_499', 'card_life']) {
        await phone.buy(id);
      }
      expect(phone.rights.packWaiting, 0);
      expect(phone.control.claimIncomePack(), isNull);
    });

    test('quên mở game thì tính theo thu nhập lúc nhận', () async {
      await phone.buy('jade_249');
      final early = income(3)[GameResource.gold];
      phone.clearTo(60);
      phone.pass(const Duration(days: 4));
      final gift = phone.control.claimIncomePack()!.resources;
      expect(gift, income(15));
      expect(gift[GameResource.gold], greaterThan(early * 5));
    });

    test('mất mạng, tắt mở, biên nhận lặp: thu nhập không nhân lên', () async {
      phone.game.read(fakeStoreProvider).next = StoreAnswer.unknown;
      await phone.control.buy('jade_249');
      expect(phone.control.claimIncomePack(), isNull);
      await phone.open();
      await phone.control.resume();
      await phone.control.resume();
      expect(phone.rights.packDaysLeft, 30);
      expect(phone.control.claimIncomePack(), isNotNull);
      await phone.open();
      expect(phone.control.claimIncomePack(), isNull);
    });

    test('bản lưu cũ: ngày thẻ đã nhận không trả bù, gói cũ được đủ', () async {
      await phone.buy('card_month');
      await phone.buy('jade_249');
      phone.pass(const Duration(days: 4));
      phone.control.claimMonthCard();
      // Bản trước chưa có số ngày của gói ngọc.
      final slot =
          phone.game
              .read(gameSaveProvider.notifier)
              .commit((draft) => storeSlice.encode(draft.read(storeSlice)))
            ..remove('packDays');
      final old = storeSlice.decode(slot);
      expect(old.cardDays, 5);
      expect(old.packDays, 0);
      phone.game
          .read(gameSaveProvider.notifier)
          .commit((draft) => draft.write(storeSlice, old));
      expect(phone.control.claimMonthCard(), isNull);
      expect(phone.control.claimIncomePack()!.resources, income(15));
    });

    test('cửa hàng tắt thì gói mua thử không cho thu nhập', () async {
      await phone.buy('jade_249');
      await phone.buy('card_month');
      await phone.open(mode: StoreMode.off);
      final wallet = phone.wallet;
      expect(phone.control.claimIncomePack(), isNull);
      expect(phone.control.claimMonthCard(), isNull);
      expect(phone.wallet, wallet);
    });

    test('Thẻ Trọn Đời nhận quà video không cần xem', () async {
      await phone.buy('card_life');
      final video = phone.game.read(rewardedVideoProvider) as FakeVideo;
      final result = await phone.game
          .read(videoControllerProvider)
          .watch(VideoGift.values.first);
      expect(result.result, VideoResult.earned);
      expect(result.reward, isNotNull);
      expect(video.shown, 0);
      expect(phone.game.read(towerTurnsProvider), 4);
    });
  });

  group('gói', () {
    test('gói ngày, gói tuần giới hạn đúng và mở lại đúng kỳ', () async {
      await phone.buy('daily_small');
      expect(phone.block('daily_small'), PurchaseBlock.soldOut);
      await phone.buy('weekly_recruit');
      await phone.buy('weekly_recruit');
      expect(phone.block('weekly_recruit'), PurchaseBlock.soldOut);
      phone.pass(const Duration(days: 1));
      expect(phone.block('daily_small'), PurchaseBlock.none);
      expect(phone.block('weekly_recruit'), PurchaseBlock.soldOut);
      phone.pass(const Duration(days: -1));
      expect(phone.block('daily_small'), PurchaseBlock.soldOut);
      phone.pass(const Duration(days: 7));
      expect(phone.block('weekly_recruit'), PurchaseBlock.none);
    });

    test('gói phá ải mở khi hạ trùm, đóng sau 48 giờ', () async {
      expect(phone.block('stage_2'), PurchaseBlock.notOpen);
      phone.clearTo(30);
      expect(phone.block('stage_2'), PurchaseBlock.none);
      phone.pass(const Duration(hours: 47));
      expect(phone.rights.stageOfferLeft(2), const Duration(hours: 1));
      phone.pass(const Duration(hours: 1));
      expect(phone.block('stage_2'), PurchaseBlock.notOpen);
    });

    test('lời mời mua tối đa một lần mỗi ngày', () {
      expect(phone.control.takeInvite(), isNull);
      phone.clearTo(30);
      expect(phone.control.takeInvite(), 2);
      expect(phone.control.takeInvite(), isNull);
      phone.pass(const Duration(days: 1));
      expect(phone.control.takeInvite(), 2);
    });
  });

  group('quỹ, Chiến Lệnh, tích nạp', () {
    test('quỹ trả đủ 10.000 ngọc, chỉ khi đã mua và đã qua ải', () async {
      phone.clearTo(60);
      expect(phone.control.claim('fund.30'), isNull);
      await phone.buy('fund');
      final before = phone.jade;
      expect(phone.control.claim('fund.30'), isNotNull);
      expect(phone.control.claim('fund.30'), isNull);
      expect(phone.control.claim('fund.90'), isNull);
      phone.clearTo(300);
      phone.control.claimAll([
        for (final gift in phone.rights.fundGifts) gift.key,
      ]);
      expect(phone.jade - before, 10000);
    });

    test('cấp Chiến Lệnh còn kịp tới giảm dần theo ngày', () async {
      final phone = _Phone();
      await phone.open();
      phone.pass(Duration(days: phone.rights.seasonDaysLeft));
      expect(phone.rights.seasonDaysLeft, 30);
      expect(phone.rights.isPassLate, isFalse);
      phone.pass(const Duration(days: 27));
      expect(phone.rights.passReach, 3);
      expect(phone.rights.isPassLate, isTrue);
    });

    test('mua Chiến Lệnh muộn vẫn nhận bù, sang mùa gửi vào thư', () async {
      phone.game
          .read(gameSaveProvider.notifier)
          .commit((draft) => phone.control.onDailyPoints(draft, 550));
      expect(phone.rights.passLevel, 5);
      String key(String kind, int level) =>
          'pass.${phone.rights.season}.$kind.$level';
      expect(phone.control.claim(key('free', 5)), isNotNull);
      expect(phone.control.claim(key('paid', 1)), isNull);
      await phone.buy('pass');
      expect(phone.control.claim(key('paid', 1)), isNotNull);
      expect(phone.control.claim(key('paid', 6)), isNull);

      phone.pass(const Duration(days: 30));
      expect(phone.rights.passLevel, 0);
      expect(phone.rights.hasPass, isFalse);
      final mail = phone.game.read(mailboxProvider).gifts.toList();
      expect(mail, hasLength(1));
      expect(mail.single.reward.resources[GameResource.breakthroughPill], 30);
      phone.control.startDay();
      expect(phone.game.read(mailboxProvider).gifts, hasLength(1));
    });

    test('tích nạp tính theo tháng, tháng cũ chưa nhận thì vào thư', () async {
      await phone.buy('jade_99');
      expect(phone.control.claim('month.202703.50000'), isNotNull);
      expect(phone.control.claim('month.202703.150000'), isNull);
      await phone.buy('jade_99');
      phone.pass(const Duration(days: 30));
      expect(phone.rights.spentThisMonth, 0);
      expect(
        phone.game
            .read(mailboxProvider)
            .gifts
            .single
            .reward
            .items[ItemKind.gearChest],
        5,
      );
    });

    test('nạp lần đầu cộng dồn, mỗi mức ba ngày', () async {
      await phone.buy('jade_25');
      final roster = phone.game.read(rosterProvider);
      expect(roster.owns('quan_vu'), isFalse);
      expect(phone.control.claim('first.25000.0'), isNotNull);
      expect(phone.game.read(rosterProvider).owns('quan_vu'), isTrue);
      expect(phone.control.claim('first.25000.1'), isNull);
      phone.pass(const Duration(days: 2));
      expect(phone.control.claim('first.25000.1'), isNotNull);
      expect(phone.control.claim('first.25000.2'), isNotNull);
      expect(phone.control.claim('first.99000.0'), isNull);
      await phone.buy('jade_99');
      expect(phone.control.claim('first.99000.0'), isNotNull);
      expect(phone.control.claim('first.99000.1'), isNull);
    });
  });

  group('VIP', () {
    test('điểm miễn phí tối đa 50 mỗi ngày', () {
      void day() => phone.game.read(gameSaveProvider.notifier).commit((draft) {
        for (var i = 0; i < 9; i++) {
          phone.game.read(activityTrackerProvider)(draft, Activity.video);
        }
        for (var i = 0; i < 12; i++) {
          phone.control.onDailyPoints(draft, 10);
        }
      });
      day();
      expect(phone.rights.vipPoints, 50);
      day();
      expect(phone.rights.vipPoints, 50);
      phone.pass(const Duration(days: 1));
      day();
      expect(phone.rights.vipPoints, 100);
      expect(phone.control.claim('vip.1'), isNotNull);
    });

    test('quyền chạy thật ở kho, tháp, võ đài, thu nhập', () async {
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_999');
      await phone.buy('jade_25');
      expect(phone.rights.vipLevel, 8);
      expect(phone.game.read(idleCapacityProvider), const Duration(hours: 12));
      expect(phone.game.read(towerTurnsProvider), 5);
      expect(phone.game.read(arenaTurnsProvider), 6);
      final boost = phone.game.read(idleBoostProvider);
      expect(boost.gold, closeTo(1.2, .0001));
      expect(boost.exp, closeTo(1.1, .0001));
      expect(phone.control.claimFreeGift()!.resources[GameResource.jade], 40);
      expect(phone.control.claimFreeGift(), isNull);
      expect(phone.control.chooseSr('ma_sieu'), isNull);
    });

    test('chưa có VIP thì mọi thứ như trước khi có cửa hàng', () {
      expect(phone.game.read(idleCapacityProvider), const Duration(hours: 8));
      expect(phone.game.read(towerTurnsProvider), 3);
      expect(phone.game.read(arenaTurnsProvider), 5);
    });
  });

  group('giới hạn chi', () {
    test('chưa khai tuổi hoặc dưới 18 thì tối đa 200.000đ', () async {
      final kid = _Phone();
      await kid.open(isAdult: false);
      await kid.buy('jade_99');
      await kid.buy('jade_99');
      expect(kid.block('jade_25'), PurchaseBlock.overLimit);
      expect((await kid.control.buy('jade_25')).status, BuyStatus.blocked);
      kid.control.saveLimits(monthlyLimit: null, birthYear: 2015);
      expect(kid.rights.monthlyLimit, 200000);
      kid.control.saveLimits(monthlyLimit: 500000, birthYear: 1990);
      expect(kid.block('jade_25'), PurchaseBlock.none);
      expect(kid.block('jade_499'), PurchaseBlock.overLimit);
      kid.pass(const Duration(days: 30));
      expect(kid.block('jade_499'), PurchaseBlock.none);
    });
  });

  test('xóa giao dịch thử lấy lại phần còn, giữ phần của người chơi', () async {
    final wallet = phone.wallet;
    final bag = phone.game.read(bagProvider);
    final gear = phone.game.read(armoryProvider).items.length;
    await phone.buy('jade_249');
    await phone.buy('card_month');
    phone.control.claimMonthCard();
    expect(phone.control.claimIncomePack(), isNotNull);
    for (final key in ['first.25000.0', 'first.249000.0', 'vip.1', 'vip.2']) {
      expect(phone.control.claim(key), isNotNull, reason: key);
    }
    phone.pass(const Duration(days: 2));
    expect(phone.control.claim('first.249000.2'), isNotNull);
    phone.control.eraseTests();

    expect(phone.wallet, wallet);
    expect(phone.game.read(bagProvider).items, bag.items);
    expect(phone.game.read(armoryProvider).items, hasLength(gear));
    expect(phone.game.read(rosterProvider).owns('gia_cat_luong'), isFalse);
    expect(phone.game.read(rosterProvider).owns('truong_phi'), isTrue);
    expect(phone.rights.vipLevel, 0);
    expect(phone.rights.hasMonthCard, isFalse);
    expect(phone.rights.packDaysLeft, 0);
    expect(phone.control.claimIncomePack(), isNull);
    expect(await phone.control.resume(), isNull);
    expect(await phone.control.restore(), 0);

    // Mua thử lại từ đầu được như lần đầu.
    await phone.buy('card_month');
    await phone.buy('jade_249');
    expect(phone.control.claimMonthCard(), isNotNull);
    expect(phone.control.claimIncomePack(), isNotNull);
    expect(phone.control.claim('first.25000.0'), isNotNull);
  });

  test('đã tiêu hết ngọc thử thì xóa không làm âm túi', () async {
    await phone.buy('jade_25');
    phone.game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            walletSlice,
            (it) => it.spend(
              ResourceBag({GameResource.jade: it[GameResource.jade] - 5}),
            ),
          ),
        );
    phone.control.eraseTests();
    expect(phone.jade, 0);
  });

  group('bảng gói', () {
    test('mọi tướng trong gói đều chiêu mộ miễn phí được', () {
      final catalog = phone.rights.catalog;
      final rewards = [
        for (final it in catalog.products.values) it.reward,
        ...catalog.passFree,
        ...catalog.passPaid,
        for (final it in catalog.fund) it.reward,
        for (final it in catalog.monthTotals) it.reward,
        for (final it in catalog.vip) it.reward,
        for (final it in catalog.firstPay) ...it.days,
      ];
      final pool = {
        for (final heroes in phone.game.read(recruitRulesProvider).rates.keys)
          heroes,
      };
      final heroes = phone.game.read(heroesProvider);
      final gear = phone.game.read(heroEconomyProvider).gearTypes;
      for (final reward in rewards) {
        for (final id in [...reward.heroes, ...reward.shards.keys]) {
          expect(pool, contains(heroes[id]!.rarity), reason: id);
        }
        for (final id in reward.gear) {
          expect(gear.keys, contains(id));
        }
      }
      expect(
        catalog.fund.fold(
          0,
          (sum, it) => sum + it.reward.resources[GameResource.jade],
        ),
        10000,
      );
      expect(catalog.of(ProductKind.stage), hasLength(19));
    });
  });

  test('ngày mua là ngày theo lịch của máy', () {
    expect(phone.rights.today, GameDay.of(phone.now));
  });
}

class _Refusing implements PurchaseVerifier {
  const _Refusing();

  @override
  Future<bool> isValid(StoreReceipt receipt) async => false;
}
