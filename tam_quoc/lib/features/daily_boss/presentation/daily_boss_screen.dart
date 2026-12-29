import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/opener_row.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/battle_mission.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../campaign/campaign_di.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../daily_boss_di.dart';
import '../domain/entities/daily_boss.dart';

/// Trùm Mỗi Ngày: xem luật, xếp đội, đánh nháp hoặc đánh tính điểm.
class DailyBossScreen extends ConsumerStatefulWidget {
  const DailyBossScreen({super.key});

  @override
  ConsumerState<DailyBossScreen> createState() => _DailyBossScreenState();
}

class _DailyBossScreenState extends ConsumerState<DailyBossScreen> {
  /// Trùm đang xem; null là trùm hôm nay.
  int? _viewed;

  void _fight(BattleMission? Function() create) {
    if (ref.read(squadProvider(LineupKind.trial)).isEmpty) {
      return showGameToast(context, AppStrings.teamEmpty);
    }
    final mission = create();
    if (mission == null) {
      return showGameToast(context, AppStrings.bossNoTurns);
    }
    unawaited(
      Navigator.pushNamed(context, AppRoutes.battle, arguments: mission),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(dailyBossRulesProvider);
    final today = ref.watch(bossWeekdayProvider);
    final weekday = _viewed ?? today;
    final boss = rules.bosses[weekday];
    final profile = ref.watch(heroesProvider)[boss.heroId]!;
    final controller = ref.watch(dailyBossControllerProvider);
    final squad = ref.watch(squadProvider(LineupKind.trial));
    return GameScaffold(
      background: GameBackground.battlefield,
      shade: const BoxDecoration(color: Color(0x40101818)),
      header: const ScreenTitleBar(
        AppStrings.dailyBoss,
        trailing: [
          MoneyChips([GameResource.jade]),
        ],
      ),
      bottom: BackFooter(
        actions: [
          CoachTarget(
            'boss.team',
            child: GameButton(
              AppStrings.arrangeTeam,
              style: GameButtonStyle.teal,
              width: 140,
              onPressed: () => unawaited(
                Navigator.pushNamed(
                  context,
                  AppRoutes.formation,
                  arguments: LineupKind.trial,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        child: Column(
          children: [
            _Week(
              bosses: rules.bosses,
              today: today,
              viewed: weekday,
              onSelected: (day) => setState(() => _viewed = day),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: HeroFigure(profile.id, profile.role, isFlipped: true),
              ),
            ),
            OpenerRow(
              opener: switch (ref.watch(bossOpenerProvider)) {
                null => null,
                final hero => hero.profile.badge,
              },
              team: [
                for (final hero in squad.heroes.values) hero.profile.badge,
              ],
              onChosen: controller.chooseOpener,
            ),
            const SizedBox(height: 8),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Rule(
                    boss,
                    profile.name,
                    turns: weekday == today
                        ? AppStrings.turnsLeft(
                            ref.watch(bossDayProvider).turns,
                            rules.turns,
                          )
                        : '',
                  ),
                  const SizedBox(height: 8),
                  if (weekday == today)
                    _Today(boss)
                  else
                    Text(
                      '${AppStrings.bossRecord}: ${_recordOf(boss)}\n'
                      '${AppStrings.bossOtherDay}',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CoachTarget(
                        'boss.practice',
                        child: GameButton(
                          AppStrings.bossPractice,
                          style: GameButtonStyle.teal,
                          width: 146,
                          onPressed: () =>
                              _fight(() => controller.practiceMission(weekday)),
                        ),
                      ),
                      if (weekday == today) ...[
                        const SizedBox(width: 12),
                        CoachTarget(
                          'boss.score',
                          child: GameButton(
                            AppStrings.bossScore,
                            width: 146,
                            onPressed: () => _fight(controller.scoredMission),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _recordOf(DailyBoss boss) =>
      switch (ref.watch(dailyBossLogProvider).records[boss.heroId]) {
        null => AppStrings.bossNoRecord,
        final record => formatCompact(record),
      };
}

class _Rule extends StatelessWidget {
  const _Rule(this.boss, this.name, {required this.turns});

  final DailyBoss boss;
  final String name;
  final String turns;

  @override
  Widget build(BuildContext context) => CoachTarget(
    'boss.rule',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: AppTextStyles.display(26))),
            Text(
              turns,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            text: '${boss.ruleName}: ',
            style: const TextStyle(color: AppColors.red),
            children: [
              TextSpan(
                text: boss.ruleText,
                style: const TextStyle(color: AppColors.ink),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Điểm hôm nay, mốc kế và quà của mốc đó.
class _Today extends ConsumerWidget {
  const _Today(this.boss);

  final DailyBoss boss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(dailyBossRulesProvider);
    final day = ref.watch(bossDayProvider);
    final power = ref.watch(bossPowerProvider);
    final muted = AppTextStyles.body.copyWith(
      color: AppColors.textMuted,
      fontSize: 15,
      height: 1.2,
    );
    final next = day.tier < rules.tiers.length ? day.tier + 1 : null;
    final goal = rules.damageFor(boss, next ?? rules.tiers.length, power);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: Text(AppStrings.bossBestToday)),
            Text(formatCompact(day.best)),
          ],
        ),
        const SizedBox(height: 4),
        InkProgressBar(day.best / goal),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.bossTier(day.tier, rules.tiers.length),
                style: muted,
              ),
            ),
            if (next != null)
              Text(
                AppStrings.bossNextTier(next, formatCompact(goal)),
                style: muted,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          next == null
              ? AppStrings.bossAllTiers
              : '${AppStrings.bossTierGift(next)} ${AppStrings.bossGiftHint}',
          style: muted,
        ),
        if (next != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              for (final tile in ref.watch(rewardTilesProvider)(
                ref.watch(bountyRewardProvider)(rules.tiers[next - 1].bounty),
              ))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ItemTile.data(tile, size: 46),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({
    required this.bosses,
    required this.today,
    required this.viewed,
    required this.onSelected,
  });

  final List<DailyBoss> bosses;
  final int today;
  final int viewed;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (day, boss) in bosses.indexed)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GameTap(
              selected: day == viewed,
              label: '${AppStrings.weekdays[day]}, ${boss.shortName}',
              onTap: () => onSelected(day),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: day == viewed
                      ? AppColors.gold
                      : const Color(0xE614292A),
                  border: Border.all(
                    color: day == today ? AppColors.star : AppColors.ink,
                    width: day == today ? 3 : 2,
                  ),
                ),
                child: FittedBox(
                  child: Text(
                    '${AppStrings.weekdays[day]}\n${boss.shortName}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 15,
                      height: 1.15,
                      color: day == viewed
                          ? AppColors.ink
                          : AppColors.textOnDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
