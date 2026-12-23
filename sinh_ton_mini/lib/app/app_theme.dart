import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';

ThemeData buildAppTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.background,
      onSurface: AppColors.text,
      primary: AppColors.primary,
      onPrimary: AppColors.background,
      error: AppColors.danger,
    ),
  );
}
