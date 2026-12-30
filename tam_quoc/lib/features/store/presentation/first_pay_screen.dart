import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/store_catalog.dart';
import '../store_controller.dart';
import '../store_di.dart';
import 'widgets/purchase_flow.dart';
import 'widgets/store_parts.dart';

/// Nạp Lần Đầu: ba mức cộng dồn, mỗi mức nhận quà trong ba ngày.
class FirstPayScreen extends ConsumerStatefulWidget {
  const FirstPayScreen({super.key});

  @override
  ConsumerState<FirstPayScreen> createState() => _FirstPayScreenState();
}

class _FirstPayScreenState extends ConsumerState<FirstPayScreen> {
  late int _tier = () {
    final rights = ref.read(storeRightsProvider);
    final ready = rights.firstGifts.indexWhere(
      (tier) => tier.any(rights.canClaim),
    );
    if (ready >= 0) return ready;
    final next = rights.firstGifts.indexWhere((tier) => !tier.first.isReached);
    return next < 0 ? rights.firstGifts.length - 1 : next;
  }();

  @override
  Widget build(BuildContext context) {
    final rights = ref.watch(storeRightsProvider);
    final tiers = rights.catalog.firstPay;
    final tier = tiers[_tier];
    final gifts = rights.firstGifts[_tier];
    final hero = ref.watch(heroesProvider)[tier.heroId]!;
    final price = StoreStrings.price(tier.price);
    // Nút dẫn thẳng tới gói ngọc đủ cho mức này.
    final pack = rights.catalog
        .of(ProductKind.jade)
        .firstWhere((it) => it.price >= tier.price);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(StoreStrings.firstPay),
      bottom: const BackFooter(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          children: [
            PaperTabs(
              labels: [for (final it in tiers) StoreStrings.price(it.price)],
              current: _tier,
              onSelected: (tab) => setState(() => _tier = tab),
            ),
            SizedBox(
              height: 210,
              child: Row(
                children: [
                  Expanded(child: HeroFigure(hero.id, hero.role, height: 200)),
                  Expanded(
                    child: Text(
                      StoreStrings.gift(hero.name),
                      style: AppTextStyles.display(
                        34,
                        color: AppColors.textSelected,
                      ).copyWith(shadows: AppTextStyles.inkOutline),
                    ),
                  ),
                ],
              ),
            ),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    gifts.first.isReached
                        ? StoreStrings.reached
                        : StoreStrings.firstNeed(price),
                    style: AppTextStyles.display(20),
                  ),
                  const SizedBox(height: 6),
                  for (final (day, gift) in gifts.indexed)
                    PaperRow(
                      child: Row(
                        children: [
                          SizedBox(
                            width: 58,
                            child: Text(
                              StoreStrings.firstDay(day),
                              style: AppTextStyles.display(18),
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
                          const SizedBox(width: 6),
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
                  if (!gifts.first.isReached) ...[
                    const SizedBox(height: 12),
                    GameButton(
                      StoreStrings.payFor(StoreStrings.price(pack.price)),
                      width: 200,
                      onPressed: () =>
                          unawaited(buyProduct(context, ref, pack)),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const StoreNote(StoreStrings.firstRule),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
