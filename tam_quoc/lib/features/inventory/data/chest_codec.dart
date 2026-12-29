import '../../../core/entities/hero_traits.dart';
import '../../../core/entities/reward.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/chest_rules.dart';

/// Đọc phần rương và mảnh của `economy.json`; sai thì ném lỗi vì là lỗi bản
/// dựng.
ChestRules parseChestRules(Map<String, Object?> economy) {
  Map<Rarity, int> byRarity(String key) => {
    for (final MapEntry(:key, :value)
        in (economy[key]! as Map<String, Object?>).entries)
      Rarity.values.byName(key): value! as int,
  };
  final chests = economy['chests']! as Map<String, Object?>;
  return ChestRules(
    chests: {
      for (final MapEntry(:key, :value)
          in chests.cast<String, Map<String, Object?>>().entries)
        ItemKind.values.byName(key): (
          minutes: value['minutes']! as int,
          rolls: [
            for (final roll
                in (value['rolls']! as List<Object?>)
                    .cast<Map<String, Object?>>())
              (
                chance: roll['chance']! as int,
                reward: Reward.fromJson(roll.readObject('reward')),
                shards: roll.readInt('shards'),
                hasGear: roll.readBool('gear', fallback: false),
              ),
          ],
        ),
    },
    gearTiers: [
      for (final tiers in economy['gearTiers']! as List<Object?>)
        (tiers! as List<Object?>).cast<int>(),
    ],
    shardOdds: byRarity('shardOdds'),
    shardsPerHero: byRarity('shardsPerHero'),
  );
}
