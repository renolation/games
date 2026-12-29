import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/welfare.dart';
import '../welfare_di.dart';

/// Quà 8 ngày đăng nhập đầu tiên.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  void _claim(BuildContext context, WidgetRef ref) {
    final reward = ref.read(welfareControllerProvider).claimLogin();
    if (reward == null) return;
    unawaited(
      showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final welfare = ref.watch(welfareProvider);
    final rewards = ref.watch(welfareRulesProvider).loginRewards;
    final tilesOf = ref.watch(rewardTilesProvider);
    final prize = ref.watch(heroesProvider)[rewards.last.heroes.single]!;
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.loginGifts,
        trailing: [MoneyChips()],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 180,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.loginPrize(prize.name),
                              style: AppTextStyles.display(
                                40,
                                color: AppColors.textOnDark,
                              ).copyWith(shadows: AppTextStyles.inkOutline),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.loginHint,
                              style: AppTextStyles.body.copyWith(
                                fontSize: 18,
                                color: AppColors.textOnDark,
                                shadows: AppTextStyles.inkOutline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: HeroFigure(prize.id, prize.role)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 116,
                        ),
                    itemCount: rewards.length,
                    itemBuilder: (_, index) => _DayTile(
                      day: index + 1,
                      tile: tilesOf(rewards[index]).first,
                      welfare: welfare,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (welfare.canClaimLogin)
                    CoachTarget(
                      'login.claim',
                      child: GameButton(
                        AppStrings.loginClaim(welfare.loginClaims + 1),
                        width: 210,
                        onPressed: () => _claim(context, ref),
                      ),
                    )
                  else
                    GameButton(
                      welfare.hasAllLogins
                          ? AppStrings.signedToday
                          : AppStrings.loginTomorrow,
                      width: 210,
                      onPressed: null,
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

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.tile,
    required this.welfare,
  });

  final int day;
  final TileData tile;
  final Welfare welfare;

  @override
  Widget build(BuildContext context) {
    final isDone = day <= welfare.loginClaims;
    final isReady = !isDone && day <= welfare.logins;
    final label = isDone
        ? AppStrings.claimed
        : isReady && day == welfare.logins
        ? AppStrings.today
        : AppStrings.day(day);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      decoration: BoxDecoration(
        color: isReady
            ? AppColors.paperBright
            : isDone
            ? AppColors.paperDone
            : AppColors.paper,
        border: Border.all(
          color: isReady ? AppColors.red : AppColors.ink,
          width: 2,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 78,
          child: Column(
            children: [
              Text(
                label,
                maxLines: 1,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  color: isDone
                      ? AppColors.good
                      : isReady
                      ? AppColors.red
                      : AppColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Opacity(
                opacity: isDone ? 0.5 : 1,
                child: ItemTile.data(tile, size: 52),
              ),
              const SizedBox(height: 3),
              ExcludeSemantics(
                child: Text(
                  tile.name,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(fontSize: 14, height: 1.1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
