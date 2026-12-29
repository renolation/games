import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/coming_soon_popup.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/player_header.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../dispatch/dispatch_di.dart';
import '../../profile/profile_di.dart';
import '../camp_di.dart';
import '../domain/entities/camp.dart';

/// Trú Địa: chạm một công trình để dùng hoặc nâng cấp.
class CampScreen extends ConsumerWidget {
  const CampScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final camp = ref.watch(campProvider);
    final rules = ref.watch(idleRulesProvider);
    final boost = ref.watch(idleBoostProvider);
    final progress = ref.watch(campaignProvider);
    final hasTavern = ref.watch(featureOpenProvider(GameFeature.dispatch));
    void open(Building building) => unawaited(
      Navigator.pushNamed(context, switch (building) {
        Building.forge => AppRoutes.forge,
        Building.shop => AppRoutes.shop,
        _ => AppRoutes.building,
      }, arguments: building),
    );

    return GameScaffold(
      background: GameBackground.camp,
      header: PlayerHeader(ref.watch(playerSummaryProvider)),
      bottom: const HomeTabBar(),
      body: LayoutBuilder(
        builder: (context, box) {
          Widget at(double x, double y, Widget child) => Positioned(
            left: x * box.maxWidth - 120,
            width: 240,
            top: y * box.maxHeight,
            child: Center(child: child),
          );
          Widget plate(Building building) {
            final work = camp.work;
            return CoachTarget(
              'camp.${building.name}',
              child: _Plate(
                AppStrings.building(building.name),
                level: camp.levelOf(building),
                work: work?.building == building ? work : null,
                onTap: () => open(building),
              ),
            );
          }

          Widget locked(String name) =>
              _Plate(name, onTap: () => showComingSoon(context, name));

          return Stack(
            children: [
              Positioned(
                right: 6,
                top: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _RateChip(
                      GameIcon.gold,
                      rules.goldRate(progress, boost: boost.gold),
                    ),
                    const SizedBox(height: 4),
                    _RateChip(
                      GameIcon.exp,
                      rules.expRate(progress, boost: boost.exp),
                    ),
                  ],
                ),
              ),
              at(0.50, 0.08, plate(Building.hall)),
              at(0.27, 0.34, plate(Building.barracks)),
              at(0.79, 0.37, plate(Building.forge)),
              at(0.50, 0.54, plate(Building.shop)),
              at(
                0.20,
                0.70,
                CoachTarget(
                  'camp.tavern',
                  child: _Plate(
                    AppStrings.campTavern,
                    isOpen: hasTavern,
                    hasNews: ref.watch(hasDispatchNewsProvider),
                    onTap: () => hasTavern
                        ? unawaited(
                            Navigator.pushNamed(context, AppRoutes.dispatch),
                          )
                        : showGameToast(
                            context,
                            AppStrings.lockedFeature(
                              AppStrings.campTavern,
                              Stage.labelOf(GameFeature.dispatch.unlockStage),
                            ),
                          ),
                  ),
                ),
              ),
              at(0.79, 0.70, locked(AppStrings.campPitch)),
              at(0.82, 0.88, locked(AppStrings.campFishing)),
            ],
          );
        },
      ),
    );
  }
}

class _RateChip extends StatelessWidget {
  const _RateChip(this.icon, this.rate);

  final GameIcon icon;
  final double rate;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.only(left: 3, right: 9),
    decoration: BoxDecoration(
      color: AppColors.chip,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameIconView(icon, size: 22),
        const SizedBox(width: 4),
        Text(
          AppStrings.perMinute(formatDecimal(rate)),
          style: AppTextStyles.body.copyWith(
            color: AppColors.paper,
            fontSize: 15,
            height: 1.2,
          ),
        ),
      ],
    ),
  );
}

/// Bảng tên của một công trình, kèm cấp hoặc giờ còn lại khi đang nâng.
class _Plate extends ConsumerWidget {
  const _Plate(
    this.name, {
    required this.onTap,
    this.level,
    this.work,
    bool isOpen = false,
    this.hasNews = false,
  }) : isOpen = isOpen || level != null;

  final String name;

  /// Null khi nơi này không có cấp.
  final int? level;
  final bool isOpen;
  final bool hasNews;
  final BuildWork? work;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clock = ref.watch(clockProvider);
    return GameTap(
      onTap: onTap,
      label: switch (level) {
        _ when !isOpen => '$name, ${AppStrings.locked}',
        null => name,
        final level => '$name, ${AppStrings.level(level)}',
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 32,
              padding: const EdgeInsets.only(left: 3, right: 12),
              decoration: BoxDecoration(
                color: isOpen
                    ? const Color(0xFF1B3334)
                    : const Color(0xFF4B4B45),
                border: Border.all(color: AppColors.ink, width: 2),
              ),
              foregroundDecoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.gold,
                  width: 1.5,
                  strokeAlign: -2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (level != null || !isOpen)
                    Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOpen ? AppColors.red : AppColors.ink,
                      ),
                      child: Text(
                        '${level ?? '?'}',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textOnDark,
                          fontSize: 14,
                          height: 1,
                        ),
                      ),
                    ),
                  if (level == null && isOpen) const SizedBox(width: 9),
                  Text(
                    name,
                    style: AppTextStyles.display(
                      17,
                      color: AppColors.textOnDark,
                    ),
                  ),
                ],
              ),
            ),
            if (hasNews && isOpen) const NewsDot(),
            if (work case final work?)
              EverySecond(
                (_) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  color: AppColors.chip,
                  child: Text(
                    AppStrings.buildingLeft(
                      formatCountdown(work.left(clock())),
                    ),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSelected,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
