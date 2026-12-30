import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../../../core/widgets/news_dot.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../inventory/inventory_di.dart';
import '../../domain/services/store_rights.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'hero_choice.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Cấp VIP hiện tại, quà và quyền của từng cấp, cách lên cấp không cần nạp.
class VipTab extends ConsumerStatefulWidget {
  const VipTab({super.key});

  @override
  ConsumerState<VipTab> createState() => _VipTabState();
}

class _VipTabState extends ConsumerState<VipTab> {
  late int _tier = () {
    final rights = ref.read(storeRightsProvider);
    final ready = rights.vipGifts.indexWhere(rights.canClaim);
    if (ready >= 0) return ready;
    return rights.vipLevel.clamp(0, rights.catalog.vip.length - 1);
  }();

  @override
  Widget build(BuildContext context) {
    final rights = ref.watch(storeRightsProvider);
    final catalog = rights.catalog;
    final level = rights.vipLevel;
    final next = level < catalog.vip.length ? catalog.vip[level].points : null;
    final tier = catalog.vip[_tier];
    final gift = rights.vipGifts[_tier];
    final freePerDay =
        catalog.questVipPoints + catalog.vipVideos * catalog.videoVipPoints;
    final missing = tier.points - rights.vipPoints;
    return Column(
      children: [
        StoreBanner(
          child: Row(
            children: [
              const GameIconView(GameIcon.crown, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vipSummary(rights),
                      style: AppTextStyles.display(
                        20,
                        color: AppColors.textOnDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkProgressBar(
                      next == null ? 1 : rights.vipPoints / next,
                      height: 9,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      next == null
                          ? StoreStrings.vipMax
                          : StoreStrings.pointsTo(
                              next - rights.vipPoints,
                              level + 1,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (var row = 0; row < catalog.vip.length; row += 5)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (var i = row; i < row + 5; i++) ...[
                  if (i > row) const SizedBox(width: 4),
                  Expanded(
                    child: i < catalog.vip.length
                        ? _TierButton(
                            i + 1,
                            isSelected: i == _tier,
                            isReached: i < level,
                            hasNews: rights.canClaim(rights.vipGifts[i]),
                            onTap: () => setState(() => _tier = i),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 6),
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      StoreStrings.vipPack(_tier + 1),
                      style: AppTextStyles.display(23),
                    ),
                  ),
                  Text(
                    StoreStrings.vipNeed(tier.points),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: RewardTiles(
                        ref.watch(rewardTilesProvider)(tier.reward),
                        size: 50,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (gift.isReached)
                    GameButton(
                      rights.canClaim(gift)
                          ? StoreStrings.claim
                          : StoreStrings.claimed,
                      isSmall: true,
                      width: 92,
                      onPressed: rights.canClaim(gift)
                          ? () => showClaimed(
                              context,
                              ref,
                              ref.read(storeControllerProvider).claim(gift.key),
                            )
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(StoreStrings.vipPerks, style: AppTextStyles.display(20)),
              const SizedBox(height: 4),
              for (final line in perkLines(tier.perks))
                Text('•  $line', style: const TextStyle(fontSize: 18)),
              if (_tier > 0)
                const Text(
                  StoreStrings.vipKeeps,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              if (missing > 0) ...[
                const SizedBox(height: 6),
                Text(
                  StoreStrings.vipDays((missing / freePerDay).ceil()),
                  style: const TextStyle(color: AppColors.good),
                ),
              ],
              ..._choices(rights),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(child: Text(StoreStrings.vipFree(freePerDay))),
              const SizedBox(width: 10),
              GameButton(
                StoreStrings.earnPoints,
                isSmall: true,
                width: 112,
                style: GameButtonStyle.teal,
                onPressed: () =>
                    unawaited(Navigator.pushNamed(context, AppRoutes.videos)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Quyền chọn tướng chỉ hiện nút khi đang dùng được.
  List<Widget> _choices(StoreRights rights) => [
    for (final (canChoose, isSsr) in [
      (rights.canChooseSr, false),
      (rights.canChooseSsr, true),
    ])
      if (canChoose)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Center(
            child: GameButton(
              isSsr ? StoreStrings.chooseSsr : StoreStrings.chooseSr,
              width: 190,
              onPressed: () =>
                  unawaited(chooseVipHero(context, ref, isSsr: isSsr)),
            ),
          ),
        ),
  ];
}

class _TierButton extends StatelessWidget {
  const _TierButton(
    this.level, {
    required this.isSelected,
    required this.isReached,
    required this.hasNews,
    required this.onTap,
  });

  final int level;
  final bool isSelected;
  final bool isReached;
  final bool hasNews;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isSelected,
    label: StoreStrings.vip(level),
    child: Stack(
      children: [
        Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.ink, width: 2),
            color: isSelected
                ? const Color(0xFFD9B565)
                : isReached
                ? AppColors.teal
                : const Color(0xFF3B3B38),
          ),
          child: Text(
            StoreStrings.vip(level),
            style: AppTextStyles.display(
              17,
              color: isSelected ? AppColors.ink : AppColors.paper,
            ),
          ),
        ),
        if (hasNews) const Positioned(right: 2, top: 2, child: NewsDot()),
      ],
    ),
  );
}
