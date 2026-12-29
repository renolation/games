import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/entities/game_resource.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/every_second.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../../../core/widgets/item_tile.dart';
import '../../../../core/widgets/reward_popup.dart';
import '../../../campaign/campaign_di.dart';
import '../../../inventory/inventory_di.dart';

/// Kinh nghiệm đang tích. Cùng một kho với Treo Máy, chỉ là thu ở chỗ khác.
class BarracksStore extends ConsumerWidget {
  const BarracksStore({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => EverySecond((context) {
    final (:time, :capacity, :reward) = ref
        .watch(campaignControllerProvider)
        .idleStore();
    final rate = ref
        .watch(idleRulesProvider)
        .expRate(
          ref.watch(campaignProvider),
          boost: ref.watch(idleBoostProvider).exp,
        );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.barracksExp,
                style: AppTextStyles.display(22),
              ),
            ),
            Text(AppStrings.perMinuteLong(formatDecimal(rate))),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ItemTile.resource(
              GameResource.exp,
              reward.resources[GameResource.exp],
              size: 60,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkProgressBar(time.inSeconds / capacity.inSeconds),
                  const SizedBox(height: 4),
                  Text(
                    time >= capacity
                        ? AppStrings.idleFull
                        : AppStrings.barracksFullIn(
                            formatCountdown(capacity - time),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            GameButton(
              AppStrings.collect,
              isSmall: true,
              width: 78,
              onPressed: reward.isEmpty
                  ? null
                  : () {
                      final got = ref
                          .read(campaignControllerProvider)
                          .claimIdle();
                      if (got == null) return;
                      unawaited(
                        showRewards(
                          context,
                          tiles: ref.read(rewardTilesProvider)(got),
                        ),
                      );
                    },
            ),
          ],
        ),
      ],
    );
  });
}
