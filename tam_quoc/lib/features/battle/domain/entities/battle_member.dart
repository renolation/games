import 'hero_profile.dart';
import 'hero_stats.dart';
import 'skill.dart';
import 'stat_boost.dart';

/// Một tướng được xếp vào trận.
class BattleMember {
  const BattleMember({
    required this.hero,
    required this.slot,
    this.level = 1,
    this.stars = 1,
    this.breakthrough,
    this.gear = HeroStats.zero,
    this.boost = StatBoost.none,
    this.scale = 1,
    this.vigor = 1,
    this.extraPassives = const [],
  }) : assert(slot >= 1 && slot <= 9, 'slot must be 1..9');

  final HeroProfile hero;

  /// Ô đứng 1-9: 1, 2, 3 là hàng trước tính từ trên xuống, rồi tới giữa và sau.
  final int slot;
  final int level;
  final int stars;

  /// `null` thì lấy mức đột phá tối thiểu để đạt [level].
  final int? breakthrough;
  final HeroStats gear;

  /// Phần cộng từ Đồ Giám, tính sau trang bị.
  final StatBoost boost;

  /// Hệ số máu và công, dùng cho trùm và leo tháp.
  final double scale;

  /// Nhân riêng vào máu. Địch của ải ít máu mà đánh đau thì trận ngắn, vẫn khó.
  final double vigor;
  final List<Passive> extraPassives;
}
