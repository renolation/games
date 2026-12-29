import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/lord_rewards.dart';
import '../domain/entities/profile.dart';

const profileSlice = SaveSlice<Profile>(
  'profile',
  decode: _decode,
  encode: _encode,
);

Profile _decode(Map<String, Object?> json) => Profile(
  name: json.readString('name') ?? '',
  faceId: json.readString('faceId') ?? '',
  exp: json.readInt('exp'),
  rewardedLevel: json.readInt('rewardedLevel', fallback: 1),
);

Map<String, Object?> _encode(Profile profile) => {
  'name': profile.name,
  'faceId': profile.faceId,
  'exp': profile.exp,
  'rewardedLevel': profile.rewardedLevel,
};

LordRewards parseLordRewards(Map<String, Object?> town) {
  final json = town['lord']! as Map<String, Object?>;
  return LordRewards(
    each: Reward.fromJson(json['levelReward']! as Map<String, Object?>),
    goldPerLevel: json['goldPerLevel']! as int,
  );
}
