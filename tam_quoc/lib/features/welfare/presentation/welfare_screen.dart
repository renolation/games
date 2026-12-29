import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/campaign_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/welfare.dart';
import '../welfare_di.dart';
import 'widgets/claimed_mark.dart';

/// Phúc Lợi: điểm danh, và lối sang các quà khác ở cột trái.
class WelfareScreen extends ConsumerWidget {
  const WelfareScreen({super.key});

  void _sign(BuildContext context, WidgetRef ref) {
    final signed = ref.read(welfareControllerProvider).sign();
    if (signed == null) return;
    unawaited(
      showRewards(
        context,
        tiles: ref.read(rewardTilesProvider)(signed.reward),
        message: signed.isBonus
            ? AppStrings.signBonusGot(
                ref.read(welfareRulesProvider).signBonusEvery,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(welfareRulesProvider);
    final welfare = ref.watch(welfareProvider);
    final canSign = ref.watch(canSignProvider);
    final tilesOf = ref.watch(rewardTilesProvider);
    void go(String route) => unawaited(Navigator.pushNamed(context, route));
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.welfare,
        trailing: [MoneyChips()],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 82,
              child: SingleChildScrollView(
                child: Column(
                  spacing: 8,
                  children: [
                    const _RailButton(
                      GameIcon.calendar,
                      AppStrings.signIn,
                      isCurrent: true,
                    ),
                    if (!welfare.hasAllLogins)
                      _RailButton(
                        GameIcon.gift,
                        AppStrings.login,
                        hasNews: ref.watch(hasLoginGiftProvider),
                        onTap: () => go(AppRoutes.login),
                      ),
                    _RailButton(
                      GameIcon.chest,
                      AppStrings.online,
                      hasNews: ref.watch(hasOnlineChestProvider),
                      onTap: () => go(AppRoutes.online),
                    ),
                    _RailButton(
                      GameIcon.scroll,
                      AppStrings.milestones,
                      hasNews: ref.watch(hasMilestoneRewardProvider),
                      onTap: () => go(AppRoutes.milestones),
                    ),
                    _RailButton(
                      GameIcon.video,
                      AppStrings.video,
                      onTap: () => go(AppRoutes.videos),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                children: [
                  Flexible(
                    child: PaperPanel(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              AppStrings.signInDays,
                              style: AppTextStyles.display(25),
                            ),
                          ),
                          Text(AppStrings.signedDays(welfare.signs)),
                          const SizedBox(height: 8),
                          Flexible(
                            child: _SignGrid(
                              rules: rules,
                              welfare: welfare,
                              canSign: canSign,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PaperPanel(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.signBonus(rules.signBonusEvery)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final tile in tilesOf(rules.signBonus)) ...[
                              ItemTile.data(tile, size: 50),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: canSign
                                  ? GameButton(
                                      AppStrings.signIn,
                                      isSmall: true,
                                      onPressed: () => _sign(context, ref),
                                    )
                                  : Text(
                                      AppStrings.signedToday,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.display(
                                        19,
                                        color: AppColors.good,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vòng điểm danh đang chạy. Vừa xong một vòng thì vẫn hiện vòng đó tới mai.
class _SignGrid extends ConsumerWidget {
  const _SignGrid({
    required this.rules,
    required this.welfare,
    required this.canSign,
  });

  final WelfareRules rules;
  final Welfare welfare;
  final bool canSign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tilesOf = ref.watch(rewardTilesProvider);
    var done = welfare.signs % rules.signDays;
    if (done == 0 && welfare.signs > 0 && !canSign) done = rules.signDays;
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        mainAxisExtent: 60,
      ),
      itemCount: rules.signDays,
      itemBuilder: (_, index) {
        final tile = tilesOf(rules.signRewardAt(index)).first;
        final isDone = index < done;
        final isToday = index == done && canSign;
        return Semantics(
          label:
              '${AppStrings.day(index + 1)}: ${tile.name} ${tile.quantity}'
              '${isDone ? ', ${AppStrings.claimed}' : ''}',
          excludeSemantics: true,
          child: Container(
            decoration: BoxDecoration(
              color: isToday
                  ? AppColors.paperBright
                  : isDone
                  ? AppColors.paperDone
                  : AppColors.paper,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: isToday ? AppColors.red : AppColors.ink,
                width: 2,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(
                        '${index + 1}',
                        style: AppTextStyles.body.copyWith(
                          fontSize: 13,
                          height: 1.1,
                        ),
                      ),
                      GameIconView(tile.icon!, size: 26),
                      Text(
                        tile.quantity,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 13,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isDone) const ClaimedMark(size: 34),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton(
    this.icon,
    this.label, {
    this.onTap,
    this.isCurrent = false,
    this.hasNews = false,
  });

  final GameIcon icon;
  final String label;
  final VoidCallback? onTap;
  final bool isCurrent;
  final bool hasNews;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap ?? () {},
    selected: isCurrent,
    label: hasNews ? '$label, ${AppStrings.hasNews}' : label,
    child: Stack(
      children: [
        Container(
          height: 72,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.gold, width: 2),
            color: isCurrent ? null : AppColors.deepTeal,
            gradient: isCurrent
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFE9C878), Color(0xFFB98A3E)],
                  )
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                GameIconView(icon, size: 34),
                Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16,
                    height: 1.1,
                    color: isCurrent ? AppColors.ink : AppColors.textOnDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasNews) const Positioned(right: 3, top: 3, child: NewsDot()),
      ],
    ),
  );
}
