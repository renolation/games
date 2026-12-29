import '../../../../core/entities/hero_traits.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/random/game_random.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../../heroes/domain/entities/gear.dart';
import '../entities/chest_rules.dart';

/// Mở rương. Nguồn ngẫu nhiên truyền vào để kiểm được tỉ lệ.
class ChestOpener {
  ChestOpener(
    this.rules, {
    required Iterable<HeroProfile> heroes,
    required Iterable<GearType> gearTypes,
  }) : _heroes = {
         for (final rarity in rules.shardOdds.keys)
           rarity: [
             for (final hero in heroes)
               if (hero.rarity == rarity) hero.id,
           ],
       },
       _gear = [
         for (final slot in GearSlot.values)
           [
             for (final type in gearTypes)
               if (type.slot == slot) type.id,
           ],
       ];

  final ChestRules rules;
  final Map<Rarity, List<String>> _heroes;

  /// Mã đồ theo ô rồi theo bậc.
  final List<List<String>> _gear;

  /// [idleGain] trả về phần kiếm được sau số phút cho trước.
  Reward open(
    ItemKind chest,
    int count, {
    required int chapter,
    required Reward Function(int minutes) idleGain,
    required GameRandom random,
  }) {
    final (:minutes, :rolls) = rules.chests[chest]!;
    var total = minutes == 0 ? Reward.none : idleGain(minutes * count);
    for (var i = 0; i < count; i++) {
      for (final roll in rolls) {
        if (random.nextInt(100) >= roll.chance) continue;
        total += roll.reward;
        if (roll.shards > 0) {
          total += Reward(shards: {_hero(random): roll.shards});
        }
        if (roll.hasGear) total += Reward(gear: [_gearOf(chapter, random)]);
      }
    }
    return total;
  }

  String _hero(GameRandom random) {
    var left = random.nextInt(rules.shardOdds.values.fold(0, (a, b) => a + b));
    for (final MapEntry(key: rarity, value: odds) in rules.shardOdds.entries) {
      if (left < odds) {
        final heroes = _heroes[rarity]!;
        return heroes[random.nextInt(heroes.length)];
      }
      left -= odds;
    }
    throw StateError('shardOdds must not be empty');
  }

  String _gearOf(int chapter, GameRandom random) {
    final tiers = rules.gearTiers[chapter - 1];
    final tier = tiers[random.nextInt(tiers.length)];
    return _gear[random.nextInt(_gear.length)][tier - 1];
  }
}
