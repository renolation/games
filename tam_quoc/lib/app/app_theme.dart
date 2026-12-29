import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_text_styles.dart';

ThemeData buildAppTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: AppTextStyles.bodyFamily,
    scaffoldBackgroundColor: AppColors.deepTeal,
    // Màn giấy phép có sẵn của Flutter lấy nền danh sách từ đây.
    cardColor: AppColors.teal,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.deepTeal,
      onSurface: AppColors.paper,
      primary: AppColors.gold,
      onPrimary: AppColors.ink,
      error: AppColors.alert,
    ),
  );
}
