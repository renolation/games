import 'gear.dart';

/// Tiến trình của một tướng người chơi đang có.
class OwnedHero {
  const OwnedHero({
    this.level = 1,
    this.stars = 1,
    this.breakthrough = 0,
    this.copies = 0,
    this.gear = const {},
  });

  static const maxStars = 5;
  static const levelsPerBreakthrough = 10;
  static const firstCap = 20;

  final int level;
  final int stars;
  final int breakthrough;

  /// Số bản trùng đang giữ để tăng bậc.
  final int copies;

  /// Mã món đang mặc theo ô.
  final Map<GearSlot, int> gear;

  int get levelCap => firstCap + levelsPerBreakthrough * breakthrough;
  bool get isAtCap => level >= levelCap;

  OwnedHero copyWith({
    int? level,
    int? stars,
    int? breakthrough,
    int? copies,
    Map<GearSlot, int>? gear,
  }) => OwnedHero(
    level: level ?? this.level,
    stars: stars ?? this.stars,
    breakthrough: breakthrough ?? this.breakthrough,
    copies: copies ?? this.copies,
    gear: gear ?? this.gear,
  );
}

/// Mọi tướng đang có, theo mã.
class Roster {
  const Roster([this.heroes = const {}]);

  static const empty = Roster();

  final Map<String, OwnedHero> heroes;

  OwnedHero? operator [](String heroId) => heroes[heroId];
  bool owns(String heroId) => heroes.containsKey(heroId);

  /// Tướng mới vào đội, tướng đã có thì thêm một bản trùng.
  Roster recruit(Iterable<String> heroIds) {
    final next = {...heroes};
    for (final id in heroIds) {
      final owned = next[id];
      next[id] = owned == null
          ? const OwnedHero()
          : owned.copyWith(copies: owned.copies + 1);
    }
    return Roster(next);
  }

  Roster without(String heroId) => Roster({...heroes}..remove(heroId));

  Roster update(String heroId, OwnedHero Function(OwnedHero hero) change) =>
      Roster({...heroes, heroId: change(heroes[heroId]!)});

  /// Mặc món đồ cho tướng; người đang mặc món đó thì phải cởi ra.
  Roster equip(String heroId, GearSlot slot, int gearId) => Roster({
    for (final MapEntry(:key, :value) in heroes.entries)
      key: key == heroId
          ? value.copyWith(gear: {...value.gear, slot: gearId})
          : value.gear[slot] == gearId
          ? value.copyWith(gear: {...value.gear}..remove(slot))
          : value,
  });

  Roster unequip(String heroId, GearSlot slot) => update(
    heroId,
    (hero) => hero.copyWith(gear: {...hero.gear}..remove(slot)),
  );

  /// Mã mọi món đang được mặc.
  Set<int> get wornGear => {
    for (final hero in heroes.values) ...hero.gear.values,
  };
}
