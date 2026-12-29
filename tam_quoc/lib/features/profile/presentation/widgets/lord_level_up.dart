import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_audio.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/core_di.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../../core/widgets/ribbon_banner.dart';
import '../../../inventory/inventory_di.dart';

/// Báo chúa công lên cấp. Quà đã vào túi trước khi mở cửa sổ này.
Future<void> showLordLevelUp(
  BuildContext context,
  ({int level, Reward reward}) up,
) {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(gameAudioProvider).play(SoundEffect.levelUp);
  final tiles = container.read(rewardTilesProvider)(up.reward);
  return showGeneralDialog<void>(
    context: context,
    barrierColor: const Color(0xF0101E20),
    transitionDuration: const Duration(milliseconds: 160),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, _) => SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Material(
            type: MaterialType.transparency,
            textStyle: AppTextStyles.body,
            child: Column(
              children: [
                const RibbonBanner(AppStrings.lordLevelUp),
                _LevelBadge(up.level),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: PaperPanel(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          AppStrings.lordLevelHint,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.levelUpGifts,
                          style: AppTextStyles.display(21),
                        ),
                        const SizedBox(height: 10),
                        RewardTiles(tiles, size: 62),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                GameButton(
                  AppStrings.claim,
                  width: 170,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge(this.level);

  final int level;

  @override
  Widget build(BuildContext context) => Container(
    width: 140,
    height: 140,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        colors: [Color(0xFFD9582F), Color(0xFF7D1F16)],
      ),
      border: Border.all(color: AppColors.gold, width: 5),
      boxShadow: const [
        BoxShadow(color: Color(0xB3F0A03A), blurRadius: 40),
        BoxShadow(color: AppColors.ink, spreadRadius: 3),
      ],
    ),
    child: Text(
      '$level',
      style: AppTextStyles.display(66, color: AppColors.textOnDark),
    ),
  );
}
