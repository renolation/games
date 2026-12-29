import '../../../../core/entities/hero_traits.dart';
import '../../../../core/random/game_random.dart';
import '../../../battle/domain/entities/battle_member.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../battle/domain/entities/lineup.dart';
import '../../../campaign/domain/services/stage_enemies.dart';
import '../entities/arena.dart';

/// Một đối thủ do máy dựng.
class ArenaRival {
  const ArenaRival({
    required this.seat,
    required this.name,
    required this.power,
    required this.members,
  });

  final int seat;
  final String name;
  final int power;
  final List<BattleMember> members;
}

/// Dựng đối thủ của một mùa. Cùng mùa, cùng chỗ thì luôn ra cùng một đội.
class ArenaRivals {
  ArenaRivals(this.rules, Iterable<HeroProfile> heroes, this.names)
    : _heroes = [
        for (final hero in heroes)
          if (hero.rarity != Rarity.n) hero,
      ];

  final ArenaRules rules;
  final List<HeroProfile> _heroes;
  final List<String> names;

  /// Số người hiện ra để chọn.
  static const choices = 3;

  ArenaRival build(ArenaSeason season, int seat) {
    final random = GameRandom(season.seed + seat * 7919);
    final pool = [..._heroes];
    final team = [
      for (var i = 0; i < Lineup.maxHeroes; i++)
        pool.removeAt(random.nextInt(pool.length)),
    ];
    final shape =
        FormationShape.values[random.nextInt(FormationShape.values.length)];
    final lineup = Lineup(shape: shape).fill(team);
    List<BattleMember> members(double scale) => [
      for (final MapEntry(key: slot, value: id) in lineup.slots.entries)
        BattleMember(
          hero: team.firstWhere((hero) => hero.id == id),
          slot: slot,
          level: season.level,
          scale: scale,
        ),
    ];
    // Kéo máu và công cho khớp lực chiến của chỗ này.
    final raw = StageEnemies.powerOf(members(1));
    final target = season.power * rules.strengthAt(seat);
    final scaled = members(target / raw);
    return ArenaRival(
      seat: seat,
      name: names[(seat + season.seed) % names.length],
      power: StageEnemies.powerOf(scaled),
      members: scaled,
    );
  }

  /// Ba hạng để thách đấu, hạng dễ nhất trước: phần lớn đứng trên người chơi,
  /// càng ở cuối bảng thì nhảy được càng xa.
  List<int> ranksFor(ArenaSeason season) {
    final rank = season.rank;
    final random = GameRandom(
      season.seed + season.shuffles * 104729 + rank * 31,
    );
    final reach = (rank * 0.35).ceil().clamp(2, rules.size);
    final above = [
      for (var other = rank - 1; other >= 1 && other >= rank - reach; other--)
        other,
    ];
    final below = [
      for (
        var other = rank + 1;
        other <= rules.size && other <= rank + 3;
        other++
      )
        other,
    ];
    final picked = <int>{
      if (below.isNotEmpty) below[random.nextInt(below.length)],
    };
    while (picked.length < choices && above.isNotEmpty) {
      picked.add(above.removeAt(random.nextInt(above.length)));
    }
    for (final other in below) {
      if (picked.length < choices) picked.add(other);
    }
    return picked.toList()..sort((a, b) => b.compareTo(a));
  }
}
