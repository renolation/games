import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/day_change.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';
import 'package:tam_quoc/features/welfare/domain/entities/welfare.dart';
import 'package:tam_quoc/features/welfare/welfare_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 5, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    game.read(dayChangeProvider)();
    game.read(onlineSessionProvider.notifier).start();
  });

  WelfareController welfare() => game.read(welfareControllerProvider);
  OnlineSession session() => game.read(onlineSessionProvider.notifier);
  Welfare state() => game.read(welfareProvider);
  int have(GameResource resource) => game.read(walletProvider)[resource];
  void goTo(DateTime time) {
    now = time;
    game.invalidate(todayProvider);
    game.read(dayChangeProvider)();
  }

  void play(Duration time) => now = now.add(time);

  group('điểm danh', () {
    test('mỗi ngày một lần, bỏ ngày không mất lượt', () {
      expect(welfare().sign(), isNotNull);
      expect(welfare().sign(), isNull);
      goTo(DateTime(2027, 1, 9));
      expect(
        welfare().sign()!.reward.resources[GameResource.breakthroughPill],
        2,
      );
      expect(state().signs, 2);
    });

    test('đủ 10 ngày có quà thêm, hết 30 ngày thì làm lại vòng', () {
      final bonus = <int>[];
      final first = <Reward>[];
      for (var day = 1; day <= 31; day++) {
        goTo(DateTime(2027, 2, day));
        final signed = welfare().sign()!;
        if (signed.isBonus) bonus.add(day);
        first.add(signed.reward);
      }
      expect(bonus, [10, 20, 30]);
      expect(first[30].toJson(), first[0].toJson());
      expect(first[9].resources[GameResource.recruitOrder], 5);
      expect(first[9].resources[GameResource.gold], 2000);
    });

    test('lùi giờ một ngày thì không điểm danh lại được', () {
      welfare().sign();
      goTo(DateTime(2027, 1, 4, 9));
      expect(welfare().sign(), isNull);
    });
  });

  group('đăng nhập', () {
    test('nhận lần lượt theo ngày mở game, đủ 8 thì hết', () {
      expect(welfare().claimLogin(), isNotNull);
      expect(welfare().claimLogin(), isNull);
      for (var day = 6; day <= 20; day++) {
        goTo(DateTime(2027, 1, day));
      }
      // Quên nhận vài ngày vẫn còn đủ.
      expect(state().logins, Welfare.loginDays);
      for (var i = 1; i < Welfare.loginDays; i++) {
        expect(welfare().claimLogin(), isNotNull);
      }
      expect(welfare().claimLogin(), isNull);
      expect(state().hasAllLogins, isTrue);
      expect(game.read(rosterProvider).owns('cam_ninh'), isTrue);
      expect(game.read(rosterProvider).owns('chu_du'), isTrue);
      goTo(DateTime(2027, 1, 21));
      expect(game.read(hasLoginGiftProvider), isFalse);
    });

    test('mở lại trong ngày không tính thêm', () {
      goTo(DateTime(2027, 1, 5, 20));
      expect(state().logins, 1);
    });
  });

  group('online', () {
    test('đủ phút mới mở được, mỗi rương một lần', () {
      expect(welfare().openChest(0), isNull);
      play(const Duration(minutes: 5));
      final gold = have(GameResource.gold);
      expect(welfare().openChest(0), isNotNull);
      expect(welfare().openChest(0), isNull);
      expect(welfare().openChest(1), isNull);
      expect(have(GameResource.gold), gold + 2000);
    });

    test('lúc ẩn game không tính giờ', () {
      play(const Duration(minutes: 3));
      session().stop();
      play(const Duration(hours: 5));
      expect(session().played, const Duration(minutes: 3));
      session().start();
      play(const Duration(minutes: 2));
      expect(session().played, const Duration(minutes: 5));
      expect(welfare().openChest(0), isNotNull);
    });

    test('nửa đêm gửi thư rương chưa mở rồi đếm lại từ 0', () {
      now = DateTime(2027, 1, 5, 23, 49);
      session()
        ..stop()
        ..start();
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              welfareSlice,
              (welfare) => welfare.copyWith(online: Duration.zero),
            ),
          );
      play(const Duration(minutes: 10));
      welfare().openChest(0);
      goTo(DateTime(2027, 1, 6));
      expect(session().played, Duration.zero);
      final mail = game.read(mailboxProvider).gifts.single;
      expect(mail.reward.toJson(), {'breakthroughPill': 5});
      play(const Duration(minutes: 5));
      expect(welfare().openChest(0), isNotNull);
      // Hôm qua mở hết thì không có thư mới.
      session().stop();
      goTo(DateTime(2027, 1, 7));
      expect(game.read(mailboxProvider).gifts, hasLength(1));
    });

    test('chơi đủ 60 phút mở được cả 5 rương', () {
      play(const Duration(minutes: 60));
      final chests = game.read(welfareRulesProvider).onlineChests;
      for (var i = 0; i < chests.length; i++) {
        expect(welfare().openChest(i), isNotNull);
      }
      expect(game.read(hasOnlineChestProvider), isFalse);
      expect(game.read(bagProvider).items[ItemKind.gearChest], 1);
    });
  });

  test('lưu rồi đọc lại vẫn như cũ', () {
    welfare().sign();
    play(const Duration(minutes: 12));
    welfare().openChest(1);
    session().stop();
    final again = welfareSlice.decode(welfareSlice.encode(state()));
    expect(welfareSlice.encode(again), welfareSlice.encode(state()));
    expect(again.online, const Duration(minutes: 12));
  });
}
