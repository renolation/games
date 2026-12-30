import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/goal_strip.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/player_header.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../mail/mail_di.dart';
import '../../profile/profile_di.dart';
import '../../quests/quests_di.dart';
import '../../recruit/recruit_di.dart';
import '../../store/store_di.dart';
import '../../trials/trials_di.dart';
import '../../welfare/welfare_di.dart';
import '../city_di.dart';
import 'widgets/city_sign.dart';

/// Thành Chính: chạm biển tên để vào từng nơi.
class CityScreen extends ConsumerWidget {
  const CityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nextStageProvider);
    void go(String route) => unawaited(Navigator.pushNamed(context, route));

    /// Biển của một tính năng mở dần: chưa tới thì báo ải nào mở.
    Widget sign(
      String spot,
      String name,
      String route,
      GameFeature feature, {
      required bool hasNews,
    }) {
      final isOpen = ref.watch(featureOpenProvider(feature));
      return CoachTarget(
        spot,
        child: CitySign(
          name,
          isLocked: !isOpen,
          hasNews: hasNews,
          onTap: () => isOpen
              ? go(route)
              : showGameToast(
                  context,
                  AppStrings.lockedFeature(
                    name,
                    Stage.labelOf(feature.unlockStage),
                  ),
                ),
        ),
      );
    }

    return GameScaffold(
      background: GameBackground.city,
      header: PlayerHeader(ref.watch(playerSummaryProvider)),
      bottom: const HomeTabBar(),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // Vị trí biển theo tranh nền, tính theo tỉ lệ của vùng giữa.
                Widget at(double x, double y, Widget child) => Positioned(
                  left: x * box.maxWidth,
                  top: y * box.maxHeight,
                  child: child,
                );
                return Stack(
                  children: [
                    at(
                      0.22,
                      0.46,
                      CoachTarget(
                        'city.recruit',
                        child: CitySign(
                          AppStrings.cityRecruit,
                          hasNews:
                              ref.watch(hasFreeDrawProvider) ||
                              ref.watch(hasRecruitMilestoneProvider),
                          onTap: () => go(AppRoutes.recruit),
                        ),
                      ),
                    ),
                    at(
                      0.76,
                      0.24,
                      sign(
                        'city.trials',
                        AppStrings.trials,
                        AppRoutes.trials,
                        GameFeature.dailyBoss,
                        hasNews: ref.watch(hasTrialsNewsProvider),
                      ),
                    ),
                    at(
                      0.67,
                      0.46,
                      sign(
                        'city.arena',
                        AppStrings.arena,
                        AppRoutes.arena,
                        GameFeature.arena,
                        hasNews: ref.watch(hasArenaNewsProvider),
                      ),
                    ),
                    at(
                      0.27,
                      0.68,
                      sign(
                        'city.tower',
                        AppStrings.tower,
                        AppRoutes.tower,
                        GameFeature.tower,
                        hasNews: ref.watch(hasTowerNewsProvider),
                      ),
                    ),
                    at(
                      0.69,
                      0.69,
                      sign(
                        'city.quests',
                        AppStrings.quests,
                        AppRoutes.quests,
                        GameFeature.quests,
                        hasNews: ref.watch(hasQuestNewsProvider),
                      ),
                    ),
                    Positioned(
                      left: 4,
                      top: 8,
                      child: RoundIconButton(
                        icon: GameIcon.gift,
                        label: AppStrings.welfare,
                        hasNews: ref.watch(hasWelfareNewsProvider),
                        onPressed: () => go(AppRoutes.welfare),
                      ),
                    ),
                    if (!ref.watch(welfareProvider).hasAllLogins)
                      Positioned(
                        left: 4,
                        top: 84,
                        child: CoachTarget(
                          'city.login',
                          child: RoundIconButton(
                            icon: GameIcon.calendar,
                            label: AppStrings.login,
                            hasNews: ref.watch(hasLoginGiftProvider),
                            onPressed: () => go(AppRoutes.login),
                          ),
                        ),
                      ),
                    if (ref.watch(isStoreOpenProvider))
                      Positioned(
                        right: 4,
                        top: 8,
                        child: RoundIconButton(
                          icon: GameIcon.jade,
                          label: StoreStrings.store,
                          hasNews: ref.watch(storeNewsProvider).isNotEmpty,
                          onPressed: () => go(AppRoutes.store),
                        ),
                      ),
                    if (ref.watch(hasFirstPayProvider))
                      Positioned(
                        right: 70,
                        top: 8,
                        child: RoundIconButton(
                          icon: GameIcon.chest,
                          label: StoreStrings.firstPay,
                          hasNews: ref.watch(hasFirstPayNewsProvider),
                          onPressed: () => go(AppRoutes.firstPay),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      bottom: 8,
                      child: RoundIconButton(
                        icon: GameIcon.mail,
                        label: AppStrings.mail,
                        hasNews: ref.watch(hasMailProvider),
                        onPressed: () => go(AppRoutes.mail),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (next != null) GoalStrip(AppStrings.goalStage(next.label), '0/1'),
        ],
      ),
    );
  }
}
