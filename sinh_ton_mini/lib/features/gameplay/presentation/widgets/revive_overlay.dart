import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../providers/run_notifier.dart';
import 'reward_button.dart';

class ReviveOverlay extends ConsumerWidget {
  const ReviveOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wave = ref.watch(runProvider.select((run) => run.wave));
    final skin = ref.read(progressRepositoryProvider).current.skin;
    final notifier = ref.read(runProvider.notifier);
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        children: [
          const Spacer(),
          const ScreenTitle(
            AppStrings.defeated,
            color: AppColors.danger,
            fontSize: 36,
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.diedAtWave(wave, Balance.waveCount),
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 24),
          Image.asset(skin.characterAsset, height: 208),
          const SizedBox(height: 32),
          RewardButton(
            label: AppStrings.watchToRevive,
            subtitle: AppStrings.reviveReward,
            note: AppStrings.unlimitedVideos,
            height: 76,
            onEarned: notifier.revive,
          ),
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
