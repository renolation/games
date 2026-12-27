import 'package:flutter/painting.dart';

abstract final class AppColors {
  static const background = Color(0xFFFFFFFF);
  static const text = Color(0xFF17181A);
  static const secondaryText = Color(0xFF5B5F66);
  static const line = Color(0xFFDCDEE2);

  /// Outline of controls. Darker than [line], which is only decoration.
  static const outline = Color(0xFF7A7F87);
  static const subtle = Color(0xFFF2F3F5);
  static const primary = Color(0xFFFFD21F);
}
