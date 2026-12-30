import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/every_second.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/paper_row.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../inventory/inventory_di.dart';
import '../../domain/entities/store_catalog.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Quà miễn phí, gói ngày, gói tuần và các gói phá ải còn giờ.
class PackTab extends ConsumerWidget {
  const PackTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final catalog = rights.catalog;
    final controller = ref.read(storeControllerProvider);
    final canClaimFree = ref.watch(canClaimFreeGiftProvider);

    Widget pack(StoreProduct product, Widget status) {
      final isSold = rights.boughtInPeriod(product) >= product.limit;
      return _Row(
        productName(product),
        status: status,
        reward: product.reward,
        button: GameButton(
          isSold ? StoreStrings.soldOut : StoreStrings.price(product.price),
          isSmall: true,
          width: 96,
          onPressed: isSold
              ? null
              : () => unawaited(buyProduct(context, ref, product)),
        ),
      );
    }

    int left(StoreProduct product) =>
        (product.limit - rights.boughtInPeriod(product)).clamp(
          0,
          product.limit,
        );

    return Column(
      children: [
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            children: [
              // Mỗi giây dựng lại phần này để gói hết giờ thì biến mất ngay.
              EverySecond((context) {
                final now = controller.rights();
                return Column(
                  children: [
                    for (final product in catalog.of(ProductKind.stage))
                      if (now.stageOfferLeft(product.chapter) case final time?
                          when now.boughtInPeriod(product) == 0)
                        pack(
                          product,
                          Text(StoreStrings.offerLeft(formatCountdown(time))),
                        ),
                  ],
                );
              }),
              _Row(
                StoreStrings.freeGift,
                status: const Text(StoreStrings.oncePerDay),
                reward: catalog.freeGift.times(rights.vipPerks.freeGift),
                button: GameButton(
                  canClaimFree ? StoreStrings.claim : StoreStrings.claimed,
                  isSmall: true,
                  width: 96,
                  style: GameButtonStyle.teal,
                  onPressed: canClaimFree
                      ? () => showClaimed(
                          context,
                          ref,
                          controller.claimFreeGift(),
                        )
                      : null,
                ),
              ),
              for (final product in catalog.of(ProductKind.daily))
                pack(
                  product,
                  Text(StoreStrings.dailyLeft(left(product), product.limit)),
                ),
              for (final product in catalog.of(ProductKind.weekly))
                pack(
                  product,
                  Text(StoreStrings.weeklyLeft(left(product), product.limit)),
                ),
              const SizedBox(height: 10),
              const StoreNote(StoreStrings.packRule),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StoreLink(
              StoreStrings.monthTotal,
              onTap: () =>
                  unawaited(Navigator.pushNamed(context, AppRoutes.totalPay)),
            ),
            const SizedBox(width: 16),
            // Bảng tỉ lệ nằm ở màn Chiêu Mộ, xem được trước khi rút.
            StoreLink(
              StoreStrings.recruitRates,
              onTap: () =>
                  unawaited(Navigator.pushNamed(context, AppRoutes.recruit)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row(
    this.name, {
    required this.status,
    required this.reward,
    required this.button,
  });

  final String name;
  final Widget status;
  final Reward reward;
  final Widget button;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PaperRow(
    child: Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: AppTextStyles.display(20))),
            DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
              child: status,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: RewardTiles(
                  ref.watch(rewardTilesProvider)(reward),
                  size: 48,
                ),
              ),
            ),
            const SizedBox(width: 8),
            button,
          ],
        ),
      ],
    ),
  );
}
