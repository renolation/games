import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/time/game_day.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/welfare.dart';

const welfareSlice = SaveSlice<Welfare>(
  'welfare',
  decode: _decode,
  encode: _encode,
);

Welfare _decode(Map<String, Object?> json) => Welfare(
  signDay: GameDay(json.readInt('signDay')),
  signs: json.readInt('signs'),
  loginDay: GameDay(json.readInt('loginDay')),
  logins: json.readInt('logins'),
  loginClaims: json.readInt('loginClaims'),
  onlineDay: GameDay(json.readInt('onlineDay')),
  online: Duration(seconds: json.readInt('onlineSeconds')),
  onlineClaims: json.readList<int>('onlineClaims').toSet(),
);

Map<String, Object?> _encode(Welfare welfare) => {
  'signDay': welfare.signDay.number,
  'signs': welfare.signs,
  'loginDay': welfare.loginDay.number,
  'logins': welfare.logins,
  'loginClaims': welfare.loginClaims,
  'onlineDay': welfare.onlineDay.number,
  'onlineSeconds': welfare.online.inSeconds,
  'onlineClaims': welfare.onlineClaims.toList(),
};

WelfareRules parseWelfareRules(Map<String, Object?> town) {
  final json = town['welfare']! as Map<String, Object?>;
  List<Map<String, Object?>> objects(String key) =>
      (json[key]! as List<Object?>).cast<Map<String, Object?>>();
  return WelfareRules(
    signDays: json['signDays']! as int,
    signRewards: objects('signRewards').map(Reward.fromJson).toList(),
    signBonusEvery: json['signBonusEvery']! as int,
    signBonus: Reward.fromJson(json['signBonus']! as Map<String, Object?>),
    loginRewards: objects('login').map(Reward.fromJson).toList(),
    onlineChests: [
      for (final raw in objects('online'))
        (
          after: Duration(minutes: raw['minutes']! as int),
          reward: Reward.fromJson(raw['reward']! as Map<String, Object?>),
        ),
    ],
  );
}
