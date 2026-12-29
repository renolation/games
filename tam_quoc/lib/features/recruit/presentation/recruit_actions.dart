import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/resource_sources.dart';
import '../recruit_di.dart';

/// Rút rồi mở màn kết quả; thiếu lệnh thì chỉ chỗ kiếm. Màn kết quả đang mở thì
/// được thay bằng lượt mới.
void drawHeroes(
  BuildContext context,
  WidgetRef ref,
  RecruitStand stand,
  int count, {
  bool replacesScreen = false,
}) {
  final controller = ref.read(recruitControllerProvider);
  final drawn = controller.draw(stand, count);
  if (drawn == null) {
    unawaited(
      showNotEnough(
        context,
        cost: controller.costOf(stand, count),
        wallet: ref.read(walletProvider),
        sources: resourceSources(context, ref),
      ),
    );
    return;
  }
  const route = AppRoutes.recruitResult;
  final navigator = Navigator.of(context);
  unawaited(
    replacesScreen
        ? navigator.pushReplacementNamed(route, arguments: drawn)
        : navigator.pushNamed(route, arguments: drawn),
  );
}
