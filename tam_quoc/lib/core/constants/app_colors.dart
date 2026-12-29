import 'dart:ui';

import '../entities/hero_traits.dart';

/// Bảng màu lấy từ canvas: mực đậm, giấy cũ, xanh rêu, đỏ son, vàng đồng.
abstract final class AppColors {
  static const ink = Color(0xFF1C1712);
  static const deepTeal = Color(0xFF14292A);
  static const teal = Color(0xFF214B49);
  static const tealLine = Color(0xFF3B716B);
  static const paper = Color(0xFFF1E8D0);
  static const paperDark = Color(0xFFE6DABA);
  static const paperEdge = Color(0xFFCDB988);
  static const paperOrnament = Color(0xFF8A6A35);
  static const paperBright = Color(0xFFF6DC9C);
  static const paperDone = Color(0xFFCFC19A);
  static const paperLine = Color(0xFFBFA871);
  static const gold = Color(0xFFDDB45C);
  static const red = Color(0xFFA5332A);
  static const ribbon = Color(0xFF8E2A1E);
  static const alert = Color(0xFFC6281E);

  /// Nền mờ sau chữ đặt thẳng lên cảnh vẽ.
  static const textBacking = Color(0xB3101C1C);
  static const textOnDark = Color(0xFFFFF3D6);
  static const textSelected = Color(0xFFFFE9AE);
  static const textMuted = Color(0xFF5A4A33);
  static const good = Color(0xFF2F6B4C);
  static const star = Color(0xFFF0A03A);

  static const barTrack = Color(0xFF3A3022);
  static const barFill = [Color(0xFFF0C36A), Color(0xFFC4802F)];
  static const chip = Color(0xB80C1414);
  static const scrim = Color(0xB30C1010);

  static Color faction(Faction faction) => switch (faction) {
    Faction.wei => const Color(0xFF2F5D86),
    Faction.shu => const Color(0xFF2F6B4C),
    Faction.wu => const Color(0xFF9A3B2E),
    Faction.divine => const Color(0xFF9A7420),
    Faction.demon => const Color(0xFF5B3B74),
  };

  static Color rarity(Rarity rarity) => switch (rarity) {
    Rarity.ssr => const Color(0xFFC4482F),
    Rarity.sr => const Color(0xFFB5821F),
    Rarity.r => const Color(0xFF6F4C93),
    Rarity.n => const Color(0xFF2F5D86),
  };
}
