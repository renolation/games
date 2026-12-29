import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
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
);

Map<String, Object?> _encode(Profile profile) => {
  'name': profile.name,
  'faceId': profile.faceId,
  'exp': profile.exp,
};
