import 'dart:async';

import 'package:flutter/widgets.dart';

import '../constants/app_strings.dart';
import '../drawing/game_icon.dart';
import 'game_button.dart';
import 'game_popup.dart';

/// Báo công trình chưa có trong bản này.
void showComingSoon(BuildContext context, String name) => unawaited(
  showGamePopup<void>(
    context,
    title: name,
    builder: (_) => const Column(
      children: [
        GameIconView(GameIcon.city, size: 68),
        SizedBox(height: 10),
        Text(AppStrings.comingSoon, textAlign: TextAlign.center),
      ],
    ),
    actions: (context) => [
      GameButton(
        AppStrings.understood,
        width: 140,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  ),
);
