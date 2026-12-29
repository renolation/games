import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/tower.dart';
import '../tower_di.dart';
import 'widgets/tower_view.dart';

/// Leo Tháp: mỗi ngày vài lượt, đánh tầng kế hoặc quét lại các tầng đã qua.
class TowerScreen extends ConsumerWidget {
  const TowerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highest = ref.watch(towerProvider);
    final leader = ref
        .watch(squadProvider(LineupKind.campaign))
        .heroes
        .values
        .firstOrNull;
    return GameScaffold(
      background: GameBackground.mountain,
      shade: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x2614292A), Color(0x8C14292A)],
        ),
      ),
      header: const ScreenTitleBar(AppStrings.tower, trailing: [MoneyChips()]),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: TowerView(
                      highest: highest,
                      climber: leader == null
                          ? null
                          : HeroFigure(leader.id, leader.profile.role),
                    ),
                  ),
                  Positioned(left: 0, top: 6, child: _Record(highest)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: highest >= TowerRules.floors
                  ? const _Top()
                  : _NextFloor(highest + 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _Record extends ConsumerWidget {
  const _Record(this.highest);

  final int highest;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTextStyle.merge(
    style: AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      shadows: AppTextStyles.inkOutline,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (highest == 0)
          const Text(AppStrings.towerNoFloor)
        else ...[
          const Text(AppStrings.towerHighest),
          Text(
            AppStrings.towerFloor(highest),
            style: AppTextStyles.display(24, color: AppColors.textOnDark),
          ),
        ],
        Text(
          AppStrings.turnsLeft(
            ref.watch(towerTurnsProvider),
            ref.watch(towerRulesProvider).turns,
          ),
        ),
      ],
    ),
  );
}

class _NextFloor extends ConsumerWidget {
  const _NextFloor(this.floor);

  final int floor;

  void _fight(BuildContext context, WidgetRef ref) {
    if (ref.read(squadProvider(LineupKind.campaign)).isEmpty) {
      return showGameToast(context, AppStrings.teamEmpty);
    }
    final mission = ref.read(towerControllerProvider).nextMission();
    if (mission == null) {
      return showGameToast(context, AppStrings.noTurnsLeft);
    }
    unawaited(
      Navigator.pushNamed(context, AppRoutes.battle, arguments: mission),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(towerRulesProvider);
    final guard = ref.watch(towerFloorProvider(floor));
    final leader = guard.members.first.hero;
    final chest = TowerRules.nextChestFloor(floor);
    return Column(
      children: [
        Row(
          children: [
            HeroFace(leader.id, leader.role, leader.faction, size: 58),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    child: Text(
                      AppStrings.towerGuard(floor, guard.name),
                      style: AppTextStyles.display(22),
                    ),
                  ),
                  Text(
                    AppStrings.towerEnemy(
                      ((rules.scale - 1) * 100).round(),
                      formatThousands(guard.power),
                    ),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (rules.ruleOf(floor) case final rule?)
                    Text.rich(
                      TextSpan(
                        text: '${rule.name}: ',
                        style: const TextStyle(color: AppColors.red),
                        children: [
                          TextSpan(
                            text: rule.text,
                            style: const TextStyle(color: AppColors.ink),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final tile in ref.watch(rewardTilesProvider)(
              rules.rewardFor(floor),
            ))
              Padding(
                padding: const EdgeInsets.only(right: 9),
                child: ItemTile.data(tile, size: 50),
              ),
            if (chest != floor)
              Expanded(
                child: Text(
                  AppStrings.towerChest(chest),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 15,
                    height: 1.2,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (floor > 1) ...[
              _SweepButton(floor - 1),
              const SizedBox(width: 12),
            ],
            CoachTarget(
              'tower.fight',
              child: GameButton(
                AppStrings.challengeButton,
                width: 150,
                onPressed: () => _fight(context, ref),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Top extends StatelessWidget {
  const _Top();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(AppStrings.towerDone, style: AppTextStyles.display(22)),
      const SizedBox(height: 12),
      const _SweepButton(TowerRules.floors),
    ],
  );
}

class _SweepButton extends ConsumerWidget {
  const _SweepButton(this.highest);

  final int highest;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GameButton(
    AppStrings.towerSweep(highest),
    style: GameButtonStyle.teal,
    width: 170,
    onPressed: () {
      final reward = ref.read(towerControllerProvider).sweep();
      if (reward == null) {
        return showGameToast(context, AppStrings.noTurnsLeft);
      }
      unawaited(
        showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
      );
    },
  );
}
