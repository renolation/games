import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/resource_sources.dart';
import '../recruit_di.dart';

/// Rút rồi mở màn kết quả; thiếu lệnh thì hỏi đổi ngọc, không đủ ngọc thì chỉ
/// chỗ kiếm. Màn kết quả đang mở thì được thay bằng lượt mới.
Future<void> drawHeroes(
  BuildContext context,
  WidgetRef ref,
  RecruitStand stand,
  int count, {
  bool replacesScreen = false,
}) async {
  final controller = ref.read(recruitControllerProvider);
  final exchange = controller.exchangeFor(stand, count);
  if (exchange != null) {
    final agreed = await _confirmExchange(
      context,
      count: count,
      orders: exchange.orders,
      jade: exchange.jade,
      jadeHave: ref.read(walletProvider)[GameResource.jade],
    );
    if (!agreed || !context.mounted) return;
  }
  final drawn = controller.draw(stand, count, usesJade: exchange != null);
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

Future<bool> _confirmExchange(
  BuildContext context, {
  required int count,
  required int orders,
  required int jade,
  required int jadeHave,
}) async =>
    await showGamePopup<bool>(
      context,
      title: AppStrings.exchangeTitle,
      builder: (_) => Column(
        children: [
          Text(
            AppStrings.exchangeOrders(
              count,
              count - orders,
              orders,
              formatThousands(jade),
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontSize: 19),
          ),
          const SizedBox(height: 6),
          Text(AppStrings.jadeAfter(formatThousands(jadeHave - jade))),
        ],
      ),
      actions: (context) => [
        GameButton(
          AppStrings.cancel,
          style: GameButtonStyle.teal,
          width: 120,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          AppStrings.exchangeAndDraw,
          width: 150,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ) ??
    false;
