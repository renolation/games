import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../providers/run_notifier.dart';

/// Màn "Qua màn" sau khi xong một màn thường (màn 1–9 của bản đồ). Báo ngọc
/// nhặt được, thưởng qua màn và nhắc đã lưu, rồi đưa người chơi sang Lên cấp
/// hoặc Cửa hàng.
class LevelClearedOverlay extends ConsumerWidget {
  const LevelClearedOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(runProvider);
    final notifier = ref.read(runProvider.notifier);
    final skin = ref.read(progressRepositoryProvider).current.skin;
    final picks = run.wallet.pendingUpgrades;
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          const Spacer(),
          Text(
            AppStrings.mapName(run.mapIndex),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
          ),
          const SizedBox(height: 6),
          ScreenTitle(AppStrings.levelClearedTitle(run.wave), fontSize: 38),
          const SizedBox(height: 18),
          _WaveProgress(cleared: run.wave, total: Balance.waveCount),
          const SizedBox(height: 10),
          Image.asset(skin.characterAsset, height: 184),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _ClearRow(
                  AppStrings.gemsCollected,
                  '+${formatThousands(run.gemsThisWave)}',
                  AppColors.xp,
                ),
                _ClearRow(
                  AppStrings.clearBonus,
                  '+${Balance.levelClearGems}',
                  AppColors.xp,
                ),
                _ClearRow(
                  AppStrings.gemsLeftBehind,
                  formatThousands(run.gemsLeftBehind),
                  AppColors.danger,
                ),
                _ClearRow(
                  AppStrings.upgradePicks,
                  '$picks',
                  AppColors.primary,
                  isLast: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.savedResumeHint(run.wave + 1),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 18),
          MenuButton(
            label: picks > 0
                ? AppStrings.chooseUpgradeCta
                : AppStrings.enterShopCta,
            isPrimary: true,
            height: 64,
            onPressed: notifier.continueAfterClear,
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

/// Thanh tiến độ 10 ô, tô xanh các màn đã qua.
class _WaveProgress extends StatelessWidget {
  const _WaveProgress({required this.cleared, required this.total});

  final int cleared;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: i < cleared ? AppColors.slime : AppColors.line,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ClearRow extends StatelessWidget {
  const _ClearRow(
    this.label,
    this.value,
    this.valueColor, {
    this.isLast = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
