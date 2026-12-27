import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.text,
    onPrimary: AppColors.background,
    surface: AppColors.background,
    onSurface: AppColors.text,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Archivo',
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.line,
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: TextStyle(
        fontFamily: 'Archivo',
        fontSize: 15,
        height: 1.35,
        color: AppColors.background,
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
