import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../inventory/inventory_di.dart';
import '../campaign_di.dart';
import '../domain/entities/stage.dart';

/// Kho treo máy: đã tích bao lâu, được gì.
Future<void> showIdlePopup(BuildContext context) => showGamePopup<void>(
  context,
  title: AppStrings.idle,
  builder: (_) => const _IdleStoreView(),
);

class _IdleStoreView extends ConsumerStatefulWidget {
  const _IdleStoreView();

  @override
  ConsumerState<_IdleStoreView> createState() => _IdleStoreViewState();
}

class _IdleStoreViewState extends ConsumerState<_IdleStoreView> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _claim() {
    final reward = ref.read(campaignControllerProvider).claimIdle();
    if (reward == null) return;
    final navigator = Navigator.of(context)..pop();
    unawaited(
      showRewards(
        navigator.context,
        tiles: ref.read(rewardTilesProvider)(reward),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (:time, :capacity, :reward) = ref
        .watch(campaignControllerProvider)
        .idleStore();
    final progress = ref.watch(campaignProvider);
    final rules = ref.watch(idleRulesProvider);
    final boost = ref.watch(idleBoostProvider);
    final isFull = time >= capacity;
    return Column(
      children: [
        Text(
          formatCountdown(time),
          style: AppTextStyles.display(44, color: AppColors.red),
        ),
        Text(
          AppStrings.idleCapacity(
            capacity.inHours,
            Stage.labelOf(progress.normalCleared),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        InkProgressBar(time.inSeconds / capacity.inSeconds),
        const SizedBox(height: 14),
        SizedBox(
          height: 62,
          child: reward.isEmpty
              ? const Center(child: Text(AppStrings.idleEmpty))
              : RewardTiles(ref.watch(rewardTilesProvider)(reward)),
        ),
        const SizedBox(height: 12),
        Text(
          isFull
              ? AppStrings.idleFull
              : AppStrings.idleRate(
                  formatDecimal(rules.goldRate(progress, boost: boost.gold)),
                  formatDecimal(rules.expRate(progress, boost: boost.exp)),
                ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            GameButton(
              AppStrings.watchVideo,
              style: GameButtonStyle.teal,
              width: 140,
              onPressed: () =>
                  unawaited(Navigator.pushNamed(context, AppRoutes.videos)),
            ),
            CoachTarget(
              'idle.claim',
              child: GameButton(
                AppStrings.claim,
                width: 140,
                onPressed: reward.isEmpty ? null : _claim,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
