import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../welfare_di.dart';

/// Rương theo số phút chơi trong ngày.
class OnlineScreen extends ConsumerWidget {
  const OnlineScreen({super.key});

  void _open(BuildContext context, WidgetRef ref, int index) {
    final reward = ref.read(welfareControllerProvider).openChest(index);
    if (reward == null) return;
    unawaited(
      showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chests = ref.watch(welfareRulesProvider).onlineChests;
    final claims = ref.watch(welfareProvider).onlineClaims;
    final tilesOf = ref.watch(rewardTilesProvider);
    final muted = AppTextStyles.body.copyWith(
      fontSize: 16,
      color: AppColors.textMuted,
    );
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.online, trailing: [MoneyChips()]),
      bottom: const BackFooter(),
      body: EverySecond((context) {
        final played = ref.read(onlineSessionProvider.notifier).played;
        Widget action(int index) {
          final wait = chests[index].after - played;
          if (claims.contains(index)) {
            return Text(
              AppStrings.claimed,
              textAlign: TextAlign.center,
              style: AppTextStyles.display(17, color: AppColors.good),
            );
          }
          if (wait <= Duration.zero) {
            return GameButton(
              AppStrings.openChest,
              isSmall: true,
              onPressed: () => _open(context, ref, index),
            );
          }
          return Text(
            AppStrings.minutesLeft((wait.inSeconds / 60).ceil()),
            textAlign: TextAlign.center,
            style: muted,
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Column(
            children: [
              Text(
                AppStrings.playedToday,
                style: AppTextStyles.body.copyWith(
                  fontSize: 18,
                  color: AppColors.textOnDark,
                  shadows: AppTextStyles.inkOutline,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppStrings.minutes(played.inMinutes),
                  style: AppTextStyles.display(
                    56,
                    color: AppColors.textSelected,
                  ).copyWith(shadows: AppTextStyles.inkOutline),
                ),
              ),
              const SizedBox(height: 10),
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, chest) in chests.indexed)
                      PaperRow(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Opacity(
                              opacity: claims.contains(index) ? 0.5 : 1,
                              child: const GameIconView(
                                GameIcon.chest,
                                size: 52,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.playMinutes(
                                      chest.after.inMinutes,
                                    ),
                                    style: AppTextStyles.body.copyWith(
                                      fontSize: 20,
                                    ),
                                  ),
                                  for (final tile in tilesOf(chest.reward))
                                    Text(
                                      '${tile.name} ${tile.quantity}'
                                          .trimRight(),
                                      style: muted,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(width: 92, child: action(index)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(AppStrings.onlineHint, style: muted),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
