import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../../core/widgets/paper_row.dart';
import '../../../../core/widgets/reward_popup.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../inventory/inventory_di.dart';
import '../../domain/entities/store_catalog.dart';
import '../../domain/services/store_gateway.dart';
import '../../domain/services/store_rights.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'store_labels.dart';

/// Mua một gói: hỏi lại, gọi cửa hàng, rồi báo kết quả. Mọi nút mua đều đi qua
/// đây nên màn xác nhận luôn hiện trước khi có giao dịch.
Future<void> buyProduct(
  BuildContext context,
  WidgetRef ref,
  StoreProduct product,
) async {
  final controller = ref.read(storeControllerProvider);
  final rights = controller.rights();
  switch (rights.blockOf(product)) {
    case PurchaseBlock.none:
      break;
    case PurchaseBlock.overLimit:
      return _showOverLimit(context, rights);
    case PurchaseBlock.waiting:
      return _showUnfinished(context, ref, StoreStrings.waitingText);
    case PurchaseBlock.soldOut || PurchaseBlock.notOpen:
      return showGameToast(context, StoreStrings.soldOut);
    case PurchaseBlock.owned:
      return showGameToast(context, StoreStrings.owned);
  }
  final answer = await showGamePopup<StoreAnswer>(
    context,
    title: StoreStrings.confirmTitle,
    builder: (_) => _Confirm(product, rights),
    actions: (context) => [
      GameButton(
        StoreStrings.cancel,
        style: GameButtonStyle.teal,
        width: 120,
        onPressed: () => Navigator.pop(context),
      ),
      GameButton(
        StoreStrings.payTest,
        width: 160,
        onPressed: () => Navigator.pop(context, StoreAnswer.paid),
      ),
    ],
  );
  if (answer == null || !context.mounted) return;
  ref.read(fakeStoreProvider).next = answer;
  final result = await controller.buy(product.id);
  if (!context.mounted) return;
  switch (result.status) {
    case BuyStatus.done:
      await _showDone(context, ref, result.reward);
    case BuyStatus.waiting:
      await _showUnfinished(context, ref, StoreStrings.failText);
    case BuyStatus.cancelled || BuyStatus.blocked:
      return;
  }
}

/// Hiện một phần quà vừa nhận; null thì không làm gì.
void showClaimed(BuildContext context, WidgetRef ref, Reward? reward) {
  if (reward == null) return;
  unawaited(showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)));
}

class _Confirm extends ConsumerWidget {
  const _Confirm(this.product, this.rights);

  final StoreProduct product;
  final StoreRights rights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reward =
        product.reward +
        (rights.doubles(product) ? product.reward : Reward.none);
    final muted = AppTextStyles.body.copyWith(
      fontSize: 15,
      color: AppColors.textMuted,
    );
    Widget row(String name, String value) => PaperRow(
      child: Row(
        children: [
          Expanded(child: Text(name)),
          Text(value, style: AppTextStyles.body.copyWith(fontSize: 18)),
        ],
      ),
    );
    return Column(
      children: [
        Text(
          productName(product),
          textAlign: TextAlign.center,
          style: AppTextStyles.display(25),
        ),
        const SizedBox(height: 8),
        if (!reward.isEmpty)
          RewardTiles(ref.watch(rewardTilesProvider)(reward)),
        for (final line in [
          if (rights.doubles(product)) StoreStrings.doubled,
          ...productLines(product, rights.catalog),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(line, textAlign: TextAlign.center),
          ),
        if (product.incomeHours > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              StoreStrings.incomeNote,
              textAlign: TextAlign.center,
              style: muted,
            ),
          ),
        if (product.kind == ProductKind.pass && rights.isPassLate)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              StoreStrings.passLate(rights.seasonDaysLeft, rights.passReach),
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.red),
            ),
          ),
        const SizedBox(height: 8),
        row(StoreStrings.vipRow, '+${product.price ~/ 1000}'),
        row(StoreStrings.spentRow, StoreStrings.price(rights.spentThisMonth)),
        row(StoreStrings.priceRow, StoreStrings.price(product.price)),
        const SizedBox(height: 10),
        Text(
          StoreStrings.testNote,
          textAlign: TextAlign.center,
          style: AppTextStyles.display(21, color: AppColors.red),
        ),
        const SizedBox(height: 4),
        Text(
          StoreStrings.deviceNote,
          textAlign: TextAlign.center,
          style: muted,
        ),
        GameTap(
          label: StoreStrings.tryOffline,
          onTap: () => Navigator.pop(context, StoreAnswer.unknown),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                StoreStrings.tryOffline,
                style: muted.copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> _showDone(
  BuildContext context,
  WidgetRef ref,
  Reward reward,
) async {
  final hasFirstGift = ref.read(hasFirstPayNewsProvider);
  final goesOn = await showGamePopup<bool>(
    context,
    title: StoreStrings.doneTitle,
    builder: (_) => Column(
      children: [
        Text(StoreStrings.thanks, style: AppTextStyles.display(26)),
        const SizedBox(height: 14),
        if (!reward.isEmpty) RewardTiles(ref.read(rewardTilesProvider)(reward)),
        const SizedBox(height: 12),
        Text(
          vipSummary(ref.read(storeRightsProvider)),
          textAlign: TextAlign.center,
        ),
        const Text(StoreStrings.testNote, textAlign: TextAlign.center),
      ],
    ),
    actions: (context) => [
      GameButton(
        StoreStrings.ok,
        style: hasFirstGift ? GameButtonStyle.teal : GameButtonStyle.red,
        width: 120,
        onPressed: () => Navigator.pop(context),
      ),
      if (hasFirstGift)
        GameButton(
          StoreStrings.toFirstPay,
          width: 160,
          onPressed: () => Navigator.pop(context, true),
        ),
    ],
  );
  if (goesOn != true || !context.mounted) return;
  // Mua ngay trong màn Nạp Lần Đầu thì đã ở sẵn đó.
  if (ModalRoute.of(context)?.settings.name == AppRoutes.firstPay) return;
  unawaited(Navigator.pushNamed(context, AppRoutes.firstPay));
}

String vipSummary(StoreRights rights) {
  final level = rights.vipLevel;
  final next = level < rights.catalog.vip.length
      ? rights.catalog.vip[level].points
      : null;
  return '${level == 0 ? StoreStrings.noVip : StoreStrings.vip(level)} · '
      '${StoreStrings.points(rights.vipPoints, next)}';
}

Future<void> _showUnfinished(
  BuildContext context,
  WidgetRef ref,
  String text,
) async {
  final checks = await showGamePopup<bool>(
    context,
    title: StoreStrings.failTitle,
    builder: (_) => Column(
      children: [
        Text(StoreStrings.failLead, style: AppTextStyles.display(24)),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(fontSize: 18),
        ),
      ],
    ),
    actions: (context) => [
      GameButton(
        StoreStrings.later,
        style: GameButtonStyle.teal,
        width: 120,
        onPressed: () => Navigator.pop(context),
      ),
      GameButton(
        StoreStrings.recheck,
        width: 160,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
  if (checks != true || !context.mounted) return;
  final reward = await ref.read(storeControllerProvider).resume();
  if (!context.mounted) return;
  if (reward == null) {
    showGameToast(context, StoreStrings.nothingWaiting);
  } else {
    await _showDone(context, ref, reward);
  }
}

Future<void> _showOverLimit(BuildContext context, StoreRights rights) async {
  final limit = StoreStrings.price(rights.monthlyLimit!);
  final isAgeUnknown = rights.book.birthYear == null;
  final opens = await showGamePopup<bool>(
    context,
    title: StoreStrings.limits,
    builder: (_) => Text(
      isAgeUnknown
          ? StoreStrings.unknownAge(limit)
          : StoreStrings.overLimit(
              limit,
              StoreStrings.price(rights.committedThisMonth),
            ),
      textAlign: TextAlign.center,
      style: AppTextStyles.body.copyWith(fontSize: 18),
    ),
    actions: (context) => [
      GameButton(
        StoreStrings.ok,
        width: 120,
        onPressed: () => Navigator.pop(context),
      ),
      GameButton(
        isAgeUnknown ? StoreStrings.declareAge : StoreStrings.changeLimit,
        style: GameButtonStyle.teal,
        width: 160,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
  if (opens == true && context.mounted) {
    unawaited(Navigator.pushNamed(context, AppRoutes.storeLimit));
  }
}
