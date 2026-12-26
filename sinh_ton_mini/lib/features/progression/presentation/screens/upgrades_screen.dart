import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../gameplay/domain/balance.dart';
import '../../domain/entities/permanent_upgrade.dart';
import '../providers/progress_notifier.dart';

/// Màn Nâng cấp vĩnh viễn: sáu loại trong lưới 2 cột, mua bằng xu.
class UpgradesScreen extends ConsumerWidget {
  const UpgradesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(progressProvider.select((p) => p.coins));
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.upgradesTitle),
          const SizedBox(height: 4),
          Text(
            AppStrings.coinCount(formatThousands(coins)),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          for (var row = 0; row < PermanentUpgradeType.values.length; row += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _UpgradeCard(PermanentUpgradeType.values[row]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _UpgradeCard(PermanentUpgradeType.values[row + 1]),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _UpgradeCard extends ConsumerWidget {
  const _UpgradeCard(this.type);

  final PermanentUpgradeType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final level = progress.levelOf(type);
    final cost = permanentUpgradeCost(type, level);
    final canBuy = progress.canBuy(type);
    final id = type.name;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.upgradeName(id),
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.upgradeEffect(id),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _Pips(level: level, max: Balance.permanentMaxLevel),
          const Spacer(),
          const SizedBox(height: 10),
          _BuyButton(
            cost: cost,
            canBuy: canBuy,
            onBuy: () => ref.read(progressProvider.notifier).buy(type),
          ),
        ],
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.level, required this.max});

  final int level;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < max; i++)
          Expanded(
            child: Container(
              height: 8,
              margin: EdgeInsets.only(right: i == max - 1 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < level ? AppColors.primary : AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}

class _BuyButton extends StatelessWidget {
  const _BuyButton({
    required this.cost,
    required this.canBuy,
    required this.onBuy,
  });

  final int? cost;
  final bool canBuy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final maxed = cost == null;
    return Opacity(
      opacity: canBuy ? 1 : 0.55,
      child: Material(
        color: canBuy ? AppColors.primary : AppColors.panel,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canBuy ? onBuy : null,
          child: SizedBox(
            width: double.infinity,
            height: 40,
            child: Center(
              child: Text(
                maxed
                    ? AppStrings.upgradeMaxed
                    : AppStrings.upgradeCostLabel(cost!),
                style: TextStyle(
                  color: canBuy ? AppColors.background : AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
