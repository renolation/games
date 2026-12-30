import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/time/game_day.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/purchase.dart';
import '../domain/entities/store_book.dart';
import '../domain/entities/store_catalog.dart';

const storeSlice = SaveSlice<StoreBook>(
  'store',
  decode: _decode,
  encode: _encode,
);

StoreBook _decode(Map<String, Object?> json) {
  final offers = json.readObject('stageOffers').readCounts();
  return StoreBook(
    purchases: [
      for (final raw in json.readList<Map<String, Object?>>('purchases'))
        ?_decodePurchase(raw),
    ],
    claims: json.readList<String>('claims').toSet(),
    cardDays: json.readInt('cardDays'),
    packDays: json.readInt('packDays'),
    lifeCardDay: GameDay(json.readInt('lifeCardDay')),
    season: json.readInt('season'),
    passPoints: json.readInt('passPoints'),
    pointsDay: GameDay(json.readInt('pointsDay')),
    questPoints: json.readInt('questPoints'),
    videos: json.readInt('videos'),
    freeVipPoints: json.readInt('freeVipPoints'),
    stageOffers: {
      for (final MapEntry(:key, :value) in offers.entries)
        ?int.tryParse(key): DateTime.fromMillisecondsSinceEpoch(value),
    },
    popupDay: GameDay(json.readInt('popupDay')),
    heroWeek: json.readInt('heroWeek'),
    monthlyLimit: switch (json.readInt('monthlyLimit')) {
      0 => null,
      final limit => limit,
    },
    birthYear: switch (json.readInt('birthYear')) {
      0 => null,
      final year => year,
    },
    testGifts: Reward.fromJson(json.readObject('testGifts')),
    testClaims: json.readList<String>('testClaims').toSet(),
  );
}

Map<String, Object?> _encode(StoreBook book) => {
  'purchases': [
    for (final it in book.purchases)
      {
        'id': it.id,
        'product': it.productId,
        'price': it.price,
        'time': it.time.millisecondsSinceEpoch,
        'state': it.state.name,
        'period': it.period,
        if (it.isTest) 'test': true,
      },
  ],
  'claims': book.claims.toList(),
  'cardDays': book.cardDays,
  'packDays': book.packDays,
  'lifeCardDay': book.lifeCardDay.number,
  'season': book.season,
  'passPoints': book.passPoints,
  'pointsDay': book.pointsDay.number,
  'questPoints': book.questPoints,
  'videos': book.videos,
  'freeVipPoints': book.freeVipPoints,
  'stageOffers': {
    for (final MapEntry(:key, :value) in book.stageOffers.entries)
      '$key': value.millisecondsSinceEpoch,
  },
  'popupDay': book.popupDay.number,
  'heroWeek': book.heroWeek,
  'monthlyLimit': ?book.monthlyLimit,
  'birthYear': ?book.birthYear,
  if (!book.testGifts.isEmpty) 'testGifts': book.testGifts.toJson(),
  if (book.testClaims.isNotEmpty) 'testClaims': book.testClaims.toList(),
};

Purchase? _decodePurchase(Map<String, Object?> json) {
  final id = json.readString('id');
  final productId = json.readString('product');
  final state = json.readEnum('state', PurchaseState.values);
  if (id == null || productId == null || state == null) return null;
  return Purchase(
    id: id,
    productId: productId,
    price: json.readInt('price'),
    time: DateTime.fromMillisecondsSinceEpoch(json.readInt('time')),
    state: state,
    period: json.readInt('period'),
    isTest: json.readBool('test', fallback: false),
  );
}

StoreCatalog parseStoreCatalog(Map<String, Object?> json) {
  Map<String, Object?> object(Object? raw) => raw! as Map<String, Object?>;
  List<Map<String, Object?>> objects(Object? raw) =>
      (raw! as List<Object?>).cast<Map<String, Object?>>();
  Reward reward(Object? raw) => Reward.fromJson(object(raw));
  final month = object(json['monthCard']);
  final life = object(json['lifeCard']);
  final pass = object(json['pass']);
  final freeVip = object(json['freeVip']);
  return StoreCatalog(
    products: {
      for (final raw in objects(json['products']))
        raw['id']! as String: StoreProduct(
          id: raw['id']! as String,
          kind: raw.readEnum('kind', ProductKind.values)!,
          price: raw['price']! as int,
          reward: reward(raw['reward']),
          name: raw.readString('name'),
          limit: raw.readInt('limit'),
          chapter: raw.readInt('chapter'),
          incomeHours: raw.readInt('incomeHours'),
        ),
    },
    monthCardDays: month['days']! as int,
    monthCardJade: month['jade']! as int,
    monthCardIdleHours: month['idleHours']! as int,
    lifeCardJade: life['jade']! as int,
    lifeCardTowerTurns: life['towerTurns']! as int,
    incomeDays: json['incomeDays']! as int,
    freeGift: reward(json['freeGift']),
    stageOfferTime: Duration(hours: json['stageOfferHours']! as int),
    fund: [
      for (final raw in objects(json['fund']))
        (stage: raw['stage']! as int, reward: reward(raw['reward'])),
    ],
    passDays: pass['days']! as int,
    passPointsPerLevel: pass['pointsPerLevel']! as int,
    passFree: objects(pass['free']).map(Reward.fromJson).toList(),
    passPaid: objects(pass['paid']).map(Reward.fromJson).toList(),
    firstPay: [
      for (final raw in objects(json['firstPay']))
        (
          price: raw['price']! as int,
          heroId: raw['hero']! as String,
          days: objects(raw['days']).map(Reward.fromJson).toList(),
        ),
    ],
    monthTotals: [
      for (final raw in objects(json['monthTotals']))
        (price: raw['price']! as int, reward: reward(raw['reward'])),
    ],
    vip: [
      for (final raw in objects(json['vip']))
        (
          points: raw['points']! as int,
          reward: reward(raw['reward']),
          perks: _parsePerks(object(raw['perks'])),
        ),
    ],
    questVipPoints: freeVip['quests']! as int,
    videoVipPoints: freeVip['perVideo']! as int,
    vipVideos: freeVip['videos']! as int,
    weeklySr: (json['weeklySr']! as List<Object?>).cast<String>(),
    limits: (json['limits']! as List<Object?>).cast<int>(),
    adultAge: json['adultAge']! as int,
  );
}

VipPerks _parsePerks(Map<String, Object?> json) => VipPerks(
  idleHours: json.readInt('idleHours'),
  towerTurns: json.readInt('towerTurns'),
  arenaTurns: json.readInt('arenaTurns'),
  goldPercent: json.readInt('goldPercent'),
  expPercent: json.readInt('expPercent'),
  freeGift: json.readInt('freeGift', fallback: 1),
  canChooseSr: json.readInt('weeklySr') > 0,
  canChooseSsr: json.readInt('chooseSsr') > 0,
);
