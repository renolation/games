import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../../../core/widgets/lock_icon.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../inventory/inventory_di.dart';
import '../../domain/entities/store_catalog.dart';
import '../../domain/services/store_rights.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'purchase_flow.dart';
import 'store_parts.dart';

/// Chiến Lệnh: 30 cấp, hàng miễn phí ai cũng nhận được.
class PassTab extends ConsumerWidget {
  const PassTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final catalog = rights.catalog;
    final pass = catalog.only(ProductKind.pass);
    final free = rights.passGifts(isPaid: false);
    final paid = rights.passGifts(isPaid: true);
    final level = rights.passLevel;
    final need = catalog.passPointsPerLevel;
    final points = rights.book.passPoints - level * need;
    final isMax = level >= free.length;
    final ready = [...free, ...paid].where(rights.canClaim).toList();
    return Column(
      children: [
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 2),
                  gradient: const RadialGradient(
                    colors: [Color(0xFFD9582F), Color(0xFF7D1F16)],
                  ),
                ),
                child: Text(
                  '$level',
                  style: AppTextStyles.display(27, color: AppColors.textOnDark),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(StoreStrings.pass, style: AppTextStyles.display(22)),
                    Text(
                      isMax
                          ? StoreStrings.passMax
                          : StoreStrings.passPoints(
                              rights.seasonDaysLeft,
                              points,
                              need,
                            ),
                    ),
                    const SizedBox(height: 4),
                    InkProgressBar(isMax ? 1 : points / need, height: 9),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  StoreStrings.passRule,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textOnDark,
                    shadows: AppTextStyles.inkOutline,
                  ),
                ),
              ),
              if (ready.isNotEmpty)
                GameButton(
                  StoreStrings.claimAll,
                  width: 124,
                  onPressed: () => showClaimed(
                    context,
                    ref,
                    ref.read(storeControllerProvider).claimAll([
                      for (final gift in ready) gift.key,
                    ]),
                  ),
                )
              else if (!rights.hasPass)
                GameButton(
                  StoreStrings.openFor(StoreStrings.price(pass.price)),
                  width: 150,
                  onPressed: () => unawaited(buyProduct(context, ref, pass)),
                ),
            ],
          ),
        ),
        // Còn quà miễn phí chờ nhận thì nút mua xuống dưới, vẫn luôn có mặt.
        if (ready.isNotEmpty && !rights.hasPass)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GameButton(
              StoreStrings.openFor(StoreStrings.price(pass.price)),
              width: 180,
              style: GameButtonStyle.gold,
              onPressed: () => unawaited(buyProduct(context, ref, pass)),
            ),
          ),
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 44),
                  Expanded(
                    child: Text(
                      StoreStrings.passFree,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.display(18),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      StoreStrings.passPaid,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.display(18, color: AppColors.red),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (var index = 0; index < free.length; index++)
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${index + 1}',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.display(
                          21,
                          color: index < level
                              ? AppColors.ink
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(child: _Cell(free[index], rights)),
                    Expanded(
                      child: _Cell(
                        paid[index],
                        rights,
                        isGold: true,
                        isLocked: !rights.hasPass,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              const StoreNote(StoreStrings.testNote),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cell extends ConsumerWidget {
  const _Cell(
    this.gift,
    this.rights, {
    this.isGold = false,
    this.isLocked = false,
  });

  final StoreGift gift;
  final StoreRights rights;
  final bool isGold;
  final bool isLocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isClaimed = rights.book.claims.contains(gift.key);
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: isGold ? const Color(0xFFF0D595) : null,
        border: const Border(top: BorderSide(color: AppColors.paperLine)),
      ),
      child: gift.reward.isEmpty
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: gift.isReached && !isClaimed ? 1 : .6,
                  child: RewardTiles(
                    ref.watch(rewardTilesProvider)(gift.reward),
                    size: 46,
                  ),
                ),
                const SizedBox(width: 6),
                if (isClaimed)
                  Text(
                    '✓',
                    semanticsLabel: StoreStrings.claimed,
                    style: AppTextStyles.display(20, color: AppColors.good),
                  )
                else if (isLocked)
                  const LockIcon(),
              ],
            ),
    );
  }
}
