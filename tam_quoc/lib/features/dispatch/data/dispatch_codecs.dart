import '../../../core/entities/game_resource.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/dispatch_rules.dart';
import '../domain/entities/dispatch_trip.dart';

const dispatchSlice = SaveSlice<List<DispatchTrip>>(
  'dispatch',
  decode: _decode,
  encode: _encode,
);

List<DispatchTrip> _decode(Map<String, Object?> json) => [
  for (final raw in json.readList<Map<String, Object?>>('trips'))
    DispatchTrip(
      jobId: raw.readString('job') ?? '',
      heroIds: raw.readList<String>('heroes'),
      start: DateTime.fromMillisecondsSinceEpoch(raw.readInt('start')),
      time: Duration(seconds: raw.readInt('seconds')),
      reward: Reward.fromJson(raw.readObject('reward')),
    ),
];

Map<String, Object?> _encode(List<DispatchTrip> trips) => {
  'trips': [
    for (final trip in trips)
      {
        'job': trip.jobId,
        'heroes': trip.heroIds,
        'start': trip.start.millisecondsSinceEpoch,
        'seconds': trip.time.inSeconds,
        'reward': trip.reward.toJson(),
      },
  ],
};

DispatchRules parseDispatchRules(Map<String, Object?> json) {
  final slots = json.readList<Map<String, Object?>>('slots');
  return DispatchRules(
    slots: [
      for (final (index, slot) in slots.indexed)
        [
          for (final job in slot.readList<Map<String, Object?>>('jobs'))
            _parseJob(index, slot, job),
        ],
    ],
    orderSlot: slots.indexWhere((slot) => slot['hasOrder'] == true),
    orderEveryDays: json['orderEveryDays']! as int,
    groupsByHall: [
      for (final raw in json.readList<Map<String, Object?>>('groups'))
        (hall: raw['hall']! as int, count: raw['count']! as int),
    ],
    sameFactionPercent: json['sameFactionPercent']! as int,
  );
}

DispatchJob _parseJob(
  int index,
  Map<String, Object?> slot,
  Map<String, Object?> job,
) => DispatchJob(
  id: job['id']! as String,
  name: job['name']! as String,
  slot: index,
  time: Duration(hours: slot['hours']! as int),
  heroCount: slot['heroes']! as int,
  roles: [
    for (final role in job.readList<String>('roles'))
      HeroRole.values.byName(role),
  ],
  faction: switch (job['faction']) {
    final String faction => Faction.values.byName(faction),
    _ => null,
  },
  pay: JobPay(
    idleMinutes: {
      for (final MapEntry(:key, :value)
          in slot.readObject('idleMinutes').entries)
        GameResource.values.byName(key): value! as int,
    },
    fixed: Reward.fromJson(slot.readObject('fixed')),
  ),
);
