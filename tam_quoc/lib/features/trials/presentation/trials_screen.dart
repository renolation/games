import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../daily_boss/daily_boss_di.dart';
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
      bottom: const BackFooter(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
        children: [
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
        ],
      ),
    );
  }
}
