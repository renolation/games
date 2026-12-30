import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_tab_bar.dart';
import '../../../../core/widgets/home_tab_bar.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../../../core/widgets/item_tile.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../../../core/widgets/reward_tiles.dart';
import '../../../../core/widgets/ribbon_banner.dart';
import '../../../guide/guide_di.dart';
import '../../../inventory/inventory_di.dart';
import '../../domain/entities/battle_mission.dart';
import '../../domain/entities/battle_report.dart';
import '../../domain/services/battle_stats.dart';
import '../game/battle_art.dart';

/// Kết quả hiện đè lên trận: thắng thì báo thưởng, thua thì chỉ cách mạnh lên.
class BattleResult extends ConsumerWidget {
  const BattleResult({
    required this.title,
    required this.report,
    required this.art,
    required this.outcome,
    required this.onNext,
    required this.onRetry,
    required this.onLeave,
    super.key,
  });

  final String title;
  final BattleReport report;
  final BattleArt art;
  final BattleOutcome outcome;
  final ValueChanged<BattleMission> onNext;
  final ValueChanged<BattleMission> onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = outcome.next;
    final retry = outcome.retry;
    return ColoredBox(
      color: const Color(0xD9101414),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      RibbonBanner(
                        report.isWin
                            ? AppStrings.battleWin
                            : AppStrings.battleLose,
                        isBright: report.isWin,
                      ),
                      if (report.isWin)
                        ..._victory(
                          ref.watch(rewardTilesProvider)(outcome.reward),
                        )
                      else
                        ..._defeat(),
                    ],
                  ),
                ),
              ),
            ),
            if (!report.isWin)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _BestTip(ref.watch(bestTipProvider)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CoachTarget(
                    'battle.leave',
                    child: GameButton(
                      outcome.leaveLabel ?? AppStrings.battleLeave,
                      style: GameButtonStyle.teal,
                      width: 160,
                      onPressed: onLeave,
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(width: 14),
                    CoachTarget(
                      'battle.next',
                      child: GameButton(
                        outcome.nextLabel ?? AppStrings.battleNextFight,
                        width: 160,
                        onPressed: () => onNext(next()),
                      ),
                    ),
                  ],
                  if (retry != null) ...[
                    const SizedBox(width: 14),
                    GameButton(
                      AppStrings.battleAgain,
                      width: 160,
                      onPressed: () => onRetry(retry()),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _victory(List<TileData> tiles) {
    final survivors = [
      for (final unit in report.units)
        if (!unit.isEnemy && unit.last.health > 0) unit.member.hero,
    ];
    return [
      SizedBox(
        height: 170,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final hero in survivors)
              Flexible(
                child: RawImage(
                  image: art.bodyOf(hero),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Text(
                AppStrings.battleSummary(title, report.rounds),
                textAlign: TextAlign.center,
                style: AppTextStyles.display(23),
              ),
              if (tiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                RewardTiles(tiles),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _defeat() {
    // Còn sống thì không bao giờ ghi 0%.
    final left = BattleStats.enemyHealthLeft(report);
    final percent = left == 0 ? 0 : max(1, (left * 100).round());
    final damage = BattleStats.damageDealt(report);
    final allies = [
      for (final (index, unit) in report.units.indexed)
        if (!unit.isEnemy) (unit.member.hero.name, damage[index] ?? 0),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final highest = allies.fold<double>(1, (top, row) => max(top, row.$2));
    return [
      Text(
        AppStrings.battleHeld(title, report.rounds),
        style: AppTextStyles.body.copyWith(
          color: AppColors.textOnDark,
          fontSize: 18,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        AppStrings.enemyHealthLeft(percent),
        style: AppTextStyles.display(28, color: AppColors.textOnDark),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(40, 6, 40, 0),
        child: InkProgressBar(
          left,
          height: 14,
          colors: const [Color(0xFFD9582F), AppColors.ribbon],
        ),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Né hoa văn ở góc giấy.
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Text(
                  AppStrings.damageDealt,
                  style: AppTextStyles.display(21),
                ),
              ),
              for (final (name, amount) in allies)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 100,
                        child: Text(name, maxLines: 1, style: _row),
                      ),
                      Expanded(
                        child: InkProgressBar(
                          amount / highest,
                          height: 8,
                          colors: const [Color(0xFFD9582F), AppColors.ribbon],
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: Text(
                          formatThousands(amount.round()),
                          textAlign: TextAlign.end,
                          style: _row,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ];
  }

  static final _row = AppTextStyles.body.copyWith(fontSize: 16, height: 1.2);
}

/// Một việc đáng làm nhất, nằm ngay trên nút Đánh Lại.
class _BestTip extends StatelessWidget {
  const _BestTip(this.item);

  final SpareItem item;

  @override
  Widget build(BuildContext context) => PaperPanel(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Text(AppStrings.getStronger, style: AppTextStyles.display(20)),
        ),
        _SpareTip(item),
      ],
    ),
  );
}

/// Lời khuyên theo đúng thứ người chơi đang có.
class _SpareTip extends ConsumerWidget {
  const _SpareTip(this.item);

  final SpareItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = item.hero?.profile.name ?? '';
    return switch (item.kind) {
      SparePower.breakthrough => _Tip(
        icon: GameIcon.breakthroughPill,
        title: AppStrings.tipBreakthrough,
        subtitle: AppStrings.adviceBreakthrough(name),
        route: AppRoutes.heroBreakthrough,
        argument: item.hero!.id,
      ),
      SparePower.swap => _Tip(
        icon: GameIcon.swords,
        title: AppStrings.tipSwap,
        subtitle: AppStrings.tipSwapHint(name),
        route: AppRoutes.formation,
      ),
      SparePower.gear => _Tip(
        icon: GameIcon.weapon,
        title: AppStrings.tipGear,
        subtitle: AppStrings.adviceGear(name),
        route: AppRoutes.heroGear,
        argument: item.hero!.id,
      ),
      SparePower.train => _Tip(
        icon: GameIcon.exp,
        title: AppStrings.tipTrain,
        subtitle: AppStrings.tipTrainHint(name),
        route: AppRoutes.heroTraining,
        argument: item.hero!.id,
      ),
      SparePower.stars => _Tip(
        icon: GameIcon.helmet,
        title: AppStrings.tipStars,
        subtitle: AppStrings.tipStarsHint(name),
        route: AppRoutes.heroStars,
        argument: item.hero!.id,
      ),
      SparePower.chests => _Tip(
        icon: GameIcon.chest,
        title: AppStrings.tipChests,
        subtitle: AppStrings.tipChestsHint(item.count),
        onGo: () {
          ref.read(homeTabProvider.notifier).open(GameTab.bag);
          Navigator.popUntil(context, (route) => route.isFirst);
        },
      ),
      SparePower.milestones => const _Tip(
        icon: GameIcon.scroll,
        title: AppStrings.tipMilestones,
        subtitle: AppStrings.tipMilestonesHint,
        route: AppRoutes.milestones,
      ),
      SparePower.recruit => _Tip(
        icon: GameIcon.recruitOrder,
        title: AppStrings.tipRecruit,
        subtitle: AppStrings.tipRecruitHint(item.count),
        route: AppRoutes.recruit,
      ),
      SparePower.formation => const _Tip(
        icon: GameIcon.swords,
        title: AppStrings.tipFormation,
        subtitle: AppStrings.tipFormationHint,
        route: AppRoutes.formation,
      ),
    };
  }
}

class _Tip extends StatelessWidget {
  const _Tip({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.route,
    this.argument,
    this.onGo,
  });

  final GameIcon icon;
  final String title;
  final String subtitle;
  final String? route;
  final Object? argument;

  /// Thay cho [route] khi chỗ cần tới là một khu ở màn chính.
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        GameIconView(icon, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.body.copyWith(fontSize: 17, height: 1.2),
              ),
              Text(
                subtitle,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.2,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        GameButton(
          AppStrings.goTo,
          style: GameButtonStyle.teal,
          isSmall: true,
          width: 80,
          onPressed:
              onGo ??
              () => Navigator.pushNamed(context, route!, arguments: argument),
        ),
      ],
    ),
  );
}
