import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../../core/storage/save_document.dart';
import '../../core/time/game_day.dart';
import '../../core/widgets/player_header.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/lineup.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/entities/stage.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/backup_code.dart';
import 'data/profile_codec.dart' as codec;
import 'domain/entities/lord_rewards.dart';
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

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final lordRewardsProvider = Provider<LordRewards>(
  (ref) => throw StateError('lordRewardsProvider must be overridden'),
);

/// Thay hết tiến trình; null là chơi lại từ đầu. App nối với các feature khác
/// để không còn sót gì của tiến trình cũ.
final replaceProgressProvider =
    Provider<void Function(Map<String, Map<String, Object?>>? sections)>(
      (ref) => throw StateError('replaceProgressProvider must be overridden'),
    );

/// Vài con số để người chơi nhận ra một tiến trình.
typedef ProgressSummary = ({int level, String stage, int heroes});

ProgressSummary _summaryOf(SaveSnapshot save) {
  final cleared = save.read(campaignSlice).normalCleared;
  return (
    level: save.read(profileSlice).level,
    stage: cleared == 0 ? AppStrings.noStage : Stage.labelOf(cleared),
    heroes: save.read(rosterSlice).heroes.length,
  );
}

final progressSummaryProvider = Provider<ProgressSummary>(
  (ref) => _summaryOf(ref.watch(gameSaveProvider)),
);

/// Một mã sao lưu đã đọc được, chờ người chơi đồng ý thay.
class Backup {
  Backup._(this._document) : summary = _summaryOf(SaveSnapshot(_document));

  final SaveDocument _document;
  final ProgressSummary summary;
}

final profileControllerProvider = Provider<ProfileController>(
  ProfileController.new,
);

class ProfileController {
  ProfileController(this._ref);

  final Ref _ref;

  static const _backupDayKey = 'backup.day';

  void rename({required String name, required String faceId}) => _ref
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(
          profileSlice,
          (profile) => profile.copyWith(name: name.trim(), faceId: faceId),
        ),
      );

  /// Nhận quà các cấp vừa lên; null khi không có cấp mới.
  ({int level, Reward reward})? claimLevelUp() {
    final profile = _ref.read(profileProvider);
    final level = profile.level;
    if (level <= profile.rewardedLevel) return null;
    final reward = _ref
        .read(lordRewardsProvider)
        .between(profile.rewardedLevel, level);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.write(profileSlice, profile.copyWith(rewardedLevel: level));
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return (level: level, reward: reward);
  }

  /// Mã chứa toàn bộ tiến trình lúc này.
  String backupCode() {
    _ref
        .read(keyValueStoreProvider)
        .write(_backupDayKey, _ref.read(todayProvider).number);
    return BackupCode.encode(_ref.read(saveDocumentProvider).export());
  }

  /// Đã bao nhiêu ngày từ lần chép mã gần nhất; null khi chưa chép.
  int? get daysSinceBackup =>
      switch (_ref.read(keyValueStoreProvider).read(_backupDayKey)) {
        final int day =>
          _ref.read(todayProvider).daysSince(GameDay(day)).clamp(0, 99999),
        _ => null,
      };

  /// Null khi mã hỏng, hoặc do bản game mới hơn tạo ra.
  Backup? readBackup(String code) {
    final text = BackupCode.decode(code);
    if (text == null) return null;
    final document = SaveDocument.of(text);
    if (document.isEmpty) return null;
    final backup = Backup._(document);
    // Tiến trình nào cũng có ít nhất hai tướng khởi đầu.
    return backup.summary.heroes == 0 ? null : backup;
  }

  void restore(Backup backup) =>
      _ref.read(replaceProgressProvider)(backup._document.sections);

  void startOver() => _ref.read(replaceProgressProvider)(null);
}
