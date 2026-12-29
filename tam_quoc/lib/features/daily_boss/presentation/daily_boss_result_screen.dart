import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/daily_boss.dart';

class DailyBossResultScreen extends ConsumerWidget {
  const DailyBossResultScreen(this.result, {super.key});

  final DailyBossResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    final light = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      fontSize: 17,
      shadows: AppTextStyles.inkOutline,
    );
    return GameScaffold(
      background: GameBackground.battlefield,
      shade: const BoxDecoration(color: Color(0xB3101414)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    RibbonBanner(
                      result.isRecord
                          ? AppStrings.newRecord
                          : AppStrings.bossDone,
                    ),
                    Text(AppStrings.totalDamage, style: light),
                    FittedBox(
                      child: Text(
                        formatCompact(result.damage),
                        style: AppTextStyles.display(
                          56,
                          color: const Color(0xFFFFD79A),
                        ).copyWith(shadows: AppTextStyles.inkOutline),
                      ),
                    ),
                    if (result.previousBest > 0)
                      Text(
                        AppStrings.previousBest(
                          formatCompact(result.previousBest),
                        ),
                        style: light,
                      ),
                    const SizedBox(height: 16),
                    _Panel(
                      children: [
                        Text(
                          AppStrings.topDamage,
                          style: AppTextStyles.display(21),
                        ),
                        for (final (id, percent) in result.shares.take(3))
                          if (heroes[id] case final hero?)
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Row(
                                children: [
                                  HeroFace(
                                    id,
                                    hero.role,
                                    hero.faction,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 5,
                                    child: Text(hero.name, maxLines: 1),
                                  ),
                                  Expanded(
                                    flex: 5,
                                    child: InkProgressBar(
                                      percent / 100,
                                      height: 8,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 48,
                                    child: Text(
                                      '$percent%',
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Panel(children: _tier(ref)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  AppStrings.rearrange,
                  style: GameButtonStyle.teal,
                  width: 164,
                  onPressed: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.formation,
                    arguments: LineupKind.trial,
                  ),
                ),
                const SizedBox(width: 14),
                CoachTarget(
                  'boss.done',
                  child: GameButton(
                    AppStrings.done,
                    width: 140,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _tier(WidgetRef ref) {
    final isUp = result.tier > result.tierBefore;
    final missing = result.missing;
    return [
      Text(
        result.isPractice
            ? AppStrings.bossPractice
            : isUp
            ? AppStrings.reachedTier(result.tier)
            : AppStrings.sameTier,
        style: AppTextStyles.display(21),
      ),
      const SizedBox(height: 2),
      Text(
        [
          if (result.isPractice) AppStrings.practiceNote,
          if (missing == null)
            AppStrings.topTier
          else
            AppStrings.damageToTier(formatCompact(missing), result.tier + 1),
        ].join(' '),
        style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
      ),
      if (!result.reward.isEmpty) ...[
        const SizedBox(height: 10),
        Center(
          child: RewardTiles(
            ref.watch(rewardTilesProvider)(result.reward),
            size: 50,
          ),
        ),
      ],
    ];
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );
}
