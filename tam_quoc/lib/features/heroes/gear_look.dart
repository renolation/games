import 'dart:ui';

import '../../core/drawing/game_icon.dart';
import 'domain/entities/gear.dart';

GameIcon gearIcon(GearSlot slot) => switch (slot) {
  GearSlot.weapon => GameIcon.weapon,
  GearSlot.headgear => GameIcon.headgear,
  GearSlot.armor => GameIcon.armor,
  GearSlot.boots => GameIcon.boots,
};

Color gearColor(GearQuality quality) => switch (quality) {
  GearQuality.green => const Color(0xFF2F6B4C),
  GearQuality.blue => const Color(0xFF2F5D86),
  GearQuality.purple => const Color(0xFF6F4C93),
  GearQuality.orange => const Color(0xFFB5641F),
};
