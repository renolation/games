import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/campaign_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/pass_rules.dart';
import '../pass_di.dart';

/// Đổi Quân Công: mỗi món có số lượt mỗi tuần.
class PassShopScreen extends ConsumerWidget {
  const PassShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => GameScaffold(
    background: GameBackground.room,
    header: const ScreenTitleBar(
      AppStrings.passShop,
      trailing: [
        MoneyChips([GameResource.merit]),
      ],
    ),
    bottom: const BackFooter(),
    body: Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            for (final offer in ref.watch(passRulesProvider).shop)
              _OfferRow(offer),
            const SizedBox(height: 10),
            Text(
              AppStrings.passShopNote,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OfferRow extends ConsumerWidget {
  const _OfferRow(this.offer);

  final PassOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(rewardTilesProvider)(
      ref.watch(bountyRewardProvider)(offer.bounty),
    );
    final week = ref.watch(todayProvider).week;
    final left =
        offer.limit - ref.watch(passLogProvider).boughtIn(week, offer.key);
    final isIdle = offer.bounty.idleMinutes > 0;
    final name = isIdle ? AppStrings.passOfferIdle : tiles.first.name;
    final what = [
      for (final tile in tiles)
        if (isIdle)
          '${tile.quantity} ${tile.name.toLowerCase()}'
        else if (tile.quantity.isNotEmpty)
          'x${tile.quantity}',
    ].join(', ');
    return PaperRow(
      child: Row(
        children: [
          ItemTile.data(tiles.first, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name),
                for (final line in [
                  if (what.isNotEmpty) what,
                  AppStrings.passOfferLeft(left, offer.limit),
                ])
                  Text(
                    line,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 15,
                      height: 1.2,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GameButton(
            '${offer.price}',
            width: 84,
            isSmall: true,
            onPressed: left <= 0
                ? null
                : () {
                    if (!ref.read(passControllerProvider).buyOffer(offer)) {
                      return showGameToast(context, AppStrings.passNoMerit);
                    }
                    ref.read(gameAudioProvider).play(SoundEffect.reward);
                    showGameToast(
                      context,
                      AppStrings.bought(
                        name,
                        isIdle ? '' : tiles.first.quantity,
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }
}
