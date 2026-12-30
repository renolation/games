import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../domain/services/store_rights.dart';
import '../store_controller.dart';
import '../store_di.dart';
import 'widgets/purchase_flow.dart';
import 'widgets/store_parts.dart';

/// Tích Nạp: quà theo tổng tiền nạp trong tháng.
class TotalPayScreen extends ConsumerWidget {
  const TotalPayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final steps = rights.catalog.monthTotals;
    final gifts = rights.monthGifts(StoreRights.monthOf(rights.now));
    final spent = rights.spentThisMonth;
    final next = steps.where((step) => step.price > spent).firstOrNull?.price;
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        StoreStrings.monthTotal,
        trailing: [MoneyChips()],
      ),
      bottom: const BackFooter(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          children: [
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          StoreStrings.spentMonth,
                          style: AppTextStyles.body.copyWith(fontSize: 18),
                        ),
                      ),
                      Text(
                        StoreStrings.price(spent),
                        style: AppTextStyles.display(20, color: AppColors.red),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  InkProgressBar(next == null ? 1 : spent / next, height: 9),
                  const SizedBox(height: 4),
                  Text(
                    next == null
                        ? StoreStrings.allReached
                        : StoreStrings.moreFor(
                            StoreStrings.price(next - spent),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                children: [
                  for (final (index, gift) in gifts.indexed)
                    PaperRow(
                      child: Row(
                        children: [
                          SizedBox(
                            width: 104,
                            child: Text(
                              StoreStrings.milestone(
                                StoreStrings.price(steps[index].price),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: RewardTiles(
                                ref.watch(rewardTilesProvider)(gift.reward),
                                size: 48,
                              ),
                            ),
                          ),
                          if (rights.canClaim(gift))
                            GameButton(
                              StoreStrings.claim,
                              isSmall: true,
                              width: 82,
                              onPressed: () => showClaimed(
                                context,
                                ref,
                                ref
                                    .read(storeControllerProvider)
                                    .claim(gift.key),
                              ),
                            )
                          else
                            Text(
                              gift.isReached
                                  ? StoreStrings.claimed
                                  : StoreStrings.notYet,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  const StoreNote(StoreStrings.monthRule),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
