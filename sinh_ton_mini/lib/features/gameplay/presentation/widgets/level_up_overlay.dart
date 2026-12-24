import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/entities/upgrade_card.dart';
import '../providers/run_notifier.dart';
import '../screens/odds_screen.dart';
import 'reward_button.dart';
import 'stat_format.dart';

/// Chọn thẻ nâng cấp sau mỗi đợt, tới khi dùng hết lượt.
class LevelUpOverlay extends ConsumerStatefulWidget {
  const LevelUpOverlay({super.key});

  @override
  ConsumerState<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends ConsumerState<LevelUpOverlay> {
  /// Số video đã xem ở lượt chọn này.
  int _watched = 0;

  void _choose(UpgradeCard card) {
    setState(() => _watched = 0);
    ref.read(runProvider.notifier).chooseUpgrade(card);
  }

  void _reroll() {
    setState(() => _watched++);
    ref.read(runProvider.notifier).rerollUpgrades();
  }

  @override
  Widget build(BuildContext context) {
    final (wave, wallet, cards) = ref.watch(
      runProvider.select((run) => (run.wave, run.wallet, run.cards)),
    );
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          ScreenTitle(AppStrings.levelUp(wallet.choosingLevel)),
          const SizedBox(height: 4),
          Text(
            AppStrings.picksLeft(wave, wallet.pendingUpgrades),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 16),
          for (final card in cards) ...[
            _CardButton(card: card, onTap: () => _choose(card)),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          RewardButton(
            label: AppStrings.watchToReroll,
            subtitle: AppStrings.unlimitedVideos,
            note: _watched == 0
                ? AppStrings.rerollNote
                : AppStrings.rerollsWatched(_watched),
            height: 68,
            onEarned: _reroll,
          ),
          LinkButton(
            AppStrings.upgradeOddsLink,
            onPressed: () => OddsScreen.open(context, OddsTab.upgrades),
          ),
        ],
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({required this.card, required this.onTap});

  final UpgradeCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.tiers[card.tier.index];
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                GameIcon(card.stat, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.statName(card.stat.name),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.tier(card.tier.index),
                        style: TextStyle(color: color, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatStatChange(card.stat, card.amount),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
