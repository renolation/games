import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/goal_strip.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/lock_icon.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/player_header.dart';
import '../../campaign/campaign_di.dart';
import '../../profile/profile_di.dart';
import '../../recruit/recruit_di.dart';

/// Thành Chính: chạm biển tên để vào từng nơi.
class CityScreen extends ConsumerWidget {
  const CityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(nextStageProvider);
    void go(String route) => unawaited(Navigator.pushNamed(context, route));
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
                      CitySign(
                        AppStrings.cityLibrary,
                        isLocked: true,
                        onTap: () =>
                            showGameToast(context, AppStrings.comingSoon),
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

/// Biển gỗ dựng trước một công trình, mỗi tiếng một dòng.
class CitySign extends StatelessWidget {
  const CitySign(
    this.name, {
    required this.onTap,
    this.isLocked = false,
    this.hasNews = false,
    super.key,
  });

  final String name;
  final VoidCallback onTap;
  final bool isLocked;
  final bool hasNews;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: isLocked ? '$name, ${AppStrings.locked}' : name,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
          decoration: BoxDecoration(
            color: isLocked ? const Color(0xFF4B4B45) : const Color(0xFF7D2A20),
            border: Border.all(color: AppColors.ink, width: 2),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: AppColors.gold,
              width: 1.5,
              strokeAlign: -3,
            ),
          ),
          child: Text(
            name.split(' ').join('\n'),
            textAlign: TextAlign.center,
            style: AppTextStyles.display(
              18,
              color: isLocked ? AppColors.paperEdge : AppColors.textOnDark,
            ).copyWith(height: 1.12),
          ),
        ),
        if (isLocked)
          const Positioned(right: -8, bottom: -6, child: LockIcon(size: 22)),
        if (hasNews && !isLocked)
          const Positioned(right: -6, top: -6, child: NewsDot()),
      ],
    ),
  );
}
