import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/resource_sources.dart';
import '../domain/entities/roster_hero.dart';
import '../domain/services/hero_training.dart';
import '../heroes_controller.dart';
import '../heroes_di.dart';
import 'widgets/hero_care_layout.dart';
import 'widgets/stat_change_row.dart';

/// Bồi dưỡng: lên cấp cho một tướng đang có.
class HeroTrainingScreen extends ConsumerWidget {
  const HeroTrainingScreen(this.heroId, {super.key});

  final String heroId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(rosterHeroProvider(heroId))!;
    return HeroCareLayout(
      title: AppStrings.train,
      hero: hero,
      tab: HeroCareTab.training,
      resources: const [GameResource.gold, GameResource.exp],
      panel: _LevelPanel(hero),
    );
  }
}

class _LevelPanel extends ConsumerWidget {
  const _LevelPanel(this.hero);

  final RosterHero hero;

  void _levelUp(BuildContext context, WidgetRef ref, int times) {
    final steps = ref
        .read(heroesControllerProvider)
        .levelUp(hero.id, times: times);
    if (steps > 0) return;
    final cost = ref.read(heroEconomyProvider).levelCost(hero.owned.level);
    unawaited(
      showNotEnough(
        context,
        cost: cost,
        wallet: ref.read(walletProvider),
        sources: resourceSources(context, ref),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = hero.owned;
    final block = ref
        .watch(heroTrainingProvider)
        .levelBlock(
          owned,
          ref.watch(walletProvider),
          maxLevel: ref.watch(maxHeroLevelProvider),
        );
    final isCapped =
        block == TrainingBlock.levelCap || block == TrainingBlock.maxLevel;
    final next = isCapped
        ? null
        : hero.withOwned(owned.copyWith(level: owned.level + 1)).stats;
    final stats = hero.stats;
    final goal = ref.watch(trainGoalProvider);
    // Được dẫn thì một lần bấm là tới cấp cần, khỏi bấm từng cấp cho cả đội.
    final jump = goal != null && goal > owned.level ? goal - owned.level : 1;

    return PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                AppStrings.levelOf(owned.level, owned.levelCap),
                style: AppTextStyles.display(24),
              ),
              const SizedBox(width: 12),
              Expanded(child: InkProgressBar(owned.level / owned.levelCap)),
            ],
          ),
          const SizedBox(height: 6),
          StatChangeRow(AppStrings.attack, stats.attack, next?.attack),
          StatChangeRow(AppStrings.health, stats.health, next?.health),
          StatChangeRow(AppStrings.defense, stats.defense, next?.defense),
          const SizedBox(height: 10),
          if (isCapped)
            SizedBox(
              width: double.infinity,
              height: 118,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    block == TrainingBlock.maxLevel
                        ? AppStrings.maxLevelReached
                        : AppStrings.levelCapReached(owned.level),
                    textAlign: TextAlign.center,
                  ),
                  if (block == TrainingBlock.levelCap) ...[
                    const SizedBox(height: 14),
                    CoachTarget(
                      'train.breakthrough',
                      child: GameButton(
                        AppStrings.goBreakthroughNow,
                        width: 200,
                        onPressed: () => unawaited(
                          Navigator.pushNamed(
                            context,
                            AppRoutes.heroBreakthrough,
                            arguments: hero.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else ...[
            Row(
              children: [
                for (final MapEntry(key: resource, value: amount)
                    in ref
                        .watch(heroEconomyProvider)
                        .levelCost(owned.level)
                        .entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ItemTile.resource(resource, amount),
                  ),
                Expanded(
                  child: Text(
                    AppStrings.nextLevelCost,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CoachTarget(
                  'train.one',
                  child: GameButton(
                    jump == 1
                        ? AppStrings.levelOne
                        : AppStrings.levelGoal(owned.level + jump),
                    style: GameButtonStyle.teal,
                    width: 140,
                    onPressed: () => _levelUp(context, ref, jump),
                  ),
                ),
                const SizedBox(width: 12),
                CoachTarget(
                  'train.five',
                  child: GameButton(
                    AppStrings.levelFive,
                    width: 140,
                    onPressed: () => _levelUp(context, ref, 5),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
