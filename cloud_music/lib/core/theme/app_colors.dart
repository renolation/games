import 'package:material_ui/material_ui.dart';

/// Bảng màu của app. Widget lấy màu qua `context.colors`, không viết cứng.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.outline,
    required this.control,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.error,
    this.tileAmber = const Color(0xFFF2A33A),
    this.onTileAmber = const Color(0xFF2A1206),
    this.tileNavy = const Color(0xFF123B5D),
    this.tileGreen = const Color(0xFF0F6B52),
    this.onTileDeep = const Color(0xFFFFFFFF),
  });

  static const light = AppColors(
    background: Color(0xFFF4F5F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE6E9E8),
    outline: Color(0xFFDDE1DF),
    control: Color(0xFF737A76),
    text: Color(0xFF1A1C1B),
    textMuted: Color(0xFF565C59),
    accent: Color(0xFFC4380C),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF1B6B4F),
    error: Color(0xFFA82C08),
  );

  static const dark = AppColors(
    background: Color(0xFF121413),
    surface: Color(0xFF1E2120),
    surfaceMuted: Color(0xFF2C302E),
    outline: Color(0xFF303533),
    control: Color(0xFF8A928E),
    text: Color(0xFFF5F7F6),
    textMuted: Color(0xFFABB3AF),
    accent: Color(0xFFFF8B5E),
    onAccent: Color(0xFF2A0D02),
    success: Color(0xFF6FD3A8),
    error: Color(0xFFFF9C7A),
  );

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color outline;
  final Color control;
  final Color text;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color error;

  // Ô danh sách tự động, giống nhau ở hai theme.
  final Color tileAmber;
  final Color onTileAmber;
  final Color tileNavy;
  final Color tileGreen;
  final Color onTileDeep;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      outline: mix(outline, other.outline),
      control: mix(control, other.control),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      success: mix(success, other.success),
      error: mix(error, other.error),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
