import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const display = TextStyle(
    fontSize: 38,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: AppColors.text,
  );
  static const headline = TextStyle(
    fontSize: 34,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: AppColors.text,
  );
  static const title = TextStyle(
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const section = TextStyle(
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const row = TextStyle(
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.45,
    color: AppColors.secondaryText,
  );
  static const detail = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: AppColors.secondaryText,
  );
  static const button = TextStyle(
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
}
