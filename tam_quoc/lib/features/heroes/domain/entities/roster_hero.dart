import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/entities/hero_stats.dart';
import '../../../battle/domain/entities/stat_boost.dart';
import '../../../battle/domain/services/hero_growth.dart';
import 'roster.dart';

/// Tướng của người chơi kèm chỉ số đã tính, dùng cho mọi màn hình.
class RosterHero {
  RosterHero({
    required this.profile,
    required this.owned,
    this.gear = HeroStats.zero,
    this.boost = StatBoost.none,
  });

  final HeroProfile profile;
  final OwnedHero owned;
  final HeroStats gear;
  final StatBoost boost;

  String get id => profile.id;
  late final HeroStats stats = HeroGrowth.statsOf(memberAt(1));
  int get power => stats.power;

  BattleMember memberAt(int slot) => BattleMember(
    hero: profile,
    slot: slot,
    level: owned.level,
    stars: owned.stars,
    breakthrough: owned.breakthrough,
    gear: gear,
    boost: boost,
  );

  /// Cùng tướng này nhưng ở mức nuôi khác, để so trước và sau.
  RosterHero withOwned(OwnedHero owned) =>
      RosterHero(profile: profile, owned: owned, gear: gear, boost: boost);
}
