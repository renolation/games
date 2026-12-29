import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_routes.dart';
import '../constants/app_strings.dart';
import '../drawing/game_icon.dart';
import 'game_tab_bar.dart';
import 'home_tab_bar.dart';
import 'not_enough_popup.dart';

/// Các chỗ kiếm tài nguyên.
List<ResourceSource> resourceSources(BuildContext context, WidgetRef ref) => [
  (
    icon: GameIcon.swords,
    name: AppStrings.sourceStage,
    hint: AppStrings.sourceStageHint,
    onGo: () {
      ref.read(homeTabProvider.notifier).open(GameTab.campaign);
      Navigator.popUntil(context, (route) => route.isFirst);
    },
  ),
  (
    icon: GameIcon.gift,
    name: AppStrings.sourceMilestones,
    hint: AppStrings.sourceMilestonesHint,
    onGo: () => unawaited(Navigator.pushNamed(context, AppRoutes.milestones)),
  ),
  (
    icon: GameIcon.video,
    name: AppStrings.sourceVideo,
    hint: AppStrings.sourceVideoHint,
    onGo: () => unawaited(Navigator.pushNamed(context, AppRoutes.videos)),
  ),
  (
    icon: GameIcon.weapon,
    name: AppStrings.sourceSell,
    hint: AppStrings.sourceSellHint,
    onGo: () => unawaited(Navigator.pushNamed(context, AppRoutes.sellGear)),
  ),
];
