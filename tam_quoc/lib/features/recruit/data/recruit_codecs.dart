import '../../../core/entities/hero_traits.dart';
import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/recruit_rules.dart';
import '../domain/entities/recruit_state.dart';

const recruitSlice = SaveSlice<RecruitState>(
  'recruit',
  decode: _decode,
  encode: _encode,
);

RecruitState _decode(Map<String, Object?> json) => RecruitState(
  total: json.readInt('total'),
  sinceSsr: json.readInt('sinceSsr'),
  isFocusSure: json.readBool('isFocusSure', fallback: false),
  freeDay: json.readInt('freeDay'),
  claimedMilestones: json.readInt('claimedMilestones'),
  hasDrawnTen: json.readBool('hasDrawnTen', fallback: false),
);

Map<String, Object?> _encode(RecruitState state) => {
  'total': state.total,
  'sinceSsr': state.sinceSsr,
  'isFocusSure': state.isFocusSure,
  'freeDay': state.freeDay,
  'claimedMilestones': state.claimedMilestones,
  'hasDrawnTen': state.hasDrawnTen,
};

RecruitRules parseRecruitRules(Map<String, Object?> economy) {
  final json = economy['recruit']! as Map<String, Object?>;
  final rates = json['rates']! as Map<String, Object?>;
  final milestone = json['milestone']! as Map<String, Object?>;
  List<String> ids(String key) => (json[key]! as List<Object?>).cast();
  return RecruitRules(
    rates: {
      for (final rarity in Rarity.values)
        rarity: (rates[rarity.name]! as num).toDouble(),
    },
    pity: json['pity']! as int,
    orderJade: json['orderJade']! as int,
    focusShare: (json['focusShare']! as num).toDouble(),
    focusDays: json['focusDays']! as int,
    focusHeroes: ids('focus'),
    firstSingle: ids('firstSingle'),
    firstTen: ids('firstTen'),
    milestoneDraws: milestone['draws']! as int,
    milestoneReward: Reward.fromJson(
      milestone['reward']! as Map<String, Object?>,
    ),
  );
}
