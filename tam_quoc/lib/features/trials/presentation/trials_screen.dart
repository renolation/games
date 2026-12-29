import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/day_countdown.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../daily_boss/daily_boss_di.dart';
import '../../pass/pass_di.dart';
import '../../puzzle/puzzle_di.dart';
import 'widgets/trial_card.dart';

/// Bảng Thí Luyện: các cách đánh có luật riêng.
class TrialsScreen extends ConsumerWidget {
  const TrialsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    String? lockOf(GameFeature feature) =>
        ref.watch(featureOpenProvider(feature))
        ? null
        : Stage.labelOf(feature.unlockStage);
    void go(String route) => unawaited(Navigator.pushNamed(context, route));

    final puzzleLog = ref.watch(puzzleLogProvider);
    final run = ref.watch(passRunProvider);
    final bossRules = ref.watch(dailyBossRulesProvider);
    final boss = bossRules.bosses[ref.watch(bossWeekdayProvider)];
    return GameScaffold(
      background: GameBackground.mountain,
      shade: const BoxDecoration(color: Color(0x66101818)),
      header: const ScreenTitleBar(
        AppStrings.trials,
        trailing: [
          MoneyChips([GameResource.jade]),
        ],
      ),
      bottom: BackFooter(
        actions: [
          if (ref.watch(featureOpenProvider(GameFeature.pass)))
            GameButton(
              AppStrings.passShop,
              style: GameButtonStyle.teal,
              width: 180,
              onPressed: () => go(AppRoutes.passShop),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
        children: [
          DayCountdown(
            until: ref.watch(nextPassDayProvider),
            builder: (left) => TrialCard(
              spot: 'trials.pass',
              title: AppStrings.pass,
              text: AppStrings.passHint,
              status: run == null
                  ? AppStrings.passNew
                  : run.isOver
                  ? AppStrings.passNext(left)
                  : AppStrings.passStatus(
                      run.pass + 1,
                      ref.watch(passRulesProvider).stages.length,
                      left,
                    ),
              button: run == null || run.isOver
                  ? AppStrings.passEnter
                  : AppStrings.passGo,
              color: const Color(0xFF8E2A1E),
              hero: heroes['quan_vu']!,
              unlockAt: lockOf(GameFeature.pass),
              hasNews: ref.watch(hasPassNewsProvider),
              onTap: () => go(AppRoutes.pass),
            ),
          ),
          TrialCard(
            spot: 'trials.boss',
            title: AppStrings.dailyBoss,
            text: AppStrings.bossToday(heroes[boss.heroId]!.name, boss.hint),
            status: AppStrings.turnsLeft(
              ref.watch(bossDayProvider).turns,
              bossRules.turns,
            ),
            button: AppStrings.enterFight,
            color: const Color(0xFF2F5D86),
            hero: heroes[boss.heroId]!,
            unlockAt: lockOf(GameFeature.dailyBoss),
            hasNews: ref.watch(hasBossNewsProvider),
            onTap: () => go(AppRoutes.dailyBoss),
          ),
          TrialCard(
            spot: 'trials.puzzle',
            title: AppStrings.puzzles,
            text: AppStrings.puzzleCardText,
            status: AppStrings.puzzleStatus(
              puzzleLog.solved,
              ref.watch(puzzleRulesProvider).puzzles.length,
              puzzleLog.stars,
            ),
            button: AppStrings.puzzleEnter,
            color: const Color(0xFF2F6B4C),
            hero: heroes['trieu_van']!,
            unlockAt: lockOf(GameFeature.puzzle),
            hasNews: ref.watch(hasPuzzleNewsProvider),
            onTap: () => go(AppRoutes.puzzles),
          ),
        ],
      ),
    );
  }
}
