import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/day_change.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  final start = DateTime(2027, 1, 10, 9);
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = start;
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
  });

  CampaignController campaign() => game.read(campaignControllerProvider);

  /// Đã qua [cleared] ải Thường, kho bắt đầu tích từ [start].
  void openIdle(int cleared) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(
          campaignSlice,
          (progress) => progress.copyWith(
            cleared: {Difficulty.normal: cleared},
            idleSince: start,
          ),
        ),
      );

  test('tích theo thời gian và ngừng khi đầy 8 giờ', () {
    openIdle(5);
    now = start.add(const Duration(hours: 1));
    final hour = campaign().idleStore().reward;
    // Mức đầu 34 vàng mỗi phút, thêm 0,36 cho mỗi ải.
    expect(hour.resources[GameResource.gold], 2148);
    expect(hour.items[ItemKind.stageChest], 1);

    now = start.add(const Duration(hours: 8));
    final full = campaign().idleStore().reward.resources;
    now = start.add(const Duration(days: 30));
    expect(campaign().idleStore().time, const Duration(hours: 8));
    expect(campaign().idleStore().reward.resources, full);
  });

  test('nhận xong thì kho về không, bấm lại không nhận thêm', () {
    openIdle(5);
    now = start.add(const Duration(hours: 2));
    final before = game.read(walletProvider)[GameResource.gold];
    final reward = campaign().claimIdle()!;
    expect(
      game.read(walletProvider)[GameResource.gold],
      before + reward.resources[GameResource.gold],
    );
    expect(campaign().claimIdle(), isNull);
    expect(campaign().idleStore().time, Duration.zero);
  });

  test('chỉnh giờ máy lùi thì kho bằng không, không trừ đồ', () {
    openIdle(5);
    final wallet = game.read(walletProvider);
    now = start.subtract(const Duration(hours: 3));
    expect(campaign().idleStore().time, Duration.zero);
    expect(campaign().claimIdle(), isNull);
    expect(game.read(walletProvider), wallet);
  });

  test('giờ máy từng ở tương lai xa thì mở app là tính lại từ bây giờ', () {
    openIdle(5);
    now = start.subtract(const Duration(days: 40));
    game.read(dayChangeProvider)();
    now = now.add(const Duration(hours: 1));
    expect(campaign().idleStore().time, const Duration(hours: 1));
  });

  test('bản lưu thiếu mốc treo máy thì mở app là bắt đầu đếm', () {
    void clearOnly(int cleared) => game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            campaignSlice,
            (progress) =>
                progress.copyWith(cleared: {Difficulty.normal: cleared}),
          ),
        );
    clearOnly(1);
    game.read(dayChangeProvider)();
    expect(game.read(campaignProvider).idleSince, isNull);

    clearOnly(33);
    game.read(dayChangeProvider)();
    now = now.add(const Duration(hours: 2));
    game.read(dayChangeProvider)();
    expect(campaign().idleStore().time, const Duration(hours: 2));
  });
}
