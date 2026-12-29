import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/item_tile.dart';
import '../../../../core/widgets/paper_row.dart';
import '../../../inventory/inventory_di.dart';
import '../../arena_di.dart';

/// Thưởng cuối mùa theo hạng.
class ArenaPrizes extends ConsumerWidget {
  const ArenaPrizes(this.rank, {super.key});

  /// Hạng đang đứng, để tô mức thưởng sẽ nhận.
  final int rank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prizes = ref.watch(arenaRulesProvider).prizes;
    final tilesOf = ref.watch(rewardTilesProvider);
    var from = 1;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        for (final (index, (:top, :reward)) in prizes.indexed)
          () {
            final first = from;
            from = top + 1;
            final isMine = rank >= first && rank <= top;
            return PaperRow(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      index == prizes.length - 1
                          ? AppStrings.arenaOthers
                          : AppStrings.arenaRanks(first, top),
                      style: AppTextStyles.display(
                        20,
                        color: isMine ? AppColors.red : AppColors.ink,
                      ),
                    ),
                  ),
                  for (final tile in tilesOf(reward))
                    Padding(
                      padding: const EdgeInsets.only(left: 9),
                      child: ItemTile.data(tile, size: 50),
                    ),
                ],
              ),
            );
          }(),
        const SizedBox(height: 12),
        Text(
          AppStrings.arenaPrizeRule,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
