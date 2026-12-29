import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/entities/resource_bag.dart';
import '../../../core/entities/reward.dart';
import '../../../core/widgets/day_countdown.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/pass_rules.dart';
import '../pass_di.dart';
import 'pass_labels.dart';

/// Tổng kết một chuyến. Quà đã trao ở từng chặng, đây chỉ kể lại.
class PassEndScreen extends ConsumerWidget {
  const PassEndScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(passRunProvider);
    final rules = ref.watch(passRulesProvider);
    if (run == null) {
      return const GameScaffold(
        background: GameBackground.mountain,
        body: SizedBox(),
      );
    }
    final gained = rules.stages
        .take(run.steps ~/ PassRules.layers)
        .fold(
          Reward(resources: ResourceBag({GameResource.merit: run.merit})),
          (sum, stage) => sum + stage.gift,
        );
    final rows = [
      (AppStrings.passReached, stepText(run.steps)),
      (AppStrings.passWins, '${run.wins}'),
      (
        AppStrings.passBuffCount,
        '${run.buffs.values.fold(0, (sum, level) => sum + level)}',
      ),
      (AppStrings.passOldBest, stepText(run.previousBest)),
    ];
    return GameScaffold(
      background: GameBackground.mountain,
      shade: const BoxDecoration(color: Color(0xB3101414)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    RibbonBanner(
                      run.steps == rules.totalSteps
                          ? AppStrings.passAllDone
                          : AppStrings.passEnd,
                    ),
                    _Panel([
                      for (final (label, value) in rows)
                        PaperRow(
                          child: Row(
                            children: [
                              Expanded(child: Text(label)),
                              Text(
                                value,
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (run.steps > run.previousBest) ...[
                        const SizedBox(height: 8),
                        const Text(AppStrings.newRecord),
                      ],
                    ]),
                    const SizedBox(height: 14),
                    _Panel([
                      Text(
                        AppStrings.passRewards,
                        style: AppTextStyles.display(22),
                      ),
                      if (!gained.isEmpty) ...[
                        const SizedBox(height: 10),
                        RewardTiles(ref.watch(rewardTilesProvider)(gained)),
                      ],
                      const SizedBox(height: 10),
                      DayCountdown(
                        until: ref.watch(nextPassDayProvider),
                        builder: (left) => Text(
                          AppStrings.passEndNote(left),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  AppStrings.passShopShort,
                  style: GameButtonStyle.teal,
                  width: 140,
                  onPressed: () => unawaited(
                    Navigator.pushReplacementNamed(context, AppRoutes.passShop),
                  ),
                ),
                const SizedBox(width: 16),
                GameButton(
                  AppStrings.done,
                  width: 140,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      child: Column(children: children),
    ),
  );
}
