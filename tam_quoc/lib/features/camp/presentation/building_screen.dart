import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tab_bar.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/resource_sources.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../heroes/domain/entities/gear.dart';
import '../camp_di.dart';
import '../domain/entities/camp.dart';
import 'widgets/barracks_store.dart';
import 'widgets/building_art.dart';

/// Một công trình: đang cho gì, lên cấp thì được gì, còn thiếu gì.
class BuildingScreen extends ConsumerWidget {
  const BuildingScreen(this.building, {super.key});

  final Building building;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(campProvider).levelOf(building);
    return GameScaffold(
      background: GameBackground.camp,
      shade: const BoxDecoration(color: Color(0x6114292A)),
      header: ScreenTitleBar(
        AppStrings.building(building.name),
        trailing: const [
          MoneyChips([GameResource.gold]),
        ],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Column(
          children: [
            Expanded(child: BuildingArt(building)),
            _LevelPlate(level),
            const SizedBox(height: 14),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (building == Building.barracks)
                    const BarracksStore()
                  else
                    Text(
                      AppStrings.buildingHint(building.name),
                      style: AppTextStyles.body.copyWith(fontSize: 17),
                    ),
                  const SizedBox(height: 12),
                  if (level >= CampRules.maxLevel)
                    Text(
                      AppStrings.buildingMax,
                      style: AppTextStyles.display(22),
                    )
                  else
                    _Upgrade(building, level),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelPlate extends StatelessWidget {
  const _LevelPlate(this.level);

  final int level;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFF1B3334),
      border: Border.all(color: AppColors.ink, width: 2),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.gold, width: 1.5, strokeAlign: -2),
    ),
    child: Text(
      AppStrings.level(level),
      style: AppTextStyles.display(21, color: AppColors.textOnDark),
    ),
  );
}

class _Upgrade extends ConsumerWidget {
  const _Upgrade(this.building, this.level);

  final Building building;
  final int level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(campRulesProvider);
    final camp = ref.watch(campProvider);
    final cleared = ref.watch(campaignProvider).normalCleared;
    final needs = rules.needsFor(building, camp, cleared);
    final work = camp.work;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.levelUpTo(level + 1), style: AppTextStyles.display(22)),
        for (final (name, before, after) in _gains(ref, rules))
          _Gain(name, before, after),
        const SizedBox(height: 6),
        for (final need in needs) _Need(need, camp),
        const SizedBox(height: 14),
        SizedBox(
          height: 56,
          child: work?.building == building
              ? _Working(work!)
              : _action(context, ref, rules, needs, work),
        ),
      ],
    );
  }

  Iterable<(String, String, String)> _gains(WidgetRef ref, CampRules rules) {
    final idle = ref.watch(idleRulesProvider);
    final progress = ref.watch(campaignProvider);
    String gold(int level) =>
        formatDecimal(idle.goldRate(progress, boost: rules.boostAt(level)));
    String exp(int level) =>
        formatDecimal(idle.expRate(progress, boost: rules.boostAt(level)));
    GearQuality quality(int level) =>
        GearQuality.values[rules.forgeLevels.lastIndexWhere(
          (need) => level >= need,
        )];
    final next = level + 1;
    return switch (building) {
      Building.hall => [
        (AppStrings.campCap, '$level', '$next'),
        (AppStrings.goldPerMinute, gold(level), gold(next)),
      ],
      Building.barracks => [(AppStrings.expPerMinute, exp(level), exp(next))],
      Building.forge => [
        (
          AppStrings.forgeQuality,
          AppStrings.gearQuality(quality(level)),
          AppStrings.gearQuality(quality(next)),
        ),
      ],
      Building.shop => [
        (
          AppStrings.shopDiscount,
          '${rules.discountAt(level)}%',
          '${rules.discountAt(next)}%',
        ),
      ],
    };
  }

  Widget _action(
    BuildContext context,
    WidgetRef ref,
    CampRules rules,
    List<BuildNeed> needs,
    BuildWork? work,
  ) {
    final missing = needs.where((need) => !need.isMet).firstOrNull;
    final cost = rules.costOf(building, level);
    final button = switch (missing) {
      BuildingNeed(:final building) => GameButton(
        AppStrings.goToPlace(AppStrings.building(building.name)),
        width: 210,
        onPressed: () => unawaited(
          Navigator.pushReplacementNamed(
            context,
            AppRoutes.building,
            arguments: building,
          ),
        ),
      ),
      StageNeed() => GameButton(
        AppStrings.goToStages,
        width: 210,
        onPressed: () {
          ref.read(homeTabProvider.notifier).open(GameTab.campaign);
          Navigator.popUntil(context, (route) => route.isFirst);
        },
      ),
      null when work != null => GameButton(
        AppStrings.build,
        subtitle: AppStrings.builderBusy(
          AppStrings.building(work.building.name),
        ),
        width: 210,
        onPressed: null,
      ),
      null => GameButton(
        AppStrings.build,
        subtitle: ref.watch(campProvider).hasBuilt
            ? AppStrings.duration(rules.timeAt(level))
            : AppStrings.firstBuildNow,
        width: 210,
        onPressed: () => _build(context, ref),
      ),
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ItemTile.resource(GameResource.gold, cost[GameResource.gold], size: 52),
        const SizedBox(width: 14),
        CoachTarget('camp.build', child: button),
      ],
    );
  }

  void _build(BuildContext context, WidgetRef ref) {
    switch (ref.read(campControllerProvider).build(building)) {
      case BuildResult.finished:
        ref.read(gameAudioProvider).play(SoundEffect.levelUp);
        showGameToast(
          context,
          AppStrings.buildingDone(
            AppStrings.building(building.name),
            level + 1,
          ),
        );
      case BuildResult.started:
        ref.read(gameAudioProvider).play(SoundEffect.levelUp);
      case BuildResult.notReady:
        break;
      case BuildResult.notEnough:
        unawaited(
          showNotEnough(
            context,
            cost: ref.read(campRulesProvider).costOf(building, level),
            wallet: ref.read(walletProvider),
            sources: resourceSources(context, ref),
          ),
        );
    }
  }
}

class _Gain extends StatelessWidget {
  const _Gain(this.name, this.before, this.after);

  final String name;
  final String before;
  final String after;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.body.copyWith(fontSize: 18);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.paperEdge)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(name, style: style)),
          Text('$before → ', style: style),
          Text(after, style: style.copyWith(color: AppColors.good)),
        ],
      ),
    );
  }
}

class _Need extends StatelessWidget {
  const _Need(this.need, this.camp);

  final BuildNeed need;
  final CampState camp;

  @override
  Widget build(BuildContext context) {
    final color = need.isMet ? AppColors.good : AppColors.red;
    final text = switch (need) {
      StageNeed(:final stage) => AppStrings.needStage(Stage.labelOf(stage)),
      BuildingNeed(:final building, :final level) => AppStrings.needBuilding(
        AppStrings.building(building.name),
        level,
        need.isMet ? null : camp.levelOf(building),
      ),
    };
    return Text(
      '${need.isMet ? '✓' : '✗'} $text',
      style: AppTextStyles.body.copyWith(fontSize: 17, color: color),
    );
  }
}

class _Working extends ConsumerWidget {
  const _Working(this.work);

  final BuildWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clock = ref.watch(clockProvider);
    return EverySecond((_) {
      final left = work.left(clock());
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppStrings.buildingLeft(formatCountdown(left)),
            style: AppTextStyles.display(20, color: AppColors.red),
          ),
          const SizedBox(height: 6),
          InkProgressBar(1 - left.inSeconds / work.time.inSeconds),
        ],
      );
    });
  }
}
