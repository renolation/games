import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/store_catalog.dart';
import '../store_controller.dart';
import '../store_di.dart';
import 'widgets/purchase_flow.dart';
import 'widgets/store_labels.dart';
import 'widgets/store_parts.dart';

/// Mời gói phá ải của [chapter]. Nút bỏ qua to bằng nút mua.
Future<void> showStageOffer(
  BuildContext context,
  WidgetRef ref,
  int chapter,
) async {
  final product = ref
      .read(storeCatalogProvider)
      .of(ProductKind.stage)
      .firstWhere((it) => it.chapter == chapter);
  final controller = ref.read(storeControllerProvider);
  final buys = await showGamePopup<bool>(
    context,
    title: StoreStrings.cleared(chapter),
    builder: (_) => Column(
      children: [
        Text(productName(product), style: AppTextStyles.display(26)),
        const SizedBox(height: 14),
        RewardTiles(ref.read(rewardTilesProvider)(product.reward)),
        const SizedBox(height: 14),
        EverySecond((_) {
          final left = controller.rights().stageOfferLeft(chapter);
          return Text(
            left == null
                ? StoreStrings.soldOut
                : StoreStrings.offerLeft(formatCountdown(left)),
            style: AppTextStyles.display(20, color: AppColors.red),
          );
        }),
        const SizedBox(height: 8),
        const StoreNote(StoreStrings.offerText),
      ],
    ),
    actions: (context) => [
      GameButton(
        StoreStrings.later,
        style: GameButtonStyle.teal,
        width: 140,
        onPressed: () => Navigator.pop(context),
      ),
      GameButton(
        StoreStrings.price(product.price),
        width: 140,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
  if (buys == true && context.mounted) {
    unawaited(buyProduct(context, ref, product));
  }
}
