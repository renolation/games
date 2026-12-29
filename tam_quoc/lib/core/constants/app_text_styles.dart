import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Hai kiểu chữ của game: [display] cho tiêu đề và nút, [body] cho nội dung.
abstract final class AppTextStyles {
  static const displayFamily = 'Protest Riot';
  static const bodyFamily = 'Patrick Hand';

  static const body = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 1.3,
    color: AppColors.ink,
  );

  static TextStyle display(double size, {Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: displayFamily,
        fontFamilyFallback: const [bodyFamily],
        fontWeight: FontWeight.w400,
        fontSize: size,
        height: 1.2,
        color: color,
      );

  /// Viền mực quanh chữ để đọc được trên nền tranh.
  static const inkOutline = [
    Shadow(color: AppColors.ink, blurRadius: 3),
    Shadow(color: AppColors.ink, blurRadius: 2, offset: Offset(0, 1)),
    Shadow(color: AppColors.ink, blurRadius: 6),
  ];
}
