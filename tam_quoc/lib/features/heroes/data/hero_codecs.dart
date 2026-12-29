import '../../../core/entities/game_resource.dart';
import '../../../core/entities/resource_bag.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/gear.dart';
import '../domain/entities/hero_economy.dart';
import '../domain/entities/roster.dart';

const rosterSlice = SaveSlice<Roster>(
  'roster',
  decode: _decodeRoster,
  encode: _encodeRoster,
);

const armorySlice = SaveSlice<Armory>(
  'armory',
  decode: _decodeArmory,
  encode: _encodeArmory,
);

Roster _decodeRoster(Map<String, Object?> json) => Roster({
  for (final id in json.keys)
    if (json[id] is Map<String, Object?>) id: _decodeHero(json.readObject(id)),
});

OwnedHero _decodeHero(Map<String, Object?> json) {
  final breakthrough = json.readInt('breakthrough', max: 16);
  final cap = OwnedHero(breakthrough: breakthrough).levelCap;
  final gear = json.readObject('gear');
  return OwnedHero(
    level: json.readInt('level', fallback: 1, min: 1, max: cap),
    stars: json.readInt('stars', fallback: 1, min: 1, max: OwnedHero.maxStars),
    breakthrough: breakthrough,
    copies: json.readInt('copies'),
    gear: {
      for (final slot in GearSlot.values)
        if (gear[slot.name] case final int id) slot: id,
    },
  );
}

Map<String, Object?> _encodeRoster(Roster roster) => {
  for (final MapEntry(:key, value: hero) in roster.heroes.entries)
    key: {
      'level': hero.level,
      'stars': hero.stars,
      'breakthrough': hero.breakthrough,
      'copies': hero.copies,
      'gear': {
        for (final MapEntry(key: slot, value: id) in hero.gear.entries)
          slot.name: id,
      },
    },
};

Armory _decodeArmory(Map<String, Object?> json) {
  final items = <int, GearItem>{
    for (final raw in json.readList<Map<String, Object?>>('items'))
      if ((raw['id'], raw['type']) case (final int id, final String typeId))
        id: GearItem(
          id: id,
          typeId: typeId,
          level: raw.readInt('level', max: GearItem.maxLevel),
        ),
  };
  final highest = items.keys.fold(0, (a, b) => a > b ? a : b);
  return Armory(
    items: items,
    nextId: json.readInt('nextId', fallback: highest + 1, min: highest + 1),
  );
}

Map<String, Object?> _encodeArmory(Armory armory) => {
  'nextId': armory.nextId,
  'items': [
    for (final item in armory.items.values)
      {'id': item.id, 'type': item.typeId, 'level': item.level},
  ],
};

/// Đọc phần nuôi tướng của `economy.json`; sai thì ném lỗi vì là lỗi bản dựng.
HeroEconomy parseHeroEconomy(Map<String, Object?> json) {
  final types = [
    for (final raw
        in (json['gear']! as List<Object?>).cast<Map<String, Object?>>())
      GearType(
        id: raw['id']! as String,
        slot: GearSlot.values.byName(raw['slot']! as String),
        name: raw['name']! as String,
        quality: GearQuality.values.byName(raw['quality']! as String),
        power: raw['power']! as int,
        ember: raw['ember']! as int,
        blueprints: raw['blueprints']! as int,
        gold: raw['gold']! as int,
        sellGold: raw['sell']! as int,
      ),
  ];
  return HeroEconomy(
    levelGold: (json['levelGold']! as List<Object?>).cast<int>(),
    levelExp: (json['levelExp']! as List<Object?>).cast<int>(),
    breakthroughs: [
      for (final raw
          in (json['breakthroughs']! as List<Object?>)
              .cast<Map<String, Object?>>())
        (
          from: raw['from']! as int,
          to: raw['to']! as int,
          cost: ResourceBag({
            GameResource.breakthroughPill: raw['pills']! as int,
            GameResource.ember: raw['ember']! as int,
            GameResource.gold: raw['gold']! as int,
          }),
        ),
    ],
    starCopies: (json['starCopies']! as List<Object?>).cast<int>(),
    gearTypes: {for (final type in types) type.id: type},
    enhanceGold: (json['enhanceGold']! as List<Object?>).cast<int>(),
    enhanceRefund: json['enhanceRefund']! as int,
  );
}
