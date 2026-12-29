import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../../profile/profile_di.dart';

/// Màn chào mỗi lần mở app. Người mới đi tiếp vào lời mở đầu.
class OpeningScreen extends ConsumerWidget {
  const OpeningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void start() {
      final navigator = Navigator.of(context);
      if (ref.read(profileProvider).name.isNotEmpty) return navigator.pop();
      unawaited(navigator.pushReplacementNamed(AppRoutes.prologue));
    }

    return PopScope(
      canPop: false,
      child: GameTap(
        onTap: start,
        label: '${AppStrings.appName}. ${AppStrings.tapToStart}',
        child: GameScaffold(
          background: GameBackground.city,
          shade: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x260E181A), Color(0xD90E181A)],
              stops: [0.4, 0.85],
            ),
          ),
          body: Column(
            children: [
              const SizedBox(height: 16),
              const RibbonBanner(AppStrings.appName),
              const Expanded(
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      width: 160,
                      top: 60,
                      bottom: 40,
                      child: HeroFigure('truong_phi', HeroRole.guardian),
                    ),
                    Positioned(
                      right: 0,
                      width: 160,
                      top: 60,
                      bottom: 40,
                      child: HeroFigure(
                        'trieu_van',
                        HeroRole.attacker,
                        isFlipped: true,
                      ),
                    ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 60),
                        child: HeroFigure('quan_vu', HeroRole.attacker),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.tapToStart,
                style: AppTextStyles.display(
                  30,
                  color: AppColors.textOnDark,
                ).copyWith(shadows: AppTextStyles.inkOutline),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.playsOffline,
                style: AppTextStyles.body.copyWith(color: AppColors.paper),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
