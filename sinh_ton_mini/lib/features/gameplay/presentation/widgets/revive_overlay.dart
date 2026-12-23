import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/drawing/character_drawings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/character_view.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../ads/ads_di.dart';
import '../providers/run_notifier.dart';

class ReviveOverlay extends ConsumerWidget {
  const ReviveOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seconds = ref.watch(runProvider.select((run) => run.secondsSurvived));
    final adReady = ref.watch(
      adStatusProvider.select((status) => status.rewardedReady),
    );
    final notifier = ref.read(runProvider.notifier);
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: MenuLayout(
        children: [
          const Spacer(),
          const ScreenTitle(AppStrings.defeated, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            AppStrings.survivedFor(formatClock(seconds)),
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 40),
          CharacterView(draw: (canvas) => drawPlayer(canvas, 40), size: 80),
          const SizedBox(height: 56),
          if (adReady) ...[
            MenuButton(
              label: AppStrings.watchToRevive,
              subtitle: AppStrings.reviveReward,
              isPrimary: true,
              isVideo: true,
              height: 80,
              onPressed: () => ref
                  .read(adCoordinatorProvider)
                  .showRewarded(onEarned: notifier.revive),
            ),
            const SizedBox(height: 20),
          ],
          MenuButton(
            label: AppStrings.declineRevive,
            onPressed: notifier.declineRevive,
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
