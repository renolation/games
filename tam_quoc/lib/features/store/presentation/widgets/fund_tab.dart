import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/entities/game_resource.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/paper_row.dart';
import '../../../campaign/domain/entities/stage.dart';
import '../../domain/entities/store_catalog.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Quỹ Trưởng Thành: mua một lần, qua ải tới đâu lấy ngọc tới đó.
class FundTab extends ConsumerWidget {
  const FundTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final fund = rights.catalog.only(ProductKind.fund);
    return Column(
      children: [
        StoreBanner(
          color: const Color(0xFF7D2A20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      StoreStrings.fund,
                      style: AppTextStyles.display(
                        22,
                        color: AppColors.textOnDark,
                      ),
                    ),
                    Text(StoreStrings.fundLine(fundTotal(rights.catalog))),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GameButton(
                rights.hasFund
                    ? StoreStrings.owned
                    : StoreStrings.price(fund.price),
                width: 112,
                style: GameButtonStyle.gold,
                onPressed: rights.hasFund
                    ? null
                    : () => unawaited(buyProduct(context, ref, fund)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: [
              for (final (index, gift) in rights.fundGifts.indexed)
                PaperRow(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 104,
                          child: Text(
                            StoreStrings.clearedStage(
                              Stage.labelOf(rights.catalog.fund[index].stage),
                            ),
                            style: AppTextStyles.body.copyWith(fontSize: 18),
                          ),
                        ),
                        const GameIconView(GameIcon.jade, size: 26),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            formatThousands(
                              gift.reward.resources[GameResource.jade],
                            ),
                            style: AppTextStyles.body.copyWith(fontSize: 18),
                          ),
                        ),
                        if (rights.canClaim(gift))
                          GameButton(
                            StoreStrings.claim,
                            isSmall: true,
                            width: 84,
                            onPressed: () => showClaimed(
                              context,
                              ref,
                              ref.read(storeControllerProvider).claim(gift.key),
                            ),
                          )
                        else
                          Text(
                            gift.isReached
                                ? StoreStrings.claimed
                                : rights.stagesCleared >=
                                      rights.catalog.fund[index].stage
                                ? StoreStrings.buyFund
                                : StoreStrings.notYet,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
