import '../../../../core/entities/hero_traits.dart';
import 'skill.dart';

/// Phần cố định của một tướng, đọc từ dữ liệu.
class HeroProfile {
  const HeroProfile({
    required this.id,
    required this.name,
    required this.faction,
    required this.rarity,
    required this.role,
    required this.basicTarget,
    this.basicText = '',
    required this.ultimate,
    required this.passives,
  });

  final String id;
  final String name;
  final Faction faction;
  final Rarity rarity;
  final HeroRole role;
  final TargetRule basicTarget;

  /// Lời tả đòn đánh thường.
  final String basicText;
  final Skill ultimate;

  /// Nội tại thứ nhất mở ở đột phá 1, thứ hai ở đột phá 3.
  final List<Passive> passives;

  /// Phần đủ để vẽ mặt và tên tướng.
  ({String id, String name, HeroRole role, Faction faction}) get badge =>
      (id: id, name: name, role: role, faction: faction);
}
