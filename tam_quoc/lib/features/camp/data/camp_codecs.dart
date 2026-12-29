import '../../../core/entities/resource_bag.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/camp.dart';
import '../domain/entities/shop_stock.dart';

const campSlice = SaveSlice<CampState>(
  'camp',
  decode: _decode,
  encode: _encode,
);

CampState _decode(Map<String, Object?> json) {
  final levels = json.readObject('levels');
  final work = json.readObject('work');
  final building = Building.values.asNameMap()[work.readString('building')];
  return CampState(
    levels: {
      for (final building in Building.values)
        if (levels.readInt(building.name, max: CampRules.maxLevel)
            case final level when level > 0)
          building: level,
    },
    hasBuilt: json.readBool('hasBuilt', fallback: false),
    work: building == null
        ? null
        : BuildWork(
            building,
            start: DateTime.fromMillisecondsSinceEpoch(work.readInt('start')),
            time: Duration(seconds: work.readInt('seconds')),
          ),
  );
}

Map<String, Object?> _encode(CampState camp) => {
  'levels': {
    for (final MapEntry(:key, :value) in camp.levels.entries) key.name: value,
  },
  'hasBuilt': camp.hasBuilt,
  if (camp.work case final work?)
    'work': {
      'building': work.building.name,
      'start': work.start.millisecondsSinceEpoch,
      'seconds': work.time.inSeconds,
    },
};

CampRules parseCampRules(Map<String, Object?> town) {
  final json = town['camp']! as Map<String, Object?>;
  final gold = json['gold']! as Map<String, Object?>;
  List<int> ints(Object? raw) => (raw! as List<Object?>).cast();
  return CampRules(
    percentPerLevel: json['percentPerLevel']! as int,
    gold: {
      for (final building in Building.values)
        building: ints(gold[building == Building.hall ? 'hall' : 'others']),
    },
    minutes: ints(json['minutes']),
    hallStages: ints(json['hallStages']),
    forgeLevels: ints(json['forgeLevels']),
    discountPerLevel: json['discountPerLevel']! as int,
  );
}

ShopStock parseShopStock(Map<String, Object?> town) {
  final json = town['shop']! as Map<String, Object?>;
  Iterable<Map<String, Object?>> objects(Object? raw) =>
      (raw! as List<Object?>).cast();
  ResourceBag price(Map<String, Object?> raw) =>
      ResourceBag.fromJson(raw['price']! as Map<String, Object?>);
  return ShopStock(
    shelves: [
      for (final (shelf, offers) in (json['shelves']! as List<Object?>).indexed)
        [
          for (final (index, raw) in objects(offers).indexed)
            ShopOffer(
              key: '$shelf.$index',
              reward: Reward.fromJson(raw['reward']! as Map<String, Object?>),
              price: price(raw),
            ),
        ],
    ],
    shardShelves: [
      for (final raw in objects(json['shards']))
        (
          heroes: (raw['heroes']! as List<Object?>).cast<String>(),
          count: raw['count']! as int,
          amount: raw['amount']! as int,
          price: price(raw),
        ),
    ],
  );
}
