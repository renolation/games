import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/widgets/player_header.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/lineup.dart';
import '../heroes/heroes_di.dart';
import 'data/profile_codec.dart' as codec;
import 'domain/entities/profile.dart';

const profileSlice = codec.profileSlice;

final profileProvider = Provider<Profile>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(profileSlice))),
);

/// Dữ liệu cho thanh trên của các màn chính.
final playerSummaryProvider = Provider<PlayerSummary>((ref) {
  final profile = ref.watch(profileProvider);
  final heroes = ref.watch(heroesProvider);
  final face = heroes[profile.faceId] ?? heroes.values.first;
  return PlayerSummary(
    name: profile.name.isEmpty ? AppStrings.allySide : profile.name,
    level: profile.level,
    power: ref.watch(squadProvider(LineupKind.campaign)).power,
    wallet: ref.watch(walletProvider),
    faceId: face.id,
    faceRole: face.role,
    faceFaction: face.faction,
  );
});
