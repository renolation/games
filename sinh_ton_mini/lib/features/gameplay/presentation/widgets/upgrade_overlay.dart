import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../ads/ads_di.dart';
import '../../domain/entities/upgrade_type.dart';
import '../providers/run_notifier.dart';

class UpgradeOverlay extends ConsumerWidget {
  const UpgradeOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(runProvider);
    final notifier = ref.read(runProvider.notifier);
    final adReady = ref.watch(
      adStatusProvider.select((status) => status.rewardedReady),
    );
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: MenuLayout(
        children: [
          const Spacer(),
          ScreenTitle(AppStrings.levelUp(run.level)),
          const SizedBox(height: 8),
          const Text(
            AppStrings.chooseUpgrade,
            style: TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 32),
          for (final option in run.options) ...[
            MenuButton(
              label: _title(option),
              subtitle: AppStrings.upgradeLevel(run.upgrades[option] ?? 0),
              height: 104,
              onPressed: () => notifier.chooseUpgrade(option),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 24),
          if (!run.rerollUsed && adReady)
            MenuButton(
              label: AppStrings.watchToReroll,
              subtitle: AppStrings.oncePerRun,
              isVideo: true,
              onPressed: () => ref
                  .read(adCoordinatorProvider)
                  .showRewarded(onEarned: notifier.rerollUpgrades),
            ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  String _title(UpgradeType type) => switch (type) {
    UpgradeType.damage => AppStrings.upgradeDamage,
    UpgradeType.fireRate => AppStrings.upgradeFireRate,
    UpgradeType.moveSpeed => AppStrings.upgradeMoveSpeed,
    UpgradeType.maxHp => AppStrings.upgradeMaxHp,
    UpgradeType.extraBullet => AppStrings.upgradeExtraBullet,
    UpgradeType.magnet => AppStrings.upgradeMagnet,
  };
}
